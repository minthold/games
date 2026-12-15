extends ScreenBase
## 정령 고르기: 왼쪽 정령 목록, 오른쪽 고른 정령의 큰 모습과 설명. 목록을 누르거나 「시작」으로 판을 연다.

const TAB := Vector2(470, 150)
const DETAIL := Vector2(1150, 740)

var _world: IslandView
var _angle := 0.0
var _shown: StringName
var _detail: HBoxContainer
var _tabs := {}


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_world = IslandView.new(Island.new(Game.next_seed()))
	get_tree().root.get_node("Main").add_child.call_deferred(_world)
	tree_exiting.connect(_world.queue_free)
	_edge_shade(0.45, 0.85)
	var col := _frame()
	col.add_theme_constant_override(&"separation", 20)
	_banner(col, "정령을 고르세요", Style.HEADLINE, Style.GOLD)
	var body := _row(col, 28)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var list := VBoxContainer.new()
	list.add_theme_constant_override(&"separation", 14)
	list.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_child(list)
	var first: Button
	for id in Powers.SPIRIT_ORDER:
		var b := _tab(id)
		list.add_child(b)
		_tabs[id] = b
		if id == Game.spirit or first == null:
			first = b
	var panel := PanelContainer.new()
	panel.custom_minimum_size = DETAIL
	panel.add_theme_stylebox_override(&"panel", Style.glass())
	body.add_child(panel)
	_detail = HBoxContainer.new()
	_detail.add_theme_constant_override(&"separation", 24)
	panel.add_child(_detail)
	var bottom := _row(col, 20)
	_button(bottom, Art.ICON_HOME, "뒤로", Game.goto.bind(&"title"), 260).custom_minimum_size.y = 112
	_button(bottom, Art.ICON_HELP, "하는 법", _open_guide.bind("닫기", Callable()), 300).custom_minimum_size.y = 112
	_button(bottom, Art.ICON_SETTINGS, "성장 ◆%d" % Game.memory(), Game.goto.bind(&"grow"), 320).custom_minimum_size.y = 112
	if Game.needs_guide():
		Game.practice = true
	var practice := Button.new()
	practice.toggle_mode = true
	practice.button_pressed = Game.practice
	practice.custom_minimum_size = Vector2(440, 112)
	practice.add_theme_font_override(&"font", Style.bold())
	practice.add_theme_font_size_override(&"font_size", 32)
	practice.text = _practice_text()
	practice.tooltip_text = "연습 섬: 10분, 적 60%, 보스 1번. 점수는 기록하지 않습니다"
	practice.toggled.connect(func(on: bool) -> void:
		Sfx.play(&"click")
		Game.practice = on
		practice.text = _practice_text())
	bottom.add_child(practice)
	var go := _button(bottom, Art.ICON_NEXT, "시작", func() -> void: _pick(_shown), 360)
	go.custom_minimum_size.y = 112
	go.theme_type_variation = &"AccentButton"
	_show(first.get_meta(&"id"))
	first.grab_focus.call_deferred()
	if OS.get_cmdline_user_args().has("guide"):
		_open_guide("시작", Callable())


func _practice_text() -> String:
	return "연습 섬 %s" % ["켜짐 ✓" if Game.practice else "꺼짐"]


func _pick(id: StringName) -> void:
	Sfx.play(&"click")
	Game.pick_spirit(id)
	_start_run()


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


## 왼쪽 목록 한 칸: 이름, 별칭, 원소, 난이도. 가리키면 오른쪽에 보이고 누르면 시작한다.
func _tab(id: StringName) -> Button:
	var sp: Dictionary = Powers.SPIRITS[id]
	var color: Color = sp.color
	var b := Button.new()
	b.set_meta(&"id", id)
	b.custom_minimum_size = TAB
	b.add_theme_stylebox_override(&"normal", Style.box(Color(color.darkened(0.75), 0.92), 20, color.darkened(0.25), 3))
	b.add_theme_stylebox_override(&"hover", Style.box(color.darkened(0.6), 20, color.lightened(0.2), 6))
	b.add_theme_stylebox_override(&"pressed", Style.box(color.darkened(0.5), 20, color, 6))
	b.add_theme_stylebox_override(&"focus", Style.box(Color(0, 0, 0, 0), 20, Style.IVORY, 6))
	b.pressed.connect(_pick.bind(id))
	b.mouse_entered.connect(_show.bind(id))
	b.focus_entered.connect(func() -> void:
		Sfx.play(&"click", 0.4, 1.4)
		_show(id))
	var h := HBoxContainer.new()
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 30
	h.offset_right = -24
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override(&"separation", 16)
	b.add_child(h)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override(&"separation", 2)
	h.add_child(v)
	var name := _label(v, sp.name, 48, color.lightened(0.35))
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var sub := _label(v, sp.title, 24, Color(Style.IVORY, 0.7))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var side := VBoxContainer.new()
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(side)
	var els := HBoxContainer.new()
	els.alignment = BoxContainer.ALIGNMENT_END
	els.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side.add_child(els)
	for e: int in sp.els:
		var ic := Icon.make(e, 36)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		els.add_child(ic)
	var stars := _label(side, "★".repeat(sp.difficulty) + "☆".repeat(3 - sp.difficulty), 26, Color("#F2C94C"))
	stars.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return b


## 오른쪽: 큰 모습, 이름, 원소·난이도, 특성, 대시·조작·시작 권능, 내재, 최고 점수.
func _show(id: StringName) -> void:
	if id == _shown:
		return
	_shown = id
	for c in _detail.get_children():
		c.queue_free()
	var sp: Dictionary = Powers.SPIRITS[id]
	var color: Color = sp.color
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 400
	left.add_theme_constant_override(&"separation", 8)
	_detail.add_child(left)
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	var niche := PanelContainer.new()
	niche.add_theme_stylebox_override(&"panel", Style.frame(Color(color.darkened(0.8), 0.9), color, &"chip"))
	left.add_child(niche)
	niche.add_child(SpiritPortrait.new([id], 420, 0.35, 0.8))
	var chips := _row(left, 10)
	for e: int in sp.els:
		chips.add_child(Icon.make(e, 48))
	var diff := _label(left, "★".repeat(sp.difficulty) + "☆".repeat(3 - sp.difficulty) + "  " + ["쉬움", "보통", "어려움"][sp.difficulty - 1], 30, Color("#F2C94C"))
	diff.mouse_filter = Control.MOUSE_FILTER_PASS
	diff.tooltip_text = "난이도"
	var best := Game.best(id)
	_label(left, "최고 %d" % best if best > 0 else "아직 안 해 봄", 28, Color(Style.IVORY, 0.7))
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override(&"separation", 10)
	_detail.add_child(right)
	var title := _label(right, sp.name, 84, color.lightened(0.35))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var sub := _label(right, sp.title, 30, Color(Style.IVORY, 0.8))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	right.add_child(_rule(color))
	var perks: Array = []
	for p: Array in sp.perks:
		perks.append([p[0], p[1], sp.rule])
	var perk_box := Icon.row(perks, 40, 32)
	for h in perk_box.get_children():
		(h as HBoxContainer).alignment = BoxContainer.ALIGNMENT_BEGIN
	right.add_child(perk_box)
	right.add_child(_rule(color))
	var start: Dictionary = Powers.DEFS[sp.start]
	_feature(right, Icon.make(&"speed", 56, color.lightened(0.3)), "대시 · " + sp.dash_name, sp.dash_text)
	_feature(right, Icon.make(sp.play_icon, 56, color.lightened(0.3)), "조작 · " + sp.play_name, sp.play_text)
	_feature(right, Icon.medal(sp.start, 60, Powers.EL_COLORS[start.el[0]], "", start.el[0]), "시작 권능 · " + start.name, Powers.describe(sp.start, 1))
	var innate := _feature(right, Icon.make(&"totem", 56, Style.GOLD), "내재 · " + sp.innate_name, "원소가 모이면 깨어납니다. 가리키면 자세히")
	innate.tooltip_text = Powers.innate_tip(id)


func _feature(parent: Control, icon: Control, head: String, text: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override(&"separation", 16)
	h.mouse_filter = Control.MOUSE_FILTER_PASS
	h.tooltip_text = text
	parent.add_child(h)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(icon)
	var v := VBoxContainer.new()
	v.add_theme_constant_override(&"separation", 0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(v)
	var a := _label(v, head, 32, Style.IVORY)
	a.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	a.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var b := _label(v, text, 24, Color(Style.IVORY, 0.7))
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.custom_minimum_size.x = 560
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return h


func _rule(color: Color) -> Control:
	var r := ColorRect.new()
	r.color = Color(color.lightened(0.2), 0.35)
	r.custom_minimum_size = Vector2(0, 2)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r
