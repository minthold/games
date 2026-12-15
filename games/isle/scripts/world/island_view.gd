class_name IslandView
extends Node3D
## 섬 3D: 땅(격자 칸을 낮은 다각형 판으로), 바다, 빛, 카메라. 카메라는 비스듬히 위에서 따라간다(기획서 6.2).

const CAM_PITCH := deg_to_rad(50.0)
const CAM_DIST := 34.0
const CAM_FOV := 40.0

var island: Island
var camera: Camera3D
var _follow := Vector3.ZERO


## clear: 꾸밈을 두지 않을 자리(섬사람 마을)
var _clear := PackedVector2Array()


func _init(island_in: Island, clear := PackedVector2Array()) -> void:
	island = island_in
	_clear = clear
	_build_environment()
	_build_land()
	_build_sea()
	_build_camera()


func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Style.SEA
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#9DB4C8")
	env.ambient_light_energy = 0.4
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.2
	env.adjustment_contrast = 1.08
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.1
	env.fog_enabled = true
	env.fog_light_color = Style.SEA.lightened(0.15)
	env.fog_density = 0.004
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("#FFE2B8")
	sun.light_energy = 1.0
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 70.0
	sun.rotation = Vector3(deg_to_rad(-52), deg_to_rad(-35), 0)
	add_child(sun)


const BLIGHT_COLOR := Color("#3B3042")
## 침략 카드가 고른 땅을 섬 위에 칠한다(약탈 = 붉은빛, 건설 = 노란빛)
const RAVAGE_TINT := Color("#E0563B")
const BUILD_TINT := Color("#F2C94C")

var _land: MeshInstance3D
var _land_mat: ShaderMaterial
var _overlays: Array[MeshInstance3D] = []
var _overlay_mats: Array[StandardMaterial3D] = []


func _build_land() -> void:
	_land_mat = ShaderMaterial.new()
	_land_mat.shader = preload("res://shaders/land.gdshader")
	_land = MeshInstance3D.new()
	_land.material_override = _land_mat
	_land.position.y = -0.6
	add_child(_land)
	recolor(PackedInt32Array())
	_build_overlays()
	_build_decor()


## 오염 정도(지역별)에 따라 땅 색을 다시 칠한다.
func recolor(blight: PackedInt32Array) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c := Island.CELL
	for cell in island.land_cells():
		var p := Island.center_of(cell)
		var r := island.region[cell.y * Island.N + cell.x]
		var base: Color = Island.LAND_COLORS[island.region_land[r]]
		var color := base
		var coast := _coast(cell)
		if coast > 0:
			color = color.lerp(SAND, 0.75 if coast == 1 else 0.3)
		var b := blight[r] if r < blight.size() else 0
		if b > 0:
			color = color.lerp(BLIGHT_COLOR, minf(0.55 + 0.15 * b, 0.9))
		var h := 0.6
		_quad(st, Vector3(p.x - c / 2, h, p.y - c / 2), Vector3(c, 0, 0), Vector3(0, 0, c), Vector3.UP, color)
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if island.is_land_cell(cell + d):
				continue
			var n := Vector3(d.x, 0, d.y)
			var side := Vector3(-d.y, 0, d.x) * c
			var corner := Vector3(p.x, h, p.y) + n * (c / 2) - side / 2
			_quad(st, corner, side, Vector3(0, -2.0, 0), n, CLIFF)
	st.generate_normals()
	_land.mesh = st.commit()


const SAND := Color("#D8C590")
const CLIFF := Color("#9A8468")


## 바다와 얼마나 가까운지: 1 = 바다에 닿음, 2 = 한 칸 안쪽, 0 = 안쪽
func _coast(cell: Vector2i) -> int:
	for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		if not island.is_land_cell(cell + d):
			return 1
	for d: Vector2i in [Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2), Vector2i(0, -2), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
		if not island.is_land_cell(cell + d):
			return 2
	return 0


func _build_overlays() -> void:
	for land in Island.Land.size():
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var c := Island.CELL
		for r in Island.REGIONS:
			if island.region_land[r] != land:
				continue
			for cell: Vector2i in island.region_cells[r]:
				var p := Island.center_of(cell)
				_quad(st, Vector3(p.x - c / 2, 0.03, p.y - c / 2), Vector3(c, 0, 0), Vector3(0, 0, c), Vector3.UP, Color.WHITE)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(1, 1, 1, 0)
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		add_child(mi)
		_overlays.append(mi)
		_overlay_mats.append(mat)


## 침략 카드가 고른 땅 종류를 깜빡이며 보여 준다. urgency 0~1(약탈이 가까울수록 진하게)
func show_targets(ravage: int, build: int, urgency: float, time: float) -> void:
	for land in _overlays.size():
		var tint := Color(0, 0, 0, 0)
		if land == ravage:
			tint = Color(RAVAGE_TINT, 0.12 + 0.22 * urgency * (0.6 + 0.4 * sin(time * 6.0)))
		elif land == build:
			tint = Color(BUILD_TINT, 0.10)
		_overlays[land].visible = tint.a > 0.0
		_overlay_mats[land].albedo_color = tint


## 땅 종류마다 꾸밈(Quaternius 자연 팩, Kenney 해적 키트 야자수). 막지 않는 장식이다.
## [모델, 칸마다 나올 확률, 최소 크기, 최대 크기, 그림자]
const DECOR := [
	[
		["nature/Rock_Medium_1.gltf", 0.05, 0.45, 0.8, true], ["nature/Rock_Medium_2.gltf", 0.05, 0.45, 0.8, true],
		["nature/Rock_Medium_3.gltf", 0.04, 0.4, 0.7, true], ["nature/Pine_1.gltf", 0.04, 0.38, 0.5, true],
		["nature/Pine_3.gltf", 0.04, 0.38, 0.5, true], ["nature/Pebble_Round_1.gltf", 0.18, 1.2, 2.2, false],
		["nature/Pebble_Round_3.gltf", 0.12, 1.2, 2.2, false], ["nature/Grass_Wispy_Short.gltf", 0.25, 0.6, 0.9, false],
	],
	[
		["nature/Grass_Wispy_Tall.gltf", 0.22, 0.6, 1.0, false], ["nature/Fern_1.gltf", 0.1, 0.6, 0.9, false],
		["nature/Plant_1.gltf", 0.06, 0.6, 0.9, false], ["nature/Mushroom_Common.gltf", 0.03, 1.0, 1.6, false],
		["nature/Clover_1.gltf", 0.08, 0.8, 1.2, false], ["nature/Pine_2.gltf", 0.015, 0.35, 0.45, true],
	],
	[
		["nature/CommonTree_1.gltf", 0.05, 0.38, 0.55, true], ["nature/CommonTree_2.gltf", 0.05, 0.38, 0.55, true],
		["nature/CommonTree_3.gltf", 0.04, 0.32, 0.45, true], ["nature/CommonTree_5.gltf", 0.05, 0.38, 0.55, true],
		["nature/TwistedTree_1.gltf", 0.006, 0.16, 0.2, true], ["nature/Bush_Common_Flowers.gltf", 0.1, 0.6, 0.9, true],
		["nature/Fern_1.gltf", 0.1, 0.6, 1.0, false], ["nature/Grass_Common_Tall.gltf", 0.18, 0.7, 1.1, false],
		["nature/Flower_3_Group.gltf", 0.08, 0.6, 0.9, false], ["nature/Flower_4_Group.gltf", 0.06, 0.6, 0.9, false],
	],
	[
		["pirate/palm-straight.glb", 0.03, 0.6, 0.8, true], ["pirate/palm-bend.glb", 0.03, 0.6, 0.8, true],
		["pirate/rocks-sand-a.glb", 0.02, 0.22, 0.35, true], ["pirate/rocks-sand-b.glb", 0.015, 0.22, 0.35, true],
		["nature/Grass_Wispy_Short.gltf", 0.08, 0.5, 0.8, false], ["nature/Pebble_Round_2.gltf", 0.08, 1.2, 2.0, false],
	],
]
const SWAY := {
	&"Leaves_NormalTree": 0.35, &"Leaves_Pine": 0.25, &"Leaves_TwistedTree": 0.3,
	&"Grass": 4.0, &"Leaves": 2.0, &"Flowers": 2.0,
}
const NATURE_SHADER := preload("res://shaders/nature.gdshader")


func _build_decor() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = island.seed_value + 99
	for land in DECOR.size():
		for item: Array in DECOR[land]:
			var xforms: Array[Transform3D] = []
			for r in Island.REGIONS:
				if island.region_land[r] != land:
					continue
				for cell: Vector2i in island.region_cells[r]:
					if rng.randf() > item[1]:
						continue
					var p := Island.center_of(cell) + Vector2(rng.randf_range(-0.9, 0.9), rng.randf_range(-0.9, 0.9))
					if _near_clear(p):
						continue
					var sc := rng.randf_range(item[2], item[3])
					xforms.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * sc), Vector3(p.x, 0, p.y)))
			if xforms.is_empty():
				continue
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = _foliage(item[0])
			mm.instance_count = xforms.size()
			for i in xforms.size():
				mm.set_instance_transform(i, xforms[i])
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if item[4] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi)


static var _foliage_cache := {}


## 모델을 한 메시로 굳히고 재질을 숲 공통 셰이더(바람에 흔들림, 부드러운 빛)로 바꾼다
static func _foliage(path: String) -> Mesh:
	if _foliage_cache.has(path):
		return _foliage_cache[path]
	var mesh: ArrayMesh = Models.baked(path).duplicate()
	for sidx in mesh.get_surface_count():
		var src := mesh.surface_get_material(sidx)
		var m := ShaderMaterial.new()
		m.shader = NATURE_SHADER
		var base := src as BaseMaterial3D
		if base:
			m.set_shader_parameter(&"albedo_tex", base.albedo_texture)
			m.set_shader_parameter(&"tint", base.albedo_color)
		if path.begins_with("pirate/palm"):
			m.set_shader_parameter(&"tint", Color(0.7, 0.92, 0.62))
		m.set_shader_parameter(&"sway", SWAY.get(StringName(src.resource_name if src else ""), 0.0))
		mesh.surface_set_material(sidx, m)
	_foliage_cache[path] = mesh
	return mesh


func _near_clear(p: Vector2) -> bool:
	for c in _clear:
		if c.distance_squared_to(p) < 30.0:
			return true
	return false


func _quad(st: SurfaceTool, o: Vector3, a: Vector3, b: Vector3, _n: Vector3, color: Color) -> void:
	st.set_color(color)
	for v: Vector3 in [o, o + a, o + b, o + a, o + a + b, o + b]:
		st.add_vertex(v)


func _build_sea() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(400, 400)
	plane.subdivide_width = 0
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/sea.gdshader")
	var mi := MeshInstance3D.new()
	mi.mesh = plane
	mi.material_override = mat
	mi.position.y = -0.35
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_build_foam()


## 해안선을 따라 바깥으로 퍼지는 물거품 띠
func _build_foam() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c := Island.CELL
	var w := 2.2
	for cell in island.land_cells():
		var p := Island.center_of(cell)
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if island.is_land_cell(cell + d):
				continue
			var n := Vector3(d.x, 0, d.y)
			var side := Vector3(-d.y, 0, d.x)
			var o := Vector3(p.x, -0.3, p.y) + n * (c / 2)
			var a0 := o - side * (c / 2 + w * 0.5)
			var a1 := o + side * (c / 2 + w * 0.5)
			var b0 := a0 + n * w
			var b1 := a1 + n * w
			for v: Array in [[a0, 0.0], [a1, 0.0], [b0, 1.0], [a1, 0.0], [b1, 1.0], [b0, 1.0]]:
				st.set_uv(Vector2(0, v[1]))
				st.add_vertex(v[0])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/foam.gdshader")
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _build_camera() -> void:
	camera = Camera3D.new()
	camera.fov = CAM_FOV
	camera.far = 300.0
	add_child(camera)
	follow(Vector3.ZERO, true)


## 카메라가 따라갈 곳(정령). snap이면 바로 옮긴다.
var _shake := 0.0


## 화면 흔들기(세기 0~1, 줄어든다)
func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


func follow(at: Vector3, snap := false) -> void:
	_follow = at if snap else _follow.lerp(at, 0.15)
	var back := Vector3(0, sin(CAM_PITCH), cos(CAM_PITCH)) * CAM_DIST
	var jitter := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * _shake * 0.6
	_shake = maxf(0.0, _shake - 0.04)
	camera.transform = Transform3D(Basis.looking_at(-back, Vector3.UP), _follow + back + jitter)
