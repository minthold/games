class_name IslandView
extends Node3D
## 섬 3D: 땅(격자 칸을 낮은 다각형 판으로), 바다, 빛, 카메라. 카메라는 비스듬히 위에서 따라간다(기획서 6.2).

const CAM_PITCH := deg_to_rad(50.0)
const CAM_DIST := 34.0
const CAM_FOV := 40.0

var island: Island
var camera: Camera3D
var _follow := Vector3.ZERO


func _init(island_in: Island) -> void:
	island = island_in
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
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_bloom = 0.05
	env.fog_enabled = true
	env.fog_light_color = Style.SEA.lightened(0.15)
	env.fog_density = 0.004
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("#FFE2B8")
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 70.0
	sun.rotation = Vector3(deg_to_rad(-52), deg_to_rad(-35), 0)
	add_child(sun)


func _build_land() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := Island.N
	var c := Island.CELL
	for cell in island.land_cells():
		var p := Island.center_of(cell)
		var h := 0.6
		var color := Style.MOSS.lerp(Color("#6F9A55"), float((cell.x * 7 + cell.y * 13) % 5) / 8.0)
		_quad(st, Vector3(p.x - c / 2, h, p.y - c / 2), Vector3(c, 0, 0), Vector3(0, 0, c), Vector3.UP, color)
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if island.is_land_cell(cell + d):
				continue
			var n := Vector3(d.x, 0, d.y)
			var side := Vector3(-d.y, 0, d.x) * c
			var corner := Vector3(p.x, h, p.y) + n * (c / 2) - side / 2
			_quad(st, corner, side, Vector3(0, -2.0, 0), n, Color("#8A6B4A"))
	st.generate_normals()
	var mesh := st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position.y = -0.6
	add_child(mi)


func _quad(st: SurfaceTool, o: Vector3, a: Vector3, b: Vector3, _n: Vector3, color: Color) -> void:
	st.set_color(color)
	for v: Vector3 in [o, o + a, o + b, o + a, o + a + b, o + b]:
		st.add_vertex(v)


func _build_sea() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(400, 400)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(Style.SEA.lightened(0.12), 0.92)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	var mi := MeshInstance3D.new()
	mi.mesh = plane
	mi.material_override = mat
	mi.position.y = -0.35
	add_child(mi)


func _build_camera() -> void:
	camera = Camera3D.new()
	camera.fov = CAM_FOV
	camera.far = 300.0
	add_child(camera)
	follow(Vector3.ZERO, true)


## 카메라가 따라갈 곳(정령). snap이면 바로 옮긴다.
func follow(at: Vector3, snap := false) -> void:
	_follow = at if snap else _follow.lerp(at, 0.15)
	var back := Vector3(0, sin(CAM_PITCH), cos(CAM_PITCH)) * CAM_DIST
	camera.transform = Transform3D(Basis.looking_at(-back, Vector3.UP), _follow + back)
