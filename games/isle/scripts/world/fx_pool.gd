class_name FxPool
extends MultiMeshInstance3D
## 작은 조각 효과(처치 파편, 불씨) 한꺼번에 그리기. 조각마다 노드를 만들지 않는다.

const CAP := 900

var _pos := PackedVector3Array()
var _vel := PackedVector3Array()
var _age := PackedFloat32Array()
var _life := PackedFloat32Array()
var _size := PackedFloat32Array()
var _color := PackedColorArray()


func _init() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = Meshes.ball(0.5, 4)
	mm.instance_count = CAP
	mm.visible_instance_count = 0
	multimesh = mm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func burst(at: Vector3, color: Color, n: int, size := 0.25, speed := 3.0, life := 0.45) -> void:
	for i in n:
		if _pos.size() >= CAP:
			var j := randi() % CAP
			_kill(j)
		var dir := Vector3(randf_range(-1, 1), randf_range(0.4, 1.4), randf_range(-1, 1)).normalized()
		_pos.append(at)
		_vel.append(dir * speed * randf_range(0.5, 1.2))
		_age.append(0.0)
		_life.append(life * randf_range(0.7, 1.2))
		_size.append(size * randf_range(0.6, 1.3))
		_color.append(color)


func _kill(i: int) -> void:
	var last := _pos.size() - 1
	_pos[i] = _pos[last]
	_vel[i] = _vel[last]
	_age[i] = _age[last]
	_life[i] = _life[last]
	_size[i] = _size[last]
	_color[i] = _color[last]
	_pos.resize(last)
	_vel.resize(last)
	_age.resize(last)
	_life.resize(last)
	_size.resize(last)
	_color.resize(last)


func update(dt: float) -> void:
	var i := 0
	while i < _pos.size():
		_age[i] += dt
		if _age[i] >= _life[i]:
			_kill(i)
			continue
		_vel[i].y -= 9.0 * dt
		_pos[i] += _vel[i] * dt
		if _pos[i].y < 0.05:
			_pos[i].y = 0.05
			_vel[i] *= 0.5
		i += 1
	var mm := multimesh
	for j in _pos.size():
		var k := 1.0 - _age[j] / _life[j]
		mm.set_instance_transform(j, Transform3D(Basis.from_scale(Vector3.ONE * _size[j] * k), _pos[j]))
		mm.set_instance_color(j, _color[j])
	mm.visible_instance_count = _pos.size()
