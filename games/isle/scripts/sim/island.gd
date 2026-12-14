class_name Island
extends RefCounted
## 섬 격자. 섬 평면(x, z)을 N×N 칸(CELL m)으로 나눈다. 가운데가 원점이다.

const N := 64
const CELL := 2.0
const HALF := N * CELL * 0.5

## 땅 종류(침략 카드가 고르는 대상)
enum Land { MOUNTAIN, WETLAND, JUNGLE, SANDS }
const LAND_NAMES: Array[String] = ["산", "습지", "밀림", "모래땅"]
const LAND_COLORS: Array[Color] = [Color("#857C6E"), Color("#3F7A6A"), Color("#3A6E36"), Color("#BFA672")]
const REGIONS := 8

## 칸마다 1 = 땅, 0 = 바다
var land := PackedByteArray()
var seed_value := 0
## 칸마다 지역 번호(-1 = 바다)
var region := PackedInt32Array()
var region_land := PackedInt32Array()
var region_center := PackedVector2Array()
var region_cells: Array[Array] = []
var region_adj: Array[PackedInt32Array] = []


func _init(seed_in := 0) -> void:
	seed_value = seed_in
	_make_land()
	_make_regions()


func region_at(p: Vector2) -> int:
	var c := cell_of(p)
	return region[c.y * N + c.x] if inside(c) else -1


static func cell_of(p: Vector2) -> Vector2i:
	return Vector2i(floori((p.x + HALF) / CELL), floori((p.y + HALF) / CELL))


static func center_of(c: Vector2i) -> Vector2:
	return Vector2((c.x + 0.5) * CELL - HALF, (c.y + 0.5) * CELL - HALF)


static func inside(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < N and c.y < N


func is_land_cell(c: Vector2i) -> bool:
	return inside(c) and land[c.y * N + c.x] == 1


func is_land(p: Vector2) -> bool:
	return is_land_cell(cell_of(p))


## 둥근 섬 + 잡음 해안선. 가장 큰 덩어리만 남긴다(떨어진 작은 섬 없음).
func _make_land() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.frequency = 0.07
	land.resize(N * N)
	for y in N:
		for x in N:
			var p := center_of(Vector2i(x, y))
			var r := p.length() / HALF
			land[y * N + x] = 1 if r < 0.8 + noise.get_noise_2d(x, y) * 0.22 else 0
	_keep_largest()


func _keep_largest() -> void:
	var start := cell_of(Vector2.ZERO)
	var keep := PackedByteArray()
	keep.resize(N * N)
	land[start.y * N + start.x] = 1
	var queue: Array[Vector2i] = [start]
	keep[start.y * N + start.x] = 1
	while not queue.is_empty():
		var c: Vector2i = queue.pop_back()
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n := c + d
			if is_land_cell(n) and keep[n.y * N + n.x] == 0:
				keep[n.y * N + n.x] = 1
				queue.append(n)
	land = keep


func land_cells() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in N:
		for x in N:
			if land[y * N + x] == 1:
				out.append(Vector2i(x, y))
	return out


var _coast: Array[Vector2i] = []


func coast_cells_cached() -> Array[Vector2i]:
	if _coast.is_empty():
		_coast = coast_cells()
	return _coast


## 바다와 맞닿은 땅 칸(배가 닿는 곳)
func coast_cells() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for c in land_cells():
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if not is_land_cell(c + d):
				out.append(c)
				break
	return out


## 땅을 지역 REGIONS개로 나눈다: 서로 먼 씨앗 칸에서 동시에 퍼지기. 땅 종류는 4가지가 2번씩.
func _make_regions() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 7919 + 1
	var cells := land_cells()
	var seeds: Array[Vector2i] = [cells[rng.randi() % cells.size()]]
	while seeds.size() < REGIONS:
		var best := cells[0]
		var best_d := -1.0
		for c in cells:
			var d := INF
			for s in seeds:
				d = minf(d, Vector2(c - s).length_squared())
			if d > best_d:
				best_d = d
				best = c
		seeds.append(best)
	region.resize(N * N)
	region.fill(-1)
	var queue: Array[Vector2i] = []
	for r in REGIONS:
		region[seeds[r].y * N + seeds[r].x] = r
		queue.append(seeds[r])
	var head := 0
	while head < queue.size():
		var c := queue[head]
		head += 1
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n := c + d
			if is_land_cell(n) and region[n.y * N + n.x] == -1:
				region[n.y * N + n.x] = region[c.y * N + c.x]
				queue.append(n)
	var kinds := [0, 1, 2, 3, 0, 1, 2, 3]
	for i in range(kinds.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var tmp: int = kinds[i]
		kinds[i] = kinds[j]
		kinds[j] = tmp
	region_land = PackedInt32Array(kinds)
	region_cells.clear()
	region_adj.clear()
	var sums: Array[Vector2] = []
	for r in REGIONS:
		region_cells.append([])
		region_adj.append(PackedInt32Array())
		sums.append(Vector2.ZERO)
	for c in cells:
		var r := region[c.y * N + c.x]
		region_cells[r].append(c)
		sums[r] += center_of(c)
		for d: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
			var n := c + d
			if not is_land_cell(n):
				continue
			var o := region[n.y * N + n.x]
			if o != r and not region_adj[r].has(o):
				region_adj[r].append(o)
				region_adj[o].append(r)
	region_center.resize(REGIONS)
	for r in REGIONS:
		var mean := sums[r] / maxf(1.0, region_cells[r].size())
		var best: Vector2i = region_cells[r][0]
		for c: Vector2i in region_cells[r]:
			if center_of(c).distance_squared_to(mean) < center_of(best).distance_squared_to(mean):
				best = c
		region_center[r] = center_of(best)
