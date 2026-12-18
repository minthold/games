extends GdUnitTestSuite


func _run(sim: Sim, ticks: int, move := Vector2.ZERO) -> void:
	for i in ticks:
		if sim.pending_levelups > 0:
			sim.choose(0)
		sim.step(move)


func test_same_seed_same_run() -> void:
	var a := Sim.new(11)
	var b := Sim.new(11)
	_run(a, 900, Vector2(0.3, 1))
	_run(b, 900, Vector2(0.3, 1))
	assert_int(a.kills).is_equal(b.kills)
	assert_int(a.enemies.count).is_equal(b.enemies.count)
	assert_float(a.hp).is_equal(b.hp)
	assert_int(a.level).is_equal(b.level)


func test_regions_cover_island() -> void:
	var island := Island.new(4)
	for c in island.land_cells():
		assert_int(island.region[c.y * Island.N + c.x]).is_between(0, Island.REGIONS - 1)
	for r in Island.REGIONS:
		assert_bool(island.region_cells[r].is_empty()).is_false()
		assert_bool(island.region_adj[r].is_empty()).is_false()


func test_starts_with_spirit_power_and_totem() -> void:
	var sim := Sim.new(1)
	assert_int(sim.powers.size()).is_equal(1)
	assert_str(String(sim.powers[0].id)).is_equal("bolt_chain")
	assert_int(sim.totems.size()).is_equal(1)
	assert_int(sim.elements[Powers.El.AIR]).is_equal(1)


func test_kills_drop_orbs_and_level_up_pauses() -> void:
	var sim := Sim.new(2)
	for i in 1800:
		sim.step(Vector2.ZERO)
		if sim.pending_levelups > 0:
			break
	assert_int(sim.kills).is_greater(0)
	assert_int(sim.pending_levelups).is_greater(0)
	assert_int(sim.choices.size()).is_equal(3)
	var t := sim.t
	sim.step(Vector2.ZERO)
	assert_float(sim.t).is_equal(t)
	sim.choose(0)
	assert_int(sim.level).is_greater(1)


func test_invasion_cards_shift() -> void:
	var sim := Sim.new(3)
	var first := sim.card_explore
	sim.t = Sim.FIRST_CYCLE
	sim._invade()
	assert_int(sim.card_build).is_equal(first)
	assert_int(sim.card_ravage).is_equal(-1)
	var second := sim.card_explore
	sim._invade()
	assert_int(sim.card_ravage).is_equal(first)
	assert_int(sim.card_build).is_equal(second)


func test_explorers_found_tents_outside_totems() -> void:
	var sim := Sim.new(5)
	var land := sim.island.region_land[0]
	var at: Vector2 = sim.island.region_center[0]
	if at.distance_to(sim.totems[0]) < Sim.TOTEM_R:
		at = sim.island.region_center[1]
	sim._found(at)
	assert_int(sim.settlements.size()).is_equal(1)
	sim._found(at + Vector2(1, 0))
	assert_int(sim.settlements.size()).is_equal(1)
	sim._found(sim.totems[0])
	assert_int(sim.settlements.size()).is_equal(1)
	sim._build(sim.island.region_land[sim.settlements[0].region])
	assert_int(sim.settlements[0].stage).is_equal(1)
	assert_float(sim.settlements[0].hp).is_equal(Sim.STAGE_HP[1])
	assert_int(land).is_between(0, 3)


func test_ravage_blights_and_cascades() -> void:
	var sim := Sim.new(6)
	var r := 2
	var land := sim.island.region_land[r]
	sim.settlements.append({id = 99, pos = sim.island.region_center[r], stage = 1, hp = 100.0, region = r, spawn = 9.0, hit = 0.0})
	sim._ravage(land)
	assert_int(sim.region_blight[r]).is_equal(1)
	assert_int(sim.island_hp).is_equal(Sim.ISLAND_HP - 1)
	sim._ravage(land)
	assert_int(sim.region_blight[r]).is_equal(2)
	assert_int(sim.island_hp).is_less_equal(Sim.ISLAND_HP - 3)


func test_razing_gives_fear_and_fear_stage_three_wins() -> void:
	var sim := Sim.new(7)
	sim.settlements.append({id = 99, pos = Vector2(5, 5), stage = 2, hp = 0.0, region = 0, spawn = 9.0, hit = 0.0})
	sim._sweep()
	assert_int(sim.razed).is_equal(1)
	assert_float(sim.fear).is_equal_approx(Sim.STAGE_FEAR[2], 0.01)
	sim.fear = Sim.FEAR_PER_STAGE * 3
	sim._check_fear()
	sim._check_end()
	assert_int(sim.fear_stage).is_equal(3)
	assert_str(String(sim.result)).is_equal("fear")


func test_innate_tier_follows_elements() -> void:
	var sim := Sim.new(8)
	assert_int(sim.innate_tier).is_equal(0)
	sim._add_power(&"storm_herald")
	assert_int(sim.innate_tier).is_equal(1)
	sim._add_power(&"roof_breaker")
	assert_int(sim.innate_tier).is_equal(2)
	sim.bonus_el[Powers.El.FIRE] += 1
	sim._add_power(&"gale")
	assert_int(sim.innate_tier).is_equal(3)


func test_island_death_ends_run() -> void:
	var sim := Sim.new(9)
	sim.island_hp = 0
	sim.step(Vector2.ZERO)
	assert_str(String(sim.result)).is_equal("blight")
	assert_bool(sim.paused()).is_true()


func test_boss_lands_on_schedule_and_drops_fear() -> void:
	var sim := Sim.new(3)
	sim.t = Sim.BOSS_TIMES[0] - Sim.TICK * 0.5
	sim.step(Vector2.ZERO)
	var landed := sim.take_events().filter(func(e: Dictionary) -> bool: return e.type == &"boss")
	assert_int(landed.size()).is_equal(1)
	assert_int(sim.boss_n).is_equal(1)
	assert_float(sim.boss_hp()).is_equal(sim.boss_max)
	var fear0 := sim.fear
	for i in sim.enemies.count:
		if sim.enemies.kind[i] == EnemySim.Kind.BOSS:
			sim.enemies.damage(i, 1e9)
	sim.step(Vector2.ZERO)
	var evs := sim.take_events()
	assert_bool(evs.any(func(e: Dictionary) -> bool: return e.type == &"boss_down")).is_true()
	assert_bool(evs.any(func(e: Dictionary) -> bool: return e.type == &"deaths")).is_true()
	assert_float(sim.boss_hp()).is_equal(0.0)
	assert_float(sim.fear).is_greater(fear0 + 5.0)


func test_every_spirit_runs_with_its_own_kit() -> void:
	for id: StringName in Powers.SPIRIT_ORDER:
		var sim := Sim.new(5, id)
		var sp: Dictionary = Powers.SPIRITS[id]
		assert_str(String(sim.powers[0].id)).is_equal(String(sp.start))
		assert_float(sim.max_hp).is_equal(sp.hp)
		_run(sim, 900, Vector2(1, 0.4))
		assert_int(sim.kills).is_greater(0)
		for c in sim.choices:
			if c.type == &"power":
				var owner: StringName = Powers.DEFS[c.id].spirit
				assert_bool(owner == &"" or owner == id).is_true()
			if c.type == &"element":
				assert_bool(sp.els.has(c.el)).is_true()


func test_earth_innate_adds_max_hp_once() -> void:
	var sim := Sim.new(1, &"earth")
	sim.bonus_el[Powers.El.EARTH] += 1
	sim._recount_elements()
	assert_int(sim.innate_tier).is_equal(1)
	assert_float(sim.max_hp).is_equal(210.0)
	sim._recount_elements()
	assert_float(sim.max_hp).is_equal(210.0)


func test_river_wave_cleanses_totem_region() -> void:
	var sim := Sim.new(2, &"river")
	sim.bonus_el[Powers.El.SUN] += 2
	sim.bonus_el[Powers.El.WATER] += 3
	sim.bonus_el[Powers.El.PLANT] += 1
	sim._recount_elements()
	assert_int(sim.innate_tier).is_equal(3)
	var r := sim.island.region_at(sim.totems[0])
	sim.region_blight[r] = 2
	sim._innate_cd = 0.0
	sim.step(Vector2.ZERO)
	assert_int(sim.region_blight[r]).is_equal(1)
	assert_bool(sim.take_events().any(func(e: Dictionary) -> bool: return e.type == &"cleanse")).is_true()


func test_shade_gains_more_fear() -> void:
	var a := Sim.new(3, &"bolt")
	var b := Sim.new(3, &"shade")
	for sim in [a, b]:
		sim.enemies.spawn(EnemySim.Kind.SOLDIER, sim.pos + Vector2(1, 0))
		sim.enemies.damage(sim.enemies.count - 1, 1e9)
		sim._sweep()
	assert_float(b.fear).is_greater(a.fear)


func test_score_adds_up_and_rewards_win() -> void:
	var sim := Sim.new(4)
	_run(sim, 300)
	var lost := sim.score()
	var sum := 0
	for p in sim.score_parts():
		sum += p[2]
	assert_int(lost).is_equal(sum)
	sim.result = &"survive"
	assert_int(sim.score()).is_equal(lost + 2000)


func test_villages_start_and_fight() -> void:
	var sim := Sim.new(3)
	assert_int(sim.villages.size()).is_between(3, 4)
	var v: Dictionary = sim.villages[0]
	assert_int(v.people).is_between(2, 4)
	var e := sim.enemies.spawn(EnemySim.Kind.SOLDIER, v.pos + Vector2(1, 0))
	var before := sim.enemies.hp[e]
	v.cd = 0.0
	sim._villagers_fight()
	assert_float(sim.enemies.hp[e]).is_less(before)


func test_ravage_strikes_down_islanders() -> void:
	var sim := Sim.new(3)
	var v: Dictionary = sim.villages[0]
	var land: int = sim.island.region_land[v.region]
	sim.settlements.append({id = 99, pos = v.pos + Vector2(6, 0), stage = 2, hp = 260.0, region = v.region, spawn = 99.0, hit = 0.0})
	var n: int = v.people
	sim._ravage(land)
	assert_int(v.people).is_equal(n - 1)


func test_fear_cards_between_stages() -> void:
	var sim := Sim.new(5)
	sim.fear = Sim.FEAR_PER_CARD + 0.1
	sim._check_fear()
	assert_int(sim.cards_played).is_equal(1)
	assert_int(sim.fear_stage).is_equal(0)
	sim.fear = Sim.FEAR_PER_STAGE + 0.1
	sim._check_fear()
	assert_int(sim.cards_played).is_equal(2)
	assert_int(sim.fear_stage).is_equal(1)


func test_halt_card_cancels_next_build() -> void:
	var sim := Sim.new(5)
	var s := {id = 99, pos = sim.island.region_center[0], stage = 0, hp = 40.0, region = 0, spawn = 99.0, hit = 0.0}
	sim.settlements.append(s)
	sim._play_fear_card(&"halt")
	sim.card_build = sim.island.region_land[0]
	sim._invade()
	assert_int(s.stage).is_equal(0)
	assert_int(sim.skip_build).is_equal(0)


func test_two_totems_make_sacred_site() -> void:
	var sim := Sim.new(1)
	var r := sim.island.region_at(sim.pos)
	assert_int(sim.sacred[r]).is_equal(0)
	sim.totems.append(sim.pos)
	sim._recount_sacred()
	assert_int(sim.sacred[r]).is_equal(1)
	assert_bool(sim.in_sacred()).is_true()


func test_river_wetland_totem_is_sacred() -> void:
	for seed_value in range(1, 8):
		var sim := Sim.new(seed_value, &"river")
		for r in Island.REGIONS:
			if sim.island.region_land[r] == 1:
				var c: Vector2i = sim.island.region_cells[r][0]
				sim.totems = PackedVector2Array([Island.center_of(c)])
				sim._recount_sacred()
				assert_int(sim.sacred[r]).is_equal(1)
				return
	fail("습지 지역이 없음")


func test_spirit_fusion_consumes_both() -> void:
	var sim := Sim.new(1)
	sim._add_power(&"storm_herald")
	for p in sim.powers:
		p.lv = Powers.MAX_LEVEL
	var found := false
	for k in 30:
		sim._roll_choices()
		for i in sim.choices.size():
			if sim.choices[i].type == &"fuse":
				sim.pending_levelups = 1
				sim.choose(i)
				found = true
				break
		if found:
			break
	assert_bool(found).is_true()
	assert_int(sim.power_level(&"sky_wrath")).is_equal(1)
	assert_int(sim.power_level(&"bolt_chain")).is_equal(0)
	assert_int(sim.power_level(&"storm_herald")).is_equal(0)
	assert_int(sim.fused).is_equal(1)


func test_power_data_is_complete() -> void:
	var need := {
		&"chain": [], &"burst": [], &"heal": [], &"aura": [], &"strike": [&"range"],
		&"bolt": [&"pierce", &"speed"], &"zone": [&"life", &"range"], &"pulse": [&"root"], &"orbit": [&"dist", &"spin"],
		&"beam": [&"range"], &"nova": [&"pierce", &"speed"],
	}
	for id: StringName in Powers.DEFS:
		var d: Dictionary = Powers.DEFS[id]
		assert_bool(need.has(d.shape)).override_failure_message("%s shape" % id).is_true()
		for k: StringName in [&"name", &"spirit", &"el", &"cd", &"dmg", &"r", &"n", &"n_lv", &"desc"] + Array(need[d.shape]):
			assert_bool(d.has(k)).override_failure_message("%s.%s" % [id, k]).is_true()
		assert_str(Powers.describe(id, Powers.MAX_LEVEL)).is_not_empty()
	var into := {}
	for fu: Dictionary in Powers.FUSIONS:
		assert_bool(Powers.DEFS[fu.to].get("evo", false)).is_true()
		assert_bool(Powers.DEFS[fu.a].get("evo", false)).is_false()
		assert_bool(Powers.DEFS[fu.b].get("evo", false)).is_false()
		into[fu.to] = true
	assert_int(into.size()).is_equal(Powers.FUSIONS.size())


func test_common_evolution_runs() -> void:
	var sim := Sim.new(2, &"earth")
	sim._add_power(&"vine_lash")
	sim._add_power(&"beast_charge")
	for p in sim.powers:
		if p.id in [&"vine_lash", &"beast_charge"]:
			p.lv = Powers.MAX_LEVEL
	var found := false
	for k in 40:
		sim._roll_choices()
		for i in sim.choices.size():
			if sim.choices[i].type == &"fuse" and sim.choices[i].id == &"jungle_hunt":
				sim.pending_levelups = 1
				sim.choose(i)
				found = true
				break
		if found:
			break
	assert_bool(found).is_true()
	_run(sim, 300)
	assert_int(sim.power_level(&"jungle_hunt")).is_equal(1)


func test_relic_offer_replaces_cards() -> void:
	var sim := Sim.new(3)
	sim._offer_relic()
	assert_int(sim.pending_levelups).is_equal(1)
	assert_int(sim.choices.size()).is_equal(3)
	for c in sim.choices:
		assert_str(String(c.type)).is_equal("relic")
	var id: StringName = sim.choices[0].id
	sim.choose(0)
	assert_bool(sim.relics.has(id)).is_true()
	assert_int(sim.relic_offers).is_equal(0)
	assert_int(sim.pending_levelups).is_equal(0)


func test_relic_effects_apply() -> void:
	var sim := Sim.new(3)
	sim._take_relic(&"twin_totem")
	assert_int(sim.max_totems).is_equal(Sim.MAX_TOTEMS + 2)
	assert_int(sim.totems.size()).is_equal(2)
	sim._take_relic(&"prism")
	for e: int in sim.spirit.els:
		assert_int(sim.bonus_el[e]).is_equal(1)
	sim._take_relic(&"star_seed")
	sim._gain(4)
	assert_int(sim.xp).is_equal(5)


func test_innate_gap_counts_card_elements() -> void:
	var sim := Sim.new(1)
	var gap := sim.innate_gap()
	assert_bool(gap.is_empty()).is_false()
	assert_bool(gap.missing.is_empty()).is_false()
	var add: Array = []
	for e: int in gap.missing:
		for k in gap.missing[e]:
			add.append(e)
	assert_bool(sim.innate_gap(add).missing.is_empty()).is_true()


func test_practice_island_is_short_and_gentle() -> void:
	var easy := Sim.new(4, &"bolt", 1500, true)
	var full := Sim.new(4)
	assert_float(easy.run_seconds).is_equal(Sim.PRACTICE_SECONDS)
	_run(easy, 1800)
	_run(full, 1800)
	assert_int(easy.enemies.count).is_less(full.enemies.count)
	easy.t = easy.run_seconds
	easy._check_end()
	assert_str(String(easy.result)).is_equal("survive")


func test_powers_aim_at_settlements() -> void:
	var sim := Sim.new(3)
	var at := sim.pos + Vector2(6, 0)
	var s := {id = 99, pos = at, stage = 1, hp = Sim.STAGE_HP[1], region = sim.island.region_at(at), spawn = 8.0, hit = 0.0}
	sim.settlements.append(s)
	sim._strike(&"stone_rain", 36.0, 2.0, 1, 12.0)
	assert_float(s.hp).is_less(Sim.STAGE_HP[1])
	var before: float = s.hp
	sim._chain(12.0, 7.0, 1)
	assert_float(s.hp).is_less(before)


func test_stat_rows_cover_powers_and_relics() -> void:
	for id: StringName in Powers.DEFS:
		assert_bool(Powers.stats(id, 2, 1).is_empty()).override_failure_message(String(id)).is_false()
	var up := Powers.stats(&"stone_rain", 2, 1)
	assert_str(String(up[0][1])).contains("→")
	for id: StringName in Powers.RELICS:
		assert_bool(Powers.fx_stats(Powers.RELICS[id].fx).is_empty()).override_failure_message(String(id)).is_false()
	for id: StringName in Powers.SPIRITS:
		assert_bool(Powers.SPIRITS[id].perks.is_empty()).is_false()


func test_dash_moves_fast_and_has_cooldown() -> void:
	var sim := Sim.new(3, &"river")
	var start := sim.pos
	sim.facing = Vector2.RIGHT
	assert_bool(sim.dash()).is_true()
	assert_bool(sim.dash()).is_false()
	for i in 6:
		sim.step(Vector2.ZERO)
	assert_float(sim.pos.distance_to(start)).is_greater(1.5)
	for i in int(Sim.DASH_CD / Sim.TICK):
		sim.step(Vector2.ZERO)
	assert_bool(sim.dash()).is_true()


func test_mods_change_power_shape() -> void:
	var sim := Sim.new(3)
	sim.powers.clear()
	sim._add_power(&"shade_blade")
	sim.powers[0].cd = 0.0
	var before := sim.proj_pos.size()
	sim._run_powers()
	var base := sim.proj_pos.size() - before
	var base_cd: float = sim.powers[0].cd
	sim.mod_lv[&"volley"] = 2
	sim.mod_lv[&"haste"] = 1
	sim.powers[0].cd = 0.0
	before = sim.proj_pos.size()
	sim._run_powers()
	assert_int(sim.proj_pos.size() - before).is_equal(base + 2)
	assert_float(sim.powers[0].cd).is_less(base_cd)


func test_mod_cards_offered_and_applied() -> void:
	var sim := Sim.new(3)
	var seen := false
	for i in 40:
		sim._roll_choices()
		for j in sim.choices.size():
			if sim.choices[j].type == &"mod":
				sim.pending_levelups = 1
				var id: StringName = sim.choices[j].id
				sim.choose(j)
				assert_int(sim.mod(id)).is_equal(1)
				seen = true
				break
		if seen:
			break
	assert_bool(seen).is_true()


func test_elite_drops_chest_that_offers_relic() -> void:
	var sim := Sim.new(3)
	sim.t = Sim.ELITE_EVERY - 0.01
	sim.step(Vector2.ZERO)
	var e := -1
	for i in sim.enemies.count:
		if sim.enemies.kind[i] == EnemySim.Kind.ELITE:
			e = i
	assert_int(e).is_greater_equal(0)
	sim.enemies.hp[e] = 0.0
	sim.step(Vector2.ZERO)
	assert_int(sim.chests.size()).is_equal(1)
	sim.pos = sim.chests[0].pos
	sim.step(Vector2.ZERO)
	assert_int(sim.chests.size()).is_equal(0)
	assert_int(sim.pending_levelups).is_greater(0)
	assert_str(String(sim.choices[0].type)).is_equal("relic")


func test_boss_slam_hurts_unless_dashing() -> void:
	var sim := Sim.new(3)
	var before := sim.hp
	sim.hazards.append({at = sim.pos, r = Sim.SLAM_R, left = 0.01})
	sim.step(Vector2.ZERO)
	assert_float(sim.hp).is_less(before - 20.0)
	var sim2 := Sim.new(3)
	before = sim2.hp
	sim2.dash()
	sim2.hazards.append({at = sim2.pos, r = 50.0, left = 0.01})
	sim2.step(Vector2.ZERO)
	assert_float(sim2.hp).is_greater(before - 5.0)


func test_fear_cards_do_not_repeat_until_deck_empties() -> void:
	var sim := Sim.new(5)
	var seen := {}
	for i in Sim.FEAR_CARDS.size():
		sim._play_fear_card()
		seen[sim.events.back().id] = true
	assert_int(seen.size()).is_equal(Sim.FEAR_CARDS.size())


func test_fear_stage_keeps_spawns_and_gives_relic() -> void:
	var sim := Sim.new(5)
	sim.fear = Sim.FEAR_PER_STAGE + 0.1
	sim._check_fear()
	assert_int(sim.fear_stage).is_equal(1)
	assert_int(sim.pending_levelups).is_greater(0)
	assert_str(String(sim.choices[0].type)).is_equal("relic")


func test_orbs_merge_into_nearest_when_full() -> void:
	var sim := Sim.new(5)
	for i in Sim.ORB_CAP:
		sim.orb_pos.append(Vector2(i * 3.0 + 100.0, 100.0))
		sim.orb_val.append(1)
	sim._drop(Vector2(130.5, 100.0), 7)
	assert_int(sim.orb_pos.size()).is_equal(Sim.ORB_CAP)
	assert_int(sim.orb_val[10]).is_equal(8)
	assert_int(Sim.orb_tier(8)).is_equal(1)
	assert_int(Sim.orb_tier(60)).is_equal(3)


func test_bolt_dash_has_two_charges_and_charge_bursts() -> void:
	var sim := Sim.new(3, &"bolt")
	assert_bool(sim.dash()).is_true()
	assert_bool(sim.dash()).is_true()
	assert_bool(sim.dash()).is_false()
	sim.charge = 99.9
	sim.prev_pos = sim.pos - Vector2(0.1, 0)
	sim._run_style()
	assert_float(sim.charge).is_less(1.0)


func test_river_leaves_trail_that_hurts() -> void:
	var sim := Sim.new(3, &"river")
	for i in 20:
		sim.step(Vector2.RIGHT)
	assert_int(sim.trail.size()).is_greater(1)
	var at: Vector2 = sim.trail[0].at
	var e := sim.enemies.spawn(EnemySim.Kind.BRUTE, at)
	var hp0: float = sim.enemies.hp[e]
	for i in 16:
		sim._run_style()
		sim.tick_n += 1
	assert_float(sim.enemies.hp[e]).is_less(hp0)


func test_earth_stands_firm_and_slams() -> void:
	var sim := Sim.new(3, &"earth")
	for i in 60:
		sim.step(Vector2.ZERO)
	assert_float(sim.stand).is_greater(1.5)
	var e := sim.enemies.spawn(EnemySim.Kind.BRUTE, sim.pos + Vector2(1.0, 0))
	var start := sim.pos
	assert_bool(sim.dash()).is_true()
	assert_float(sim.enemies.pos[e].distance_to(sim.pos)).is_greater(2.5)
	sim.step(Vector2.ZERO)
	assert_float(sim.pos.distance_to(start)).is_less(0.01)


func test_shade_crits_rooted_and_veils() -> void:
	var sim := Sim.new(3, &"shade")
	var e := sim.enemies.spawn(EnemySim.Kind.BRUTE, sim.pos + Vector2(20, 0))
	sim.enemies.damage(e, 10.0)
	var after_plain: float = sim.enemies.hp[e]
	sim.enemies.root[e] = 1.0
	sim.enemies.damage(e, 10.0)
	assert_float(after_plain - sim.enemies.hp[e]).is_equal_approx(25.0, 0.01)
	sim.dash()
	assert_float(sim.veil).is_greater(1.0)


func test_common_pool_has_thirty_powers() -> void:
	var n := 0
	for id: StringName in Powers.DEFS:
		var d: Dictionary = Powers.DEFS[id]
		if d.spirit == &"" and not d.get("evo", false):
			n += 1
	assert_int(n).is_greater_equal(30)
	for fu: Dictionary in Powers.FUSIONS:
		assert_bool(Powers.DEFS.has(fu.a) and Powers.DEFS.has(fu.b) and Powers.DEFS.has(fu.to)).is_true()


func test_fusion_merges_two_maxed_powers_and_frees_slot() -> void:
	var sim := Sim.new(1)
	sim._add_power(&"hail")
	sim._add_power(&"leaf_storm")
	for p in sim.powers:
		p.lv = Powers.MAX_LEVEL
	var before := sim.powers.size()
	var found := false
	for k in 30:
		sim._roll_choices()
		for i in sim.choices.size():
			if sim.choices[i].type == &"fuse":
				sim.pending_levelups = 1
				sim.choose(i)
				found = true
				break
		if found:
			break
	assert_bool(found).is_true()
	assert_int(sim.power_level(&"tempest")).is_equal(1)
	assert_int(sim.power_level(&"hail")).is_equal(0)
	assert_int(sim.power_level(&"leaf_storm")).is_equal(0)
	assert_int(sim.powers.size()).is_equal(before - 1)
	assert_int(sim.fused).is_equal(1)
	for k in 60:
		sim._roll_choices()
		for c: Dictionary in sim.choices:
			assert_bool(c.type == &"power" and c.id in [&"hail", &"leaf_storm"]).is_false()


func test_orbit_hits_enemies_on_its_ring() -> void:
	var sim := Sim.new(3)
	sim.powers.clear()
	sim._add_power(&"firefly_ring")
	var pts := sim.orbit_points()
	assert_int(pts.size()).is_equal(2)
	var e := sim.enemies.spawn(EnemySim.Kind.BRUTE, pts[0].at)
	var hp0: float = sim.enemies.hp[e]
	sim.powers[0].cd = 0.0
	sim._run_powers()
	assert_float(sim.enemies.hp[e]).is_less(hp0)


func test_meta_upgrades_apply_at_start() -> void:
	var base := Sim.new(2)
	var sim := Sim.new(2, &"bolt", 1500, false, {&"vigor": 3, &"might": 2, &"swift": 2, &"reroll": 2, &"charge": 1, &"roots": 1})
	assert_float(sim.max_hp - base.max_hp).is_equal_approx(30.0, 0.01)
	assert_float(sim.dmg_bonus - base.dmg_bonus).is_equal_approx(0.1, 0.001)
	assert_float(sim.cd_relic).is_equal_approx(0.97 * 0.97, 0.0001)
	assert_int(sim.island_hp - base.island_hp).is_equal(3)
	assert_int(sim.rerolls).is_equal(2)
	assert_int(sim.dash_max).is_equal(base.dash_max + 1)
	var heir := Sim.new(2, &"bolt", 1500, false, {&"heirloom": 1})
	assert_int(heir.pending_levelups).is_equal(1)
	assert_bool(heir.choices[0].get("offer", false)).is_true()


func test_reroll_spends_and_redraws() -> void:
	var sim := Sim.new(4, &"bolt", 1500, false, {&"reroll": 1})
	sim.pending_levelups = 1
	sim._roll_choices()
	assert_bool(sim.reroll()).is_true()
	assert_int(sim.rerolls).is_equal(0)
	assert_int(sim.choices.size()).is_equal(3)
	assert_bool(sim.reroll()).is_false()


func test_meta_memory_from_score() -> void:
	assert_int(Meta.earned(2500, false, false)).is_equal(10)
	assert_int(Meta.earned(2500, true, false)).is_equal(30)
	assert_int(Meta.earned(2500, true, true)).is_equal(15)
	assert_int(Meta.cost(&"vigor", 0)).is_equal(15)
	assert_int(Meta.cost(&"charge", 1)).is_equal(0)


func test_new_invader_kinds() -> void:
	var sim := Sim.new(5)
	sim.powers.clear()
	var s := sim.enemies.spawn(EnemySim.Kind.SHIELD, sim.pos + Vector2(6, 0))
	var hp0: float = sim.enemies.hp[s]
	sim.enemies.damage(s, 20.0)
	assert_float(hp0 - sim.enemies.hp[s]).is_equal_approx(20.0 * EnemySim.SHIELD_GUARD, 0.01)
	var a := sim.enemies.spawn(EnemySim.Kind.ARCHER, sim.pos + Vector2(8.5, 0))
	sim.enemies.cd[a] = 0.0
	var b := sim.enemies.spawn(EnemySim.Kind.BOMBER, sim.pos + Vector2(0, 1.0))
	sim._invader_skills()
	var kinds := sim.hazards.map(func(h: Dictionary) -> StringName: return h.get("kind", &"slam"))
	assert_bool(&"arrow" in kinds).is_true()
	assert_bool(&"bomb" in kinds).is_true()
	assert_float(sim.enemies.hp[b]).is_equal(0.0)
	var d0 := sim.enemies.pos[a].distance_to(sim.pos)
	for k in 10:
		sim.enemies.step(Sim.TICK, sim.flow, sim.pos, Sim.SPIRIT_R)
	assert_float(sim.enemies.pos[a].distance_to(sim.pos)).is_greater_equal(d0 - 0.2)


func test_bosses_have_different_skills() -> void:
	var sim := Sim.new(6)
	sim.powers.clear()
	var b := sim.enemies.spawn(EnemySim.Kind.BOSS, sim.pos + Vector2(8, 0))
	sim.enemies.aux[b] = 1
	sim.boss_max = 1600.0
	sim._boss_cast(b, &"charge")
	var leap := sim.hazards.filter(func(h: Dictionary) -> bool: return h.has("leap"))
	assert_int(leap.size()).is_equal(1)
	assert_int(sim.hazards.size()).is_greater_equal(3)
	sim.hazards.clear()
	sim._boss_cast(b, &"ring")
	assert_int(sim.hazards.size()).is_equal(10)
	for h in sim.hazards:
		assert_float(h.at.distance_to(sim.pos)).is_greater(2.0)
	assert_int(Sim.BOSS_SKILLS.size()).is_equal(Sim.BOSS_NAMES.size())


func test_twenty_fear_cards_all_playable() -> void:
	assert_int(Sim.FEAR_CARDS.size()).is_equal(20)
	var sim := Sim.new(7)
	for id: StringName in Sim.FEAR_CARDS:
		sim._play_fear_card(id)
	assert_int(sim.cards_played).is_equal(20)


func test_locked_powers_and_relics_never_offered() -> void:
	var locked := Meta.locked({})
	assert_int(locked.size()).is_equal(Meta.UNLOCKS.size())
	var sim := Sim.new(8, &"bolt", 1500, false, {}, locked)
	for k in 40:
		sim._roll_choices()
		for c in sim.choices:
			assert_bool(locked.has(c.get("id", &""))).is_false()
	for id in sim._free_relics():
		assert_bool(locked.has(id)).is_false()
	assert_bool(Meta.locked({runs = 3, boss = 1}).has(&"meteor")).is_false()
	assert_bool(Meta.locked({runs = 3, boss = 1}).has(&"owl_hunt")).is_false()
	for id: StringName in Meta.UNLOCKS:
		assert_bool(Powers.DEFS.has(id) or Powers.RELICS.has(id)).is_true()


func test_threatened_villages_match_ravage_and_spread_has_source() -> void:
	var sim := Sim.new(5)
	var v: Dictionary = sim.villages[0]
	var land: int = sim.island.region_land[v.region]
	sim.settlements.append({id = 999, pos = v.pos + Vector2(3, 0), region = v.region, stage = 2, hp = 100.0, spawn = 99.0, hit = 0.0})
	sim.region_blight[v.region] = 1
	sim.card_ravage = land
	assert_bool(sim.threatened_villages().has(v.id)).is_true()
	var before: int = v.people
	sim.events.clear()
	sim._ravage(land)
	assert_int(v.people).is_equal(before - 1)
	var spread := sim.events.filter(func(e: Dictionary) -> bool: return e.type == &"blight" and e.from >= 0)
	assert_int(spread.size()).is_greater(0)
	assert_int(spread[0].from).is_equal(v.region)


func test_volley_forks_chain() -> void:
	var sim := Sim.new(3)
	sim.powers.clear()
	sim._add_power(&"bolt_chain")
	for v in [0, 2]:
		sim.enemies.clear()
		for k in 12:
			sim.enemies.spawn(EnemySim.Kind.BRUTE, sim.pos + Vector2.from_angle(TAU * k / 12.0) * 3.0)
		sim.mod_lv[&"volley"] = v
		sim.events.clear()
		sim.powers[0].cd = 0.0
		sim._run_powers()
		var forks := 0
		for e: Dictionary in sim.events:
			if e.type == &"chain" and e.get("id", &"") == &"bolt_chain":
				forks += 1
		assert_int(forks).is_equal(1 + v)


func test_bounce_jumps_from_strikes() -> void:
	var sim := Sim.new(3)
	sim.powers.clear()
	sim._add_power(&"bolt_strike" if Powers.DEFS.has(&"bolt_strike") else Powers.DEFS.keys().filter(func(k: StringName) -> bool: return Powers.DEFS[k].shape == &"strike" and not Powers.DEFS[k].get("evo", false))[0])
	for k in 12:
		sim.enemies.spawn(EnemySim.Kind.SOLDIER, sim.pos + Vector2.from_angle(TAU * k / 12.0) * 3.0)
	sim.mod_lv[&"bounce"] = 2
	sim.events.clear()
	sim.powers[0].cd = 0.0
	sim._run_powers()
	var jumps := 0
	for e: Dictionary in sim.events:
		if e.type == &"chain":
			jumps += 1
	assert_int(jumps).is_greater(0)


func test_shape_relics_change_powers() -> void:
	var sim := Sim.new(3)
	sim.powers.clear()
	sim._add_power(&"bolt_chain")
	for k in 12:
		sim.enemies.spawn(EnemySim.Kind.SOLDIER, sim.pos + Vector2.from_angle(TAU * k / 12.0) * 3.0)
	sim._take_relic(&"fork_horn")
	sim.events.clear()
	sim.powers[0].cd = 0.0
	sim._run_powers()
	var forks := 0
	for e: Dictionary in sim.events:
		if e.type == &"chain":
			forks += 1
	assert_int(forks).is_equal(2)


func test_condition_relics() -> void:
	var sim := Sim.new(3)
	var base := sim._power_dmg(10.0, sim.pos + Vector2(50, 50))
	sim._take_relic(&"blood_oath")
	assert_float(sim._power_dmg(10.0, sim.pos + Vector2(50, 50))).is_equal_approx(base, 0.001)
	sim.hp = sim.max_hp * 0.3
	assert_float(sim._power_dmg(10.0, sim.pos + Vector2(50, 50))).is_greater(base)
	var hp := sim.max_hp
	sim._take_relic(&"glass_fang")
	assert_float(sim.max_hp).is_equal_approx(hp - 30.0, 0.001)
	sim._take_relic(&"gale_claw")
	sim.dash()
	assert_float(sim.rush_t).is_greater(0.0)


func test_shards_feed_innate_then_stats() -> void:
	var sim := Sim.new(3, &"bolt")
	for c in 40:
		sim._roll_choices()
		for ch in sim.choices:
			assert_str(String(ch.type)).is_not_equal("element")
	var before := sim.innate_tier
	for k in 20:
		sim._drop_shards(sim.pos, 1)
		sim._move_shards()
	assert_int(sim.shards_got).is_equal(20)
	assert_int(sim.innate_tier).is_greater(before)
	assert_int(sim.innate_tier).is_equal(sim.spirit.innate.size())
	var dmg := sim.dmg_bonus
	var spd := sim.speed_bonus
	for k in 8:
		sim._take_shard(Powers.El.FIRE)
		sim._take_shard(Powers.El.AIR)
	assert_float(sim.dmg_bonus).is_greater(dmg)
	assert_float(sim.speed_bonus).is_greater(spd)


func test_island_sites() -> void:
	var sim := Sim.new(4)
	sim._spawn_site(&"altar")
	assert_int(sim.sites.size()).is_equal(1)
	sim.pos = sim.sites[0].pos
	var hp := sim.hp
	for k in 70:
		sim._tick_sites()
	assert_int(sim.sites.size()).is_equal(0)
	assert_float(sim.hp).is_less(hp)
	assert_int(sim.relic_offers).is_equal(1)
	sim._spawn_site(&"curse")
	sim.pos = sim.sites[0].pos
	sim._tick_sites()
	assert_float(sim.curse_t).is_greater(0.0)
	for k in int(Sim.CURSE_TIME / Sim.TICK) + 2:
		sim._tick_sites()
	assert_float(sim.curse_t).is_less_equal(0.0)
	assert_int(sim.relic_offers).is_equal(2)
	sim._spawn_site(&"rescue")
	sim.pos = sim.sites[0].pos
	sim._tick_sites()
	assert_bool(sim.escort).is_true()
	sim.villages[0].people = 0
	sim.pos = sim.villages[0].pos
	sim._tick_sites()
	assert_bool(sim.escort).is_false()
	assert_int(sim.villages[0].people).is_equal(sim.villages[0].max)


func test_relic_synergy() -> void:
	for k: StringName in Powers.SYNERGIES:
		var s: Dictionary = Powers.SYNERGIES[k]
		assert_bool(Powers.RELICS.has(s.a) and Powers.RELICS.has(s.b)).is_true()
	var sim := Sim.new(3)
	sim._take_relic(&"fork_horn")
	assert_int(sim.synergies.size()).is_equal(0)
	assert_int(sim.relic_forks).is_equal(1)
	sim._take_relic(&"skip_stone")
	assert_array(sim.synergies).contains([&"storm_net"])
	assert_int(sim.relic_forks).is_equal(2)
	assert_int(sim.relic_bounce).is_equal(2)


func test_rule_cards() -> void:
	var sim := Sim.new(5)
	sim.offer_rules()
	assert_int(sim.choices.size()).is_equal(3)
	assert_bool(sim.paused()).is_true()
	for c in sim.choices:
		assert_str(str(c.type)).is_equal("rule")
	var s2 := Sim.new(5)
	s2.choices = [{type = &"rule", id = &"hunt", offer = true}]
	s2.pending_levelups = 1
	s2.choose(0)
	assert_str(str(s2.rule)).is_equal("hunt")
	assert_float(s2.elite_every).is_equal(30.0)
	assert_float(s2.rule_hp).is_equal_approx(1.15, 0.001)
	assert_bool(s2.paused()).is_false()
	var s3 := Sim.new(5)
	s3.choices = [{type = &"rule", id = &"iron", offer = true}]
	s3.pending_levelups = 1
	s3.choose(0)
	assert_int(s3.relic_offers).is_equal(1)
	assert_str(str(s3.choices[0].type)).is_equal("relic")


func test_new_spirits() -> void:
	for id: StringName in [&"green", &"thunder", &"ocean", &"dream"]:
		var sim := Sim.new(7, id)
		assert_bool(Powers.DEFS.has(sim.spirit.start)).is_true()
		for k in 240:
			sim.step(Vector2(cos(k * 0.05), sin(k * 0.05)))
			if sim.pending_levelups > 0:
				sim.choose(0)
		assert_float(sim.hp).is_greater(0.0)
	var g := Sim.new(7, &"green")
	for k in 100:
		g.step(Vector2.RIGHT)
	assert_int(g.sprouts.size()).is_greater(0)
	assert_bool(g.sprout_near(g.sprouts[0].at, 1.0)).is_true()
	var th := Sim.new(7, &"thunder")
	assert_int(th.warriors).is_equal(Sim.THUNDER_WARRIORS)
	var d := Sim.new(7, &"dream")
	var from := d.pos
	d.facing = Vector2.RIGHT
	assert_bool(d.dash()).is_true()
	assert_float(d.pos.distance_to(from)).is_greater(0.5)
	assert_float(d.veil).is_greater(0.0)
	var o := Sim.new(7, &"ocean")
	assert_bool(o.near_sea(Vector2(Island.HALF - 1.0, 0.0), 3.0)).is_true()


func test_banish_removes_card_for_run() -> void:
	var sim := Sim.new(4, &"bolt", 1500, false, {&"banish": 2, &"reroll": 1})
	assert_int(sim.banishes).is_equal(2)
	sim.pending_levelups = 1
	sim._roll_choices()
	var i := 0
	while not sim.can_banish(sim.choices[i]):
		i += 1
	var key := Sim.ban_key(sim.choices[i])
	assert_bool(sim.banish(i)).is_true()
	assert_int(sim.banishes).is_equal(1)
	for k in 30:
		sim._roll_choices()
		for c in sim.choices:
			assert_str(Sim.ban_key(c)).is_not_equal(key)


func test_reroll_and_banish_on_relic_offer() -> void:
	var sim := Sim.new(4, &"bolt", 1500, false, {&"banish": 1, &"reroll": 1})
	sim._offer_relic()
	var gone: StringName = sim.choices[0].id
	assert_bool(sim.banish(0)).is_true()
	assert_bool(sim._free_relics().has(gone)).is_false()
	assert_bool(sim.choices[0].get("offer", false)).is_true()
	assert_bool(sim.reroll()).is_true()
	assert_bool(sim.choices[0].get("offer", false)).is_true()
	sim.offer_rules()
	assert_bool(sim.banish(0)).is_false()


func test_endless_night_continues_and_ramps() -> void:
	var sim := Sim.new(6)
	sim.fear = Sim.FEAR_PER_STAGE * 3.0
	sim.step(Vector2.ZERO)
	while sim.pending_levelups > 0:
		sim.choose(0)
	assert_str(String(sim.result)).is_equal("fear")
	sim.go_endless()
	assert_bool(sim.endless).is_true()
	assert_str(String(sim.result)).is_equal("")
	for k in 60:
		sim.hp = sim.max_hp
		sim.step(Vector2.ZERO)
		while sim.pending_levelups > 0:
			sim.choose(0)
	assert_str(String(sim.result)).is_equal("")
	sim.t = sim.endless_from + 120.0
	assert_float(sim.night_mult(Sim.NIGHT_HP)).is_equal_approx(2.1025, 0.001)
	assert_bool(sim.won()).is_true()
	assert_int(Meta.run_stats(sim).fear_wins).is_equal(1)
	var parts := sim.score_parts()
	assert_str(parts[-2][0]).is_equal("끝없는 밤(초)")


func test_skip_returns_half_xp() -> void:
	var sim := Sim.new(4)
	sim.pending_levelups = 1
	sim._roll_choices()
	var lv := sim.level
	var back := sim.skip_xp()
	var before := sim.xp
	assert_bool(sim.skip()).is_true()
	assert_int(sim.pending_levelups).is_equal(0)
	assert_int(sim.xp).is_equal(before + back)
	assert_int(sim.level).is_equal(lv)
	sim.offer_rules()
	assert_bool(sim.skip()).is_false()


func test_bolt_bounces_before_pierce() -> void:
	var sim := Sim.new(4)
	sim.enemies.clear()
	var a := sim.enemies.spawn(EnemySim.Kind.BRUTE, sim.pos + Vector2(3, 0))
	var b := sim.enemies.spawn(EnemySim.Kind.BRUTE, sim.pos + Vector2(3, 4))
	var ha: float = sim.enemies.hp[a]
	var hb: float = sim.enemies.hp[b]
	sim._bolts(1.0, 1, 1, 12.0, true, -1.0, 0, 1)
	for i in 30:
		sim._move_projectiles()
	assert_float(sim.enemies.hp[a]).is_less(ha)
	assert_float(sim.enemies.hp[b]).is_less(hb)


func test_area_power_sparks_with_bounce() -> void:
	var sim := Sim.new(4)
	sim.enemies.clear()
	var far := sim.enemies.spawn(EnemySim.Kind.BRUTE, sim.pos + Vector2(4, 0))
	var near := sim.enemies.spawn(EnemySim.Kind.BRUTE, sim.pos + Vector2(0.5, 0))
	var h0: float = sim.enemies.hp[far]
	sim._sparks(sim.pos, 10.0, &"")
	assert_float(sim.enemies.hp[far]).is_equal(h0)
	sim.mod_lv[&"bounce"] = 2
	sim._sparks(sim.pos, 10.0, &"")
	assert_float(sim.enemies.hp[far]).is_less(h0)
	assert_int(near).is_greater_equal(0)


func test_legacy_evolution_keeps_twin_totem() -> void:
	assert_bool(Meta.locked({evolved = 1}).has(&"twin_totem")).is_false()
	assert_bool(Meta.locked({}).has(&"twin_totem")).is_true()
	assert_bool(Meta.locked({fused = 3}).has(&"twin_totem")).is_false()


func test_meta_tree_links() -> void:
	assert_bool(Meta.is_open(&"seed", {})).is_true()
	assert_bool(Meta.is_open(&"might", {})).is_false()
	assert_bool(Meta.is_open(&"might", {seed = 1})).is_true()
	assert_int(Meta.spent(&"vigor", 2)).is_equal(15 + 30)
	var cells := {}
	for id: StringName in Meta.UPGRADES:
		var u: Dictionary = Meta.UPGRADES[id]
		assert_bool(cells.has(u.at)).is_false()
		cells[u.at] = id
		if u.has("req"):
			assert_bool(Meta.UPGRADES.has(u.req)).is_true()
		if u.has("excl"):
			assert_str(String(Meta.UPGRADES[u.excl].excl)).is_equal(String(id))


func test_star_tiers_offer_pairs() -> void:
	var sim := Sim.new(4)
	while sim.level < Powers.STAR_LEVELS[0]:
		sim._gain(sim.xp_next - sim.xp)
		while sim.pending_levelups > 0 and sim.star_offers == 0:
			sim.choose(0)
	assert_int(sim.star_offers).is_equal(1)
	while sim.choices.is_empty() or sim.choices[0].type != &"star":
		sim.choose(0)
	assert_int(sim.choices.size()).is_equal(2)
	assert_bool(sim.can_skip()).is_false()
	assert_bool(sim.can_banish(sim.choices[0])).is_false()
	sim.rerolls = 1
	assert_bool(sim.reroll()).is_false()
	var cd := sim.cd_relic
	sim.choose(1)
	assert_int(sim.stars.size()).is_equal(1)
	assert_int(sim.star_offers).is_equal(0)
	assert_str(String(sim.stars[0])).is_equal("bolt_1b")
	assert_float(sim.cd_relic).is_equal(cd)


func test_star_data_valid() -> void:
	var ids := {}
	for sp: StringName in Powers.SPIRITS:
		var tiers: Array = Powers.STARS[sp]
		assert_int(tiers.size()).is_equal(Powers.STAR_LEVELS.size())
		for pair: Array in tiers:
			assert_int(pair.size()).is_equal(2)
			for s: Dictionary in pair:
				assert_bool(ids.has(s.id)).is_false()
				ids[s.id] = true
				assert_bool(Powers.fx_stats(s.fx).is_empty()).is_false()


func test_hold_levelups_keeps_running_and_pauses_for_rules() -> void:
	var sim := Sim.new(11)
	sim.hold_levelups = true
	sim.offer_rules()
	assert_bool(sim.is_rule_offer()).is_true()
	assert_bool(sim.paused()).is_true()
	sim.choose(0)
	assert_bool(sim.paused()).is_false()
	sim._gain(100)
	assert_int(sim.pending_levelups).is_greater_equal(2)
	assert_bool(sim.paused()).is_false()
	var t0 := sim.t
	sim.step(Vector2.ZERO)
	assert_float(sim.t).is_greater(t0)
	sim.hold_levelups = false
	assert_bool(sim.paused()).is_true()


func test_auto_chest_pulls_and_opens_distant_chest() -> void:
	var sim := Sim.new(12)
	sim.auto_chest = true
	sim.hold_levelups = true
	sim.chests.append({id = 999, pos = sim.pos + Vector2(18.0, 0.0)})
	for _i in 60:
		sim.step(Vector2.ZERO)
		if sim.chests_opened > 0:
			break
	assert_int(sim.chests_opened).is_equal(1)
	assert_int(sim.chests.size()).is_equal(0)


func test_best_choice_and_auto_choose_one() -> void:
	var sim := Sim.new(13)
	sim.pending_levelups = 1
	sim.choices = [
		{type = &"magnet"},
		{type = &"fuse", id = Powers.FUSIONS[0].to, from = Powers.FUSIONS[0].a, with = Powers.FUSIONS[0].b},
		{type = &"hone"},
	]
	assert_int(sim.best_choice()).is_equal(1)
	sim._gain(sim.xp_next * 2)
	var before := sim.pending_levelups
	var picked := sim.auto_choose_one()
	assert_str(picked).is_not_empty()
	assert_int(sim.pending_levelups).is_equal(before - 1)


func test_hud_speeds_include_5x_and_10x() -> void:
	assert_bool(Hud.SPEEDS.has(5.0)).is_true()
	assert_bool(Hud.SPEEDS.has(10.0)).is_true()


func test_damage_tracking_and_stat_rows() -> void:
	var sim := Sim.new(21)
	sim.enemies.spawn(EnemySim.Kind.SOLDIER, sim.pos + Vector2(2.0, 0.0))
	sim._hit_area(sim.pos + Vector2(2.0, 0.0), 3.0, 25.0, &"bolt_chain")
	assert_float(sim.total_dmg).is_greater(0.0)
	var rows := sim.damage_rows()
	assert_int(rows.size()).is_equal(1)
	assert_str(String(rows[0].id)).is_equal("bolt_chain")
	assert_float(rows[0].pct).is_greater(99.0)
	assert_int(sim.stat_rows().size()).is_greater_equal(15)


func test_beam_and_nova_powers_fire_and_deal_damage() -> void:
	var sim := Sim.new(22)
	sim.enemies.spawn(EnemySim.Kind.BRUTE, sim.pos + Vector2(4.0, 0.0))
	sim.enemies.spawn(EnemySim.Kind.BRUTE, sim.pos + Vector2(8.0, 0.0))
	sim._beam(&"solar_beam", 30.0, 1.2, 2, 14.0)
	assert_float(float(sim.dmg_by.get(&"solar_beam", 0.0))).is_greater(40.0)
	var before_proj := sim.proj_pos.size()
	sim._add_power(&"thorn_nova")
	for p in sim.powers:
		if p.id == &"thorn_nova":
			p.cd = 0.0
	sim._run_powers()
	assert_int(sim.proj_pos.size()).is_greater_equal(before_proj + 8)


func test_pact_and_rarity_choices() -> void:
	var sim := Sim.new(23)
	var hp0 := sim.max_hp
	var dmg0 := sim.dmg_bonus
	sim.pending_levelups = 1
	sim.choices = [{type = &"pact", id = &"glass_pact", rarity = 2}]
	sim.choose(0)
	assert_bool(sim.pacts.has(&"glass_pact")).is_true()
	assert_float(sim.dmg_bonus).is_greater(dmg0)
	assert_float(sim.max_hp).is_less(hp0)
	var dmg1 := sim.dmg_bonus
	sim.pending_levelups = 1
	sim.choices = [{type = &"hone", rarity = 3}]
	sim.choose(0)
	assert_float(sim.dmg_bonus - dmg1).is_greater(Sim.HONE * 2.0)


func test_crit_mod_and_guaranteed_crit() -> void:
	var sim := Sim.new(24)
	var c0 := sim.crit_chance
	var m0 := sim.crit_mult
	sim.pending_levelups = 1
	sim.choices = [{type = &"mod", id = &"crit", rarity = 0}]
	sim.choose(0)
	assert_float(sim.crit_chance).is_greater(c0)
	assert_float(sim.crit_mult).is_greater(m0)
	sim.crit_chance = 1.0
	sim.enemies.spawn(EnemySim.Kind.SOLDIER, sim.pos + Vector2(1.5, 0.0))
	sim._hit_area(sim.pos + Vector2(1.5, 0.0), 3.0, 10.0, &"bolt_chain")
	assert_int(sim.crit_hits).is_greater_equal(1)


func test_dynamic_invasion_cycle_accelerates() -> void:
	var sim := Sim.new(25)
	assert_float(sim.current_cycle()).is_equal_approx(Sim.CYCLE, 0.01)
	sim.t = 600.0
	assert_float(sim.current_cycle()).is_equal_approx(Sim.CYCLE - 10.0 * Sim.CYCLE_DECAY, 0.01)
	sim.t = 1200.0
	assert_float(sim.current_cycle()).is_equal_approx(Sim.CYCLE_MIN, 0.01)


func test_active_totem_charge_and_placement_with_shockwave() -> void:
	var sim := Sim.new(26)
	var n0 := sim.totems.size()
	sim.pending_levelups = 1
	sim.choices = [{type = &"totem", rarity = 0}]
	sim.choose(0)
	assert_int(sim.totems.size()).is_equal(n0)
	assert_int(sim.totem_charges).is_equal(1)
	var e := sim.enemies.spawn(EnemySim.Kind.BRUTE, sim.pos + Vector2(1.5, 0.0))
	var hp0 := sim.enemies.hp[e]
	assert_bool(sim.place_totem()).is_true()
	assert_int(sim.totem_charges).is_equal(0)
	assert_int(sim.totems.size()).is_equal(n0 + 1)
	assert_float(sim.enemies.hp[e]).is_less(hp0)
	assert_bool(sim.place_totem()).is_false()


func test_fusion_triggers_at_max_plus_sub_level() -> void:
	var sim := Sim.new(27, &"bolt")
	var fu: Dictionary = Powers.FUSIONS[0]
	sim.powers.clear()
	sim._add_power(fu.a)
	sim._add_power(fu.b)
	sim.powers[0].lv = Powers.MAX_LEVEL
	sim.powers[1].lv = Powers.FUSION_SUB_LEVEL - 1
	sim.pending_levelups = 1
	var offered_early := false
	for _k in 10:
		sim._roll_choices()
		for c in sim.choices:
			if c.type == &"fuse" and c.id == fu.to:
				offered_early = true
	assert_bool(offered_early).is_false()
	sim.powers[1].lv = Powers.FUSION_SUB_LEVEL
	var offered_ok := false
	for _k in 20:
		sim._roll_choices()
		for c in sim.choices:
			if c.type == &"fuse" and c.id == fu.to:
				offered_ok = true
				break
		if offered_ok:
			break
	assert_bool(offered_ok).is_true()


func test_village_raze_drops_terrain_linked_shards() -> void:
	var sim := Sim.new(28)
	var reg := sim.island.region_at(sim.pos)
	var land := sim.island.region_land[reg]
	var expected: Array = Powers.LAND_ELEMENTS[land]
	sim.settlements.append({id = 999, pos = sim.pos + Vector2(1.0, 0.0), stage = 1, hp = 0.0, region = reg, spawn = 5.0, hit = 0.0})
	sim.shard_pos.clear()
	sim.shard_el.clear()
	sim._sweep()
	assert_int(sim.shard_el.size()).is_equal(2)
	assert_bool(expected.has(int(sim.shard_el[0]))).is_true()
	assert_bool(expected.has(int(sim.shard_el[1]))).is_true()


func test_boss_phase2_triggers_at_half_hp() -> void:
	var sim := Sim.new(29)
	sim.t = Sim.BOSS_TIMES[0]
	sim._spawn_boss()
	sim.take_events()
	var bi := -1
	for i in sim.enemies.count:
		if sim.enemies.kind[i] == EnemySim.Kind.BOSS:
			bi = i
			break
	assert_int(bi).is_greater_equal(0)
	sim.enemies.hp[bi] = sim.boss_max * 0.45
	sim._boss_skills()
	var evs := sim.take_events()
	var p2 := evs.any(func(e: Dictionary) -> bool: return e.type == &"boss_phase2")
	assert_bool(p2).is_true()
	sim._boss_skills()
	var evs2 := sim.take_events()
	assert_bool(evs2.any(func(e: Dictionary) -> bool: return e.type == &"boss_phase2")).is_false()


func test_crisis_wave_spawns_and_rewards() -> void:
	var sim := Sim.new(30)
	sim.t = float(Sim.CRISIS_WAVES[0].time)
	sim.take_events()
	var before := sim.enemies.count
	sim._tick_crisis()
	assert_int(sim.enemies.count).is_greater(before)
	var evs := sim.take_events()
	assert_bool(evs.any(func(e: Dictionary) -> bool: return e.type == &"crisis_start")).is_true()
	var fear0 := sim.fear
	sim.crisis_t = Sim.TICK * 0.5
	sim._tick_crisis()
	assert_float(sim.fear).is_greater(fear0)
	var evs2 := sim.take_events()
	assert_bool(evs2.any(func(e: Dictionary) -> bool: return e.type == &"crisis_clear")).is_true()


func test_blight_speeds_up_enemies() -> void:
	var sim := Sim.new(31)
	var e := sim.enemies.spawn(EnemySim.Kind.SOLDIER, sim.pos + Vector2(6.0, 0.0))
	var reg := sim.island.region_at(sim.enemies.pos[e])
	var p0 := sim.enemies.pos[e]
	sim.enemies.step(Sim.TICK, sim.flow, sim.pos, Sim.SPIRIT_R, sim.region_blight)
	var d_clean := sim.enemies.pos[e].distance_to(p0)
	sim.enemies.pos[e] = p0
	sim.region_blight[reg] = 1
	sim.enemies.step(Sim.TICK, sim.flow, sim.pos, Sim.SPIRIT_R, sim.region_blight)
	var d_blight := sim.enemies.pos[e].distance_to(p0)
	assert_float(d_blight).is_greater(d_clean * 1.1)


func test_tier3_star_mechanics() -> void:
	var sim := Sim.new(32, &"bolt")
	sim._apply_fx(Powers.star(&"bolt_3a").fx)
	assert_bool(sim.star_charge_dash).is_true()
	sim.dash_charges = 0
	sim.charge = 100.0
	sim._run_style()
	assert_int(sim.dash_charges).is_equal(1)
	var dream := Sim.new(32, &"dream")
	dream._apply_fx(Powers.star(&"dream_3a").fx)
	var e := dream.enemies.spawn(EnemySim.Kind.BRUTE, dream.pos + Vector2(2.0, 0.0))
	var hp0 := dream.enemies.hp[e]
	dream._dread_acc = Sim.DREAM_PULSE_EVERY
	dream._run_style()
	assert_float(dream.enemies.hp[e]).is_less(hp0)


func test_end_summary_tracks_fatal_hurt_and_blight_cause() -> void:
	var sim := Sim.new(33, &"bolt")
	sim.hp = 10.0
	sim.hazards.append({at = sim.pos, r = 3.0, left = Sim.TICK * 0.5, full = 1.0, kind = &"bomb", dmg = 30.0})
	sim._tick_hazards()
	sim._check_end()
	assert_str(String(sim.result)).is_equal("death")
	var d := sim.end_summary()
	assert_str(d.badge).contains("정령 체력 소진")
	assert_str(d.reason).contains("폭탄병 자폭")

	var bsim := Sim.new(34, &"river")
	bsim.island_hp = 1
	bsim._add_blight(0, 0)
	bsim._check_end()
	assert_str(String(bsim.result)).is_equal("blight")
	var bd := bsim.end_summary()
	assert_str(bd.badge).contains("섬 오염 붕괴")
	assert_str(bd.reason).contains(Island.LAND_NAMES[bsim.island.region_land[0]])

	var esim := Sim.new(35, &"earth")
	esim.fear_stage = 3
	esim._check_end()
	assert_str(esim.end_summary().badge).contains("공포 3단계")
	esim.go_endless()
	esim.hp = 5.0
	esim.hazards.append({at = esim.pos, r = 3.0, left = Sim.TICK * 0.5, full = 1.0, kind = &"charge", dmg = 25.0})
	esim._tick_hazards()
	esim._check_end()
	var ed := esim.end_summary()
	assert_str(ed.title).is_equal("끝없는 밤")
	assert_str(ed.reason).contains("보스 돌진")


func test_danger_levels_for_hp_and_island() -> void:
	var sim := Sim.new(36, &"bolt")
	assert_int(sim.hp_danger()).is_equal(0)
	assert_int(sim.island_danger()).is_equal(0)
	sim.hp = sim.max_hp * 0.25
	assert_int(sim.hp_danger()).is_equal(1)
	sim.hp = sim.max_hp * 0.10
	assert_int(sim.hp_danger()).is_equal(2)
	sim.island_hp = Sim.ISLAND_WARN_HP
	assert_int(sim.island_danger()).is_equal(1)
	sim.island_hp = Sim.ISLAND_CRIT_HP
	assert_int(sim.island_danger()).is_equal(2)
