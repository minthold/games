extends GdUnitTestSuite

func test_reaching_second_zone_unlocks_vial_only_once() -> void:
	var meta := Meta.new()
	var sim := Sim.new(1)
	sim.zone = 1
	sim.state = "dead"
	assert_array(meta.record(sim)).contains_exactly(["vial"])
	assert_array(meta.record(sim)).is_empty()
	assert_int(meta.runs).is_equal(2)

func test_winning_unlocks_skull_and_counts_win() -> void:
	var meta := Meta.new()
	var sim := Sim.new(1)
	sim.zone = 2
	sim.state = "won"
	assert_bool(meta.record(sim).has("skull")).is_true()
	assert_int(meta.wins).is_equal(1)

func test_save_and_load_round_trip() -> void:
	var path := "user://meta_test.json"
	var meta := Meta.new()
	meta.best = 1234
	meta.unlocked.append("jug")
	meta.save(path)
	var back := Meta.load_from(path)
	assert_int(back.best).is_equal(1234)
	assert_array(back.unlocked).contains_exactly(["round", "jug"])
	DirAccess.remove_absolute(path)

func test_record_fills_codex() -> void:
	var sim := Sim.new(1)
	sim.slain["bat"] = true
	sim.relics.append("thrift")
	var m := Meta.new()
	m.record(sim)
	assert_array(m.seen).contains(["bat", "thrift", "f_round", "frost"])
