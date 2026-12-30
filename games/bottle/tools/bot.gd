extends SceneTree
## 봇이 한 판을 여러 번 돌려 성장 방식별 결과를 잰다.
## godot --headless -s tools/bot.gd            (BOT_RUNS=판 수, BOT_MODES=가만,막꽂기,궁리, BOT_VERBOSE=1)
##   가만: 시작 병 그대로. 보상을 안 받고 상인에서 체력만 산다
##   막꽂기: 받은 조각을 빈 칸에 순서대로 꽂고 눈에 띄는 대로 산다
##   궁리: 조각을 합치고, 칸을 바꿔 보며 더 센 배치를 찾고, 병과 유물을 고른다

var piece_runs := {}
var piece_wins := {}

func _init() -> void:
	var runs: int = int(OS.get_environment("BOT_RUNS")) if OS.get_environment("BOT_RUNS") != "" else 20
	var modes: Array = Array(OS.get_environment("BOT_MODES").split(",")) if OS.get_environment("BOT_MODES") != "" else ["가만", "막꽂기", "궁리"]
	var verbose: bool = OS.get_environment("BOT_VERBOSE") != ""
	for mode in modes:
		var wins := 0
		var rooms := 0
		var secs := 0.0
		var ended := {}
		for n in runs:
			var sim := Sim.new(n + 100)
			sim.start()
			var guard := 0
			while sim.state != "won" and sim.state != "dead" and sim.tick < 30 * 60 * 40 and guard < 2000000:
				guard += 1
				match sim.state:
					"fight":
						var hp0: int = sim.player.hp
						var t0: int = sim.tick
						var label := "%d-%d %s" % [sim.zone + 1, sim.node + 1, sim.room_kind]
						while sim.state == "fight":
							sim.step(Autopilot.input(sim))
						if OS.get_environment("BOT_TRACE") != "":
							print("    %s  %.0f초  맞음 %d  남은 체력 %d" % [label, (sim.tick - t0) * Sim.TICK, hp0 - sim.player.hp, sim.player.hp])
					"reward":
						_reward(sim, mode)
					"map":
						_door(sim, mode)
					"shop":
						_shop(sim, mode)
					"rest":
						sim.rest(0 if sim.player.hp <= sim.player.max_hp - 2 else 1)
			wins += int(sim.state == "won")
			rooms += sim.depth
			secs += sim.tick * Sim.TICK
			var key := "%d-%d" % [sim.zone + 1, sim.node + 1]
			if sim.state == "won":
				key = "승"
			ended[key] = ended.get(key, 0) + 1
			if mode == "궁리":
				for id in sim.hands[0].slots + sim.hands[1].slots:
					if id != "":
						piece_runs[Pieces.base(id)] = piece_runs.get(Pieces.base(id), 0) + 1
						piece_wins[Pieces.base(id)] = piece_wins.get(Pieces.base(id), 0) + int(sim.state == "won")
			if verbose:
				print("  %s %s  %.0f초  체력 %d/%d  정수 %d  %s[%s] %s[%s]  유물 %s" % [sim.state, key, sim.tick * Sim.TICK, sim.player.hp, sim.player.max_hp, sim.essence,
					sim.hands[0].type, " ".join(sim.hands[0].slots), sim.hands[1].type, " ".join(sim.hands[1].slots), ",".join(sim.relics)])
		var keys: Array = ended.keys()
		keys.sort()
		var spread := ""
		for k in keys:
			spread += "%s:%d " % [k, ended[k]]
		print("%-4s 승 %2d/%d  깬 싸움 방 %.1f/12  %.1f분  끝난 곳(구역-방) %s" % [mode, wins, runs, rooms / float(runs), secs / runs / 60.0, spread])
	if not piece_runs.is_empty():
		var line := "궁리 봇이 끝에 들고 있던 조각(판 수/그중 승): "
		for id in Pieces.DATA:
			line += "%s %d/%d  " % [Pieces.DATA[id].name, piece_runs.get(id, 0), piece_wins.get(id, 0)]
		print(line)
	quit()

# --- 고르기 ---

func _door(sim: Sim, mode: String) -> void:
	var pick := 0
	var hurt: bool = sim.player.hp <= sim.player.max_hp / 2
	for i in sim.doors.size():
		var d: Dictionary = sim.doors[i]
		if d.kind == "rest" and hurt:
			pick = i
		elif d.kind == "shop" and not hurt and sim.essence >= 45 and mode != "가만":
			pick = i
		elif d.kind == "elite" and not hurt and mode == "궁리" and sim.doors[pick].kind == "fight":
			pick = i
	if sim.doors[pick].kind == "elite" and hurt:
		pick = 1 - pick
	sim.choose_door(pick)

func _reward(sim: Sim, mode: String) -> void:
	if mode == "가만":
		sim.skip_reward()
		return
	var opts: Array = sim.reward.options
	match sim.reward.kind:
		"piece":
			var pick := 0
			if mode == "궁리":
				var owned: Array = sim.owned_pieces().map(func(id): return Pieces.base(id))
				for i in opts.size():
					if owned.has(opts[i]):
						pick = i
			sim.take_reward(pick)
			_arrange(sim, mode)
		"relic":
			sim.take_reward(0)
		"flask":
			if mode == "막꽂기":
				sim.take_reward(0, 0)
				_arrange(sim, mode)
				return
			var best := _score(sim)
			var best_i := -1
			var best_h := 0
			for i in opts.size():
				for h in 2:
					var trial := _clone(sim)
					trial.swap_flask(h, opts[i])
					_fill(trial)
					var s := _score(trial)
					if s > best * 1.05:
						best = s
						best_i = i
						best_h = h
			if best_i < 0:
				sim.skip_reward()
			else:
				sim.take_reward(best_i, best_h)
				_arrange(sim, mode)

func _shop(sim: Sim, mode: String) -> void:
	for i in sim.shop.size():
		if sim.shop[i].type == "heal" and sim.player.hp <= sim.player.max_hp - 2:
			sim.buy(i)
	if mode == "막꽂기":
		for i in sim.shop.size():
			sim.buy(i, 1)
		for b in 2:
			sim.buy_slot(b)
			sim.buy_regen(b)
	elif mode == "궁리":
		for round in 3:
			var owned: Array = sim.owned_pieces().map(func(id): return Pieces.base(id))
			for i in sim.shop.size():
				var it: Dictionary = sim.shop[i]
				if it.type == "relic" or (it.type == "piece" and owned.has(it.id)):
					sim.buy(i)
			for b in 2:
				sim.buy_slot(b)
			for i in sim.shop.size():
				if sim.shop[i].type == "piece":
					sim.buy(i)
			_arrange(sim, mode)
			for b in 2:
				# 마나가 모자라 드물게 던지는 병만 회복을 올린다.
				if sim.interval(b) > sim.cd(b) * 1.5:
					sim.buy_regen(b)
			if sim.essence < 40 or not sim.reroll():
				break
	if mode != "가만":
		_arrange(sim, mode)
	sim.leave_shop()

# --- 조립 ---

## 같은 조각을 합치고 빈 칸을 채운다.
func _fill(sim: Sim) -> void:
	while _merge_one(sim):
		pass
	for b in 2:
		for s in sim.hands[b].slots.size():
			if sim.hands[b].slots[s] == "" and not sim.inventory.is_empty():
				sim.move(["inv", 0], ["slot", b, s])

func _merge_one(sim: Sim) -> bool:
	for i in sim.inventory.size():
		var id: String = sim.inventory[i]
		if Pieces.level(id) >= Pieces.MAX_LEVEL:
			continue
		for j in sim.inventory.size():
			if j != i and sim.inventory[j] == id:
				return sim.merge_inventory(i, j)
		for b in 2:
			for s in sim.hands[b].slots.size():
				if sim.hands[b].slots[s] == id:
					sim.move(["inv", i], ["slot", b, s])
					return true
	return false

func _arrange(sim: Sim, mode: String) -> void:
	_fill(sim)
	if mode != "궁리":
		return
	# 칸 둘을 맞바꿔 보고 더 세지면 그대로 둔다.
	var best := _score(sim)
	var spots: Array = []
	for b in 2:
		for s in sim.hands[b].slots.size():
			spots.append(["slot", b, s])
	var rng := RandomNumberGenerator.new()
	rng.seed = sim.tick + sim.depth * 977
	for attempt in 36:
		var a: Array = spots[rng.randi_range(0, spots.size() - 1)]
		var use_inv: bool = not sim.inventory.is_empty() and rng.randf() < 0.35
		var b: Array = ["inv", rng.randi_range(0, sim.inventory.size() - 1)] if use_inv else spots[rng.randi_range(0, spots.size() - 1)]
		if a == b:
			continue
		var trial := _clone(sim)
		trial.move(b, a)
		var s := _score(trial)
		if s > best:
			best = s
			sim.move(b, a)

func _clone(sim: Sim) -> Sim:
	var c := Sim.new(1)
	c.hands = sim.hands.duplicate(true)
	c.inventory = sim.inventory.duplicate()
	c.relics = sim.relics.duplicate()
	c.depth = sim.depth
	c._reparse()
	return c

## 이 배치가 6초 동안 과녁 무리에 주는 피해. 과녁은 죽으면 그 자리에 다시 선다.
func _score(build: Sim) -> float:
	var sim := _clone(build)
	sim.state = "fight"
	sim.room_kind = "boss"
	sim.player.pos = Vector2(300, 400)
	sim.mana = [sim.cap(0), sim.cap(1)]
	var spots: Array = []
	for i in 5:
		spots.append(Vector2(640, 400) + Vector2.RIGHT.rotated(TAU * i / 5.0) * 55.0)
	spots.append_array([Vector2(520, 150), Vector2(520, 650), Vector2(820, 250), Vector2(820, 560)])
	var kinds := ["shroom", "shroom", "shroom", "shroom", "shroom", "toad", "beetle", "shaman", "shroom"]
	var alive := {}
	var dealt := 0.0
	var far := sim._spawn("toad", Vector2(1570, 770))
	far.hp = 1e12
	far.spawn_t = 0.0
	far.speed = 0.0
	for t in 180:
		for i in spots.size():
			if not alive.has(i) or alive[i].hp <= 0.0:
				if alive.has(i):
					dealt += alive[i].max_hp
				var e := sim._spawn(kinds[i], spots[i])
				e.spawn_t = 0.0
				e.speed = 0.0
				e.cd = 1e9
				alive[i] = e
		sim.player.pos = Vector2(300, 400)
		sim.player.inv = 1.0
		sim.step({})
		sim.fx.clear()
		sim.orbs.clear()
	for i in alive:
		dealt += alive[i].max_hp - max(alive[i].hp, 0.0)
	return dealt
