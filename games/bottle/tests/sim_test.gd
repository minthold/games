extends GdUnitTestSuite

const FAR := Vector2(1570, 770)

## 왼손 병에 bottle을 꽂고, spots에 얼어붙은 버섯을 세운 싸움. 방이 끝나지 않게 닿지 않는 곳에 과녁 하나를 둔다.
func _fight(bottle: Array, spots: Array, hp: float = 14.0, type: String = "round") -> Sim:
	var sim := Sim.new(7)
	sim.hands[0] = sim._new_hand(type, bottle)
	sim.hands[1] = sim._new_hand("round")
	sim._reparse()
	sim.mana = [sim.cap(0), sim.cap(1)]
	sim.state = "fight"
	sim.room_kind = "fight"
	sim.wave = Sim.WAVES - 1
	sim.player.pos = Vector2(200, 400)
	for s in spots:
		sim._spawn("shroom", s)
	for e in sim.enemies:
		e.spawn_t = 0.0
		e.hp = hp
		e.max_hp = hp
		e.frozen_t = 99.0  # 제자리에 세워 둔다
	var anchor := sim._spawn("shroom", FAR)
	anchor.spawn_t = 0.0
	anchor.hp = 1e9
	anchor.frozen_t = 1e9
	return sim

func _left(sim: Sim) -> Array:
	return sim.enemies.filter(func(e): return e.hp < 1e8)

## 한 번만 던지게 한 뒤(던진 병은 비운다) ticks만큼 흘려보낸다.
func _throw(sim: Sim, ticks: int = 40) -> void:
	sim.step({})
	assert_int(sim.thrown.size()).is_greater(0)
	for i in sim.hands[0].slots.size():
		sim.hands[0].slots[i] = ""
	sim._reparse()
	for i in ticks:
		sim.step({})

func test_same_seed_same_result() -> void:
	var out: Array = []
	for run in 2:
		var sim := Sim.new(42)
		sim.start()
		for i in 400:
			sim.step({"move": Vector2(1, 0) if i % 60 < 30 else Vector2(0, 1), "dash": i % 50 == 0})
		out.append([sim.player.pos, sim.enemies.size(), sim.essence, sim.player.hp, sim.kills])
	assert_that(out[0]).is_equal(out[1])

func test_order_changes_result_split() -> void:
	var spots := [Vector2(590, 400), Vector2(565, 563), Vector2(565, 237)]
	# [셋으로][불씨풀]: 세 갈래가 세 마리를 모두 맞힌다.
	var a := _fight(["split", "fire"], spots)
	_throw(a, 120)
	assert_int(_left(a).size()).is_equal(0)
	# [불씨풀][셋으로]: 손질이 붙을 재료가 없어 가운데 한 마리만 맞는다.
	var b := _fight(["fire", "split"], spots)
	_throw(b, 120)
	assert_int(_left(b).size()).is_equal(2)

func test_on_kill_cap_fires_at_death_spot() -> void:
	var sim := _fight(["strong", "fire", "on_kill", "bolt"], [Vector2(600, 400), Vector2(760, 400)], 30.0)
	_throw(sim, 40)
	assert_int(_left(sim).size()).is_equal(1)
	assert_float(_left(sim)[0].hp).is_less(30.0)

func test_bolt_shatters_frozen_for_double_damage() -> void:
	var sim := _fight(["bolt"], [Vector2(600, 400)], 100.0)
	_throw(sim)
	assert_float(_left(sim)[0].hp).is_equal(80.0)
	assert_float(_left(sim)[0].frozen_t).is_equal(0.0)

func test_chain_counts_kills_of_one_throw() -> void:
	var sim := _fight(["big", "strong", "fire"], [Vector2(600, 400), Vector2(640, 400), Vector2(600, 440)], 10.0)
	_throw(sim)
	assert_int(sim.best_chain).is_equal(3)
	assert_int(sim.orbs.size()).is_equal(3)

func test_move_swaps_slot_and_inventory() -> void:
	var sim := Sim.new(1)
	sim.move(["inv", 0], ["slot", 0, 0])
	assert_array(sim.hands[0].slots).contains_exactly(["split", "", "", ""])
	assert_bool(sim.inventory.has("fire")).is_true()
	sim.move(["slot", 0, 0], ["slot", 1, 0])
	assert_array(sim.hands[0].slots).contains_exactly(["frost", "", "", ""])
	assert_array(sim.hands[1].slots).contains_exactly(["split", "", "", ""])

func test_same_pieces_merge_into_next_level() -> void:
	var sim := Sim.new(1)
	sim.inventory = ["fire", "split", "split"]
	sim.move(["inv", 0], ["slot", 0, 0])
	assert_str(sim.hands[0].slots[0]).is_equal("fire+")
	assert_bool(sim.merge_inventory(0, 1)).is_true()
	assert_array(sim.inventory).contains_exactly(["split+"])
	assert_float(sim.plans[0].payloads[0].power).is_equal(1.6)

func test_leveled_ingredient_hits_harder() -> void:
	var sim := _fight(["fire+"], [Vector2(600, 400)], 1000.0)
	_throw(sim, 25)
	assert_float(_left(sim)[0].hp).is_less(1000.0 - 12.0 * 1.6 + 0.01)

func test_line_bursts_three_times_along_throw() -> void:
	var sim := _fight(["line", "fire"], [Vector2(600, 400), Vector2(710, 400), Vector2(821, 400)], 10.0)
	_throw(sim, 20)
	assert_int(sim.best_chain).is_equal(3)

func test_self_bursts_at_my_feet() -> void:
	var sim := _fight(["self", "fire"], [Vector2(240, 400), Vector2(900, 400)], 10.0)
	_throw(sim, 20)
	assert_int(_left(sim).size()).is_equal(1)
	assert_float(_left(sim)[0].pos.x).is_equal(900.0)

func test_opener_doubles_damage_on_full_health() -> void:
	var sim := _fight(["opener", "bolt"], [Vector2(600, 400)], 100.0)
	sim.enemies[0].frozen_t = 0.0
	sim.enemies[0].speed = 0.0
	_throw(sim, 20)
	assert_float(_left(sim)[0].hp).is_equal(80.0)

func test_delay_cap_bursts_two_seconds_later_and_harder() -> void:
	var sim := _fight(["glue", "delay", "thorn"], [Vector2(600, 400)], 1000.0)
	_throw(sim, 30)
	assert_float(_left(sim)[0].hp).is_equal(998.0)
	for i in 60:
		sim.step({})
	assert_float(_left(sim)[0].hp).is_equal_approx(998.0 - 34.0 * 1.8, 0.01)

func test_poison_stacks_and_spreads_when_the_poisoned_die() -> void:
	var sim := _fight(["poison"], [Vector2(600, 400), Vector2(720, 400)], 6.0)
	sim.enemies[1].hp = 500.0
	sim.enemies[1].max_hp = 500.0
	sim.enemies[1].pos = Vector2(735, 400)  # 독병 범위 밖, 번지는 범위 안
	_throw(sim, 60)
	assert_int(_left(sim).size()).is_equal(1)
	assert_float(_left(sim)[0].hp).is_less(500.0)

func test_armor_shrugs_small_hits_but_thorn_pierces() -> void:
	var a := _fight(["frost"], [Vector2(600, 400)], 100.0)
	a.enemies[0].armor = 6.0
	_throw(a, 20)
	assert_float(_left(a)[0].hp).is_equal_approx(100.0 - 6.0 * 0.2, 0.01)
	var b := _fight(["thorn"], [Vector2(600, 400)], 100.0)
	b.enemies[0].armor = 6.0
	_throw(b, 20)
	assert_float(_left(b)[0].hp).is_equal(66.0)

func test_spore_splits_into_two_small_shrooms() -> void:
	var sim := _fight(["thorn"], [], 10.0)
	var e := sim._spawn("spore", Vector2(600, 400))
	e.spawn_t = 0.0
	e.hp = 5.0
	e.frozen_t = 99.0
	_throw(sim, 25)
	assert_int(_left(sim).size()).is_equal(2)
	assert_str(_left(sim)[0].kind).is_equal("shroom")

func test_orb_gives_essence_and_refills_both_bottles() -> void:
	var sim := _fight(["fire"], [], 10.0)
	sim.mana = [10.0, 10.0]
	sim.orbs.append({"pos": sim.player.pos, "life": 5.0, "worth": 3.0})
	sim.step({})
	assert_array(sim.orbs).is_empty()
	assert_float(sim.mana[1]).is_greater(10.0 + Sim.ORB_MANA)
	assert_int(sim.essence).is_equal(3)

# --- 병 모양 ---

func _count_throws(sim: Sim, ticks: int) -> int:
	var n := 0
	for i in ticks:
		sim.step({})
		for f in sim.fx:
			if f.t == "throw":
				n += 1
		sim.fx.clear()
	return n

func test_heavier_bottle_throws_less_often() -> void:
	var light := _count_throws(_fight(["fire"], [Vector2(600, 400)], 1e6), 600)
	var heavy := _count_throws(_fight(["split", "strong", "twice", "fire"], [Vector2(600, 400)], 1e6), 600)
	assert_bool(light > heavy * 1.5).is_true()

func test_bottle_bigger_than_its_mana_tank_never_throws() -> void:
	var sim := _fight(["fire", "on_burst", "fire", "bolt", "bolt"], [Vector2(600, 400)], 1e6, "vial")
	sim.hands[0].slots = ["strong", "strong", "fire", "on_burst", "strong", "bolt", "bolt"]
	sim._reparse()
	assert_bool(sim.too_heavy(0)).is_true()
	assert_int(_count_throws(sim, 300)).is_equal(0)

func test_vial_throws_faster_than_jug() -> void:
	var vial := _count_throws(_fight(["fire"], [Vector2(600, 400)], 1e6, "vial"), 300)
	var jug := _count_throws(_fight(["fire"], [Vector2(600, 400)], 1e6, "jug"), 300)
	assert_bool(vial > jug * 2).is_true()

func test_gourd_first_slot_is_free_and_crystal_halves_after_cap() -> void:
	var sim := Sim.new(1)
	sim.hands[0] = sim._new_hand("gourd", ["strong", "fire"])
	sim.hands[1] = sim._new_hand("crystal", ["fire", "on_burst", "bolt"])
	sim._reparse()
	assert_int(sim.cost(0)).is_equal(12)
	assert_int(sim.cost(1)).is_equal(12 + (4 + 14) / 2)

func test_twin_throws_at_two_enemies() -> void:
	var sim := _fight(["fire"], [Vector2(600, 400), Vector2(300, 700)], 1e6, "twin")
	sim.step({})
	assert_int(sim.thrown.size()).is_equal(2)

func test_swapping_flask_keeps_pieces_and_spills_extra_into_pocket() -> void:
	var sim := Sim.new(1)
	sim.hands[0].slots = ["split", "fire", "on_burst", "bolt"]
	sim.inventory = []
	sim.swap_flask(0, "vial")
	assert_array(sim.hands[0].slots).contains_exactly(["split", "fire", "on_burst"])
	assert_array(sim.inventory).contains_exactly(["bolt"])

# --- 유물 ---

func test_glass_cannon_trades_health_for_damage() -> void:
	var sim := _fight(["thorn"], [Vector2(600, 400)], 1000.0)
	sim._add_relic("glass_cannon")
	assert_int(sim.player.max_hp).is_equal(4)
	_throw(sim, 20)
	assert_float(_left(sim)[0].hp).is_equal_approx(1000.0 - 34.0 * 1.35, 0.01)

func test_conductor_adds_two_more_arcs() -> void:
	var spots: Array = []
	for i in 6:
		spots.append(Vector2(600 + i * 150, 400))
	var sim := _fight(["bolt"], spots, 1000.0)
	sim.relics.append("conductor")
	_throw(sim, 20)
	assert_int(_left(sim).filter(func(e): return e.hp < 1000.0).size()).is_equal(6)

func test_dash_bomb_bursts_left_bottle_where_dash_ends() -> void:
	var sim := _fight(["fire"], [Vector2(200 + 900.0 * 0.2, 400)], 1000.0)
	sim.relics.append("dash_bomb")
	sim.mana = [0.0, 0.0]
	sim.hands[0].regen_up = -5
	for i in 12:
		sim.step({"move": Vector2.RIGHT, "dash": i == 0})
	assert_float(_left(sim)[0].hp).is_less(1000.0)

# --- 방 진행 ---

func test_next_wave_comes_without_stopping() -> void:
	var sim := Sim.new(3)
	sim.start()
	assert_str(sim.state).is_equal("fight")
	for e in sim.enemies:
		e.hp = 0.0
	sim.step({})
	assert_str(sim.state).is_equal("fight")
	assert_int(sim.wave).is_equal(1)
	assert_bool(sim.enemies.size() > 0).is_true()

func _clear_room(sim: Sim) -> void:
	for guard in 10:
		if sim.state != "fight":
			return
		for e in sim.enemies:
			e.hp = 0.0
		sim.step({})

func test_cleared_room_offers_reward_then_two_doors() -> void:
	var sim := Sim.new(3)
	sim.start()
	_clear_room(sim)
	assert_str(sim.state).is_equal("reward")
	assert_str(sim.reward.kind).is_equal("piece")
	assert_int(sim.reward.options.size()).is_equal(3)
	var had: int = sim.inventory.size()
	assert_bool(sim.take_reward(1)).is_true()
	assert_int(sim.inventory.size()).is_equal(had + 1)
	assert_str(sim.state).is_equal("map")
	assert_int(sim.doors.size()).is_equal(2)
	assert_bool(["fight", "elite"].has(sim.doors[0].kind)).is_true()

func test_zone_ends_with_shop_or_rest_then_boss() -> void:
	var sim := Sim.new(5)
	sim.start()
	var seen: Array = []
	for guard in 40:
		match sim.state:
			"fight":
				if sim.room_kind == "boss":
					break
				_clear_room(sim)
			"reward":
				sim.skip_reward()
			"map":
				seen.append(sim.doors.map(func(d): return d.kind))
				sim.choose_door(0)
			"shop":
				sim.leave_shop()
			"rest":
				sim.rest(0)
	assert_array(seen[2]).contains_exactly(["shop", "rest"])
	assert_array(seen[3]).contains_exactly(["boss"])
	assert_str(sim.room_kind).is_equal("boss")
	assert_bool(sim.enemies[0].boss).is_true()

func test_shop_sells_pieces_relic_flask_and_upgrades() -> void:
	var sim := Sim.new(1)
	sim._enter({"kind": "shop"})
	assert_str(sim.state).is_equal("shop")
	assert_array(sim.shop.map(func(it): return it.type)).contains_exactly(["piece", "piece", "piece", "piece", "relic", "flask", "heal"])
	sim.essence = 500
	var had: int = sim.inventory.size()
	assert_bool(sim.buy(0)).is_true()
	assert_bool(sim.buy(0)).is_false()
	assert_int(sim.inventory.size()).is_equal(had + 1)
	assert_int(sim.essence).is_equal(500 - sim.shop[0].price)
	assert_bool(sim.buy(4)).is_true()
	assert_int(sim.relics.size()).is_equal(1)
	assert_bool(sim.buy(5)).is_false()  # 병은 어느 손과 바꿀지 정해야 한다
	assert_bool(sim.buy(5, 1)).is_true()
	assert_str(sim.hands[1].type).is_equal(sim.shop[5].id)
	var n: int = sim.hands[0].slots.size()
	assert_bool(sim.buy_slot(0)).is_true()
	assert_bool(sim.buy_slot(0)).is_true()
	assert_bool(sim.buy_slot(0)).is_false()
	assert_int(sim.hands[0].slots.size()).is_equal(n + 2)
	var before := sim.regen(0)
	assert_bool(sim.buy_regen(0)).is_true()
	assert_float(sim.regen(0)).is_equal(before + Sim.REGEN_STEP)
	sim.leave_shop()
	assert_str(sim.state).is_equal("map")

func test_cannot_buy_without_essence() -> void:
	var sim := Sim.new(1)
	sim._enter({"kind": "shop"})
	sim.essence = 0
	assert_bool(sim.buy(0)).is_false()
	assert_bool(sim.buy_slot(0)).is_false()
	assert_bool(sim.reroll()).is_false()

func test_rest_heals_or_raises_max_health() -> void:
	var sim := Sim.new(1)
	sim.player.hp = 2
	sim._enter({"kind": "rest"})
	sim.rest(0)
	assert_int(sim.player.hp).is_equal(5)
	sim._enter({"kind": "rest"})
	sim.rest(1)
	assert_int(sim.player.max_hp).is_equal(7)

func test_boss_slam_hurts_only_inside_the_circle() -> void:
	var sim := Sim.new(1)
	sim._enter({"kind": "boss"})
	sim.enemies[0].spawn_t = 0.0
	sim.enemies[0].cd = 0.0
	sim.enemies[0].pos = Vector2(100, 100)
	sim.player.pos = Vector2(1200, 600)
	sim.hands[0].slots = ["", "", "", ""]
	sim.hands[1].slots = ["", "", "", ""]
	sim._reparse()
	sim.step({})
	assert_int(sim.hazards.size()).is_equal(1)
	for i in 40:
		sim.step({})
	assert_int(sim.player.hp).is_equal(4)
	assert_float(sim.enemies[0].pos.x).is_equal(1200.0)

func test_killing_last_boss_wins() -> void:
	var sim := Sim.new(1)
	sim.zone = Content.ZONES.size() - 1
	sim._enter({"kind": "boss"})
	_clear_room(sim)
	assert_str(sim.state).is_equal("won")

func test_dusk_speeds_enemies_and_drains_health_when_room_drags_on() -> void:
	var sim := _fight([], [])
	sim.room_t = Sim.DUSK_AFTER - 1.0
	assert_float(sim.dusk()).is_equal(1.0)
	for i in int((1.0 + Sim.DUSK_HURT) / Sim.TICK) + 2:
		sim.step({})
	assert_int(sim.player.hp).is_equal(5)
	assert_float(sim.dusk()).is_greater(1.0)

func test_piece_reward_always_has_an_ingredient_while_i_have_few() -> void:
	for seed_value in 20:
		var sim := Sim.new(seed_value)
		var opts: Array = sim._piece_options(3)
		assert_bool(opts.any(func(id): return Pieces.DATA[id].kind == Pieces.ING)).is_true()

func test_herb_makes_bottles_stronger_for_a_while() -> void:
	var sim := Sim.new(1)
	sim.start()
	sim.herbs = [{"pos": sim.player.pos}]
	sim.step({})
	assert_array(sim.herbs).is_empty()
	assert_float(sim._ctx(0, 1).mult).is_equal(Sim.HERB_POWER)
	for i in int(Sim.HERB_TIME / Sim.TICK) + 2:
		sim.herb_t = max(0.0, sim.herb_t - Sim.TICK)
	assert_float(sim._ctx(0, 1).mult).is_equal(1.0)
