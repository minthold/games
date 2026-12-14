extends GdUnitTestSuite

var island: Island
var flow: FlowField
var sim: EnemySim


func before_test() -> void:
	island = Island.new(1)
	flow = FlowField.new(island)
	sim = EnemySim.new(island)


func test_soldiers_walk_to_spirit_and_touch_it() -> void:
	sim.spawn(EnemySim.Kind.SOLDIER, Vector2(10, 0))
	flow.build(Vector2.ZERO)
	for t in 150:
		sim.step(1.0 / 30.0, flow, Vector2.ZERO, 0.6)
	assert_float(sim.pos[0].length()).is_less(1.2)
	assert_float(sim.contact_dps).is_equal(EnemySim.KINDS[EnemySim.Kind.SOLDIER].dps)


func test_crowd_pushes_apart() -> void:
	for i in 40:
		sim.spawn(EnemySim.Kind.SOLDIER, Vector2(0.01 * i, 0.0))
	flow.build(Vector2.ZERO)
	for t in 90:
		sim.step(1.0 / 30.0, flow, Vector2.ZERO, 0.6)
	var close := 0
	for i in sim.count:
		for j in range(i + 1, sim.count):
			if sim.pos[i].distance_to(sim.pos[j]) < 0.3:
				close += 1
	assert_int(close).is_less(20)


func test_explorer_ignores_spirit() -> void:
	var i := sim.spawn(EnemySim.Kind.EXPLORER, Vector2(0, 0))
	sim.goal[i] = Vector2(8, 0)
	flow.build(Vector2(-10, 0))
	for t in 120:
		sim.step(1.0 / 30.0, flow, Vector2(-10, 0), 0.6)
	assert_float(sim.pos[0].distance_to(Vector2(8, 0))).is_less(1.0)


func test_enemies_stay_on_land() -> void:
	var coast := island.coast_cells()
	for c in coast:
		sim.spawn(EnemySim.Kind.SOLDIER, Island.center_of(c))
	flow.build(Vector2.ZERO)
	for t in 30:
		sim.step(1.0 / 30.0, flow, Vector2(0, 0), 0.6)
	for i in sim.count:
		assert_bool(island.is_land(sim.pos[i])).is_true()


func test_sweep_dead_moves_last_into_hole() -> void:
	sim.spawn(EnemySim.Kind.SOLDIER, Vector2(1, 0))
	sim.spawn(EnemySim.Kind.BRUTE, Vector2(2, 0))
	sim.spawn(EnemySim.Kind.EXPLORER, Vector2(3, 0))
	sim.damage(0, 999)
	var dead := sim.sweep_dead()
	assert_int(dead.size()).is_equal(1)
	assert_float(dead[0].x).is_equal(1.0)
	assert_int(int(dead[0].z)).is_equal(EnemySim.Kind.SOLDIER)
	assert_int(sim.count).is_equal(2)
	assert_int(sim.kind[0]).is_equal(EnemySim.Kind.EXPLORER)


func test_queries_use_grid() -> void:
	sim.spawn(EnemySim.Kind.SOLDIER, Vector2(1, 0))
	sim.spawn(EnemySim.Kind.SOLDIER, Vector2(5, 0))
	sim.spawn(EnemySim.Kind.SOLDIER, Vector2(-9, 3))
	assert_int(sim.query_circle(Vector2.ZERO, 6).size()).is_equal(2)
	assert_int(sim.nearest(Vector2(4, 0), 10)).is_equal(1)
	assert_int(sim.nearest(Vector2(4, 0), 10, PackedInt32Array([1]))).is_equal(0)
	assert_int(sim.nearest(Vector2(30, 30), 2)).is_equal(-1)
