class_name SpiritPortrait
extends SubViewportContainer
## 정령 동물 모델을 작은 화면에 띄운다(쉬는 동작, 원소색 테두리 빛). 여러 정령을 한 줄로 세울 수도 있다.

const GAP := 1.5

var _models: Array[Node3D] = []
var _spin := 0.0


func _init(ids: Array, height: float, spin := 0.0, zoom := 1.0) -> void:
	stretch = true
	custom_minimum_size = Vector2(0, height)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_spin = spin
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	add_child(vp)
	var x0 := -GAP * (ids.size() - 1) * 0.5
	for i in ids.size():
		var id: StringName = ids[i]
		var color: Color = Powers.SPIRITS[id].color
		var look: Dictionary = RunView.SPIRIT_LOOKS[id]
		var model := Models.spawn(look.model)
		model.scale = Vector3.ONE * look.scale * 0.42
		model.position.x = x0 + GAP * i
		model.rotation.y = 0.6 - 0.25 * (i - (ids.size() - 1) * 0.5)
		vp.add_child(model)
		_models.append(model)
		var ap := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if ap:
			ap.play(&"idle")
			ap.seek(i * 0.37, true)
		var rim := ShaderMaterial.new()
		rim.shader = preload("res://shaders/spirit_rim.gdshader")
		rim.set_shader_parameter(&"rim_color", color)
		for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			mi.material_overlay = rim
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.6, 0)
	sun.light_energy = 1.3
	vp.add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(1, 1, 1) if ids.size() > 1 else (Powers.SPIRITS[ids[0]].color as Color).lightened(0.5)
	env.environment.ambient_light_energy = 0.8
	vp.add_child(env)
	var cam := Camera3D.new()
	cam.fov = 30.0
	var back := (3.0 + GAP * (ids.size() - 1) * 1.1) / zoom
	if ids.size() == 1:
		cam.transform = Transform3D(Basis(), Vector3(0, 0.75, back)).looking_at(Vector3(0, 0.3, 0))
	else:
		cam.transform = Transform3D(Basis.looking_at(Vector3(0, -0.35, -1.0)), Vector3(0, 1.2 * back / 3.0, back))
	vp.add_child(cam)


func _process(delta: float) -> void:
	if _spin == 0.0:
		return
	for m in _models:
		m.rotation.y += delta * _spin
