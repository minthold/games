class_name Models
extends RefCounted
## 받은 3D 모델을 불러온다. Kenney 키트·Gobkit 동물·Quaternius 자연(모두 CC0, assets/models/*/LICENSE*).
## 수백 개를 그리는 것(침략자·풀·나무)은 한 자세로 굳힌 메시를 MultiMesh로, 몇 개뿐인 것(정령·건물)은 장면 그대로 쓴다.

const ROOT := "res://assets/models/%s"

static var _scenes := {}
static var _baked := {}


static func scene(path: String) -> PackedScene:
	if not _scenes.has(path):
		_scenes[path] = load(ROOT % path)
	return _scenes[path]


static func spawn(path: String) -> Node3D:
	return scene(path).instantiate()


## 모델 전체를 메시 하나로 합친다. anim을 주면 뼈대를 그 애니메이션의 time초 자세로 굳힌다.
## 재질이 같은 조각은 한 면으로 묶어서 그리기 호출을 줄인다. extra: [{path, xform}] 함께 굳힐 소품.
static func baked(path: String, anim := &"", time := 0.0, extra: Array = []) -> ArrayMesh:
	var key := "%s|%s|%s|%s" % [path, anim, time, extra.size()]
	if _baked.has(key):
		return _baked[key]
	var node := spawn(path)
	var stage := _stage()
	stage.add_child(node)
	var ap := node.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap and anim != &"":
		ap.play(anim)
		ap.seek(time, true)
	var groups := {}
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		var sk := mi.get_node_or_null(mi.skeleton) as Skeleton3D
		if mi.skin != null and sk != null:
			_collect(groups, mi.mesh, mi, node.global_transform.affine_inverse() * sk.global_transform, _bind_poses(mi.skin, sk))
		else:
			_collect(groups, mi.mesh, mi, node.global_transform.affine_inverse() * mi.global_transform)
	for e: Dictionary in extra:
		var prop := spawn(e.path)
		stage.add_child(prop)
		for mi: MeshInstance3D in prop.find_children("*", "MeshInstance3D", true, false):
			_collect(groups, mi.mesh, mi, e.xform * mi.global_transform)
		prop.free()
	node.free()
	var out := ArrayMesh.new()
	for mat: Material in groups:
		var g: Dictionary = groups[mat]
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = g.v
		arr[Mesh.ARRAY_NORMAL] = g.n
		arr[Mesh.ARRAY_TEX_UV] = g.uv
		arr[Mesh.ARRAY_INDEX] = g.i
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		out.surface_set_material(out.get_surface_count() - 1, mat)
	_baked[key] = out
	return out


## 뼈마다 (지금 자세 × 묶을 때 자세의 역) 변환. 정점을 CPU에서 직접 굳히는 데 쓴다.
static func _bind_poses(skin: Skin, sk: Skeleton3D) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for b in skin.get_bind_count():
		var bone := skin.get_bind_bone(b)
		if bone < 0:
			bone = sk.find_bone(skin.get_bind_name(b))
		out.append(sk.get_bone_global_pose(bone) * skin.get_bind_pose(b))
	return out


## 굳힐 때 잠깐 붙여 둘 곳. 화면을 만드는 중에는 root에 붙일 수 없어서 자동 로드 노드 밑에 붙인다.
static func _stage() -> Node:
	var root := (Engine.get_main_loop() as SceneTree).root
	var game := root.get_node_or_null(^"Game")
	return game if game else root


static func _collect(groups: Dictionary, mesh: Mesh, mi: MeshInstance3D, xf: Transform3D, poses: Array[Transform3D] = []) -> void:
	for s in mesh.get_surface_count():
		var src := mesh.surface_get_arrays(s)
		var mat := mi.get_active_material(s)
		if mat == null:
			mat = mesh.surface_get_material(s)
		if not groups.has(mat):
			groups[mat] = {v = PackedVector3Array(), n = PackedVector3Array(), uv = PackedVector2Array(), i = PackedInt32Array()}
		var g: Dictionary = groups[mat]
		var base: int = g.v.size()
		var verts: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
		var norms: PackedVector3Array = src[Mesh.ARRAY_NORMAL] if src[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
		var uvs: PackedVector2Array = src[Mesh.ARRAY_TEX_UV] if src[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
		var bones = src[Mesh.ARRAY_BONES]
		var weights = src[Mesh.ARRAY_WEIGHTS]
		var per := 0
		if not poses.is_empty() and bones != null and verts.size() > 0:
			per = bones.size() / verts.size()
		for k in verts.size():
			var vx := verts[k]
			var nx := norms[k] if k < norms.size() else Vector3.UP
			if per > 0:
				var sv := Vector3.ZERO
				var sn := Vector3.ZERO
				for j in per:
					var w: float = weights[k * per + j]
					if w <= 0.0:
						continue
					var t := poses[bones[k * per + j]]
					sv += (t * vx) * w
					sn += (t.basis * nx) * w
				vx = sv
				nx = sn
			g.v.append(xf * vx)
			g.n.append((xf.basis * nx).normalized())
			g.uv.append(uvs[k] if k < uvs.size() else Vector2.ZERO)
		var idx = src[Mesh.ARRAY_INDEX]
		if idx == null:
			for k in verts.size():
				g.i.append(base + k)
		else:
			for k: int in idx:
				g.i.append(base + k)


## 굳힌 메시의 첫 재질에서 텍스처를 꺼낸다(MultiMesh 셰이더에 넘길 때)
static func texture_of(mesh: Mesh) -> Texture2D:
	for s in mesh.get_surface_count():
		var m := mesh.surface_get_material(s) as BaseMaterial3D
		if m and m.albedo_texture:
			return m.albedo_texture
	return null
