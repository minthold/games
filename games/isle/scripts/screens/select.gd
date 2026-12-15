extends ScreenBase
## 정령 고르기: 정령 카드 4장. 고르면 바로 판을 시작한다.

const CARD := Vector2(410, 700)

var _world: IslandView
var _angle := 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_world = IslandView.new(Island.new(Game.next_seed()))
	get_tree().root.get_node("Main").add_child.call_deferred(_world)
	tree_exiting.connect(_world.queue_free)
	_dim(0.6)
	var col := _frame()
	_label(col, "정령을 고르세요", Style.HEADLINE)
	_spacer(col)
	var row := _row(col)
	var first: Button
	for id in Powers.SPIRIT_ORDER:
		var b := _card(id)
		row.add_child(b)
		if id == Game.spirit or first == null:
			first = b
	_spacer(col)
	var bottom := _row(col)
	_button(bottom, Art.ICON_HOME, "뒤로", Game.goto.bind(&"title"), 320)
	_button(bottom, Art.ICON_HELP, "하는 법", _open_guide.bind("닫기", Callable()), 340)
	_button(bottom, Art.ICON_SETTINGS, "성장 ◆%d" % Game.memory(), Game.goto.bind(&"grow"), 360)
	if Game.needs_guide():
		Game.practice = true
	var practice := Button.new()
	practice.toggle_mode = true
	practice.button_pressed = Game.practice
	practice.custom_minimum_size = Vector2(540, Style.BUTTON_H)
	practice.add_theme_font_override(&"font", Style.bold())
	practice.text = _practice_text()
	practice.toggled.connect(func(on: bool) -> void:
		Sfx.play(&"click")
		Game.practice = on
		practice.text = _practice_text())
	bottom.add_child(practice)
	first.grab_focus.call_deferred()
	if OS.get_cmdline_user_args().has("guide"):
		_open_guide("시작", Callable())


func _practice_text() -> String:
	return "연습 섬 %s · 10분, 적 적음" % ["켜짐" if Game.practice else "꺼짐"]


## 처음이면 「하는 법」을 보고 나서 판을 연다
func _start_run() -> void:
	if Game.needs_guide():
		_open_guide("시작", func() -> void:
			Game.set_guided()
			Game.goto(&"run"))
	else:
		Game.goto(&"run")


func _open_guide(button_text: String, then: Callable) -> void:
	var g := Guide.new(button_text)
	if then.is_valid():
		g.closed.connect(then)
	add_child(g)


func _process(delta: float) -> void:
	if not is_instance_valid(_world) or not _world.is_inside_tree():
		return
	_angle += delta * 0.08
	var at := Vector3(cos(_angle), 0, sin(_angle)) * 70.0 + Vector3(0, 48, 0)
	_world.camera.transform = Transform3D(Basis.looking_at(-at, Vector3.UP), at)


## 정령 동물 모델을 작은 화면에 띄워 카드 초상으로 쓴다(쉬는 동작, 원소색 빛)
func _portrait(id: StringName, color: Color) -> Control:
	var box := SubViewportContainer.new()
	box.stretch = true
	box.custom_minimum_size = Vector2(0, 110)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	box.add_child(vp)
	var look: Dictionary = RunView.SPIRIT_LOOKS[id]
	var model := Models.spawn(look.model)
	model.scale = Vector3.ONE * look.scale * 0.42
	model.rotation.y = 0.6
	vp.add_child(model)
	var ap := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap:
		ap.play(&"idle")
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
	env.environment.ambient_light_color = color.lightened(0.5)
	env.environment.ambient_light_energy = 0.8
	vp.add_child(env)
	var cam := Camera3D.new()
	cam.fov = 30.0
	cam.transform = Transform3D(Basis.looking_at(Vector3(0, -0.35, -1.0)), Vector3(0, 1.2, 3.0))
	vp.add_child(cam)
	return box


func _card(id: StringName) -> Button:
	var sp: Dictionary = Powers.SPIRITS[id]
	var color: Color = sp.color
	var b := Button.new()
	b.custom_minimum_size = CARD
	b.add_theme_stylebox_override(&"normal", Style.box(color.darkened(0.7), 28, color.darkened(0.2), 4))
	b.add_theme_stylebox_override(&"hover", Style.box(color.darkened(0.6), 28, color, 6))
	b.add_theme_stylebox_override(&"pressed", Style.box(color.darkened(0.5), 28, color, 6))
	b.add_theme_stylebox_override(&"focus", Style.box(Color(0, 0, 0, 0), 28, Style.IVORY, 8))
	b.pressed.connect(func() -> void:
		Sfx.play(&"click")
		Game.pick_spirit(id)
		_start_run())
	b.focus_entered.connect(func() -> void: Sfx.play(&"click", 0.4, 1.4))
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 24
	col.offset_right = -24
	col.offset_top = 28
	col.offset_bottom = -24
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override(&"separation", 6)
	b.add_child(col)
	col.add_child(_portrait(id, color))
	_label(col, sp.name, Style.HEADLINE - 8, color.lightened(0.35))
	_label(col, sp.title, Style.BODY - 12, Color(Style.IVORY, 0.8))
	var chips := HBoxContainer.new()
	chips.alignment = BoxContainer.ALIGNMENT_CENTER
	chips.add_theme_constant_override(&"separation", 8)
	chips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(chips)
	for e: int in sp.els:
		chips.add_child(Icon.make(e, 44))
	var stars := _chip("★".repeat(sp.difficulty) + "☆".repeat(3 - sp.difficulty), Color("#3A4A5C"))
	stars.mouse_filter = Control.MOUSE_FILTER_PASS
	stars.tooltip_text = "난이도: %s" % ["쉬움", "보통", "어려움"][sp.difficulty - 1]
	chips.add_child(stars)
	var perks: Array = []
	for p: Array in sp.perks:
		perks.append([p[0], p[1], sp.rule])
	col.add_child(Icon.row(perks, 40, Style.BODY - 10))
	var play_rows: Array = [
		[&"speed", sp.dash_name, "Space · 패드 A: " + sp.dash_text, ""],
		[sp.play_icon, sp.play_name, sp.play_text, ""],
	]
	col.add_child(Icon.row(play_rows, 36, Style.BODY - 12, sp.color.lightened(0.4)))
	var start: Dictionary = Powers.DEFS[sp.start]
	var start_row: Array = [[start.el[0], start.name, "시작 권능: " + Powers.describe(sp.start, 1), ""]]
	col.add_child(Icon.row(start_row, 36, Style.BODY - 12, Color(Style.IVORY, 0.85)))
	var innate := _wrap(col, "내재 「%s」" % sp.innate_name, Style.BODY - 12, Color(Style.IVORY, 0.85))
	innate.mouse_filter = Control.MOUSE_FILTER_PASS
	innate.tooltip_text = Powers.innate_tip(id)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(spacer)
	var best := Game.best(id)
	_label(col, "최고 %d" % best if best > 0 else "처음", Style.BODY - 12, Color("#F2C94C"))
	return b


func _wrap(parent: Control, text: String, size: int, color: Color) -> Label:
	var l := _label(parent, text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = CARD.x - 48
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _chip(text: String, color: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override(&"panel", Style.box(color.darkened(0.3), 20, color, 2))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := Label.new()
	l.text = " %s " % text
	l.add_theme_font_override(&"font", Style.bold())
	l.add_theme_font_size_override(&"font_size", Style.BODY - 14)
	p.add_child(l)
	return p
