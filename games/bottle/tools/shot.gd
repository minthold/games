extends SceneTree
## 화면 확인용: 작업대·전투·보상 화면을 build/shots/*.png로 저장한다.
## godot -s tools/shot.gd

func _initialize() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	DirAccess.make_dir_recursive_absolute("res://build/shots")
	await _frames(5)
	main.sim.inventory.append_array(["line", "strong", "on_kill", "glue", "homing"])
	main.sim.bottles = [["split", "fire", "on_burst", "twice", "bolt"], ["frost", "split", "", "", ""]]
	main.sim._reparse()
	await _shot("bench")
	main._toggle_bench()
	var sim: Sim = main.sim
	for i in 1500:
		if sim.state != "fight":
			break
		var target = sim._nearest(sim.player.pos, 2000.0)
		var away: Vector2 = (sim.player.pos - target.pos).normalized() if target != null and target.pos.distance_to(sim.player.pos) < 240.0 else Vector2.ZERO
		if not sim.drops.is_empty() and i % 400 > 300:
			away = (sim.drops[0].pos - sim.player.pos).normalized()
		sim.step({"move": away})
		if i % 3 == 0:
			await _frames(1)
		if i == 90 or (not sim.drops.is_empty() and sim.drop_t > 7.0 and sim.drop_t < 7.04):
			await _shot("fight%d" % i)
	await _shot("end")
	quit()

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _shot(name: String) -> void:
	await _frames(2)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/shots/%s.png" % name)
