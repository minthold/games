extends ScreenBase
## 성장: 판마다 모은 「기억」으로 섬의 나무(Meta.UPGRADES)를 찍는다. 가운데 씨앗에서 네 갈래로 뻗는다.

const CELL := Vector2(200, 100)
const NODE := 72.0
const GEM := Color("#C9A8F0")
const BRANCHES := [["권능", Vector2(0.5, -1.5)], ["생존", Vector2(-2.5, -0.5)], ["탐험", Vector2(2.5, -0.5)], ["섬", Vector2(0.5, 1.5)]]

var _world: IslandView
var _tree: Control
var _total: Label
var _angle := 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_world = IslandView.new(Island.new(Game.next_seed()))
	get_tree().root.get_node("Main").add_child.call_deferred(_world)
	tree_exiting.connect(_world.queue_free)
	_dim(0.82)
	var col := _frame()
	_label(col, "섬의 나무", Style.HEADLINE)
	_total = _label(col, "", Style.BODY, GEM)
	_total.mouse_filter = Control.MOUSE_FILTER_STOP
	_total.tooltip_text = "판이 끝나면 점수만큼 기억을 받습니다. 찍은 노드는 모든 정령에게 늘 붙습니다."
	_spacer(col)
	var center := CenterContainer.new()
	col.add_child(center)
	_tree = Control.new()
	_tree.custom_minimum_size = Vector2(9, 7) * CELL
	_tree.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tree.draw.connect(_draw_links)
	center.add_child(_tree)
	_spacer(col)
	var bottom := _row(col)
	var back := _button(bottom, Art.ICON_HOME, "정령 고르기", Game.goto.bind(&"select"), 440)
	_button(bottom, Art.ICON_HELP, "도감", Game.goto.bind(&"codex"), 360)
	_refresh()
	back.grab_focus.call_deferred()


func _at(cell: Vector2) -> Vector2:
	return (cell + Vector2(4.5, 3.5)) * CELL


func _refresh() -> void:
	_total.text = "기억 %d" % Game.memory()
	for c in _tree.get_children():
		c.queue_free()
	var levels := Game.meta_levels()
	for b: Array in BRANCHES:
		var l := _text(_tree, b[0], Style.BODY - 10, Color(Style.GOLD, 0.75))
		l.position = _at(b[1]) - Vector2(60, 20)
		l.size = Vector2(120, 40)
	for id: StringName in Meta.UPGRADES:
		var u: Dictionary = Meta.UPGRADES[id]
		var other: StringName = u.get("excl", &"")
		if other != &"" and String(id) < String(other):
			var pick := _text(_tree, "택1", Style.BODY - 14, Color(Style.IVORY, 0.6))
			pick.position = (_at(Vector2(u.at)) + _at(Vector2(Meta.UPGRADES[other].at))) * 0.5 - Vector2(60, 16)
			pick.size = Vector2(120, 32)
		_node(id, levels)
	_tree.queue_redraw()


func _node(id: StringName, levels: Dictionary) -> void:
	var u: Dictionary = Meta.UPGRADES[id]
	var lv: int = levels.get(id, 0)
	var cost := Meta.cost(id, lv)
	var open := Meta.is_open(id, levels)
	var other: StringName = u.get("excl", &"")
	var swap: bool = other != &"" and int(levels.get(other, 0)) > 0
	var back := Meta.spent(other, levels.get(other, 0)) if swap else 0
	var can := open and cost > 0 and Game.memory() + back >= cost
	var color := Icon.default_color(u.icon)
	var b := Button.new()
	b.custom_minimum_size = Vector2(NODE, NODE)
	b.size = b.custom_minimum_size
	b.position = _at(Vector2(u.at)) - b.size * 0.5
	b.focus_mode = Control.FOCUS_ALL
	var fill := Color(color.darkened(0.5), 0.55) if lv > 0 else (Color(color.darkened(0.6), 0.4) if can else Color(0, 0, 0, 0.35))
	b.add_theme_stylebox_override(&"normal", Style.flat(fill, int(NODE / 2)))
	b.add_theme_stylebox_override(&"hover", Style.flat(Color(color.darkened(0.3), 0.7), int(NODE / 2)))
	b.add_theme_stylebox_override(&"pressed", Style.flat(Color(color, 0.8), int(NODE / 2)))
	b.add_theme_stylebox_override(&"focus", Style.flat(Color(0, 0, 0, 0), int(NODE / 2), Style.IVORY, 3))
	Tips.attach(b, Tips.meta_card.bind(id, levels), true)
	b.pressed.connect(func() -> void:
		if Game.buy(id):
			Sfx.play(&"chime", 1.0, 1.0 + lv * 0.1)
			_refresh()
			_focus(id)
		else:
			Sfx.play(&"click", 0.6, 0.6))
	var icon := Icon.medal(id, NODE - 12, color, "", u.icon)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.position = Vector2(6, 6)
	icon.size = Vector2(NODE - 12, NODE - 12)
	icon.dim = not open or swap
	b.add_child(icon)
	b.set_meta(&"id", id)
	_tree.add_child(b)
	var price := "최대" if cost <= 0 else ("" if not open else (" · 바꾸기 %d" % cost if swap else " · %d" % cost))
	var tag := _text(_tree, "%d/%d%s" % [lv, u.max, price], 18, GEM if can else (color.lightened(0.3) if lv > 0 else Color(Style.IVORY, 0.45)))
	tag.position = b.position + Vector2(-50, NODE)
	tag.size = Vector2(NODE + 100, 24)


func _draw_links() -> void:
	var levels := Game.meta_levels()
	for id: StringName in Meta.UPGRADES:
		var u: Dictionary = Meta.UPGRADES[id]
		var req: StringName = u.get("req", &"")
		if req == &"":
			continue
		var a := _at(Vector2(Meta.UPGRADES[req].at))
		var b := _at(Vector2(u.at))
		var dir := (b - a).normalized()
		a += dir * NODE * 0.55
		b -= dir * NODE * 0.55
		if levels.get(id, 0) > 0:
			_tree.draw_line(a, b, Style.GOLD, 6.0, true)
		elif Meta.is_open(id, levels):
			_tree.draw_line(a, b, Color(Style.IVORY, 0.5), 4.0, true)
		else:
			_tree.draw_line(a, b, Color(Style.IVORY, 0.15), 3.0, true)


func _focus(id: StringName) -> void:
	for c in _tree.get_children():
		if c is Button and c.get_meta(&"id", &"") == id and not c.is_queued_for_deletion():
			(c as Button).grab_focus.call_deferred()


func _text(parent: Control, t: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override(&"font", Style.font_for(size))
	l.add_theme_font_size_override(&"font_size", size)
	l.add_theme_color_override(&"font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _process(delta: float) -> void:
	if not is_instance_valid(_world) or not _world.is_inside_tree():
		return
	_angle += delta * 0.08
	var at := Vector3(cos(_angle), 0, sin(_angle)) * 70.0 + Vector3(0, 48, 0)
	_world.camera.transform = Transform3D(Basis.looking_at(-at, Vector3.UP), at)
