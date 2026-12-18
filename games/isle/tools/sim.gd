extends SceneTree
## 화면 없이 한 판 돌리기(밸런스 확인). 봇: 가장 가까운 정착지로 가고, 없으면 원을 그리며 돈다. 레벨업은 첫 카드.
## godot --headless --path games/isle -s tools/sim.gd -- [판 수] [seed] [정령] [practice]


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var runs := int(args[0]) if args.size() > 0 else 3
	var seed0 := int(args[1]) if args.size() > 1 else 1
	var spirit := StringName(args[2]) if args.size() > 2 else &"bolt"
	var practice := args.size() > 3 and args[3] == "practice"
	print("정령: ", spirit)
	print("| seed | 결과 | 시간 | 레벨 | 처치 | 부순 정착지 | 공포 | 섬 체력 | 최대 적 | 틱 평균(ms) |")
	print("|---|---|---|---|---|---|---|---|---|---|")
	for r in runs:
		var sim := Sim.new(seed0 + r, spirit, 1500, practice)
		var peak := 0
		var us := 0
		while sim.result == &"":
			if sim.pending_levelups > 0:
				sim.choose(0)
			if sim.totem_charges > 0 and (not sim.settlements.is_empty() or sim.tick_n % 90 == 0):
				sim.place_totem()
			var s := Time.get_ticks_usec()
			sim.step(_bot(sim))
			us += Time.get_ticks_usec() - s
			peak = maxi(peak, sim.enemies.count)
		print("| %d | %s | %d:%02d | %d | %d | %d | %d단계 | %d | %d | %.2f |" % [
			seed0 + r, sim.result, int(sim.t) / 60, int(sim.t) % 60, sim.level, sim.kills, sim.razed,
			sim.fear_stage, sim.island_hp, peak, us / 1000.0 / sim.tick_n])
	quit()


func _bot(sim: Sim) -> Vector2:
	var want := Vector2(cos(sim.t * 0.4), sin(sim.t * 0.4))
	var best := Vector2.INF
	for s in sim.settlements:
		if s.pos.distance_to(sim.pos) < best.distance_to(sim.pos):
			best = s.pos
	if best != Vector2.INF and best.distance_to(sim.pos) > 2.0:
		want = (best - sim.pos).normalized()
	var away := Vector2.ZERO
	for e in sim.enemies.query_circle(sim.pos, 3.5):
		away += (sim.pos - sim.enemies.pos[e]).normalized()
	return (want + away * 0.6).normalized()
