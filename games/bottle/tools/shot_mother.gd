extends SceneTree
## 늪의 어미 확인용: 마지막 우두머리 방으로 바로 가서 build/shots/mother_*.png를 남긴다.

func _initialize() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	DirAccess.make_dir_recursive_absolute("res://build/shots")
	await _frames(5)
	var sim: Sim = main.sim
	main._toggle_bench()
	main.codex = true
	await _shot("codex")
	main.codex = false
	main.auto = true
	sim.zone = 2
	sim.node = 4
	sim.depth = 11
	sim.hands[0].slots = ["split", "fire++", "on_burst", "bolt+"]
	sim.hands[1].slots = ["strong", "thorn++", "frost+", ""]
	sim.player.max_hp = 30
	sim.player.hp = 30
	sim._enter({"kind": "boss"})
	var shots := 0
	var kinds := {}
	for i in 1500:
		if sim.state != "fight":
			break
		sim.step(Autopilot.input(sim))
		for f in sim.fx:
			kinds[f.t] = true
		if i % 2 == 0:
			await _frames(1)
		if i % 900 == 450 and shots < 1:
			shots += 1
			await _shot("mother_%d" % shots)
		sim.player.hp = max(sim.player.hp, 10)
	print("END state=%s t=%.0f fx=%s enemies=%s" % [sim.state, sim.room_t, kinds.keys(), sim.enemies.map(func(e): return e.kind)])
	await _shot("mother_end")
	quit()

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _shot(name: String) -> void:
	await _frames(2)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/shots/%s.png" % name)
