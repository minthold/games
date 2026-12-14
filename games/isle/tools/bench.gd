extends SceneTree
## 대량 적 틱 시간 측정(개발 단계 0-2). 화면 없이 적 수별 EnemySim.step 평균 시간을 찍는다.
## godot --headless --path games/isle -s tools/bench.gd

const COUNTS: Array[int] = [500, 1000, 2000, 3000, 4000]
const TICKS := 120


func _init() -> void:
	var island := Island.new(7)
	var flow := FlowField.new(island)
	var t0 := Time.get_ticks_usec()
	for i in 20:
		flow.build(Vector2(i, -i))
	print("flow field build: %.2f ms" % ((Time.get_ticks_usec() - t0) / 20000.0))
	print("| 적 수 | 틱 평균(ms) | 틱 최대(ms) | 그리기 준비(ms) |")
	print("|---|---|---|---|")
	for n in COUNTS:
		var sim := EnemySim.new(island)
		var rng := RandomNumberGenerator.new()
		rng.seed = n
		var coast := island.coast_cells()
		for i in n:
			sim.spawn(EnemySim.Kind.SOLDIER if i % 20 else EnemySim.Kind.BRUTE, Island.center_of(coast[rng.randi() % coast.size()]))
		var total := 0
		var worst := 0
		for t in TICKS:
			var spirit := Vector2(cos(t * 0.01), sin(t * 0.01)) * 14.0
			if t % 30 == 0:
				flow.build(spirit)
			var s := Time.get_ticks_usec()
			sim.step(1.0 / 30.0, flow, spirit, 0.6)
			var d := Time.get_ticks_usec() - s
			total += d
			worst = maxi(worst, d)
		var view := EnemyView.new(sim)
		var d0 := Time.get_ticks_usec()
		for f in 30:
			view.draw(0.5)
		var draw_ms := (Time.get_ticks_usec() - d0) / 30000.0
		view.free()
		print("| %d | %.2f | %.2f | %.2f |" % [n, total / 1000.0 / TICKS, worst / 1000.0, draw_ms])
	quit()
