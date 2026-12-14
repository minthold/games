class_name FlowField
extends RefCounted
## 목표 하나를 향한 섬 전체 흐름장. 적마다 길을 찾지 않고 칸의 방향만 읽는다(기획서 7.2).

const FAR := 1 << 30
const DIRS: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
	Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1),
]

var island: Island
## 칸마다 목표까지 거리(직선 10, 대각 14)
var dist := PackedInt32Array()
## 칸마다 가야 할 방향(단위 벡터). 바다·막힌 칸은 0
var dir := PackedVector2Array()
var target := Vector2.ZERO


func _init(island_in: Island) -> void:
	island = island_in
	dist.resize(Island.N * Island.N)
	dir.resize(Island.N * Island.N)


func build(to: Vector2) -> void:
	target = to
	const N := Island.N
	dist.fill(FAR)
	var start := Island.cell_of(to)
	start.x = clampi(start.x, 0, N - 1)
	start.y = clampi(start.y, 0, N - 1)
	dist[start.y * N + start.x] = 0
	# 비용이 10·14 두 가지뿐이라 버킷 큐로 충분하다.
	var buckets: Array[PackedInt32Array] = []
	buckets.resize(15)
	for b in 15:
		buckets[b] = PackedInt32Array()
	buckets[0].append(start.y * N + start.x)
	var current := 0
	var pending := 1
	while pending > 0:
		var bucket := buckets[current % 15]
		while not bucket.is_empty():
			var i := bucket[bucket.size() - 1]
			bucket.remove_at(bucket.size() - 1)
			pending -= 1
			var d := dist[i]
			if d != current:
				continue
			var cx := i % N
			var cy := i / N
			for k in 8:
				var nx := cx + DIRS[k].x
				var ny := cy + DIRS[k].y
				if nx < 0 or ny < 0 or nx >= N or ny >= N:
					continue
				var j := ny * N + nx
				if island.land[j] == 0:
					continue
				# 대각선은 양옆이 모두 땅일 때만(해안 모서리를 가로지르지 않게)
				if k >= 4 and (island.land[cy * N + nx] == 0 or island.land[ny * N + cx] == 0):
					continue
				var nd := d + (10 if k < 4 else 14)
				if nd < dist[j]:
					dist[j] = nd
					buckets[nd % 15].append(j)
					pending += 1
		buckets[current % 15] = bucket
		current += 1
	_bake_dirs()


func _bake_dirs() -> void:
	const N := Island.N
	for i in N * N:
		var best := dist[i]
		if best == FAR or best == 0:
			dir[i] = Vector2.ZERO
			continue
		var cx := i % N
		var cy := i / N
		var pick := Vector2.ZERO
		for k in 8:
			var nx := cx + DIRS[k].x
			var ny := cy + DIRS[k].y
			if nx < 0 or ny < 0 or nx >= N or ny >= N:
				continue
			var d := dist[ny * N + nx]
			if d < best:
				best = d
				pick = Vector2(DIRS[k])
		dir[i] = pick.normalized()


## p에서 갈 방향. 바다 위이거나 목표 칸이면 목표로 곧장.
func dir_at(p: Vector2) -> Vector2:
	var c := Island.cell_of(p)
	if Island.inside(c):
		var d := dir[c.y * Island.N + c.x]
		if d != Vector2.ZERO:
			return d
	var to := target - p
	return to.normalized() if to.length_squared() > 0.0001 else Vector2.ZERO
