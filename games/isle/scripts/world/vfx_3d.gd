class_name Vfx3D
extends Node3D
## 원소·스킬별 전용 3D VFX 시스템 (Blender .glb 메시 + 커스텀 Fresnel/충격파 셰이더).
## 투사체 8원소 MultiMesh, 4종 낙하(벼락·운석·물기둥·빛창), 4종 장판(가시·소용돌이·어둠·용암),
## 충격파 돔·회오리 검기·솟는 뿌리·3D 오라 궤도를 통합 관리한다.

const MESH_SHADER := preload("res://shaders/vfx_mesh.gdshader")
const DOME_SHADER := preload("res://shaders/vfx_dome.gdshader")

const PROJ_FILES := [
	"vfx/vfx_proj_sun.glb",
	"vfx/vfx_proj_moon.glb",
	"vfx/vfx_proj_fire.glb",
	"vfx/vfx_proj_air.glb",
	"vfx/vfx_proj_water.glb",
	"vfx/vfx_proj_earth.glb",
	"vfx/vfx_proj_plant.glb",
	"vfx/vfx_proj_animal.glb",
]

const MAX_ITEMS := 96
const EVO_GLOW := Color("#FFF0A6")

static var _mesh_cache: Dictionary = {}

var _proj_mm: Array[MultiMesh] = []
var _proj_counts: PackedInt32Array = PackedInt32Array()
var _items: Array[Dictionary] = []
var _zones: Array[Dictionary] = []
var _auras: Array[MeshInstance3D] = []
var _time := 0.0


func _ready() -> void:
	_ensure_projs()


func _ensure_projs() -> void:
	if not _proj_mm.is_empty():
		return
	_proj_counts.resize(PROJ_FILES.size())
	for i in PROJ_FILES.size():
		var mesh := _load_mesh(PROJ_FILES[i])
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = mesh
		mm.instance_count = 32
		mm.visible_instance_count = 0
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := ShaderMaterial.new()
		mat.shader = MESH_SHADER
		mat.set_shader_parameter(&"tint", Color.WHITE)
		mat.set_shader_parameter(&"energy", 1.85)
		mat.set_shader_parameter(&"scroll_speed", 7.0)
		mmi.material_override = mat
		add_child(mmi)
		_proj_mm.append(mm)


static func _load_mesh(rel_path: String) -> Mesh:
	if _mesh_cache.has(rel_path):
		return _mesh_cache[rel_path]
	var scene := Models.spawn(rel_path)
	var found: Mesh = null
	for child in scene.find_children("*", "MeshInstance3D", true, false):
		var mi := child as MeshInstance3D
		if mi and mi.mesh:
			found = mi.mesh
			break
	scene.free()
	if found == null:
		found = SphereMesh.new()
	_mesh_cache[rel_path] = found
	return found


func _make_inst(rel_path: String, color: Color, use_dome := false, energy := 1.75, scroll := 5.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _load_mesh(rel_path)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = DOME_SHADER if use_dome else MESH_SHADER
	mat.set_shader_parameter(&"tint", color)
	mat.set_shader_parameter(&"energy", energy)
	mat.set_shader_parameter(&"alpha_mul", 1.0)
	if not use_dome:
		mat.set_shader_parameter(&"scroll_speed", scroll)
	mi.material_override = mat
	add_child(mi)
	return mi


## 원소별 3D 투사체 MultiMesh 갱신 (8종 서로 다른 형상 + 고유 회전 애니메이션)
func draw_projs(positions: PackedVector2Array, velocities: PackedVector2Array, looks: PackedInt32Array) -> void:
	_ensure_projs()
	for k in _proj_counts.size():
		_proj_counts[k] = 0
	for i in positions.size():
		var look := looks[i] if i < looks.size() else 0
		var evo := look >= Powers.LOOK_EVO
		var el := look % Powers.LOOK_EVO
		if el < 0 or el >= _proj_mm.size():
			el = 0
		var idx := _proj_counts[el]
		var mm := _proj_mm[el]
		if idx >= mm.instance_count:
			mm.instance_count = maxi(32, mm.instance_count * 2)
		var v := velocities[i]
		var dir := Vector3(v.x, 0.0, v.y)
		var b := Basis.IDENTITY
		if dir.length_squared() > 0.0001:
			b = Basis.looking_at(dir.normalized(), Vector3.UP)
		var sc := 1.45 if evo else 1.0
		match el:
			Powers.El.MOON:
				b = b.rotated(Vector3.UP, _time * 10.0 + i)
				sc *= 1.15
			Powers.El.EARTH:
				b = b.rotated(Vector3(1.0, 0.6, 0.3).normalized(), _time * 8.0 + i)
			Powers.El.AIR:
				b = b.rotated(b.z, _time * 12.0 + i)
			Powers.El.WATER:
				sc *= 1.2
			Powers.El.ANIMAL:
				b = b.rotated(b.z, sin(_time * 14.0 + i) * 0.4)
		var col: Color = EVO_GLOW if evo else Powers.EL_COLORS[el].lightened(0.28)
		var y := 0.78 + (0.08 * sin(_time * 10.0 + i) if el == Powers.El.WATER else 0.0)
		mm.set_instance_transform(idx, Transform3D(b.scaled(Vector3.ONE * sc), Vector3(positions[i].x, y, positions[i].y)))
		mm.set_instance_color(idx, col)
		_proj_counts[el] = idx + 1
	for k in _proj_mm.size():
		_proj_mm[k].visible_instance_count = _proj_counts[k]


## 단발 3D VFX 스폰 (크기·이동·3축 회전·알파 페이드)
func spawn(rel_path: String, pos: Vector3, color: Color, life: float,
		scale_from: Vector3, scale_to: Vector3,
		vel := Vector3.ZERO, spin := Vector3.ZERO,
		use_dome := false, energy := 1.8, scroll := 6.0) -> void:
	if _items.size() >= MAX_ITEMS:
		var old: Dictionary = _items.pop_front()
		if is_instance_valid(old.node):
			old.node.queue_free()
	var mi := _make_inst(rel_path, color, use_dome, energy, scroll)
	mi.position = pos
	mi.scale = scale_from
	mi.rotation.y = randf() * TAU if spin.y != 0.0 else 0.0
	_items.append({
		node = mi, mat = mi.material_override as ShaderMaterial,
		age = 0.0, life = maxf(life, 0.05),
		s0 = scale_from, s1 = scale_to,
		vel = vel, spin = spin, dome = use_dome,
	})


## 충격파 돔 (폭발·파동·낙하 임팩트)
func dome(at: Vector2, r: float, color: Color, life := 0.42, height_mul := 0.75) -> void:
	spawn("vfx/vfx_dome.glb", Vector3(at.x, 0.04, at.y), color.lightened(0.2), life,
		Vector3(r * 0.2, r * 0.15, r * 0.2), Vector3(r * 1.05, r * height_mul, r * 1.05),
		Vector3.ZERO, Vector3(0.0, 1.5, 0.0), true, 2.0)


## 원소별 4종 낙하 연출 (벼락 / 거대 운석 / 나선 물기둥 / 황금 빛창)
func strike(at: Vector2, r: float, id: StringName, color: Color, evo := false) -> void:
	var d: Dictionary = Powers.DEFS.get(id, {})
	var el: int = d.el[0] if not d.is_empty() else Powers.El.AIR
	var spirit: StringName = d.get("spirit", &"")
	var c := EVO_GLOW if evo else color.lightened(0.18)
	var p := Vector3(at.x, 0.0, at.y)
	if spirit == &"bolt" or el == Powers.El.AIR:
		# 3D 지그재그 벼락 기둥 + 번쩍 충격파 돔
		spawn("vfx/vfx_strike_bolt.glb", p, c, 0.34,
			Vector3(1.1, 1.0, 1.1), Vector3(0.35, 1.15, 0.35),
			Vector3.ZERO, Vector3(0.0, 8.0, 0.0), false, 2.5, 12.0)
		dome(at, r, c, 0.36, 0.6)
	elif el == Powers.El.EARTH or el == Powers.El.FIRE:
		# 하늘에서 내리꽂히는 거대 3D 바위/운석 + 솟아오르는 파편
		spawn("vfx/vfx_strike_meteor.glb", p + Vector3(0.0, 9.0, 0.0), c, 0.26,
			Vector3.ONE * (r * 0.45), Vector3.ONE * (r * 0.65),
			Vector3(0.0, -34.0, 0.0), Vector3(2.0, 4.0, 1.5), false, 2.0, 9.0)
		spawn("vfx/vfx_roots.glb", p, color, 0.55,
			Vector3(r * 0.7, 0.1, r * 0.7), Vector3(r * 1.1, r * 0.65, r * 1.1),
			Vector3.ZERO, Vector3.ZERO, false, 1.6, 4.0)
		dome(at, r * 1.1, c, 0.45, 0.7)
	elif el == Powers.El.WATER:
		# 땅에서 솟아오르는 나선 3D 물기둥
		spawn("vfx/vfx_strike_geyser.glb", p, c, 0.52,
			Vector3(r * 0.4, 0.15, r * 0.4), Vector3(r * 0.75, 1.35, r * 0.75),
			Vector3.ZERO, Vector3(0.0, 9.0, 0.0), false, 2.1, 10.0)
		dome(at, r, c, 0.45, 0.5)
	else:
		# 황금/달빛/자연 3D 성광 창 낙하
		spawn("vfx/vfx_strike_spear.glb", p + Vector3(0.0, 7.0, 0.0), c, 0.36,
			Vector3(r * 0.45, 1.1, r * 0.45), Vector3(r * 0.6, 1.0, r * 0.6),
			Vector3(0.0, -20.0, 0.0), Vector3(0.0, 6.0, 0.0), false, 2.3, 8.0)
		dome(at, r, c, 0.44, 0.85)


## 폭발/파동/속박 스킬별 차별화된 3D 연출
func burst(at: Vector2, r: float, id: StringName, color: Color, evo := false) -> void:
	var d: Dictionary = Powers.DEFS.get(id, {})
	var el: int = d.el[0] if not d.is_empty() else -1
	var p := Vector3(at.x, 0.05, at.y)
	var c := EVO_GLOW if evo else color.lightened(0.15)
	if el == Powers.El.AIR or id == &"gale":
		# 돌개바람: 회전하는 3D 다중 검기 회오리
		spawn("vfx/vfx_slash_ring.glb", p, c, 0.48,
			Vector3(r * 0.25, 0.7, r * 0.25), Vector3(r * 1.15, 1.2, r * 1.15),
			Vector3.ZERO, Vector3(0.0, 12.0, 0.0), false, 2.2, 8.0)
		dome(at, r * 0.9, c, 0.35, 0.45)
	elif el == Powers.El.EARTH or el == Powers.El.PLANT or id == &"mountain_wall":
		# 대지/뿌리: 3D 돌기둥·가시뿌리 원형 융기
		spawn("vfx/vfx_roots.glb", p, c, 0.62,
			Vector3(r * 0.8, 0.05, r * 0.8), Vector3(r * 1.05, 1.35, r * 1.05),
			Vector3.ZERO, Vector3.ZERO, false, 1.85, 4.0)
		dome(at, r, color, 0.42, 0.55)
	elif el == Powers.El.WATER:
		# 물결/소용돌이 폭발
		spawn("vfx/vfx_zone_whirlpool.glb", p, c, 0.55,
			Vector3(r * 0.3, 0.5, r * 0.3), Vector3(r * 1.15, 1.1, r * 1.15),
			Vector3.ZERO, Vector3(0.0, -9.0, 0.0), false, 2.0, 7.0)
		dome(at, r, c, 0.42, 0.5)
	elif el == Powers.El.MOON or (not d.is_empty() and d.shape == &"pulse"):
		# 공포/어둠 파동: 검은보라 충격파 돔 + 어둠 기둥
		dome(at, r, color, 0.52, 0.9)
		spawn("vfx/vfx_zone_shadow.glb", p, c, 0.58,
			Vector3(r * 0.4, 0.2, r * 0.4), Vector3(r * 1.05, 1.2, r * 1.05),
			Vector3.ZERO, Vector3(0.0, -4.0, 0.0), false, 1.9, 6.0)
	else:
		# 화염·일반 폭발: 3D 충격파 돔 + 회전 슬래시
		dome(at, r, c, 0.44, 0.78)
		spawn("vfx/vfx_slash_ring.glb", p, color, 0.38,
			Vector3(r * 0.3, 0.4, r * 0.3), Vector3(r * 1.1, 0.9, r * 1.1),
			Vector3.ZERO, Vector3(0.0, 7.0, 0.0), false, 1.9, 6.0)


## 원소별 4종 지속 3D 장판 (가시덤불 / 소용돌이 / 어둠 기둥 / 용암 화염)
func add_zone(at: Vector2, r: float, life: float, id: StringName, color: Color, evo := false) -> void:
	var d: Dictionary = Powers.DEFS.get(id, {})
	var el: int = d.el[0] if not d.is_empty() else Powers.El.PLANT
	var mesh_path := "vfx/vfx_zone_thorns.glb"
	var spin_y := 0.25
	match el:
		Powers.El.WATER, Powers.El.AIR:
			mesh_path = "vfx/vfx_zone_whirlpool.glb"
			spin_y = -3.8
		Powers.El.MOON, Powers.El.ANIMAL:
			mesh_path = "vfx/vfx_zone_shadow.glb"
			spin_y = 1.6
		Powers.El.FIRE, Powers.El.SUN:
			mesh_path = "vfx/vfx_zone_lava.glb"
			spin_y = 1.2
		_:
			mesh_path = "vfx/vfx_zone_thorns.glb"
			spin_y = 0.2
	var c := EVO_GLOW.lerp(color, 0.45) if evo else color.lightened(0.15)
	var mi := _make_inst(mesh_path, c, false, 1.7 if not evo else 2.2, 4.5)
	mi.position = Vector3(at.x, 0.02, at.y)
	mi.scale = Vector3(r, 0.05, r)
	_zones.append({
		node = mi, mat = mi.material_override as ShaderMaterial,
		r = r, life = life, left = life, spin = spin_y,
	})


## 정령 주변 3D 회전 오라 궤도 (땅울림·깊은 떨림 등)
func update_auras(center: Vector2, auras: Array[Dictionary], dt: float) -> void:
	while _auras.size() < auras.size():
		_auras.append(_make_inst("vfx/vfx_aura_orbit.glb", Color.WHITE, false, 1.8, 5.0))
	for i in _auras.size():
		var mi := _auras[i]
		if i < auras.size():
			var a: Dictionary = auras[i]
			mi.visible = true
			mi.position = Vector3(center.x, 0.08 + i * 0.14, center.y)
			mi.scale = Vector3(a.r, 1.0 + i * 0.2, a.r)
			mi.rotation.y += dt * (1.8 if i % 2 == 0 else -2.3)
			var mat := mi.material_override as ShaderMaterial
			mat.set_shader_parameter(&"tint", EVO_GLOW if a.evo else a.color.lightened(0.2))
			mat.set_shader_parameter(&"alpha_mul", 0.72)
		else:
			mi.visible = false


func step(dt: float) -> void:
	_time += dt
	var i := 0
	while i < _items.size():
		var it: Dictionary = _items[i]
		it.age += dt
		if it.age >= it.life:
			if is_instance_valid(it.node):
				it.node.queue_free()
			_items.remove_at(i)
			continue
		var t: float = clampf(it.age / it.life, 0.0, 1.0)
		var ease_t := 1.0 - pow(1.0 - t, 2.2)
		var mi: MeshInstance3D = it.node
		mi.position += (it.vel as Vector3) * dt
		if mi.position.y < 0.02 and (it.vel as Vector3).y < 0.0:
			mi.position.y = 0.02
			it.vel = Vector3.ZERO
		mi.scale = (it.s0 as Vector3).lerp(it.s1 as Vector3, ease_t)
		mi.rotation += (it.spin as Vector3) * dt
		var mat: ShaderMaterial = it.mat
		var alpha := clampf((1.0 - t) * 1.45, 0.0, 1.0)
		mat.set_shader_parameter(&"alpha_mul", alpha)
		if it.dome:
			mat.set_shader_parameter(&"progress", t)
		i += 1

	var j := 0
	while j < _zones.size():
		var z: Dictionary = _zones[j]
		z.left -= dt
		if z.left <= 0.0:
			if is_instance_valid(z.node):
				z.node.queue_free()
			_zones.remove_at(j)
			continue
		var rise := clampf((z.life - z.left) / 0.25, 0.0, 1.0)
		var fall := clampf(z.left / 0.35, 0.0, 1.0)
		var k := rise * fall
		var mi: MeshInstance3D = z.node
		var r: float = z.r
		mi.scale = Vector3(r, maxf(0.05, k * (0.9 + 0.1 * sin(_time * 4.0 + j))), r)
		mi.rotation.y += z.spin * dt
		(z.mat as ShaderMaterial).set_shader_parameter(&"alpha_mul", k * 0.85)
		j += 1
