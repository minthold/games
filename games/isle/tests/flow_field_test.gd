extends GdUnitTestSuite


func test_every_land_cell_points_closer_to_target() -> void:
	var island := Island.new(2)
	var flow := FlowField.new(island)
	var target := Vector2(6, -4)
	flow.build(target)
	for c in island.land_cells():
		var p := Island.center_of(c)
		if p.distance_to(target) < Island.CELL * 1.5:
			continue
		var next := Island.cell_of(p + flow.dir_at(p) * Island.CELL * 1.01)
		assert_bool(island.is_land_cell(next)).is_true()
		assert_int(flow.dist[next.y * Island.N + next.x]).is_less(flow.dist[c.y * Island.N + c.x])


func test_off_island_heads_straight_to_target() -> void:
	var flow := FlowField.new(Island.new(2))
	flow.build(Vector2.ZERO)
	var d := flow.dir_at(Vector2(Island.HALF + 10, 0))
	assert_float(d.x).is_less(-0.99)
