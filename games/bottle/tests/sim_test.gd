extends GdUnitTestSuite

func _fight(bottle: Array, spots: Array, hp: float = 14.0) -> Sim:
	var sim := Sim.new(7)
	sim.bottles[0] = bottle
	sim._reparse()
	sim.state = "fight"
	sim.player.pos = Vector2(200, 400)
	for s in spots:
		sim._spawn("shroom", s)
	for e in sim.enemies:
		e.spawn_t = 0.0
		e.hp = hp
		e.frozen_t = 99.0  # 제자리에 세워 둔다
	return sim

func _throw(sim: Sim, aim: Vector2, ticks: int = 40) -> void:
	sim.step({"aim": aim, "throw": [true, false]})
	for i in ticks:
		sim.step({"aim": aim, "throw": [false, false]})

func test_same_seed_same_result() -> void:
	var out: Array = []
	for run in 2:
		var sim := Sim.new(42)
		sim.start_stage()
		for i in 300:
			sim.step({"move": Vector2(1, 0) if i % 60 < 30 else Vector2(0, 1), "aim": Vector2(800, 400), "throw": [i % 20 == 0, false], "dash": i % 50 == 0})
		out.append([sim.player.pos, sim.enemies.size(), sim.essence, sim.player.hp])
	assert_that(out[0]).is_equal(out[1])

func test_order_changes_result_split() -> void:
	var spots := [Vector2(600, 400), Vector2(565, 563), Vector2(565, 237)]
	# [셋으로][불씨풀]: 세 갈래가 세 마리를 모두 맞힌다.
	var a := _fight(["split", "fire", ""], spots)
	_throw(a, Vector2(600, 400), 120)
	assert_int(a.enemies.size()).is_equal(0)
	# [불씨풀][셋으로]: 손질이 붙을 재료가 없어 가운데 한 마리만 맞는다.
	var b := _fight(["fire", "split", ""], spots)
	_throw(b, Vector2(600, 400), 120)
	assert_int(b.enemies.size()).is_equal(2)

func test_on_kill_cap_fires_at_death_spot() -> void:
	# 첫 마리는 불로 죽고, 그 자리에서 번개가 터져 옆의 적을 맞힌다.
	var sim := _fight(["strong", "fire", ""], [Vector2(600, 400), Vector2(760, 400)], 30.0)
	sim.bottles[0] = ["strong", "fire", "on_kill", "bolt"]
	sim._reparse()
	_throw(sim, Vector2(600, 400), 40)
	assert_int(sim.enemies.size()).is_equal(1)
	assert_float(sim.enemies[0].hp).is_less(30.0)

func test_bolt_shatters_frozen_for_double_damage() -> void:
	var sim := _fight(["bolt", "", ""], [Vector2(600, 400)], 100.0)
	_throw(sim, Vector2(600, 400))
	assert_float(sim.enemies[0].hp).is_equal(80.0)
	assert_float(sim.enemies[0].frozen_t).is_equal(0.0)

func test_chain_counts_kills_of_one_throw() -> void:
	var sim := _fight(["big", "strong", "fire"], [Vector2(600, 400), Vector2(640, 400), Vector2(600, 440)], 10.0)
	_throw(sim, Vector2(610, 410))
	assert_int(sim.best_chain).is_equal(3)
	assert_int(sim.essence).is_equal(6)

func test_move_swaps_slot_and_inventory() -> void:
	var sim := Sim.new(1)
	sim.move(["inv", 0], ["slot", 0, 0])
	assert_array(sim.bottles[0]).contains_exactly(["split", "", ""])
	assert_bool(sim.inventory.has("fire")).is_true()
	sim.move(["slot", 0, 0], ["slot", 1, 0])
	assert_array(sim.bottles[0]).contains_exactly(["frost", "", ""])
	assert_array(sim.bottles[1]).contains_exactly(["split", "", ""])

func test_clearing_stage_offers_three_rewards() -> void:
	var sim := _fight(["big", "strong", "fire"], [Vector2(600, 400)], 5.0)
	_throw(sim, Vector2(600, 400))
	assert_str(sim.state).is_equal("reward")
	assert_int(sim.reward.size()).is_equal(3)
	sim.choose_reward(0)
	assert_str(sim.state).is_equal("prep")
	assert_int(sim.inventory.size()).is_equal(4)
