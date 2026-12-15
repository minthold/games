class_name EnemyView
extends Node3D
## 침략자 그리기: 종류마다 MultiMeshInstance3D 하나. 두 틱 사이를 보간해서 그린다(기획서 7.2).

## 종류별 크기(몸 메시는 1.2m 사람 기준)
const SCALE: Array[float] = [1.0, 0.95, 1.5, 3.2, 2.0, 0.85, 1.35, 1.0, 1.05]
## 보스 종류별 물들임(0 = 그대로)
const BOSS_TINT: Array[Color] = [Color.WHITE, Color("#9DB8FF"), Color("#D59BFF")]
## 인스턴스마다: 변환 12 + 색 4 + 사용자 값 4
const FLOATS := 20

var sim: EnemySim
var _mm: Array[MultiMesh] = []
var _buf: Array[PackedFloat32Array] = []
var _yaw := PackedFloat32Array()


func _init(sim_in: EnemySim) -> void:
	sim = sim_in
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/invader.gdshader")
	for k in EnemySim.Kind.size():
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = Meshes.invader(k)
		mm.mesh.surface_set_material(0, mat)
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if k in [EnemySim.Kind.BRUTE, EnemySim.Kind.BOSS, EnemySim.Kind.ELITE, EnemySim.Kind.SHIELD] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_mm.append(mm)
		_buf.append(PackedFloat32Array())


## alpha = 지난 틱에서 다음 틱까지 지난 비율(0~1)
func draw(alpha: float) -> void:
	var counts := PackedInt32Array()
	counts.resize(_mm.size())
	for k in _mm.size():
		if _buf[k].size() < sim.count * FLOATS:
			_buf[k].resize(maxi(256, sim.count * 2) * FLOATS)
	if _yaw.size() < sim.pos.size():
		_yaw.resize(sim.pos.size())
	for i in sim.count:
		var k := sim.kind[i]
		var a := sim.prev[i]
		var b := sim.pos[i]
		var p := a.lerp(b, alpha)
		var mv := b - a
		if mv.length_squared() > 0.00001:
			_yaw[i] = atan2(-mv.x, -mv.y)
		var s := SCALE[k]
		var tint := Color.WHITE
		if k == EnemySim.Kind.BOSS:
			tint = BOSS_TINT[mini(sim.aux[i], BOSS_TINT.size() - 1)]
			s *= 1.0 + 0.12 * sim.aux[i]
		var c := cos(_yaw[i]) * s
		var sn := sin(_yaw[i]) * s
		var buf := _buf[k]
		var o := counts[k] * FLOATS
		# 행 우선 3×4 변환, 색(흰색 = 메시 색 그대로), 사용자 값
		buf[o] = c; buf[o + 1] = 0.0; buf[o + 2] = sn; buf[o + 3] = p.x
		buf[o + 4] = 0.0; buf[o + 5] = s; buf[o + 6] = 0.0; buf[o + 7] = 0.0
		buf[o + 8] = -sn; buf[o + 9] = 0.0; buf[o + 10] = c; buf[o + 11] = p.y
		buf[o + 12] = tint.r; buf[o + 13] = tint.g; buf[o + 14] = tint.b; buf[o + 15] = 1.0
		buf[o + 16] = float(i % 97) / 97.0; buf[o + 17] = clampf(sim.hit[i] / 0.12, 0.0, 1.0); buf[o + 18] = 0.0; buf[o + 19] = 0.0
		counts[k] += 1
	for k in _mm.size():
		var mm := _mm[k]
		var need := _buf[k].size() / FLOATS
		if mm.instance_count != need:
			mm.instance_count = need
		mm.buffer = _buf[k]
		mm.visible_instance_count = counts[k]
