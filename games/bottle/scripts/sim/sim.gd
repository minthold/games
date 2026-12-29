class_name Sim
extends RefCounted
## 한 판의 규칙. 고정 틱 30Hz, seed 결정론. 화면을 모른다.
## 입력 = {move, dash}. 병은 마나가 차면 가까운 적에게 스스로 던져진다. 화면은 fx 배열을 읽고 비운다.

const TICK := 1.0 / 30.0
const ARENA := Vector2(1600, 800)
const THROW_RANGE := 620.0
const SLOTS := 5
const BASE_COOLDOWN := 0.6
const MAX_MANA := 100.0
const MANA_REGEN := 24.0

const KINDS := {
	"shroom": {"hp": 14.0, "speed": 100.0, "r": 18.0, "dmg": 1},
	"toad": {"hp": 80.0, "speed": 50.0, "r": 38.0, "dmg": 2},
	"shaman": {"hp": 26.0, "speed": 80.0, "r": 22.0, "dmg": 1},
}
const WAVES_PER_ROOM := 3
const DROP_TIME := 8.0
## 방 3개 × 무리 3번. 무리 사이에 멈추지 않는다.
const STAGES := [
	{"shroom": 6},
	{"shroom": 9, "toad": 1},
	{"shroom": 8, "shaman": 2},
	{"shroom": 12, "toad": 2},
	{"shroom": 10, "toad": 1, "shaman": 3},
	{"shroom": 16, "toad": 2, "shaman": 2},
	{"shroom": 14, "toad": 3, "shaman": 2},
	{"shroom": 16, "toad": 2, "shaman": 4},
	{"shroom": 24, "toad": 4, "shaman": 4},
]

var rng := RandomNumberGenerator.new()
var tick := 0
var state := "prep"  # prep | fight | won | dead
var stage := 0
var player := {}
var enemies: Array = []
var flasks: Array = []
var shots: Array = []
var events: Array = []
var fx: Array = []
var bottles: Array = [["fire", "", "", "", ""], ["frost", "", "", "", ""]]
var mana := MAX_MANA
var inventory: Array = ["split", "on_burst", "bolt"]
var plans: Array = []
var cooldown: Array = [0.0, 0.0]
## 무리를 깨면 바닥에 떨어지는 조각 [{id, pos}]. 하나를 밟으면 줍고 나머지는 사라진다.
var drops: Array = []
var drop_t := 0.0
var essence := 0
var best_chain := 0
var _kills := {}
var _next_throw := 0
var _next_enemy := 0

func _init(seed_value: int = 1) -> void:
	rng.seed = seed_value
	player = {"pos": ARENA / 2.0, "hp": 6, "max_hp": 6, "inv": 0.0, "dash_t": 0.0, "dash_cd": 0.0, "dash_dir": Vector2.RIGHT}
	_reparse()

func room() -> int:
	return stage / WAVES_PER_ROOM + 1

# --- 조립 ---

## 자리 = ["inv", 번호] 또는 ["slot", 병, 칸]. 두 자리의 조각을 맞바꾼다.
func move(src: Array, dst: Array) -> void:
	var a := _take(src)
	if a == "":
		return
	var b := _take(dst) if dst[0] == "slot" else ""
	_put(dst, a)
	if b != "":
		_put(src if src[0] == "slot" else ["inv", -1], b)
	_reparse()

func _take(loc: Array) -> String:
	if loc[0] == "slot":
		var id: String = bottles[loc[1]][loc[2]]
		bottles[loc[1]][loc[2]] = ""
		return id
	if loc[1] < 0 or loc[1] >= inventory.size():
		return ""
	return inventory.pop_at(loc[1])

func _put(loc: Array, id: String) -> void:
	if loc[0] == "slot":
		bottles[loc[1]][loc[2]] = id
	else:
		inventory.append(id)

func _reparse() -> void:
	plans = [BottleParser.parse(bottles[0]), BottleParser.parse(bottles[1])]

# --- 진행 ---

func start_stage() -> void:
	if state == "prep":
		state = "fight"
		_spawn_stage()

func _spawn_stage() -> void:
	var spec: Dictionary = STAGES[stage]
	for kind in spec:
		var left: int = spec[kind]
		while left > 0:
			var group: int = min(left, 4 if kind == "shroom" else 1)
			var center := _edge_point()
			for i in group:
				_spawn(kind, center + Vector2(rng.randf_range(-50, 50), rng.randf_range(-50, 50)))
			left -= group

## 주운 조각은 빈 칸이 있으면 바로 꽂히고, 없으면 주머니로 간다.
func _pick(id: String) -> void:
	for b in 2:
		var s: int = bottles[b].find("")
		if s >= 0:
			bottles[b][s] = id
			_reparse()
			fx.append({"t": "pick", "id": id, "slotted": true})
			return
	inventory.append(id)
	fx.append({"t": "pick", "id": id, "slotted": false})

func _step_drops() -> void:
	drop_t -= TICK
	var picked := ""
	for d in drops:
		if d.pos.distance_to(player.pos) < 56.0:
			picked = d.id
			break
	if picked != "":
		_pick(picked)
	if picked != "" or drop_t <= 0.0:
		drops = []
		_spawn_stage()

func _edge_point() -> Vector2:
	var p := Vector2.ZERO
	for attempt in 8:
		match rng.randi_range(0, 3):
			0: p = Vector2(rng.randf_range(80, ARENA.x - 80), 70)
			1: p = Vector2(rng.randf_range(80, ARENA.x - 80), ARENA.y - 70)
			2: p = Vector2(70, rng.randf_range(80, ARENA.y - 80))
			3: p = Vector2(ARENA.x - 70, rng.randf_range(80, ARENA.y - 80))
		if p.distance_to(player.pos) > 380.0:
			break
	return p

func _spawn(kind: String, pos: Vector2) -> void:
	var k: Dictionary = KINDS[kind]
	_next_enemy += 1
	enemies.append({
		"id": _next_enemy, "kind": kind, "pos": pos.clamp(Vector2(30, 30), ARENA - Vector2(30, 30)),
		"hp": k.hp, "max_hp": k.hp, "r": k.r, "spawn_t": 0.9 + rng.randf() * 0.4,
		"burn_t": 0.0, "burn_dps": 0.0, "burn_ctx": {}, "chill_t": 0.0, "frozen_t": 0.0,
		"pull_t": 0.0, "pull_to": Vector2.ZERO, "cd": 1.5 + rng.randf(), "flash": 0.0,
	})

func _clear_stage() -> void:
	shots = []
	stage += 1
	if stage >= STAGES.size():
		state = "won"
		return
	if stage % WAVES_PER_ROOM == 0:
		player.hp = min(player.max_hp, player.hp + 2)
	var pool: Array = Pieces.DATA.keys()
	var ids: Array = []
	while ids.size() < 3:
		var id: String = pool[rng.randi_range(0, pool.size() - 1)]
		if not ids.has(id):
			ids.append(id)
	# 실수로 밟지 않게 마녀에게서 조금 떨어진 곳에 한 줄로 놓는다.
	var row_y: float = player.pos.y - 230.0 if player.pos.y > ARENA.y / 2.0 else player.pos.y + 230.0
	var row_x: float = clamp(player.pos.x, 300.0, ARENA.x - 300.0)
	for i in 3:
		drops.append({"id": ids[i], "pos": Vector2(row_x + (i - 1) * 200.0, row_y)})
	drop_t = DROP_TIME
	fx.append({"t": "clear"})

func score() -> int:
	return (stage * 100 + essence) * max(1, best_chain)

# --- 틱 ---

func step(inp: Dictionary) -> void:
	if state != "fight":
		return
	tick += 1
	_step_player(inp)
	_step_flasks()
	_step_events()
	_step_enemies()
	_step_shots()
	enemies = enemies.filter(func(e): return e.hp > 0.0)
	if player.hp <= 0:
		state = "dead"
	elif not drops.is_empty():
		_step_drops()
	elif enemies.is_empty() and flasks.is_empty() and events.is_empty():
		_clear_stage()

func _step_player(inp: Dictionary) -> void:
	var p := player
	p.inv = max(0.0, p.inv - TICK)
	p.dash_cd = max(0.0, p.dash_cd - TICK)
	var aim: Vector2 = inp.get("aim", p.pos)
	var mv: Vector2 = inp.get("move", Vector2.ZERO).limit_length(1.0)
	if p.dash_t > 0.0:
		p.dash_t -= TICK
		p.pos += p.dash_dir * 900.0 * TICK
	else:
		p.pos += mv * 270.0 * TICK
		if inp.get("dash", false) and p.dash_cd <= 0.0:
			var dir: Vector2 = mv.normalized() if mv != Vector2.ZERO else (aim - p.pos).normalized()
			if dir != Vector2.ZERO:
				p.dash_dir = dir
				p.dash_t = 0.18
				p.dash_cd = 0.8
				p.inv = max(p.inv, 0.28)
				fx.append({"t": "dash", "pos": p.pos})
	p.pos = p.pos.clamp(Vector2(24, 24), ARENA - Vector2(24, 24))
	mana = min(MAX_MANA, mana + MANA_REGEN * TICK)
	for b in 2:
		cooldown[b] = max(0.0, cooldown[b] - TICK)
		var plan: Dictionary = plans[b]
		if cooldown[b] > 0.0 or plan.payloads.is_empty() or mana < min(float(plan.mana), MAX_MANA):
			continue
		var at_feet: bool = plan.payloads[0].mods.has("self")
		var target = _nearest(p.pos, 170.0 if at_feet else THROW_RANGE)
		if target == null:
			continue
		var to: Vector2 = p.pos if at_feet else target.pos
		var dur: float = 0.28 + p.pos.distance_to(to) / 1500.0
		if not at_feet and target.kind != "shaman" and target.frozen_t <= 0.0:
			# 날아가는 동안 다가올 만큼 앞을 겨눈다.
			to += (p.pos - to).limit_length(KINDS[target.kind].speed * dur * (0.45 if target.chill_t > 0.0 else 1.0))
		_next_throw += 1
		_kills[_next_throw] = 0
		flasks.append({"from": p.pos, "to": to, "t": 0.0, "dur": dur, "plan": plan, "throw": _next_throw, "bottle": b})
		mana = max(0.0, mana - plan.mana)
		cooldown[b] = BASE_COOLDOWN
		cooldown[1 - b] = max(cooldown[1 - b], 0.2)
		fx.append({"t": "throw", "bottle": b})

func _step_flasks() -> void:
	for f in flasks:
		f.t += TICK
		if f.t >= f.dur:
			_detonate(f.plan, f.from, f.to, f.throw, tick)
	flasks = flasks.filter(func(f): return f.t < f.dur)

## 계획의 재료들을 pos에서 왼쪽부터 차례로 터뜨리도록 예약한다.
func _detonate(plan: Dictionary, origin: Vector2, pos: Vector2, throw_id: int, at: int) -> void:
	var n: int = plan.payloads.size()
	for i in n:
		events.append({"at": at + i * 5, "payload": plan.payloads[i], "origin": origin, "pos": pos, "throw": throw_id, "trigger": plan.trigger, "last": i == n - 1})

func _step_events() -> void:
	var due: Array = events.filter(func(ev): return ev.at <= tick)
	events = events.filter(func(ev): return ev.at > tick)
	for ev in due:
		_burst(ev)

func _burst(ev: Dictionary) -> void:
	var mods: Array = ev.payload.mods
	var ing: String = ev.payload.ing
	var trig = ev.trigger
	var ctx := {"throw": ev.throw, "on_kill": trig.plan if trig != null and trig.kind == "on_kill" else null}
	var origin: Vector2 = ev.origin
	var pos: Vector2 = ev.pos
	if mods.has("self"):
		origin = player.pos
		pos = player.pos
	if mods.has("homing"):
		var near = _nearest(pos, 240.0)
		if near != null:
			pos = near.pos
	var pts: Array = _split_points(origin, pos, mods.count("split"))
	if mods.has("line"):
		var step: float = Pieces.DATA[ing].radius * pow(1.41, mods.count("big")) * 1.3
		var more: Array = []
		for pt in pts:
			var dir: Vector2 = (pt - origin).normalized()
			if dir == Vector2.ZERO:
				dir = Vector2.RIGHT
			for i in range(1, 3):
				more.append((pt + dir * step * i).clamp(Vector2.ZERO, ARENA))
		pts.append_array(more)
	for pt in pts:
		_apply(ing, pt, mods, ctx)
		if ev.last and trig != null and trig.kind == "on_burst":
			_detonate(trig.plan, pt, pt, ev.throw, tick + 4)
		if mods.has("bounce"):
			var target = _nearest(pt, 360.0, 50.0)
			if target != null:
				var rest: Array = mods.filter(func(m): return not ["bounce", "split", "line", "twice", "self", "homing"].has(m))
				fx.append({"t": "hop", "from": pt, "to": target.pos})
				events.append({"at": tick + 6, "payload": {"ing": ing, "mods": rest}, "origin": target.pos, "pos": target.pos, "throw": ev.throw, "trigger": trig, "last": ev.last})
	if mods.has("twice"):
		var again: Array = mods.duplicate()
		again.erase("twice")
		events.append({"at": tick + 9, "payload": {"ing": ing, "mods": again}, "origin": origin, "pos": pos, "throw": ev.throw, "trigger": trig, "last": ev.last})

## 셋으로: 던진 방향 기준 부채꼴. 제자리에서 터질 때는 세 방향으로 퍼진다.
func _split_points(origin: Vector2, pos: Vector2, splits: int) -> Array:
	if splits == 0:
		return [pos]
	var pts: Array = []
	var n := 1 + 2 * splits
	var v := pos - origin
	for i in n:
		var p: Vector2
		if v.length() < 1.0:
			p = pos + Vector2.RIGHT.rotated(TAU * i / n - PI / 2.0) * 130.0
		else:
			p = origin + v.rotated(deg_to_rad(24.0) * (i - splits))
		pts.append(p.clamp(Vector2.ZERO, ARENA))
	return pts

func _nearest(from: Vector2, max_dist: float, min_dist: float = 0.0, skip: Array = []):
	var best = null
	var best_d := max_dist
	for e in enemies:
		if e.hp <= 0.0 or e.spawn_t > 0.0 or skip.has(e):
			continue
		var d: float = e.pos.distance_to(from)
		if d >= min_dist and d < best_d:
			best = e
			best_d = d
	return best

func _apply(ing: String, pt: Vector2, mods: Array, ctx: Dictionary) -> void:
	var d: Dictionary = Pieces.DATA[ing]
	var big := mods.count("big")
	var strong := mods.count("strong")
	var radius: float = d.radius * pow(1.41, big)
	var dmg: float = d.dmg * pow(2.0, strong) * pow(0.8, big) * pow(0.6, mods.count("quick"))
	var lasts: float = pow(2.0, mods.count("long"))
	fx.append({"t": "burst", "pos": pt, "r": radius, "ing": ing})
	var hit: Array = []
	for e in enemies:
		if e.hp > 0.0 and e.spawn_t <= 0.0 and e.pos.distance_to(pt) <= radius + e.r:
			hit.append(e)
	for e in hit:
		match ing:
			"fire":
				e.burn_t = 3.0 * lasts
				e.burn_dps = max(e.burn_dps, 6.0 * pow(2.0, strong))
				e.burn_ctx = ctx
			"frost":
				if e.chill_t > 0.0 or e.frozen_t > 0.0:
					e.frozen_t = 2.0 * lasts
				e.chill_t = 3.0 * lasts
			"glue":
				e.pull_t = 0.35
				e.pull_to = pt + (e.pos - pt).limit_length(e.r + 6.0)
				e.chill_t = max(e.chill_t, 1.0 * lasts)
		if mods.has("knock"):
			var out: Vector2 = (e.pos - pt).normalized()
			e.pull_t = 0.25
			e.pull_to = (e.pos + (out if out != Vector2.ZERO else Vector2.RIGHT) * 170.0).clamp(Vector2(e.r, e.r), ARENA - Vector2(e.r, e.r))
		_hurt(e, dmg * (2.0 if mods.has("opener") and e.hp >= e.max_hp else 1.0), ctx, ing == "bolt")
	if ing == "bolt":
		var prev := pt
		for i in 3:
			var e = _nearest(prev, 280.0, 0.0, hit)
			if e == null:
				break
			hit.append(e)
			fx.append({"t": "arc", "from": prev, "to": e.pos})
			prev = e.pos
			_hurt(e, dmg, ctx, true)

func _hurt(e: Dictionary, dmg: float, ctx: Dictionary, shatter: bool = false) -> void:
	if e.hp <= 0.0:
		return
	if shatter and e.frozen_t > 0.0:
		dmg *= 2.0
		e.frozen_t = 0.0
		fx.append({"t": "shatter", "pos": e.pos})
	e.hp -= dmg
	e.flash = 0.12
	if e.hp > 0.0:
		return
	var throw_id: int = ctx.get("throw", 0)
	var chain: int = _kills.get(throw_id, 0) + 1
	_kills[throw_id] = chain
	essence += chain
	best_chain = max(best_chain, chain)
	fx.append({"t": "kill", "pos": e.pos, "chain": chain, "r": e.r})
	if ctx.get("on_kill") != null:
		_detonate(ctx.on_kill, e.pos, e.pos, throw_id, tick + 4)

func _step_enemies() -> void:
	var p := player
	for e in enemies:
		if e.hp <= 0.0:
			continue
		if e.spawn_t > 0.0:
			e.spawn_t -= TICK
			continue
		e.flash = max(0.0, e.flash - TICK)
		if e.burn_t > 0.0:
			e.burn_t -= TICK
			_hurt(e, e.burn_dps * TICK, e.burn_ctx)
			e.flash = 0.0
			if e.burn_t <= 0.0:
				e.burn_dps = 0.0
			if e.hp <= 0.0:
				continue
		e.chill_t = max(0.0, e.chill_t - TICK)
		if e.pull_t > 0.0:
			e.pull_t -= TICK
			e.pos = e.pos.lerp(e.pull_to, 0.3)
			continue
		if e.frozen_t > 0.0:
			e.frozen_t -= TICK
			continue
		var k: Dictionary = KINDS[e.kind]
		var speed: float = k.speed * (0.45 if e.chill_t > 0.0 else 1.0)
		var to_p: Vector2 = p.pos - e.pos
		var dist := to_p.length()
		var dir: Vector2 = to_p / max(dist, 0.001)
		if e.kind == "shaman":
			if dist < 300.0:
				dir = -dir
			elif dist < 420.0:
				dir = dir.orthogonal()
			e.cd -= TICK
			if e.cd <= 0.0:
				e.cd = 2.4
				shots.append({"pos": e.pos, "vel": to_p.normalized() * 300.0, "life": 4.0})
		e.pos += dir * speed * TICK
		e.pos = e.pos.clamp(Vector2(e.r, e.r), ARENA - Vector2(e.r, e.r))
		if dist < e.r + 20.0:
			_hit_player(k.dmg, e.pos)
	# 서로 겹치지 않게 밀어낸다.
	for i in enemies.size():
		var a: Dictionary = enemies[i]
		if a.hp <= 0.0 or a.spawn_t > 0.0 or a.pull_t > 0.0:
			continue
		for j in range(i + 1, enemies.size()):
			var b: Dictionary = enemies[j]
			if b.hp <= 0.0 or b.spawn_t > 0.0 or b.pull_t > 0.0:
				continue
			var gap: Vector2 = b.pos - a.pos
			var need: float = a.r + b.r - gap.length()
			if need > 0.0:
				var push: Vector2 = (gap.normalized() if gap.length() > 0.01 else Vector2.RIGHT) * need * 0.5
				if a.frozen_t <= 0.0:
					a.pos -= push
				if b.frozen_t <= 0.0:
					b.pos += push

func _step_shots() -> void:
	for s in shots:
		s.pos += s.vel * TICK
		s.life -= TICK
		if s.pos.distance_to(player.pos) < 28.0:
			_hit_player(1, s.pos)
			s.life = 0.0
	shots = shots.filter(func(s): return s.life > 0.0 and Rect2(Vector2.ZERO, ARENA).has_point(s.pos))

func _hit_player(dmg: int, from: Vector2) -> void:
	if player.inv > 0.0:
		return
	player.hp -= dmg
	player.inv = 0.9
	fx.append({"t": "hurt", "pos": player.pos, "from": from})
