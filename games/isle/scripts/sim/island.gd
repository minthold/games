class_name Island
extends RefCounted
## 섬 격자. 섬 평면(x, z)을 N×N 칸(CELL m)으로 나눈다. 가운데가 원점이다.

const N := 64
const CELL := 2.0
const HALF := N * CELL * 0.5

## 칸마다 1 = 땅, 0 = 바다
var land := PackedByteArray()
var seed_value := 0


func _init(seed_in := 0) -> void:
	seed_value = seed_in
	_make_land()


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


## 바다와 맞닿은 땅 칸(배가 닿는 곳)
func coast_cells() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for c in land_cells():
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if not is_land_cell(c + d):
				out.append(c)
				break
	return out
