extends GdUnitTestSuite

func test_split_before_ingredient_attaches() -> void:
	var plan := BottleParser.parse(["split", "fire", ""])
	assert_int(plan.payloads.size()).is_equal(1)
	assert_array(plan.payloads[0].mods).contains_exactly(["split"])
	assert_array(plan.dead).is_empty()

func test_split_after_ingredient_is_dead() -> void:
	var plan := BottleParser.parse(["fire", "split", ""])
	assert_array(plan.payloads[0].mods).is_empty()
	assert_array(plan.dead).contains_exactly([1])

func test_several_mods_attach_to_same_ingredient() -> void:
	var plan := BottleParser.parse(["big", "strong", "fire"])
	assert_array(plan.payloads[0].mods).contains_exactly(["big", "strong"])
	assert_int(plan.mana).is_equal(4 + 6 + 12)

func test_ingredients_fire_left_to_right() -> void:
	var plan := BottleParser.parse(["glue", "strong", "bolt"])
	assert_str(plan.payloads[0].ing).is_equal("glue")
	assert_str(plan.payloads[1].ing).is_equal("bolt")
	assert_array(plan.payloads[0].mods).is_empty()
	assert_array(plan.payloads[1].mods).contains_exactly(["strong"])

func test_cap_wraps_everything_to_the_right() -> void:
	var plan := BottleParser.parse(["frost", "on_burst", "split", "bolt"])
	assert_int(plan.payloads.size()).is_equal(1)
	assert_str(plan.trigger.kind).is_equal("on_burst")
	assert_str(plan.trigger.plan.payloads[0].ing).is_equal("bolt")
	assert_array(plan.trigger.plan.payloads[0].mods).contains_exactly(["split"])

func test_cap_with_empty_right_is_dead() -> void:
	var plan := BottleParser.parse(["fire", "on_kill", ""])
	assert_that(plan.trigger).is_null()
	assert_array(plan.dead).contains_exactly([1])

func test_cap_without_left_ingredient_is_dead_and_right_still_works() -> void:
	var plan := BottleParser.parse(["on_burst", "fire", ""])
	assert_that(plan.trigger).is_null()
	assert_int(plan.payloads.size()).is_equal(1)
	assert_array(plan.dead).contains_exactly([0])

func test_mod_before_cap_is_dead() -> void:
	var plan := BottleParser.parse(["fire", "big", "on_burst", "frost"])
	assert_array(plan.dead).contains_exactly([1])
	assert_str(plan.trigger.plan.payloads[0].ing).is_equal("frost")

func test_nested_caps() -> void:
	var plan := BottleParser.parse(["fire", "on_burst", "frost", "on_kill", "bolt"])
	assert_str(plan.trigger.plan.trigger.kind).is_equal("on_kill")
	assert_str(plan.trigger.plan.trigger.plan.payloads[0].ing).is_equal("bolt")

func test_empty_bottle() -> void:
	var plan := BottleParser.parse(["", "", ""])
	assert_array(plan.payloads).is_empty()
	assert_str(BottleParser.describe(plan)).is_equal("빈 병")

func test_mana_sums_live_pieces_only() -> void:
	assert_int(BottleParser.parse(["fire", "", ""]).mana).is_equal(12)
	assert_int(BottleParser.parse(["quick", "fire", ""]).mana).is_equal(12 - 4)
	assert_int(BottleParser.parse(["fire", "split", ""]).mana).is_equal(12)
	assert_int(BottleParser.parse(["fire", "on_burst", "frost"]).mana).is_equal(12 + 4 + 10)
	assert_int(BottleParser.parse(["fire", "on_burst", ""]).mana).is_equal(12)

func test_leveled_mod_costs_less_mana_and_ingredient_gets_power() -> void:
	var plan := BottleParser.parse(["split+", "fire++"])
	assert_int(plan.mana).is_equal(4 + 12)
	assert_array(plan.payloads[0].mods).contains_exactly(["split"])
	assert_str(plan.payloads[0].ing).is_equal("fire")
	assert_float(plan.payloads[0].power).is_equal(2.4)
