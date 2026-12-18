class_name EnemySim
extends RefCounted
## 침략자 전체. 적 하나마다 노드를 만들지 않고 종류별 값을 배열(구조체 배열)로 든다(기획서 7.2).
## 이 클래스의 공개 함수가 Rust(GDExtension)로 바꿀 수 있는 경계다(기획서 7.4). 밖에서는 배열을 읽기만 한다.

enum Kind { SOLDIER, EXPLORER, BRUTE, BOSS, ELITE, RUNNER, SHIELD, ARCHER, BOMBER }

## 종류별 값. speed m/s, radius m, dps = 닿았을 때 초당 피해, xp = 떨어뜨리는 에너지
const KINDS: Array[Dictionary] = [
	{hp = 12.0, speed = 3.2, radius = 0.45, dps = 8.0, xp = 1},
	{hp = 10.0, speed = 3.6, radius = 0.45, dps = 4.0, xp = 2},
	{hp = 70.0, speed = 2.5, radius = 0.8, dps = 14.0, xp = 6},
	{hp = 1600.0, speed = 2.6, radius = 1.8, dps = 18.0, xp = 60},
	{hp = 360.0, speed = 3.0, radius = 1.0, dps = 16.0, xp = 30},
	{hp = 6.0, speed = 5.0, radius = 0.4, dps = 6.0, xp = 1},
	{hp = 120.0, speed = 2.0, radius = 0.75, dps = 12.0, xp = 8},
	{hp = 16.0, speed = 3.0, radius = 0.45, dps = 4.0, xp = 3},
	{hp = 20.0, speed = 3.8, radius = 0.5, dps = 0.0, xp = 3},
]
## 방패병: 묶이지 않았으면 받는 피해 배수. 궁수: 정령과 이만큼 떨어져 쏜다.
const SHIELD_GUARD := 0.5
const ARCHER_NEAR := 7.0
const ARCHER_FAR := 10.0
## 밀어내기 세기, 한 적이 훑는 이웃 수 상한(빽빽할 때 계산량을 묶는다)
## KINDS를 빠르게 읽으려고 펼친 값(사전 조회는 GDScript에서 비싸다)
static var RADIUS := PackedFloat32Array(KINDS.map(func(d: Dictionary) -> float: return d.radius))
static var SPEED := PackedFloat32Array(KINDS.map(func(d: Dictionary) -> float: return d.speed))
static var DPS := PackedFloat32Array(KINDS.map(func(d: Dictionary) -> float: return d.dps))
const PUSH := 16.0
const MAX_NEIGHBORS := 16

var island: Island
var count := 0
var pos := PackedVector2Array()
## 직전 틱 위치(화면이 두 틱 사이를 보간한다)
var prev := PackedVector2Array()
var hp := PackedFloat32Array()
var kind := PackedByteArray()
## 탐험가가 가는 곳
var goal := PackedVector2Array()
## 묶임 남은 초
var root := PackedFloat32Array()
## 겁먹은 시간(꿈과 악몽): 남아 있는 동안 정령에게서 도망친다
var dread := PackedFloat32Array()
## 이번 틱까지 준 피해 합(정령이 읽고 비운다)
var dealt := 0.0
## 맞은 뒤 반짝임 남은 초(화면용)
var hit := PackedFloat32Array()
## 종류별로 쓰는 값: 궁수 쏘기 남은 초, 보스 종류(0~2)
var cd := PackedFloat32Array()
var aux := PackedByteArray()
## 이번 틱에 정령에게 닿은 적들의 초당 피해 합
var contact_dps := 0.0
## 공포 카드: 남은 초 동안 보스 말고 모두 정령에게서 달아난다
var scatter := 0.0
## 일렁그림자: 묶인 적에게 주는 피해 배수, 묶인 채 쓰러진 수(Sim이 가져가며 0으로)
var crit_rooted := 1.0
var rooted_kills := 0

## 균일 격자 공간 해시: 칸마다 첫 적, 적마다 같은 칸 다음 적(-1 = 끝)
var _head := PackedInt32Array()
var _next := PackedInt32Array()


func _init(island_in: Island) -> void:
	island = island_in
	_head.resize(Island.N * Island.N)
	_head.fill(-1)


func spawn(k: Kind, at: Vector2, hp_scale := 1.0) -> int:
	var i := count
	if pos.size() <= i:
		var cap := maxi(256, pos.size() * 2)
		pos.resize(cap)
		prev.resize(cap)
		goal.resize(cap)
		hp.resize(cap)
		kind.resize(cap)
		root.resize(cap)
		dread.resize(cap)
		hit.resize(cap)
		cd.resize(cap)
		aux.resize(cap)
		_next.resize(cap)
	pos[i] = at
	prev[i] = at
	goal[i] = at
	hp[i] = KINDS[k].hp * hp_scale
	kind[i] = k
	root[i] = 0.0
	dread[i] = 0.0
	hit[i] = 0.0
	cd[i] = 1.5
	aux[i] = 0
	count += 1
	_insert(i)
	return i


const BLIGHT_SPEED := 1.15


## 한 틱. flow = 정령을 향한 흐름장. 이동 뒤 공간 해시를 다시 만든다.
func step(dt: float, flow: FlowField, spirit: Vector2, spirit_radius: float, region_blight := PackedInt32Array()) -> void:
	contact_dps = 0.0
	const N := Island.N
	var inv_cell := 1.0 / Island.CELL
	var has_blight := not region_blight.is_empty()
	for i in count:
		var p := pos[i]
		prev[i] = p
		if hit[i] > 0.0:
			hit[i] -= dt
		var k := kind[i]
		var r := RADIUS[k]
		var to_spirit := spirit - p
		var reach := r + spirit_radius
		var touching := to_spirit.length_squared() < reach * reach
		if touching:
			contact_dps += DPS[k]
		if root[i] > 0.0:
			root[i] -= dt
			continue
		var d: Vector2
		var scared := dread[i] > 0.0
		if scared:
			dread[i] -= dt
		if (scatter > 0.0 or scared) and k != Kind.BOSS:
			d = -to_spirit.normalized()
		elif touching:
			d = Vector2.ZERO
		elif k == Kind.EXPLORER:
			var g := goal[i] - p
			d = g.normalized() if g.length_squared() > 0.25 else Vector2.ZERO
		elif k == Kind.ARCHER and to_spirit.length_squared() < ARCHER_FAR * ARCHER_FAR:
			d = -to_spirit.normalized() if to_spirit.length_squared() < ARCHER_NEAR * ARCHER_NEAR else Vector2.ZERO
		elif to_spirit.length_squared() < 16.0:
			d = to_spirit.normalized()
		else:
			d = flow.dir_at(p)
		# 이웃 적과 겹치면 서로 밀어낸다(격자 3×3만 본다)
		var push := Vector2.ZERO
		var cx := int((p.x + Island.HALF) * inv_cell)
		var cy := int((p.y + Island.HALF) * inv_cell)
		var seen := 0
		for oy in range(-1, 2):
			var y := cy + oy
			if y < 0 or y >= N:
				continue
			for ox in range(-1, 2):
				var x := cx + ox
				if x < 0 or x >= N:
					continue
				var j := _head[y * N + x]
				while j != -1 and seen < MAX_NEIGHBORS:
					seen += 1
					if j != i:
						var off := p - pos[j]
						var min_d := r + RADIUS[kind[j]]
						var d2 := off.length_squared()
						if d2 < min_d * min_d and d2 > 0.000001:
							var dist := sqrt(d2)
							push += off * ((min_d - dist) / (dist * min_d))
					j = _next[j]
		var spd := SPEED[k]
		if has_blight:
			var reg := island.region_at(p)
			if reg >= 0 and region_blight[reg] > 0:
				spd *= BLIGHT_SPEED
		var v := d * spd + push * PUSH
		var vmax := spd * 1.5
		if v.length_squared() > vmax * vmax:
			v = v.normalized() * vmax
		var np := p + v * dt
		if island.is_land(np):
			pos[i] = np
		elif island.is_land(Vector2(np.x, p.y)):
			pos[i] = Vector2(np.x, p.y)
		elif island.is_land(Vector2(p.x, np.y)):
			pos[i] = Vector2(p.x, np.y)
	if scatter > 0.0:
		scatter -= dt
	_rebuild_grid()


func damage(i: int, amount: float) -> void:
	if crit_rooted > 1.0 and root[i] > 0.0:
		amount *= crit_rooted
		if hp[i] > 0.0 and hp[i] <= amount:
			rooted_kills += 1
	elif kind[i] == Kind.SHIELD and root[i] <= 0.0:
		amount *= SHIELD_GUARD
	dealt += clampf(amount, 0.0, maxf(hp[i], 0.0))
	hp[i] -= amount
	hit[i] = 0.12


## 체력이 다한 적을 지우고 [종류, 위치] 목록을 돌려준다(구슬 떨구기). 지우면 마지막 적이 그 자리로 온다.
func sweep_dead() -> Array[Vector3]:
	var dead: Array[Vector3] = []
	var i := 0
	while i < count:
		if hp[i] <= 0.0:
			dead.append(Vector3(pos[i].x, pos[i].y, kind[i]))
			_remove(i)
		else:
			i += 1
	if not dead.is_empty():
		_rebuild_grid()
	return dead


func _remove(i: int) -> void:
	var last := count - 1
	if i != last:
		pos[i] = pos[last]
		prev[i] = prev[last]
		goal[i] = goal[last]
		hp[i] = hp[last]
		kind[i] = kind[last]
		root[i] = root[last]
		dread[i] = dread[last]
		hit[i] = hit[last]
		cd[i] = cd[last]
		aux[i] = aux[last]
	count -= 1


## 목적지에 닿은 탐험가를 지우고 그 자리들을 돌려준다(천막을 세운다).
func settle_arrived(reach: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var r2 := reach * reach
	var i := 0
	while i < count:
		if kind[i] == Kind.EXPLORER and pos[i].distance_squared_to(goal[i]) < r2:
			out.append(goal[i])
			_remove(i)
		else:
			i += 1
	if not out.is_empty():
		_rebuild_grid()
	return out


## 종류가 k인 적을 모두 지운다(공포에 질려 달아남). 지운 수를 돌려준다.
func remove_kind(k: Kind) -> int:
	var n := 0
	var i := 0
	while i < count:
		if kind[i] == k:
			_remove(i)
			n += 1
		else:
			i += 1
	_rebuild_grid()
	return n


func clear() -> void:
	count = 0
	_head.fill(-1)


## 원 안 적 번호들(권능 범위 판정). 격자 칸만 훑는다.
func query_circle(c: Vector2, radius: float) -> PackedInt32Array:
	var out := PackedInt32Array()
	const N := Island.N
	var a := Island.cell_of(c - Vector2(radius, radius))
	var b := Island.cell_of(c + Vector2(radius, radius))
	var r2 := radius * radius
	for y in range(maxi(a.y, 0), mini(b.y, N - 1) + 1):
		for x in range(maxi(a.x, 0), mini(b.x, N - 1) + 1):
			var j := _head[y * N + x]
			while j != -1:
				if pos[j].distance_squared_to(c) <= r2:
					out.append(j)
				j = _next[j]
	return out


## 가장 가까운 살아 있는 적(skip에 든 번호는 건너뜀). 없으면 -1.
func nearest(c: Vector2, max_r: float, skip := PackedInt32Array()) -> int:
	var best := -1
	var best_d := max_r * max_r
	for j in query_circle(c, max_r):
		var d := pos[j].distance_squared_to(c)
		if d < best_d and hp[j] > 0.0 and not skip.has(j):
			best_d = d
			best = j
	return best


func _insert(i: int) -> void:
	var c := Island.cell_of(pos[i])
	c.x = clampi(c.x, 0, Island.N - 1)
	c.y = clampi(c.y, 0, Island.N - 1)
	var cell := c.y * Island.N + c.x
	_next[i] = _head[cell]
	_head[cell] = i


func _rebuild_grid() -> void:
	_head.fill(-1)
	for i in count:
		_insert(i)
