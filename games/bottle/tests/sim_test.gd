extends GdUnitTestSuite

func _fight(bottle: Array, spots: Array, hp: float = 14.0) -> Sim:
	var sim := Sim.new(7)
	sim.bottles = [bottle, ["", "", "", ""]]
	sim._reparse()
	sim.state = "fight"
	sim.stage = Sim.STAGES.size() - 1  # 다 잡아도 새 무리가 오지 않게
	sim.player.pos = Vector2(200, 400)
	for s in spots:
		sim._spawn("shroom", s)
	for e in sim.enemies:
		e.spawn_t = 0.0
		e.hp = hp
		e.frozen_t = 99.0  # 제자리에 세워 둔다
	return sim

## 한 번만 던지게 한 뒤(던진 병은 비운다) ticks만큼 흘려보낸다.
func _throw(sim: Sim, _aim: Vector2, ticks: int = 40) -> void:
	sim.step({})
	assert_int(sim.flasks.size()).is_equal(1)
	sim.bottles[0] = ["", "", "", ""]
	sim._reparse()
	for i in ticks:
		sim.step({})

func test_same_seed_same_result() -> void:
	var out: Array = []
	for run in 2:
		var sim := Sim.new(42)
		sim.start_stage()
		for i in 300:
			sim.step({"move": Vector2(1, 0) if i % 60 < 30 else Vector2(0, 1), "dash": i % 50 == 0})
		out.append([sim.player.pos, sim.enemies.size(), sim.essence, sim.player.hp])
	assert_that(out[0]).is_equal(out[1])

func test_order_changes_result_split() -> void:
	var spots := [Vector2(590, 400), Vector2(565, 563), Vector2(565, 237)]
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
	var sim := _fight(["strong", "fire", "on_kill", "bolt"], [Vector2(600, 400), Vector2(760, 400)], 30.0)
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
	assert_int(sim.orbs.size()).is_equal(3)

func test_move_swaps_slot_and_inventory() -> void:
	var sim := Sim.new(1)
	sim.move(["inv", 0], ["slot", 0, 0])
	assert_array(sim.bottles[0]).contains_exactly(["split", "", "", ""])
	assert_bool(sim.inventory.has("fire")).is_true()
	sim.move(["slot", 0, 0], ["slot", 1, 0])
	assert_array(sim.bottles[0]).contains_exactly(["frost", "", "", ""])
	assert_array(sim.bottles[1]).contains_exactly(["split", "", "", ""])

func test_next_wave_comes_without_stopping() -> void:
	var sim := _fight(["big", "strong", "fire", ""], [Vector2(600, 400)], 5.0)
	sim.stage = 0
	_throw(sim, Vector2(600, 400), 20)
	assert_str(sim.state).is_equal("fight")
	assert_int(sim.stage).is_equal(1)
	assert_bool(sim.enemies.size() > 0).is_true()

func test_elite_drops_piece_and_walking_over_picks_it() -> void:
	var sim := _fight(["big", "strong", "fire", ""], [Vector2(600, 400)], 5.0)
	sim.stage = 0
	sim.enemies[0].elite = true
	var had: int = sim.inventory.size()
	_throw(sim, Vector2(600, 400), 20)
	assert_int(sim.loot.size()).is_equal(1)
	sim.player.pos = sim.loot[0].pos
	sim.step({})
	assert_array(sim.loot).is_empty()
	assert_int(sim.inventory.size()).is_equal(had + 1)

func test_room_end_opens_shop_and_buying_spends_essence() -> void:
	var sim := _fight(["big", "strong", "fire", ""], [Vector2(600, 400)], 5.0)
	sim.stage = Sim.WAVES_PER_ROOM - 1
	_throw(sim, Vector2(600, 400), 20)
	assert_str(sim.state).is_equal("shop")
	assert_int(sim.shop.size()).is_equal(6)
	sim.essence = 200
	var had: int = sim.inventory.size()
	assert_bool(sim.buy(0)).is_true()
	assert_bool(sim.buy(0)).is_false()
	assert_int(sim.inventory.size()).is_equal(had + 1)
	assert_int(sim.essence).is_equal(200 - sim.shop[0].price)
	assert_bool(sim.buy_slot(0)).is_true()
	assert_int(sim.bottles[0].size()).is_equal(Sim.START_SLOTS + 1)
	var every: float = sim.regen[1]
	assert_bool(sim.buy_regen(1)).is_true()
	assert_float(sim.regen[1]).is_equal(every + Sim.REGEN_STEP)
	sim.leave_shop()
	assert_str(sim.state).is_equal("fight")
	assert_int(sim.stage).is_equal(Sim.WAVES_PER_ROOM)

func test_cannot_buy_without_essence() -> void:
	var sim := Sim.new(1)
	sim.state = "shop"
	sim._stock_shop()
	sim.essence = 0
	assert_bool(sim.buy(0)).is_false()
	assert_bool(sim.buy_slot(0)).is_false()
	assert_bool(sim.reroll()).is_false()

func test_same_pieces_merge_into_next_level() -> void:
	var sim := Sim.new(1)
	sim.bottles[0] = ["fire", "", "", ""]
	sim.inventory = ["fire", "split", "split"]
	sim.move(["inv", 0], ["slot", 0, 0])
	assert_str(sim.bottles[0][0]).is_equal("fire+")
	assert_bool(sim.merge_inventory(0, 1)).is_true()
	assert_array(sim.inventory).contains_exactly(["split+"])
	assert_float(sim.plans[0].payloads[0].power).is_equal(1.6)

func test_leveled_ingredient_hits_harder() -> void:
	var sim := _fight(["fire+", "", "", ""], [Vector2(600, 400)], 1000.0)
	sim.enemies[0].max_hp = 1000.0
	_throw(sim, Vector2(600, 400), 25)
	assert_float(sim.enemies[0].hp).is_less(1000.0 - 12.0 * 1.6 + 0.01)

func test_line_bursts_three_times_along_throw() -> void:
	var sim := _fight(["line", "fire", ""], [Vector2(600, 400), Vector2(710, 400), Vector2(821, 400)], 10.0)
	_throw(sim, Vector2(600, 400), 20)
	assert_int(sim.best_chain).is_equal(3)

func test_self_bursts_at_my_feet() -> void:
	var sim := _fight(["self", "fire", ""], [Vector2(240, 400), Vector2(900, 400)], 10.0)
	_throw(sim, Vector2(900, 400), 20)
	assert_int(sim.enemies.size()).is_equal(1)
	assert_float(sim.enemies[0].pos.x).is_equal(900.0)

func test_opener_doubles_damage_on_full_health() -> void:
	var sim := _fight(["opener", "bolt", ""], [Vector2(600, 400)], 100.0)
	sim.enemies[0].frozen_t = 0.0
	sim.enemies[0].max_hp = 100.0
	_throw(sim, Vector2(600, 400), 1)
	sim.enemies[0].pos = Vector2(600, 400)
	for i in 20:
		sim.enemies[0].pos = Vector2(600, 400)
		sim.step({})
	assert_float(sim.enemies[0].hp).is_equal(80.0)

func test_bigger_bottle_costs_more_mana_and_throws_less_often() -> void:
	var counts: Array = []
	for bottle in [["fire", "", "", ""], ["split", "strong", "twice", "fire"]]:
		var sim := _fight(bottle, [Vector2(600, 400)], 100000.0)
		var thrown := 0
		for i in 600:
			sim.step({})
			for f in sim.fx:
				if f.t == "throw":
					thrown += 1
			sim.fx.clear()
		counts.append(thrown)
	assert_bool(counts[0] > counts[1] * 1.5).is_true()

func test_orb_refills_mana_of_both_bottles() -> void:
	var sim := _fight(["fire", "", "", ""], [Vector2(1500, 700)], 100000.0)
	sim.mana = [10.0, 10.0]
	sim.orbs.append({"pos": sim.player.pos, "life": 5.0})
	sim.step({})
	assert_array(sim.orbs).is_empty()
	assert_float(sim.mana[1]).is_greater(10.0 + Sim.ORB_MANA)
	assert_int(sim.essence).is_equal(1)
