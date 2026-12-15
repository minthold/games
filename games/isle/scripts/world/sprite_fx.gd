class_name SpriteFx
extends Node3D
## 파티클 팩(Kenney) 그림으로 그리는 빛·번개·연기·자국. 그림마다 MultiMesh 하나에 모아 그린다.
## life가 0이면 이번 프레임에만 그린다(탄·회전 구슬처럼 매 프레임 자리가 바뀌는 것).

enum Face { CAMERA, GROUND, STREAK }

const TEX := {
	&"flare": "star_05", &"star": "star_06", &"glint": "star_04", &"ring": "circle_03", &"soft": "circle_05",
	&"magic": "magic_02", &"rune": "magic_01", &"smoke": "smoke_04", &"scorch": "scorch_02",
	&"bolt": "spark_06", &"bolt2": "spark_05", &"arc": "trace_03", &"trail": "trace_06", &"fire": "muzzle_02",
	&"twirl": "twirl_02", &"slash": "slash_03", &"dirt": "dirt_02", &"light": "light_02", &"flame": "flame_05",
}
## 어둡게 덮는 그림. 나머지는 더해서 빛난다.
const MIX: Array[StringName] = [&"smoke", &"scorch", &"dirt"]
const CAP := 700

var camera: Camera3D
var _layers := {}


class Layer:
	var mm: MultiMesh
	var p := PackedVector3Array()
	var b := PackedVector3Array()
	var v := PackedVector3Array()
	var face := PackedByteArray()
	var s0 := PackedFloat32Array()
	var s1 := PackedFloat32Array()
	var rot := PackedFloat32Array()
	var spin := PackedFloat32Array()
	var age := PackedFloat32Array()
	var life := PackedFloat32Array()
	var grav := PackedFloat32Array()
	var col := PackedColorArray()

	func remove(i: int) -> void:
		var l := p.size() - 1
		for arr: Variant in [p, b, v, face, s0, s1, rot, spin, age, life, grav, col]:
			arr[i] = arr[l]
		for arr: Variant in [p, b, v, face, s0, s1, rot, spin, age, life, grav, col]:
			arr.resize(l)


func _init() -> void:
	var quad := QuadMesh.new()
	var add := load("res://shaders/fx_add.gdshader") as Shader
	var mix := load("res://shaders/fx_mix.gdshader") as Shader
	for key: StringName in TEX:
		var mat := ShaderMaterial.new()
		mat.shader = mix if key in MIX else add
		mat.set_shader_parameter(&"tex", load("res://assets/art/fx/%s.png" % TEX[key]))
		mat.render_priority = -1 if key in MIX else 1
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = quad
		mm.instance_count = CAP
		mm.visible_instance_count = 0
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(Vector3(-1000, -50, -1000), Vector3(2000, 100, 2000))
		add_child(mi)
		var layer := Layer.new()
		layer.mm = mm
		_layers[key] = layer


## size: 그림 한 변(STREAK이면 폭). grow: 끝날 때 크기 배수. to: STREAK의 끝점.
func spawn(key: StringName, at: Vector3, color: Color, size: float, life: float, face := Face.CAMERA,
		grow := 1.0, vel := Vector3.ZERO, spin := 0.0, to := Vector3.ZERO, gravity := 0.0) -> void:
	var l: Layer = _layers[key]
	if l.p.size() >= CAP:
		l.remove(randi() % CAP)
	l.p.append(at)
	l.b.append(to)
	l.v.append(vel)
	l.face.append(face)
	l.s0.append(size)
	l.s1.append(size * grow)
	l.rot.append(randf() * TAU if face != Face.STREAK else 0.0)
	l.spin.append(spin)
	l.age.append(0.0)
	l.life.append(life)
	l.grav.append(gravity)
	l.col.append(color)


## 이번 프레임에만 그리는 빛
func glow(key: StringName, at: Vector3, color: Color, size: float, face := Face.CAMERA, to := Vector3.ZERO, rot := 0.0) -> void:
	spawn(key, at, color, size, 0.0, face, 1.0, Vector3.ZERO, 0.0, to)
	var l: Layer = _layers[key]
	l.rot[l.rot.size() - 1] = rot


## 두 점 사이를 잇는 줄(번개, 꼬리)
func streak(key: StringName, a: Vector3, b: Vector3, color: Color, width: float, life: float) -> void:
	spawn(key, a, color, width, life, Face.STREAK, 1.0, Vector3.ZERO, 0.0, b)


func update(dt: float) -> void:
	if camera == null:
		return
	var cb := camera.global_basis
	var cam_pos := camera.global_position
	for key: StringName in _layers:
		var l: Layer = _layers[key]
		var i := 0
		while i < l.p.size():
			if l.life[i] > 0.0 and l.age[i] >= l.life[i]:
				l.remove(i)
				continue
			i += 1
		var n := l.p.size()
		for j in n:
			var lf := l.life[j]
			var k := l.age[j] / lf if lf > 0.0 else 0.0
			var size := lerpf(l.s0[j], l.s1[j], 1.0 - (1.0 - k) * (1.0 - k))
			var r := l.rot[j] + l.spin[j] * l.age[j]
			var at := l.p[j]
			var basis: Basis
			match l.face[j]:
				Face.CAMERA:
					var x := cb.x * cos(r) + cb.y * sin(r)
					var y := cb.y * cos(r) - cb.x * sin(r)
					basis = Basis(x * size, y * size, cb.z)
				Face.GROUND:
					basis = Basis(Vector3(cos(r), 0, sin(r)) * size, Vector3(-sin(r), 0, cos(r)) * size, Vector3.UP)
				_:
					var axis := l.b[j] - at
					var side := axis.cross(cam_pos - at).normalized() * size
					basis = Basis(side, axis, side.cross(axis).normalized())
					at = (at + l.b[j]) * 0.5
			l.mm.set_instance_transform(j, Transform3D(basis, at))
			var c := l.col[j]
			var fade := 1.0
			if lf > 0.0:
				fade = minf(1.0, 0.4 + k * 12.0) * sqrt(1.0 - k)
			l.mm.set_instance_color(j, Color(c.r, c.g, c.b, c.a * fade))
		l.mm.visible_instance_count = n
		i = 0
		while i < l.p.size():
			if l.life[i] <= 0.0:
				l.remove(i)
				continue
			l.age[i] += dt
			l.v[i].y -= l.grav[i] * dt
			l.p[i] += l.v[i] * dt
			i += 1


## 튀는 불티 n개
func burst(at: Vector3, color: Color, n: int, size := 0.25, speed := 3.0, life := 0.45) -> void:
	for i in n:
		var dir := Vector3(randf_range(-1, 1), randf_range(0.4, 1.4), randf_range(-1, 1)).normalized()
		spawn(&"glint", at, color, size * randf_range(2.4, 4.0), life * randf_range(0.7, 1.2), Face.CAMERA, 0.2,
				dir * speed * randf_range(0.5, 1.2), randf_range(-3, 3), Vector3.ZERO, 9.0)
