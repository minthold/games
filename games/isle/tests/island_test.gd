extends GdUnitTestSuite


func test_same_seed_same_island() -> void:
	assert_bool(Island.new(3).land == Island.new(3).land).is_true()
	assert_bool(Island.new(3).land == Island.new(4).land).is_false()


func test_center_is_land_and_edges_are_sea() -> void:
	var island := Island.new(5)
	assert_bool(island.is_land(Vector2.ZERO)).is_true()
	assert_bool(island.is_land(Vector2(Island.HALF - 0.5, Island.HALF - 0.5))).is_false()


func test_island_is_one_piece() -> void:
	var island := Island.new(9)
	var flow := FlowField.new(island)
	flow.build(Vector2.ZERO)
	for c in island.land_cells():
		assert_int(flow.dist[c.y * Island.N + c.x]).is_less(FlowField.FAR)


func test_cell_round_trip() -> void:
	var c := Vector2i(10, 40)
	assert_that(Island.cell_of(Island.center_of(c))).is_equal(c)
