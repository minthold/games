class_name EnemyView
extends Node3D
## 침략자 그리기: Kenney 미니 캐릭터를 걸음 자세 FRAMES장으로 굳혀 (종류 × 프레임)마다 MultiMesh 하나로 그린다.
## 두 틱 사이를 보간한다(기획서 7.2).

## 종류별 모델, 크기(1.2m 사람 기준), 물들임, 손에 든 소품
const LOOKS: Array[Dictionary] = [
	{model = "character-soldier", scale = 1.0, tint = Color("#C0392B")},
	{model = "character-worker", scale = 0.95, tint = Color("#C9822F")},
	{model = "character-raider", scale = 1.5, tint = Color("#7E1F1F")},
	{model = "character-knight", scale = 3.2, tint = Color("#8A1C2C"), crest = "custom/boss_crest.glb"},
	{model = "character-knight", scale = 2.0, tint = Color("#F2C230")},
	{model = "character-male-a", scale = 0.85, tint = Color("#E0662A")},
	{model = "character-soldier", scale = 1.35, tint = Color("#5B6F9A"), prop = "shield-round"},
	{model = "character-female-c", scale = 1.0, tint = Color("#4F8A3A"), prop = "weapon-shooter"},
	{model = "character-male-c", scale = 1.05, tint = Color("#2E2A2A")},
]
## 미니 캐릭터 키(0.78m)를 1.2m 사람으로
const UNIT := 1.55
const FRAMES := 4
const WALK_LEN := 0.6667
## 보스 종류별 물들임
const BOSS_TINT: Array[Color] = [Color("#8A1C2C"), Color("#2B4C9B"), Color("#6A2B9B")]
## 인스턴스마다: 변환 12 + 색 4 + 사용자 값 4
const FLOATS := 20
const PROP_XFORM := {
	"shield-round": Transform3D(Basis(Vector3.UP, 0.4), Vector3(0.3, 0.34, 0.14)),
	"weapon-shooter": Transform3D(Basis(), Vector3(-0.28, 0.32, 0.12)),
}

var sim: EnemySim
var _mm: Array[MultiMesh] = []
var _buf: Array[PackedFloat32Array] = []
var _yaw := PackedFloat32Array()
var _time := 0.0


func _init(sim_in: EnemySim) -> void:
	sim = sim_in
	for k in EnemySim.Kind.size():
		var look: Dictionary = LOOKS[k]
		var extra := []
		if look.has("prop"):
			extra.append({path = "mini/%s.glb" % look.prop, xform = PROP_XFORM[look.prop]})
		if look.has("crest"):
			extra.append({path = look.crest, xform = Transform3D.IDENTITY})
		for f in FRAMES:
			var mesh := Models.baked("mini/%s.glb" % look.model, &"walk", WALK_LEN * f / FRAMES, extra)
			var mat := ShaderMaterial.new()
			mat.shader = preload("res://shaders/invader.gdshader")
			mat.set_shader_parameter(&"albedo_tex", Models.texture_of(mesh))
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.use_custom_data = true
			var mi := MultiMeshInstance3D.new()
			if look.has("crest"):
				var dup := mesh.duplicate() as ArrayMesh
				dup.surface_set_material(0, mat)
				mm.mesh = dup
			else:
				mm.mesh = mesh
				mi.material_override = mat
			mi.multimesh = mm
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			add_child(mi)
			_mm.append(mm)
			_buf.append(PackedFloat32Array())


## alpha = 지난 틱에서 다음 틱까지 지난 비율(0~1)
func draw(alpha: float, delta := 1.0 / 60.0) -> void:
	_time += delta
	var counts := PackedInt32Array()
	counts.resize(_mm.size())
	if _yaw.size() < sim.pos.size():
		_yaw.resize(sim.pos.size())
	var per_kind := PackedInt32Array()
	per_kind.resize(EnemySim.Kind.size())
	for i in sim.count:
		per_kind[sim.kind[i]] += 1
	for m in _mm.size():
		var need := per_kind[m / FRAMES] * FLOATS
		if _buf[m].size() < need:
			_buf[m].resize(maxi(64, per_kind[m / FRAMES] * 2) * FLOATS)
	var tick := _time * FRAMES / WALK_LEN
	for i in sim.count:
		var k := sim.kind[i]
		var look: Dictionary = LOOKS[k]
		var a := sim.prev[i]
		var b := sim.pos[i]
		var p := a.lerp(b, alpha)
		var mv := b - a
		if mv.length_squared() > 0.00001:
			_yaw[i] = atan2(mv.x, mv.y)
		var s: float = look.scale * UNIT
		var tint: Color = look.get("tint", Color.WHITE)
		if k == EnemySim.Kind.BOSS:
			tint = BOSS_TINT[mini(sim.aux[i], BOSS_TINT.size() - 1)]
			s *= 1.0 + 0.12 * sim.aux[i]
		var f := int(tick / maxf(look.scale, 1.0) + float(i % 13) * 0.31) % FRAMES
		var m := k * FRAMES + f
		var c := cos(_yaw[i]) * s
		var sn := sin(_yaw[i]) * s
		var buf := _buf[m]
		var o := counts[m] * FLOATS
		# 행 우선 3×4 변환, 색, 사용자 값
		buf[o] = c; buf[o + 1] = 0.0; buf[o + 2] = sn; buf[o + 3] = p.x
		buf[o + 4] = 0.0; buf[o + 5] = s; buf[o + 6] = 0.0; buf[o + 7] = 0.0
		buf[o + 8] = -sn; buf[o + 9] = 0.0; buf[o + 10] = c; buf[o + 11] = p.y
		buf[o + 12] = tint.r; buf[o + 13] = tint.g; buf[o + 14] = tint.b; buf[o + 15] = 1.0
		buf[o + 16] = float(i % 97) / 97.0; buf[o + 17] = clampf(sim.hit[i] / 0.12, 0.0, 1.0); buf[o + 18] = 0.0; buf[o + 19] = 0.0
		counts[m] += 1
	for m in _mm.size():
		var mm := _mm[m]
		var need := _buf[m].size() / FLOATS
		if mm.instance_count != need:
			mm.instance_count = need
		if need > 0:
			mm.buffer = _buf[m]
		mm.visible_instance_count = counts[m]
