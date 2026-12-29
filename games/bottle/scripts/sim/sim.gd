class_name Sim
extends RefCounted
## 한 판의 규칙. 고정 틱 30Hz, seed 결정론. 화면을 모른다.
## 입력 = {move, dash}. 병은 마나가 차면 가까운 적에게 스스로 던져진다. 화면은 fx 배열을 읽고 비운다.

const TICK := 1.0 / 30.0
const ARENA := Vector2(1600, 800)
const THROW_RANGE := 620.0
const START_SLOTS := 4
const MAX_SLOTS := 6
const BASE_COOLDOWN := 0.6
const MAX_MANA := 100.0
const MANA_REGEN := 20.0
const REGEN_STEP := 4.0
const ORB_MANA := 3.0
const ORB_TIME := 10.0
const LOOT_TIME := 25.0
const ELITE_HP := 3.5

const KINDS := {
	"shroom": {"hp": 14.0, "speed": 100.0, "r": 18.0, "dmg": 1},
	"toad": {"hp": 80.0, "speed": 50.0, "r": 38.0, "dmg": 2},
	"shaman": {"hp": 26.0, "speed": 80.0, "r": 22.0, "dmg": 1},
}
const WAVES_PER_ROOM := 4
## 무리를 이 시간 안에 못 잡으면 다음 무리가 겹쳐 온다.
const WAVE_LIMIT := 22.0
## 무리마다 적 체력이 이만큼씩 는다. 시작 병으로는 끝까지 못 간다.
const HP_GROWTH := 0.2
## 방 3개 × 무리 4번. 무리 사이에 멈추지 않는다.
const STAGES := [
	{"shroom": 6},
	{"shroom": 9, "toad": 1},
	{"shroom": 8, "shaman": 2},
	{"shroom": 12, "toad": 2},
	{"shroom": 12, "shaman": 3},
	{"shroom": 14, "toad": 2, "shaman": 2},
	{"shroom": 18, "toad": 3},
	{"shroom": 16, "toad": 2, "shaman": 4},
	{"shroom": 20, "toad": 3, "shaman": 3},
	{"shroom": 24, "toad": 4, "shaman": 3},
	{"shroom": 22, "toad": 4, "shaman": 5},
	{"shroom": 30, "toad": 6, "shaman": 5},
]

var rng := RandomNumberGenerator.new()
var tick := 0
var state := "prep"  # prep | fight | shop | won | dead
var stage := 0
var player := {}
var enemies: Array = []
var flasks: Array = []
var shots: Array = []
var events: Array = []
var fx: Array = []
var bottles: Array = [["fire", "", "", ""], ["frost", "", "", ""]]
## 병마다 마나 회복(초당). 가게에서 올린다.
var regen: Array = [MANA_REGEN, MANA_REGEN]
## 병마다 마나 통이 따로 있다.
var mana: Array = [MAX_MANA, MAX_MANA]
## 죽은 적이 남기는 정수 [{pos, life}]. 주우면 두 병 마나가 찬다.
var orbs: Array = []
var inventory: Array = ["split", "on_burst"]
var plans: Array = []
var cooldown: Array = [0.0, 0.0]
## 우두머리 적이 떨어뜨린 조각 [{id, pos, life}]. 다가가면 주머니로 들어온다.
var loot: Array = []
## 방 사이 가게 [{id, price, sold}]. id "heal"은 체력 2 회복.
var shop: Array = []
var shop_visits := 0
var wave_t := 0.0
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
## 같은 조각 둘이 만나면 한 단계 위 조각 하나로 합쳐진다.
func move(src: Array, dst: Array) -> void:
	var a := _take(src)
	if a == "":
		return
	var b := _take(dst) if dst[0] == "slot" else ""
	if a == b and Pieces.level(a) < Pieces.MAX_LEVEL:
		_put(dst, Pieces.with_level(a, Pieces.level(a) + 1))
		fx.append({"t": "merge"})
	else:
		_put(dst, a)
		if b != "":
			_put(src if src[0] == "slot" else ["inv", -1], b)
	_reparse()

## 주머니 조각 둘을 합친다.
func merge_inventory(i: int, j: int) -> bool:
	if i == j or inventory[i] != inventory[j] or Pieces.level(inventory[i]) >= Pieces.MAX_LEVEL:
		return false
	inventory[j] = Pieces.with_level(inventory[j], Pieces.level(inventory[j]) + 1)
	inventory.remove_at(i)
	fx.append({"t": "merge"})
	return true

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

## 무리마다 우두머리 하나가 섞여 온다. 잡으면 조각을 떨어뜨린다.
func _spawn_stage() -> void:
	var spec: Dictionary = STAGES[stage]
	var elite_kind: String = "toad" if spec.has("toad") else "shroom"
	var first := true
	for kind in spec:
		var left: int = spec[kind]
		while left > 0:
			var group: int = min(left, 4 if kind == "shroom" else 1)
			var center := _edge_point()
			for i in group:
				_spawn(kind, center + Vector2(rng.randf_range(-50, 50), rng.randf_range(-50, 50)), first and kind == elite_kind)
				if kind == elite_kind:
					first = false
			left -= group

func _random_piece() -> String:
	var pool: Array = Pieces.DATA.keys()
	return pool[rng.randi_range(0, pool.size() - 1)]

# --- 가게 ---

func _open_shop() -> void:
	state = "shop"
	shop_visits += 1
	flasks = []
	shots = []
	# 남은 정수와 조각은 가게에 들어가며 모두 줍는다.
	essence += orbs.size()
	orbs = []
	for l in loot:
		inventory.append(l.id)
	loot = []
	_stock_shop()

func _stock_shop() -> void:
	shop = []
	var mult: float = 1.0 + 0.25 * (shop_visits - 1)
	while shop.size() < 5:
		var id := _random_piece()
		if shop.all(func(it): return it.id != id):
			shop.append({"id": id, "price": int(Pieces.price(id) * mult), "sold": false})
	shop.append({"id": "heal", "price": int(12 * mult), "sold": false})

func buy(i: int) -> bool:
	var it: Dictionary = shop[i]
	if state != "shop" or it.sold or essence < it.price:
		return false
	if it.id == "heal":
		if player.hp >= player.max_hp:
			return false
		player.hp = min(player.max_hp, player.hp + 2)
	else:
		inventory.append(it.id)
	essence -= it.price
	it.sold = true
	return true

func reroll_price() -> int:
	return 4

func reroll() -> bool:
	if state != "shop" or essence < reroll_price():
		return false
	essence -= reroll_price()
	_stock_shop()
	return true

func slot_price(b: int) -> int:
	return 25 + 20 * (bottles[b].size() - START_SLOTS)

func buy_slot(b: int) -> bool:
	if state != "shop" or bottles[b].size() >= MAX_SLOTS or essence < slot_price(b):
		return false
	essence -= slot_price(b)
	bottles[b].append("")
	return true

func regen_price(b: int) -> int:
	return 20 + 12 * int(round((regen[b] - MANA_REGEN) / REGEN_STEP))

func buy_regen(b: int) -> bool:
	if state != "shop" or essence < regen_price(b):
		return false
	essence -= regen_price(b)
	regen[b] += REGEN_STEP
	return true

func leave_shop() -> void:
	if state != "shop":
		return
	state = "fight"
	shop = []
	mana = [_mana_cap(0), _mana_cap(1)]
	_next_stage()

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

func _spawn(kind: String, pos: Vector2, elite: bool = false) -> void:
	var k: Dictionary = KINDS[kind]
	var hp: float = k.hp * (1.0 + HP_GROWTH * stage) * (ELITE_HP if elite else 1.0)
	_next_enemy += 1
	enemies.append({
		"id": _next_enemy, "kind": kind, "pos": pos.clamp(Vector2(30, 30), ARENA - Vector2(30, 30)),
		"hp": hp, "max_hp": hp, "r": k.r * (1.35 if elite else 1.0), "elite": elite, "spawn_t": 0.9 + rng.randf() * 0.4,
		"burn_t": 0.0, "burn_dps": 0.0, "burn_ctx": {}, "chill_t": 0.0, "frozen_t": 0.0,
		"pull_t": 0.0, "pull_to": Vector2.ZERO, "cd": 1.5 + rng.randf(), "flash": 0.0,
	})

func _next_stage() -> void:
	stage += 1
	wave_t = 0.0
	_spawn_stage()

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
		return
	wave_t += TICK
	var last: bool = stage == STAGES.size() - 1
	var room_end: bool = (stage + 1) % WAVES_PER_ROOM == 0
	if enemies.is_empty() and flasks.is_empty() and events.is_empty():
		if last:
			state = "won"
			stage += 1
		elif room_end:
			_open_shop()
		else:
			_next_stage()
	elif wave_t > WAVE_LIMIT and not room_end:
		_next_stage()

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
	for o in orbs:
		o.life -= TICK
		var gap: Vector2 = p.pos - o.pos
		if gap.length() < 150.0:
			o.pos += gap.normalized() * 520.0 * TICK
		if gap.length() < 30.0:
			o.life = 0.0
			essence += o.get("worth", 1)
			for b in 2:
				mana[b] = min(_mana_cap(b), mana[b] + ORB_MANA)
			fx.append({"t": "orb"})
	orbs = orbs.filter(func(o): return o.life > 0.0)
	for l in loot:
		l.life -= TICK
		var gap: Vector2 = p.pos - l.pos
		if gap.length() < 150.0:
			l.pos += gap.normalized() * 520.0 * TICK
		if gap.length() < 34.0:
			l.life = 0.0
			inventory.append(l.id)
			fx.append({"t": "pick", "id": l.id})
	loot = loot.filter(func(l): return l.life > 0.0)
	for b in 2:
		cooldown[b] = max(0.0, cooldown[b] - TICK)
		mana[b] = min(_mana_cap(b), mana[b] + regen[b] * TICK)
		var plan: Dictionary = plans[b]
		if cooldown[b] > 0.0 or plan.payloads.is_empty() or mana[b] < plan.mana:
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
		mana[b] -= plan.mana
		cooldown[b] = BASE_COOLDOWN
		cooldown[1 - b] = max(cooldown[1 - b], 0.2)
		fx.append({"t": "throw", "bottle": b})

func _mana_cap(b: int) -> float:
	return max(MAX_MANA, float(plans[b].mana))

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
	var ctx := {"throw": ev.throw, "power": ev.payload.get("power", 1.0), "on_kill": trig.plan if trig != null and trig.kind == "on_kill" else null}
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
				events.append({"at": tick + 6, "payload": {"ing": ing, "power": ctx.power, "mods": rest}, "origin": target.pos, "pos": target.pos, "throw": ev.throw, "trigger": trig, "last": ev.last})
	if mods.has("twice"):
		var again: Array = mods.duplicate()
		again.erase("twice")
		events.append({"at": tick + 9, "payload": {"ing": ing, "power": ctx.power, "mods": again}, "origin": origin, "pos": pos, "throw": ev.throw, "trigger": trig, "last": ev.last})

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
	var dmg: float = d.dmg * ctx.get("power", 1.0) * pow(2.0, strong) * pow(0.8, big) * pow(0.6, mods.count("quick"))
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
				e.burn_dps = max(e.burn_dps, 6.0 * ctx.get("power", 1.0) * pow(2.0, strong))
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
	orbs.append({"pos": e.pos, "life": ORB_TIME, "worth": 12 if e.elite else 2})
	if e.elite:
		loot.append({"id": _random_piece(), "pos": e.pos, "life": LOOT_TIME})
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
