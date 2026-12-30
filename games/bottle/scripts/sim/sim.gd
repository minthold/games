class_name Sim
extends RefCounted
## 한 판의 규칙. 고정 틱 30Hz, seed 결정론. 화면을 모른다.
## 입력 = {move, dash}. 병은 마나가 차면 가까운 적에게 스스로 던져진다. 화면은 fx 배열을 읽고 비운다.
##
## 한 판 = 구역 3개. 구역마다 방 0~2(싸움·정예) → 방 3(상인·샘) → 방 4(우두머리).
## 방을 깨면 보상을 고르고(reward), 다음 문을 고른다(map).

const TICK := 1.0 / 30.0
const ARENA := Vector2(1600, 800)
const THROW_RANGE := 620.0
const REGEN_STEP := 4.0
const ORB_MANA := 3.0
const ORB_TIME := 12.0
const HERB_TIME := 10.0
const HERB_POWER := 1.6
const ELITE_HP := 3.5
const WAVES := 4
## 무리를 이 시간 안에 못 잡으면 다음 무리가 겹쳐 온다.
const WAVE_LIMIT := 18.0
## 방마다 무리 예산이 더해지고 적 체력이 곱해진다.
const BUDGET_BASE := 12.0
const BUDGET_GROWTH := 3.0
const HP_GROWTH := 1.22
const NODES := 5
## 방에서 이만큼 지나면 어둠이 내려 적이 점점 빨라진다. 오래 끌 수 없다.
const DUSK_AFTER := 60.0
const DUSK_STEP := 0.08
## 어둠 속에서는 이 시간마다 체력이 1씩 깎인다. 피할 수 없다.
const DUSK_HURT := 8.0

var rng := RandomNumberGenerator.new()
var tick := 0
var state := "prep"  # prep | fight | reward | map | shop | rest | won | dead
var zone := 0
var node := 0
## 지금까지 깬 싸움 방 수. 적 세기를 정한다.
var depth := 0
var room_kind := ""
var room_reward := ""
var wave := 0
var wave_t := 0.0
var room_t := 0.0
var player := {}
var enemies: Array = []
var thrown: Array = []
var shots: Array = []
var hazards: Array = []
var events: Array = []
var fx: Array = []
## 든 병 둘 [{type, slots, slot_up, regen_up}].
var hands: Array = []
var plans: Array = []
var mana: Array = [0.0, 0.0]
var cooldown: Array = [0.0, 0.0]
var throws: Array = [0, 0]
var inventory: Array = ["split", "on_burst"]
var relics: Array = []
## 죽은 적이 남기는 정수 [{pos, life, worth}]. 주우면 두 병 마나도 조금 찬다.
var orbs: Array = []
## 방 안에 돋은 생재료. 밟으면 HERB_TIME초 동안 병이 HERB_POWER배로 세진다.
var herbs: Array = []
var herb_t := 0.0
## 이번 판에 쓰러뜨린 적 종류 (도감용).
var slain := {}
var doors: Array = []
## 보상 {kind, options}.
var reward := {}
## 상인 물건 [{type: piece|relic|flask|heal, id, price, sold}].
var shop: Array = []
var rerolls := 0
var essence := 0
var kills := 0
var best_chain := 0
var _essence_frac := 0.0
var _kills := {}
var _next_throw := 0
var _next_enemy := 0

func _init(seed_value: int = 1, start_flask: String = "round") -> void:
	rng.seed = seed_value
	player = {"pos": ARENA / 2.0, "hp": 6, "max_hp": 6, "inv": 0.0, "dash_t": 0.0, "dash_cd": 0.0, "dash_dir": Vector2.RIGHT}
	hands = [_new_hand(start_flask, ["fire"]), _new_hand("round", ["frost"])]
	_reparse()
	mana = [cap(0), cap(1)]

func _new_hand(type: String, pieces: Array = []) -> Dictionary:
	var slots: Array = []
	for i in Content.FLASKS[type].slots:
		slots.append(pieces[i] if i < pieces.size() else "")
	return {"type": type, "slots": slots, "slot_up": 0, "regen_up": 0}

# --- 병 수치 ---

func flask(b: int) -> Dictionary:
	return Content.FLASKS[hands[b].type]

func cap(b: int) -> float:
	return flask(b).mana + (40.0 if relics.has("big_pockets") else 0.0)

func regen(b: int) -> float:
	return (flask(b).regen + hands[b].regen_up * REGEN_STEP) * (1.2 if relics.has("thrift") else 1.0)

func cd(b: int) -> float:
	return flask(b).cd * (0.75 if relics.has("quick_hands") else 1.0)

func reach(b: int) -> float:
	return THROW_RANGE * (1.4 if hands[b].type == "long" else 1.0)

## 한 번 던지는 데 드는 마나.
func cost(b: int) -> int:
	var plan: Dictionary = plans[b]
	if plan.payloads.is_empty():
		return 0
	var c: float = plan.mana
	match hands[b].type:
		"gourd":
			c -= plan.first_mana
		"crystal":
			c -= plan.sub_mana * 0.5
	return int(max(1.0, round(c)))

## 마나 통보다 비싼 병은 던질 수 없다.
func too_heavy(b: int) -> bool:
	return cost(b) > cap(b)

## 던지는 간격(초).
func interval(b: int) -> float:
	return max(cd(b), cost(b) / regen(b))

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
		var id: String = hands[loc[1]].slots[loc[2]]
		hands[loc[1]].slots[loc[2]] = ""
		return id
	if loc[1] < 0 or loc[1] >= inventory.size():
		return ""
	return inventory.pop_at(loc[1])

func _put(loc: Array, id: String) -> void:
	if loc[0] == "slot":
		hands[loc[1]].slots[loc[2]] = id
	else:
		inventory.append(id)

func _reparse() -> void:
	plans = [BottleParser.parse(hands[0].slots), BottleParser.parse(hands[1].slots)]

## 손의 병을 새 병으로 바꾼다. 꽂혀 있던 조각은 들어가는 만큼 옮기고 나머지는 주머니로.
func swap_flask(b: int, type: String) -> void:
	var old: Array = hands[b].slots.filter(func(id): return id != "")
	hands[b] = _new_hand(type)
	for i in old.size():
		if i < hands[b].slots.size():
			hands[b].slots[i] = old[i]
		else:
			inventory.append(old[i])
	_reparse()
	mana[b] = cap(b)

func owned_pieces() -> Array:
	var out: Array = inventory.duplicate()
	for h in hands:
		out.append_array(h.slots.filter(func(id): return id != ""))
	return out

# --- 방 진행 ---

func start() -> void:
	if state == "prep":
		_enter({"kind": "fight", "reward": "piece"})

func is_last_zone() -> bool:
	return zone == Content.ZONES.size() - 1

func _enter(door: Dictionary) -> void:
	room_kind = door.kind
	room_reward = door.get("reward", "")
	doors = []
	match room_kind:
		"shop":
			_open_shop()
		"rest":
			state = "rest"
		_:
			state = "fight"
			wave = 0
			wave_t = 0.0
			room_t = 0.0
			player.pos = ARENA / 2.0
			mana = [cap(0), cap(1)]
			cooldown = [0.5, 0.8]
			_spawn_wave()

func choose_door(i: int) -> void:
	if state == "map" and i >= 0 and i < doors.size():
		_enter(doors[i])

func _room_cleared() -> void:
	thrown = []
	shots = []
	hazards = []
	events = []
	for o in orbs:
		_gain(o.worth)
	orbs = []
	herbs = []
	herb_t = 0.0
	depth += 1
	if room_kind == "boss":
		player.hp = min(player.max_hp, player.hp + 3)
		if is_last_zone():
			state = "won"
			return
	match room_reward:
		"gold":
			_gain(20 + 4 * depth)
			fx.append({"t": "gold"})
			_to_map()
		"relic":
			var pool: Array = Content.RELICS.keys().filter(func(r): return not relics.has(r))
			reward = {"kind": "relic", "options": _pick(pool, 3)}
			state = "reward"
		"flask":
			var others: Array = Content.FLASKS.keys().filter(func(f): return f != hands[0].type and f != hands[1].type)
			reward = {"kind": "flask", "options": _pick(others, 3)}
			state = "reward"
		_:
			reward = {"kind": "piece", "options": _piece_options(3)}
			state = "reward"
	if state == "reward" and reward.options.is_empty():
		_to_map()

## 보상을 받는다. 병이면 hand(0 왼손, 1 오른손)와 바꾼다.
func take_reward(i: int, hand: int = -1) -> bool:
	if state != "reward" or i < 0 or i >= reward.options.size():
		return false
	var id: String = reward.options[i]
	match reward.kind:
		"piece":
			inventory.append(id)
		"relic":
			_add_relic(id)
		"flask":
			if hand < 0 or hand > 1:
				return false
			swap_flask(hand, id)
	_to_map()
	return true

func skip_reward() -> void:
	if state == "reward":
		_to_map()

func _to_map() -> void:
	reward = {}
	if room_kind == "boss":
		zone += 1
		node = 0
	else:
		node += 1
	state = "map"
	doors = _roll_doors()

func _roll_doors() -> Array:
	if node == NODES - 1:
		return [{"kind": "boss", "reward": "flask"}]
	if node == NODES - 2:
		return [{"kind": "shop"}, {"kind": "rest"}]
	var first := _fight_door()
	var second: Dictionary
	var roll := rng.randf()
	if roll < 0.25 and node > 0:
		second = {"kind": "shop"}
	elif roll < 0.4 and node > 0:
		second = {"kind": "rest"}
	else:
		second = _fight_door()
		for attempt in 6:
			if second.kind != first.kind or second.reward != first.reward:
				break
			second = _fight_door()
	return [first, second]

func _fight_door() -> Dictionary:
	if rng.randf() < 0.3:
		return {"kind": "elite", "reward": "relic"}
	var roll := rng.randf()
	return {"kind": "fight", "reward": "piece" if roll < 0.6 else ("gold" if roll < 0.85 else "flask")}

func _pick(pool: Array, n: int) -> Array:
	var from: Array = pool.duplicate()
	var out: Array = []
	while out.size() < n and not from.is_empty():
		out.append(from.pop_at(rng.randi_range(0, from.size() - 1)))
	return out

## 조각 보상: 하나는 이미 가진 조각이 나오기 쉽다(합쳐서 단계를 올릴 수 있게).
func _piece_options(n: int) -> Array:
	var out: Array = []
	var owned: Array = []
	for id in owned_pieces():
		if Pieces.level(id) < Pieces.MAX_LEVEL and not owned.has(Pieces.base(id)):
			owned.append(Pieces.base(id))
	if not owned.is_empty() and rng.randf() < 0.7:
		out.append(owned[rng.randi_range(0, owned.size() - 1)])
	while out.size() < n:
		var id := _random_piece()
		if not out.has(id):
			out.append(id)
	# 재료가 적을 때는 고를 것 가운데 재료가 적어도 하나 있다.
	var ings: Array = owned_pieces().filter(func(id): return Pieces.kind(id) == Pieces.ING)
	if ings.size() < 4 and out.all(func(id): return Pieces.DATA[id].kind != Pieces.ING):
		var pool: Array = Pieces.DATA.keys().filter(func(id): return Pieces.DATA[id].kind == Pieces.ING)
		out[n - 1] = pool[rng.randi_range(0, pool.size() - 1)]
	return out

func _random_piece() -> String:
	# 재료 3, 손질 5, 마개 2 비율.
	var roll := rng.randf()
	var want: int = Pieces.ING if roll < 0.3 else (Pieces.MOD if roll < 0.8 else Pieces.CAP)
	var pool: Array = Pieces.DATA.keys().filter(func(id): return Pieces.DATA[id].kind == want)
	return pool[rng.randi_range(0, pool.size() - 1)]

func _add_relic(id: String) -> void:
	relics.append(id)
	if id == "glass_cannon":
		player.max_hp = max(1, player.max_hp - 2)
		player.hp = min(player.hp, player.max_hp)
	fx.append({"t": "relic", "id": id})

func _gain(amount: float) -> void:
	_essence_frac += amount * (1.25 if relics.has("magnet") else 1.0)
	var whole := int(_essence_frac)
	essence += whole
	_essence_frac -= whole

# --- 샘 ---

## 0 = 체력 3 회복, 1 = 최대 체력 +1.
func rest(choice: int) -> void:
	if state != "rest":
		return
	if choice == 0:
		player.hp = min(player.max_hp, player.hp + 3)
	else:
		player.max_hp += 1
		player.hp += 1
	_to_map()

# --- 상인 ---

func _open_shop() -> void:
	state = "shop"
	rerolls = 0
	_stock_shop()

func _price(base: int) -> int:
	return int(round(base * (1.0 + 0.35 * zone) * (0.8 if relics.has("merchant") else 1.0)))

func _stock_shop() -> void:
	shop = []
	for id in _piece_options(4):
		shop.append({"type": "piece", "id": id, "price": _price(Pieces.price(id)), "sold": false})
	var pool: Array = Content.RELICS.keys().filter(func(r): return not relics.has(r))
	if not pool.is_empty():
		shop.append({"type": "relic", "id": _pick(pool, 1)[0], "price": _price(Content.RELIC_PRICE), "sold": false})
	var others: Array = Content.FLASKS.keys().filter(func(f): return f != hands[0].type and f != hands[1].type)
	shop.append({"type": "flask", "id": _pick(others, 1)[0], "price": _price(Content.FLASK_PRICE), "sold": false})
	shop.append({"type": "heal", "id": "heal", "price": _price(14), "sold": false})

func buy(i: int, hand: int = -1) -> bool:
	if state != "shop" or i < 0 or i >= shop.size():
		return false
	var it: Dictionary = shop[i]
	if it.sold or essence < it.price:
		return false
	match it.type:
		"heal":
			if player.hp >= player.max_hp:
				return false
			player.hp = min(player.max_hp, player.hp + 2)
		"piece":
			inventory.append(it.id)
		"relic":
			_add_relic(it.id)
		"flask":
			if hand < 0 or hand > 1:
				return false
			swap_flask(hand, it.id)
	essence -= it.price
	it.sold = true
	return true

func reroll_price() -> int:
	return 5 + 4 * rerolls

func reroll() -> bool:
	if state != "shop" or essence < reroll_price():
		return false
	essence -= reroll_price()
	rerolls += 1
	_stock_shop()
	return true

func slot_price(b: int) -> int:
	return _price(30 + 25 * hands[b].slot_up)

func buy_slot(b: int) -> bool:
	if state != "shop" or hands[b].slot_up >= Content.EXTRA_SLOTS or essence < slot_price(b):
		return false
	essence -= slot_price(b)
	hands[b].slot_up += 1
	hands[b].slots.append("")
	return true

func regen_price(b: int) -> int:
	return _price(22 + 14 * hands[b].regen_up)

func buy_regen(b: int) -> bool:
	if state != "shop" or essence < regen_price(b):
		return false
	essence -= regen_price(b)
	hands[b].regen_up += 1
	return true

func leave_shop() -> void:
	if state == "shop":
		shop = []
		_to_map()

# --- 적 무리 ---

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

func _spawn(kind: String, pos: Vector2, elite: bool = false, hp_mult: float = 1.0) -> Dictionary:
	var boss: bool = Content.BOSSES.has(kind)
	var k: Dictionary = Content.BOSSES[kind] if boss else Content.KINDS[kind]
	var hp: float = k.hp * pow(HP_GROWTH, depth) * (ELITE_HP if elite else 1.0) * hp_mult
	_next_enemy += 1
	var e := {
		"id": _next_enemy, "kind": kind, "pos": pos.clamp(Vector2(30, 30), ARENA - Vector2(30, 30)),
		"hp": hp, "max_hp": hp, "r": k.r * (1.35 if elite else 1.0), "elite": elite, "boss": boss,
		"speed": k.speed, "dmg": k.dmg, "armor": k.get("armor", 0.0), "worth": k.get("cost", 60.0) * (2.0 if elite else 1.0) * 0.45,
		"spawn_t": 0.9 + rng.randf() * 0.4,
		"burn_t": 0.0, "burn_dps": 0.0, "burn_ctx": {}, "poison_t": 0.0, "poison_dps": 0.0, "poison_ctx": {},
		"chill_t": 0.0, "frozen_t": 0.0, "vuln_t": 0.0,
		"pull_t": 0.0, "pull_to": Vector2.ZERO, "cd": 1.5 + rng.randf(), "flash": 0.0,
		"st": "", "st_t": 0.0, "dir": Vector2.RIGHT, "move_i": 0, "mini": false,
	}
	enemies.append(e)
	return e

func _spawn_wave() -> void:
	wave_t = 0.0
	if herbs.is_empty() and (wave > 0 or room_kind == "boss"):
		herbs.append({"pos": Vector2(rng.randf_range(200, ARENA.x - 200), rng.randf_range(160, ARENA.y - 160))})
	if room_kind == "boss":
		var b := _spawn(Content.ZONES[zone].boss, Vector2(ARENA.x / 2.0, 140.0))
		b.spawn_t = 1.5
		b.cd = 2.5
		fx.append({"t": "boss", "name": Content.BOSSES[b.kind].name})
		return
	var kinds: Dictionary = Content.ZONES[zone].kinds
	var budget: float = (BUDGET_BASE + BUDGET_GROWTH * depth) * (1.0 + 0.2 * wave)
	if room_kind == "elite":
		var strong: Array = kinds.keys().filter(func(k): return Content.KINDS[k].cost >= 3.0)
		_spawn(strong[rng.randi_range(0, strong.size() - 1)], _edge_point(), true)
	while budget >= 1.0:
		var kind := _weighted(kinds, budget)
		var k: Dictionary = Content.KINDS[kind]
		var n: int = min(k.group, int(budget / k.cost))
		var center := _edge_point()
		for i in n:
			_spawn(kind, center + Vector2(rng.randf_range(-50, 50), rng.randf_range(-50, 50)))
		budget -= n * k.cost

func _weighted(kinds: Dictionary, budget: float) -> String:
	var total := 0.0
	for k in kinds:
		if Content.KINDS[k].cost <= budget:
			total += kinds[k]
	var roll := rng.randf() * total
	for k in kinds:
		if Content.KINDS[k].cost <= budget:
			roll -= kinds[k]
			if roll <= 0.0:
				return k
	return "shroom" if kinds.has("shroom") else "bat"

## 어둠이 내리는 때(정예·우두머리 방은 더 늦게).
func dusk_at() -> float:
	return DUSK_AFTER * {"boss": 2.0, "elite": 1.25}.get(room_kind, 1.0)

## 어둠 배수. 방에 오래 머물수록 적이 빨라진다.
func dusk() -> float:
	return min(2.0, 1.0 + max(0.0, room_t - dusk_at()) / 10.0 * DUSK_STEP)

func score() -> int:
	return (depth * 100 + kills * 2 + essence) * max(1, best_chain)

# --- 틱 ---

func step(inp: Dictionary) -> void:
	if state != "fight":
		return
	tick += 1
	_step_player(inp)
	_step_hands()
	_step_thrown()
	_step_events()
	_step_enemies()
	_step_shots()
	_step_hazards()
	enemies = enemies.filter(func(e): return e.hp > 0.0)
	if player.hp <= 0:
		state = "dead"
		return
	wave_t += TICK
	room_t += TICK
	if room_t > dusk_at() and int((room_t - dusk_at()) / DUSK_HURT) > int((room_t - TICK - dusk_at()) / DUSK_HURT):
		player.hp -= 1
		fx.append({"t": "hurt", "pos": player.pos, "from": player.pos})
		if player.hp <= 0:
			state = "dead"
			return
	var last: bool = room_kind == "boss" or wave == WAVES - 1
	if enemies.is_empty():
		if last:
			_room_cleared()
		else:
			wave += 1
			_spawn_wave()
	elif wave_t > WAVE_LIMIT and not last:
		wave += 1
		_spawn_wave()

func _step_player(inp: Dictionary) -> void:
	var p := player
	p.inv = max(0.0, p.inv - TICK)
	p.dash_cd = max(0.0, p.dash_cd - TICK)
	var mv: Vector2 = inp.get("move", Vector2.ZERO).limit_length(1.0)
	if p.dash_t > 0.0:
		p.dash_t -= TICK
		p.pos += p.dash_dir * 900.0 * TICK
		if p.dash_t <= 0.0 and relics.has("dash_bomb") and not plans[0].payloads.is_empty():
			_next_throw += 1
			_kills[_next_throw] = 0
			_detonate(plans[0], p.pos, p.pos, _ctx(0, _next_throw), tick)
	else:
		p.pos += mv * 270.0 * TICK
		if inp.get("dash", false) and p.dash_cd <= 0.0 and mv != Vector2.ZERO:
			p.dash_dir = mv.normalized()
			p.dash_t = 0.18
			p.dash_cd = 1.6 if relics.has("dash_bomb") else 0.8
			p.inv = max(p.inv, 0.28)
			fx.append({"t": "dash", "pos": p.pos})
	p.pos = p.pos.clamp(Vector2(24, 24), ARENA - Vector2(24, 24))
	var pull: float = 420.0 if relics.has("magnet") else 150.0
	for o in orbs:
		o.life -= TICK
		var gap: Vector2 = p.pos - o.pos
		if gap.length() < pull:
			o.pos += gap.normalized() * 560.0 * TICK
		if gap.length() < 30.0:
			o.life = 0.0
			_gain(o.worth)
			for b in 2:
				mana[b] = min(cap(b), mana[b] + ORB_MANA)
			fx.append({"t": "orb"})
	orbs = orbs.filter(func(o): return o.life > 0.0)
	herb_t = max(0.0, herb_t - TICK)
	for h in herbs:
		if h.pos.distance_to(p.pos) < 44.0:
			h.taken = true
			herb_t = HERB_TIME
			fx.append({"t": "herb", "pos": h.pos})
	herbs = herbs.filter(func(h): return not h.has("taken"))

func _ctx(b: int, throw_id: int) -> Dictionary:
	var mult := 1.0
	if herb_t > 0.0:
		mult *= HERB_POWER
	if relics.has("glass_cannon"):
		mult *= 1.35
	if relics.has("overflow") and mana[b] >= cap(b) - 0.01:
		mult *= 1.5
	return {"throw": throw_id, "bottle": b, "mult": mult, "wide": 1.25 if hands[b].type == "jug" else 1.0}

func _step_hands() -> void:
	var p := player
	for b in 2:
		cooldown[b] = max(0.0, cooldown[b] - TICK)
		mana[b] = min(cap(b), mana[b] + regen(b) * TICK)
		var plan: Dictionary = plans[b]
		var c := cost(b)
		if cooldown[b] > 0.0 or plan.payloads.is_empty() or mana[b] < c:
			continue
		var at_feet: bool = plan.payloads[0].mods.has("self")
		var target = _target(b, at_feet, [])
		if target == null:
			continue
		_next_throw += 1
		_kills[_next_throw] = 0
		var ctx := _ctx(b, _next_throw)
		mana[b] -= c
		cooldown[b] = cd(b)
		cooldown[1 - b] = max(cooldown[1 - b], 0.15)
		throws[b] += 1
		_throw_at(plan, target, at_feet, ctx)
		if hands[b].type == "twin":
			var other = _target(b, at_feet, [target])
			if other != null:
				_throw_at(plan, other, at_feet, ctx)
		if relics.has("encore") and throws[b] % 5 == 0:
			_throw_at(plan, target, at_feet, ctx, 0.2)
		fx.append({"t": "throw", "bottle": b})

func _target(b: int, at_feet: bool, skip: Array):
	if at_feet:
		return _nearest(player.pos, 170.0, 0.0, skip)
	if hands[b].type == "long":
		var best = null
		var best_d := 0.0
		for e in enemies:
			var d: float = e.pos.distance_to(player.pos)
			if e.hp > 0.0 and e.spawn_t <= 0.0 and not skip.has(e) and d < reach(b) and d > best_d:
				best = e
				best_d = d
		return best
	return _nearest(player.pos, reach(b), 0.0, skip)

func _throw_at(plan: Dictionary, target: Dictionary, at_feet: bool, ctx: Dictionary, wait: float = 0.0) -> void:
	var p := player
	var to: Vector2 = p.pos if at_feet else target.pos
	var dur: float = 0.28 + p.pos.distance_to(to) / 1500.0
	if not at_feet and target.frozen_t <= 0.0 and target.pull_t <= 0.0:
		# 날아가는 동안 다가올 만큼 앞을 겨눈다.
		to += (p.pos - to).limit_length(target.speed * dur * (0.45 if target.chill_t > 0.0 else 1.0) * (0.0 if target.kind == "shaman" or target.kind == "mender" else 1.0))
	thrown.append({"from": p.pos, "to": to, "t": -wait, "dur": dur, "plan": plan, "ctx": ctx})

func _step_thrown() -> void:
	for f in thrown:
		f.t += TICK
		if f.t >= f.dur:
			_detonate(f.plan, f.from, f.to, f.ctx, tick)
	thrown = thrown.filter(func(f): return f.t < f.dur)

## 계획의 재료들을 pos에서 왼쪽부터 차례로 터뜨리도록 예약한다.
func _detonate(plan: Dictionary, origin: Vector2, pos: Vector2, ctx: Dictionary, at: int, boost: float = 1.0) -> void:
	var n: int = plan.payloads.size()
	for i in n:
		events.append({"at": at + i * 5, "payload": plan.payloads[i], "origin": origin, "pos": pos, "ctx": ctx, "trigger": plan.trigger, "last": i == n - 1, "boost": boost})

func _step_events() -> void:
	var due: Array = events.filter(func(ev): return ev.at <= tick)
	events = events.filter(func(ev): return ev.at > tick)
	for ev in due:
		_burst(ev)

func _burst(ev: Dictionary) -> void:
	var mods: Array = ev.payload.mods
	var ing: String = ev.payload.ing
	var trig = ev.trigger
	var ctx: Dictionary = ev.ctx.duplicate()
	ctx.power = ev.payload.get("power", 1.0) * ev.get("boost", 1.0) * ctx.get("mult", 1.0)
	ctx.on_kill = trig.plan if trig != null and trig.kind == "on_kill" else null
	ctx.base = ev.ctx
	var origin: Vector2 = ev.origin
	var pos: Vector2 = ev.pos
	if mods.has("self"):
		origin = player.pos
		pos = player.pos
	if mods.has("homing"):
		var near = _nearest(pos, 260.0)
		if near != null:
			pos = near.pos
	var pts: Array = _split_points(origin, pos, mods.count("split"))
	if mods.has("line"):
		var step_len: float = Pieces.DATA[ing].radius * pow(1.41, mods.count("big")) * 1.3
		var more: Array = []
		for pt in pts:
			var dir: Vector2 = (pt - origin).normalized()
			if dir == Vector2.ZERO:
				dir = Vector2.RIGHT
			for i in range(1, 3):
				more.append((pt + dir * step_len * i).clamp(Vector2.ZERO, ARENA))
		pts.append_array(more)
	for pt in pts:
		_apply(ing, pt, mods, ctx)
		if ev.last and trig != null:
			if trig.kind == "on_burst":
				_detonate(trig.plan, pt, pt, ev.ctx, tick + 4, ev.get("boost", 1.0))
			elif trig.kind == "delay":
				fx.append({"t": "fuse", "pos": pt, "life": 2.0})
				_detonate(trig.plan, pt, pt, ev.ctx, tick + 60, ev.get("boost", 1.0) * 1.8)
		if mods.has("bounce"):
			var target = _nearest(pt, 360.0, 50.0)
			if target != null:
				var rest_mods: Array = mods.filter(func(m): return not ["bounce", "split", "line", "twice", "self", "homing"].has(m))
				fx.append({"t": "hop", "from": pt, "to": target.pos})
				events.append({"at": tick + 6, "payload": {"ing": ing, "power": ev.payload.get("power", 1.0), "mods": rest_mods}, "origin": target.pos, "pos": target.pos, "ctx": ev.ctx, "trigger": trig, "last": ev.last, "boost": ev.get("boost", 1.0)})
	if mods.has("twice"):
		var again: Array = mods.duplicate()
		again.erase("twice")
		events.append({"at": tick + 9, "payload": {"ing": ing, "power": ev.payload.get("power", 1.0), "mods": again}, "origin": origin, "pos": pos, "ctx": ev.ctx, "trigger": trig, "last": ev.last, "boost": ev.get("boost", 1.0)})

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
	var power: float = ctx.get("power", 1.0)
	var radius: float = d.radius * pow(1.41, big) * ctx.get("wide", 1.0)
	var dmg: float = d.dmg * power * pow(2.0, strong) * pow(0.8, big) * pow(0.6, mods.count("quick"))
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
				e.burn_dps = max(e.burn_dps, 6.0 * power * pow(2.0, strong))
				e.burn_ctx = ctx
			"poison":
				var fast: float = 2.0 if relics.has("rot") else 1.0
				e.poison_t = 4.0 * lasts
				e.poison_dps = min(e.poison_dps + 4.0 * power * pow(2.0, strong) * fast, 60.0 * power * fast)
				e.poison_ctx = ctx
			"frost":
				# 우두머리는 얼지 않고 느려지기만 한다.
				if (e.chill_t > 0.0 or e.frozen_t > 0.0) and not e.boss:
					e.frozen_t = 2.0 * lasts + (1.5 if relics.has("cold_hands") else 0.0)
				e.chill_t = 3.0 * lasts
			"glue":
				if not e.boss:
					e.pull_t = 0.35
					e.pull_to = pt + (e.pos - pt).limit_length(e.r + 6.0)
				e.chill_t = max(e.chill_t, 1.0 * lasts)
				if relics.has("sticky"):
					e.vuln_t = 3.0 * lasts
		if mods.has("knock") and not e.boss:
			var out: Vector2 = (e.pos - pt).normalized()
			e.pull_t = 0.25
			e.pull_to = (e.pos + (out if out != Vector2.ZERO else Vector2.RIGHT) * 170.0).clamp(Vector2(e.r, e.r), ARENA - Vector2(e.r, e.r))
		_hurt(e, dmg * (2.0 if mods.has("opener") and e.hp >= e.max_hp else 1.0), ctx, ing == "bolt", ing == "thorn")
	if ing == "bolt":
		var prev := pt
		for i in 5 if relics.has("conductor") else 3:
			var e = _nearest(prev, 280.0, 0.0, hit)
			if e == null:
				break
			hit.append(e)
			fx.append({"t": "arc", "from": prev, "to": e.pos})
			prev = e.pos
			_hurt(e, dmg, ctx, true)

## pierce = 갑옷 무시(가시덩굴과 불·독).
func _hurt(e: Dictionary, dmg: float, ctx: Dictionary, shatter: bool = false, pierce: bool = false, dot: bool = false) -> void:
	if e.hp <= 0.0:
		return
	if shatter and e.frozen_t > 0.0:
		dmg *= 2.0
		e.frozen_t = 0.0
		fx.append({"t": "shatter", "pos": e.pos})
	if not dot:
		if not pierce and e.armor > 0.0:
			dmg = max(dmg * 0.2, dmg - e.armor)
			fx.append({"t": "clang", "pos": e.pos})
		if e.burn_t > 0.0 and relics.has("ember_heart"):
			dmg *= 1.4
		e.flash = 0.12
	if e.vuln_t > 0.0:
		dmg *= 1.3
	if (e.elite or e.boss) and relics.has("elite_hunter"):
		dmg *= 1.5
	e.hp -= dmg
	if e.hp > 0.0:
		return
	_killed(e, ctx)

func _killed(e: Dictionary, ctx: Dictionary) -> void:
	var throw_id: int = ctx.get("throw", 0)
	var chain: int = _kills.get(throw_id, 0) + 1
	_kills[throw_id] = chain
	kills += 1
	best_chain = max(best_chain, chain)
	if not e.mini:
		orbs.append({"pos": e.pos, "life": ORB_TIME, "worth": e.worth})
	fx.append({"t": "kill", "pos": e.pos, "chain": chain, "r": e.r, "boss": e.boss})
	slain[e.kind] = true
	var b: int = ctx.get("bottle", -1)
	if b >= 0:
		if hands[b].type == "skull":
			mana[b] = min(cap(b), mana[b] + 8.0)
		if chain == 3 and relics.has("chain_mana"):
			mana[b] = cap(b)
	if relics.has("vampire") and kills % 12 == 0 and player.hp < player.max_hp:
		player.hp += 1
		fx.append({"t": "heal"})
	if e.kind == "spore":
		for i in 2:
			var m := _spawn("shroom", e.pos + Vector2(40.0 * (i * 2 - 1), 0), false, 0.6)
			m.spawn_t = 0.3
			m.mini = true
	if e.poison_t > 0.0:
		# 독으로 죽으면(또는 독 걸린 채 죽으면) 옆의 적에게 번진다.
		for o in enemies:
			if o != e and o.hp > 0.0 and o.spawn_t <= 0.0 and o.pos.distance_to(e.pos) < 150.0:
				o.poison_t = max(o.poison_t, 4.0)
				o.poison_dps = max(o.poison_dps, e.poison_dps * (1.0 if relics.has("rot") else 0.6))
				o.poison_ctx = e.poison_ctx
		fx.append({"t": "burst", "pos": e.pos, "r": 150.0, "ing": "poison"})
	if e.boss:
		for o in enemies:
			if o != e:
				o.hp = 0.0
	if ctx.get("on_kill") != null:
		_detonate(ctx.on_kill, e.pos, e.pos, ctx.get("base", ctx), tick + 4)

func _step_enemies() -> void:
	var p := player
	for e in enemies:
		if e.hp <= 0.0:
			continue
		if e.spawn_t > 0.0:
			e.spawn_t -= TICK
			continue
		e.flash = max(0.0, e.flash - TICK)
		e.vuln_t = max(0.0, e.vuln_t - TICK)
		if e.burn_t > 0.0:
			e.burn_t -= TICK
			_hurt(e, e.burn_dps * TICK, e.burn_ctx, false, true, true)
			if e.burn_t <= 0.0:
				e.burn_dps = 0.0
		if e.poison_t > 0.0 and e.hp > 0.0:
			e.poison_t -= TICK
			_hurt(e, e.poison_dps * TICK, e.poison_ctx, false, true, true)
			if e.poison_t <= 0.0:
				e.poison_dps = 0.0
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
		var slow: float = ((0.75 if e.boss else 0.45) if e.chill_t > 0.0 else 1.0) * dusk()
		var to_p: Vector2 = p.pos - e.pos
		var dist := to_p.length()
		var dir: Vector2 = to_p / max(dist, 0.001)
		var speed: float = e.speed * slow
		if e.boss:
			_step_boss(e, slow)
			if Content.BOSSES[e.kind].get("kite", false):
				if dist < 320.0:
					dir = -dir
				elif dist < 480.0:
					dir = dir.orthogonal()
		else:
			match e.kind:
				"shaman":
					if dist < 300.0:
						dir = -dir
					elif dist < 420.0:
						dir = dir.orthogonal()
					e.cd -= TICK * slow
					if e.cd <= 0.0:
						e.cd = 2.4
						shots.append({"pos": e.pos, "vel": to_p.normalized() * 300.0, "life": 4.0})
				"mender":
					if dist < 380.0:
						dir = -dir
					elif dist < 520.0:
						dir = dir.orthogonal()
					e.cd -= TICK * slow
					if e.cd <= 0.0:
						e.cd = 3.0
						for o in enemies:
							if o != e and o.hp > 0.0 and not o.boss and o.pos.distance_to(e.pos) < 260.0 and o.hp < o.max_hp:
								o.hp = min(o.max_hp, o.hp + o.max_hp * 0.2)
								fx.append({"t": "mend", "from": e.pos, "to": o.pos})
				"bat":
					dir = dir.rotated(sin(tick * 0.2 + e.id) * 0.9)
				"boar":
					e.st_t -= TICK
					match e.st:
						"":
							e.cd -= TICK
							if dist < 460.0 and e.cd <= 0.0:
								e.st = "windup"
								e.st_t = 0.7
								e.dir = dir
							speed *= 0.8
						"windup":
							speed = 0.0
							if e.st_t <= 0.0:
								e.st = "charge"
								e.st_t = 0.7
						"charge":
							dir = e.dir
							speed = 620.0 * min(slow, 1.0)
							if e.st_t <= 0.0:
								e.st = ""
								e.cd = 1.6
		e.pos += dir * speed * TICK
		e.pos = e.pos.clamp(Vector2(e.r, e.r), ARENA - Vector2(e.r, e.r))
		if dist < e.r + 20.0:
			_hit_player(e.dmg, e.pos)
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
				if a.frozen_t <= 0.0 and not a.boss:
					a.pos -= push
				if b.frozen_t <= 0.0 and not b.boss:
					b.pos += push

func _step_boss(e: Dictionary, slow: float) -> void:
	var spec: Dictionary = Content.BOSSES[e.kind]
	e.cd -= TICK * slow
	if e.cd > 0.0:
		return
	var angry: bool = e.hp < e.max_hp * 0.5
	e.cd = spec.gap * (0.7 if angry else 1.0)
	var mv: String = spec.moves[e.move_i % spec.moves.size()]
	e.move_i += 1
	var p: Vector2 = player.pos
	match mv:
		"slam":
			hazards.append({"pos": p, "r": 150.0, "t": 0.9, "dur": 0.9, "dmg": 2, "jump": e.id})
		"triple":
			for i in 3:
				var at: Vector2 = p + Vector2(rng.randf_range(-160, 160), rng.randf_range(-160, 160)) * float(i > 0)
				hazards.append({"pos": at.clamp(Vector2.ZERO, ARENA), "r": 130.0, "t": 0.8 + 0.35 * i, "dur": 0.8 + 0.35 * i, "dmg": 2, "jump": -1})
		"ring":
			var n: int = spec.ring_n
			var turn := rng.randf() * TAU
			for i in n:
				shots.append({"pos": e.pos, "vel": Vector2.RIGHT.rotated(turn + TAU * i / n) * 250.0, "life": 5.0})
		"fan":
			var aim: Vector2 = (p - e.pos).normalized()
			for i in 5:
				shots.append({"pos": e.pos, "vel": aim.rotated(deg_to_rad(14.0) * (i - 2)) * 330.0, "life": 4.0})
		"summon":
			for i in spec.summon_n:
				var m := _spawn(spec.summon, e.pos + Vector2.RIGHT.rotated(TAU * i / spec.summon_n) * (e.r + 50.0))
				m.spawn_t = 0.5
	fx.append({"t": "boss_move", "move": mv})

func _step_hazards() -> void:
	for h in hazards:
		h.t -= TICK
		if h.t <= 0.0:
			fx.append({"t": "slam", "pos": h.pos, "r": h.r})
			if player.pos.distance_to(h.pos) < h.r:
				_hit_player(h.dmg, h.pos)
			for e in enemies:
				if e.id == h.jump and e.hp > 0.0:
					e.pos = h.pos
	hazards = hazards.filter(func(h): return h.t > 0.0)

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
	if relics.has("thorn_skin"):
		fx.append({"t": "burst", "pos": player.pos, "r": 220.0, "ing": "thorn"})
		for e in enemies:
			if e.hp > 0.0 and e.spawn_t <= 0.0 and e.pos.distance_to(player.pos) < 220.0 + e.r:
				if not e.boss:
					e.pull_t = 0.25
					e.pull_to = (e.pos + (e.pos - player.pos).normalized() * 200.0).clamp(Vector2(e.r, e.r), ARENA - Vector2(e.r, e.r))
				_hurt(e, 40.0 * pow(HP_GROWTH, depth), {}, false, true)
