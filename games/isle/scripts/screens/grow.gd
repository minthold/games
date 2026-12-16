extends ScreenBase
## 성장: 판마다 모은 「기억」으로 영구 강화를 산다(Meta.UPGRADES).

const CARD := Vector2(240, 270)
const GEM := Color("#C9A8F0")

var _world: IslandView
var _grid: GridContainer
var _total: Label
var _angle := 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_world = IslandView.new(Island.new(Game.next_seed()))
	get_tree().root.get_node("Main").add_child.call_deferred(_world)
	tree_exiting.connect(_world.queue_free)
	_dim(0.65)
	var col := _frame()
	_label(col, "정령의 기억", Style.HEADLINE)
	_total = _label(col, "", Style.BODY, GEM)
	_total.mouse_filter = Control.MOUSE_FILTER_STOP
	_total.tooltip_text = "판이 끝나면 점수만큼 기억을 받습니다. 강화는 모든 정령에게 늘 붙습니다."
	_spacer(col)
	var center := CenterContainer.new()
	col.add_child(center)
	_grid = GridContainer.new()
	_grid.columns = 7
	_grid.add_theme_constant_override(&"h_separation", 18)
	_grid.add_theme_constant_override(&"v_separation", 18)
	center.add_child(_grid)
	_spacer(col)
	var bottom := _row(col)
	var back := _button(bottom, Art.ICON_HOME, "정령 고르기", Game.goto.bind(&"select"), 440)
	_button(bottom, Art.ICON_HELP, "도감", Game.goto.bind(&"codex"), 360)
	_refresh()
	back.grab_focus.call_deferred()


func _refresh() -> void:
	_total.text = "기억 %d" % Game.memory()
	for c in _grid.get_children():
		c.queue_free()
	for id in Meta.ORDER:
		_grid.add_child(_card(id))


func _card(id: StringName) -> Button:
	var u: Dictionary = Meta.UPGRADES[id]
	var lv := Game.meta_level(id)
	var cost := Meta.cost(id, lv)
	var can := cost > 0 and Game.memory() >= cost
	var color := Icon.default_color(u.icon)
	var b := Button.new()
	b.custom_minimum_size = CARD
	b.focus_mode = Control.FOCUS_ALL
	b.tooltip_text = u.text
	var edge := color if can else Color(color, 0.35)
	b.add_theme_stylebox_override(&"normal", Style.box(Color(color.darkened(0.7), 0.92), 24, edge, 3, 10))
	b.add_theme_stylebox_override(&"hover", Style.box(Color(color.darkened(0.55), 0.96), 24, Style.IVORY, 5, 12))
	b.add_theme_stylebox_override(&"focus", Style.box(Color(0, 0, 0, 0), 24, Style.IVORY, 5))
	b.add_theme_stylebox_override(&"pressed", Style.box(Color(color.darkened(0.4), 1.0), 24, Style.IVORY, 5))
	b.pressed.connect(func() -> void:
		if Game.buy(id):
			Sfx.play(&"chime", 1.0, 1.0 + lv * 0.1)
			_refresh()
			_focus(id)
		else:
			Sfx.play(&"click", 0.6, 0.6))
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_top = 12
	v.offset_bottom = -12
	v.add_theme_constant_override(&"separation", 4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var icon := Icon.medal(id, 64, Icon.default_color(u.icon), u.text, u.icon)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(icon)
	_text(v, u.name, Style.BODY - 6, Style.IVORY)
	_text(v, "●".repeat(lv) + "○".repeat(u.max - lv), Style.BODY - 10, color)
	var fx := Meta.fx_for({id: 1})
	var rows := Powers.fx_stats(fx)
	if fx.has("reroll"):
		rows.append([&"count", "+1", "레벨업·유물 카드 다시 뽑기 (R)", "다시 뽑기"])
	if fx.has("banish"):
		rows.append([&"blight", "+1", "카드 하나를 이번 판에서 빼기", "빼기"])
	if fx.has("dash"):
		rows.append([&"speed", "+1", "대시를 1번 더 모아 둠", "대시"])
	if fx.has("offer"):
		rows.append([&"relic", "1개", "판을 시작할 때 유물 하나를 고름", "시작 유물"])
	var r := Icon.row(rows, 30, Style.BODY - 12)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(r)
	var s := Control.new()
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(s)
	_text(v, "최대" if cost <= 0 else "기억 %d" % cost, Style.BODY - 8, GEM if can else Color(Style.IVORY, 0.45))
	b.set_meta(&"id", id)
	return b


func _focus(id: StringName) -> void:
	for c in _grid.get_children():
		if c.get_meta(&"id", &"") == id and not c.is_queued_for_deletion():
			(c as Button).grab_focus.call_deferred()


func _text(parent: Control, t: String, size: int, color: Color) -> Label:
	var l := _label(parent, t, size, color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _process(delta: float) -> void:
	if not is_instance_valid(_world) or not _world.is_inside_tree():
		return
	_angle += delta * 0.08
	var at := Vector3(cos(_angle), 0, sin(_angle)) * 70.0 + Vector3(0, 48, 0)
	_world.camera.transform = Transform3D(Basis.looking_at(-at, Vector3.UP), at)
