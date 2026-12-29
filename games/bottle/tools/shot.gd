extends SceneTree
## 화면 확인용: 작업대·전투·보상 화면을 build/shots/*.png로 저장한다.
## godot -s tools/shot.gd

func _initialize() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	DirAccess.make_dir_recursive_absolute("res://build/shots")
	await _frames(5)
	main.sim.move(["inv", 0], ["slot", 0, 2])
	main.sim.move(["slot", 0, 0], ["slot", 0, 1])
	main.sim.move(["inv", 0], ["slot", 1, 1])
	main.sim.move(["inv", 0], ["slot", 1, 2])
	await _shot("bench")
	main.sim.move(["slot", 0, 2], ["slot", 0, 0])
	main._toggle_bench()
	var sim: Sim = main.sim
	for i in 2000:
		if sim.state != "fight":
			break
		var target = sim._nearest(sim.player.pos, 2000.0)
		var aim: Vector2 = target.pos if target != null else sim.player.pos
		var away: Vector2 = (sim.player.pos - aim).normalized() if target != null and aim.distance_to(sim.player.pos) < 260.0 else Vector2.ZERO
		sim.step({"move": away, "aim": aim, "throw": [true, true]})
		if i % 3 == 0:
			await _frames(1)
		if i == 75 or i == 110:
			await _shot("fight%d" % i)
	await _frames(3)
	await _shot("after_" + sim.state)
	quit()

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _shot(name: String) -> void:
	await _frames(2)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/shots/%s.png" % name)
