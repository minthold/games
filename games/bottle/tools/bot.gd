extends SceneTree
## 봇이 한 판을 여러 번 돌려 성장 방식별 결과를 잰다.
## godot --headless -s tools/bot.gd
##   가만: 시작 병 그대로, 아무것도 사지 않는다
##   줍기만: 우두머리가 떨어뜨린 조각만 꽂는다
##   성장: 줍고, 사고, 합치고, 병을 키운다

const RUNS := 20

func _init() -> void:
	for mode in (["가만"] if OS.get_environment("BOT_POWER") != "" else (["성장"] if OS.get_environment("BOT_VERBOSE") != "" else ["가만", "줍기만", "성장"])):
		var wins := 0
		var waves := 0
		var secs := 0.0
		var by_wave := {}
		for seed_value in RUNS:
			var sim := Sim.new(seed_value + 100)
			sim.inventory = [] if mode == "가만" else sim.inventory
			_arrange(sim, mode)
			# 진단용: 시작 병의 피해만 키워서 죽는 이유가 화력인지 본다.
			var cheat: float = float(OS.get_environment("BOT_POWER")) if OS.get_environment("BOT_POWER") != "" else 1.0
			if cheat != 1.0:
				for plan in sim.plans:
					for pl in plan.payloads:
						pl.power *= cheat
			sim.start_stage()
			var had: int = sim.inventory.size()
			while (sim.state == "fight" or sim.state == "shop") and sim.tick < 30 * 900:
				if sim.state == "shop":
					if mode == "성장":
						_shop(sim)
					_arrange(sim, mode)
					sim.leave_shop()
					continue
				sim.step({"move": _move(sim), "dash": sim._nearest(sim.player.pos, 70.0) != null})
				if sim.inventory.size() != had:
					_arrange(sim, mode)
					had = sim.inventory.size()
			wins += int(sim.state == "won")
			waves += sim.stage
			secs += sim.tick * Sim.TICK
			by_wave[sim.stage] = by_wave.get(sim.stage, 0) + 1
			if OS.get_environment("BOT_VERBOSE") != "" and seed_value < 8:
				print("  ", sim.state, " 무리 ", sim.stage, " 정수 ", sim.essence, " 회복 ", sim.regen, " 마나 ", [sim.plans[0].mana, sim.plans[1].mana], " ", sim.bottles, " 주머니 ", sim.inventory, " 적 ", sim.enemies.size())
		var keys: Array = by_wave.keys()
		keys.sort()
		var spread := ""
		for k in keys:
			spread += "%d:%d " % [k, by_wave[k]]
		print("%-6s 승 %2d/%d  평균 무리 %.1f/12  %.0f초  끝난 무리별 판 수 %s" % [mode, wins, RUNS, waves / float(RUNS), secs / RUNS, spread])
	quit()

func _shop(sim: Sim) -> void:
	if sim.player.hp <= 3:
		sim.buy(5)
	# 병을 먼저 키우고, 조각을 사고, 남으면 마나 회복을 올리고 다시 뽑는다.
	for round in 3:
		for b in 2:
			sim.buy_slot(b)
		for i in 5:
			sim.buy(i)
		for b in 2:
			sim.buy_regen(b)
		if not sim.reroll():
			break

## 평범한 사람이 할 법한 배치: 같은 조각은 합치고, 재료 앞에 손질을 붙이고, 재료 사이에 마개를 끼운다.
func _arrange(sim: Sim, mode: String) -> void:
	if mode == "가만":
		return
	var all: Array = sim.inventory + sim.bottles[0] + sim.bottles[1]
	all = all.filter(func(id): return id != "")
	var merged := true
	while merged:
		merged = false
		for id in all:
			if all.count(id) >= 2 and Pieces.level(id) < Pieces.MAX_LEVEL:
				all.erase(id)
				all.erase(id)
				all.append(Pieces.with_level(id, Pieces.level(id) + 1))
				merged = true
				break
	var ings: Array = all.filter(func(id): return Pieces.kind(id) == Pieces.ING)
	var mods: Array = all.filter(func(id): return Pieces.kind(id) == Pieces.MOD and Pieces.base(id) != "self")
	var caps: Array = all.filter(func(id): return Pieces.kind(id) == Pieces.CAP)
	ings.sort_custom(func(a, b): return Pieces.level(a) > Pieces.level(b))
	var rest: Array = all.filter(func(id): return Pieces.base(id) == "self")
	for b in 2:
		var n: int = sim.bottles[b].size()
		var row: Array = []
		# 마나 80을 넘지 않는 선에서 [손질][재료] 묶음을 마개로 잇는다.
		while not ings.is_empty() and row.size() < n:
			var group: Array = []
			if not row.is_empty():
				if caps.is_empty() or row.size() + 2 > n:
					break
				group.append(caps[0])
			var room: int = n - row.size() - group.size() - 1
			var take: int = min(min(room, mods.size()), 1 if not row.is_empty() else 2)
			for i in take:
				group.append(mods[i])
			group.append(ings[0])
			var plan := BottleParser.parse(row + group)
			if not row.is_empty() and plan.mana > 80:
				break
			for id in group:
				if caps.has(id):
					caps.erase(id)
				elif mods.has(id):
					mods.erase(id)
			ings.pop_front()
			row.append_array(group)
			if b == 0 and ings.size() == 1 and row.size() >= 2:
				break  # 오른손 병에 줄 재료를 남긴다
		while row.size() < n:
			row.append("")
		sim.bottles[b] = row
	sim.inventory = ings + mods + caps + rest
	sim._reparse()

## 가까운 적·탄에서 멀어지고, 벽을 피하고, 안전하면 조각과 정수를 주우러 간다.
func _move(sim: Sim) -> Vector2:
	var p: Vector2 = sim.player.pos
	var v := Vector2.ZERO
	for e in sim.enemies:
		var gap: Vector2 = p - e.pos
		var d: float = max(gap.length(), 1.0)
		if d < 320.0:
			v += gap / d * (320.0 - d) / 320.0 * 3.0
	for s in sim.shots:
		var gap: Vector2 = p - s.pos
		if gap.length() < 160.0:
			v += s.vel.normalized().orthogonal() * 2.0
	var center: Vector2 = Sim.ARENA / 2.0 - p
	v += center / 800.0 * (2.5 if absf(center.x) > 600.0 or absf(center.y) > 280.0 else 0.5)
	if v.length() < 1.2:
		if not sim.loot.is_empty():
			v += (sim.loot[0].pos - p).normalized()
		elif not sim.orbs.is_empty():
			v += (sim.orbs[0].pos - p).normalized()
	return v.limit_length(1.0)
