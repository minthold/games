extends SceneTree
## 화면 확인용: 주요 화면을 build/shots/*.png로 저장한다.
## godot -s tools/shot.gd

func _initialize() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	DirAccess.make_dir_recursive_absolute("res://build/shots")
	await _frames(5)
	var sim: Sim = main.sim
	sim.inventory.append_array(["line", "strong", "on_kill", "glue", "homing", "poison", "thorn", "delay"])
	sim.move(["inv", 0], ["slot", 0, 0])
	sim.relics.append_array(["ember_heart", "thrift"])
	await _shot("bench")
	main._toggle_bench()
	main.auto = true
	var seen := {}
	for i in int(OS.get_environment("SHOT_STEPS")) if OS.has_environment("SHOT_STEPS") else 30000:
		if sim.state == "dead" or sim.state == "won":
			break
		var key: String = sim.state + ("_" + sim.reward.kind if sim.state == "reward" else "") + ("_boss" if sim.state == "fight" and sim.room_kind == "boss" else "")
		if sim.state == "fight":
			sim.step(Autopilot.input(sim))
			if i % 2 == 0:
				await _frames(1)
			if sim.room_t > 6.0 and not seen.has(key + str(sim.zone)):
				seen[key + str(sim.zone)] = true
				await _shot("%s_z%d" % [key, sim.zone])
			sim.player.hp = max(sim.player.hp, 4)
			continue
		main.bench = sim.state == "shop"
		if not seen.has(key):
			seen[key] = true
			await _shot(key)
		match sim.state:
			"reward":
				if not sim.take_reward(0, 1 if sim.reward.kind == "flask" else -1):
					sim.skip_reward()
				for j in sim.inventory.size():
					for b in 2:
						var free: int = sim.hands[b].slots.find("")
						if free >= 0 and not sim.inventory.is_empty():
							sim.move(["inv", 0], ["slot", b, free])
			"map":
				sim.choose_door(0)
			"shop":
				sim.leave_shop()
			"rest":
				sim.rest(0)
	main.bench = false
	await _shot("end")
	quit()

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _shot(name: String) -> void:
	await _frames(2)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/shots/%s.png" % name)
