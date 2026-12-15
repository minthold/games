extends ScreenBase
## 도감: 권능·진화·합성·유물. 얻어 본 것은 밝게, 아직이면 흐리게, 잠긴 것은 여는 조건을 보여 준다.

const TILE := Vector2(160, 132)
const TABS: Array[String] = ["공용 권능", "정령 권능", "진화·합성", "유물"]

var _world: IslandView
var _grid: GridContainer
var _tabs: Array[Button] = []
var _count: Label
var _tab := 0
var _angle := 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_world = IslandView.new(Island.new(Game.next_seed()))
	get_tree().root.get_node("Main").add_child.call_deferred(_world)
	tree_exiting.connect(_world.queue_free)
	_dim(0.7)
	var col := _frame()
	_count = _label(col, "", Style.HEADLINE)
	var tabs := _row(col)
	for i in TABS.size():
		var b := Button.new()
		b.custom_minimum_size = Vector2(300, Style.BUTTON_H - 30)
		b.add_theme_font_override(&"font", Style.bold())
		b.add_theme_font_size_override(&"font_size", Style.BODY - 6)
		b.toggle_mode = true
		b.pressed.connect(_show.bind(i))
		tabs.add_child(b)
		_tabs.append(b)
	_spacer(col)
	var center := CenterContainer.new()
	col.add_child(center)
	_grid = GridContainer.new()
	_grid.columns = 10
	_grid.add_theme_constant_override(&"h_separation", 14)
	_grid.add_theme_constant_override(&"v_separation", 14)
	center.add_child(_grid)
	_spacer(col)
	var bottom := _row(col)
	var back := _button(bottom, Art.ICON_HOME, "정령 고르기", Game.goto.bind(&"select"), 440)
	_button(bottom, Art.ICON_SETTINGS, "성장", Game.goto.bind(&"grow"), 360)
	_show(0)
	back.grab_focus.call_deferred()


static func ids_for(tab: int) -> Array[StringName]:
	var out: Array[StringName] = []
	if tab == 3:
		for id: StringName in Powers.RELICS:
			out.append(id)
		return out
	for id: StringName in Powers.DEFS:
		var d: Dictionary = Powers.DEFS[id]
		var evo: bool = d.get("evo", false)
		match tab:
			0: if d.spirit == &"" and not evo: out.append(id)
			1: if d.spirit != &"": out.append(id)
			2: if d.spirit == &"" and evo: out.append(id)
	return out


func _show(tab: int) -> void:
	_tab = tab
	for i in _tabs.size():
		_tabs[i].button_pressed = i == tab
		_tabs[i].text = "%s %d/%d" % [TABS[i], _found(ids_for(i)), ids_for(i).size()]
	var all := 0
	var found := 0
	for i in TABS.size():
		all += ids_for(i).size()
		found += _found(ids_for(i))
	_count.text = "도감  %d / %d" % [found, all]
	for c in _grid.get_children():
		c.queue_free()
	for id in ids_for(tab):
		_grid.add_child(_tile(id))


func _found(ids: Array[StringName]) -> int:
	return ids.filter(func(id: StringName) -> bool: return Game.seen(id)).size()


func _tile(id: StringName) -> Control:
	var relic := Powers.RELICS.has(id)
	var d: Dictionary = Powers.RELICS[id] if relic else Powers.DEFS[id]
	var icon_kind: Variant = d.icon if relic else d.el[0]
	var color := Icon.default_color(icon_kind)
	var lock: Dictionary = Meta.UNLOCKS.get(id, {})
	var is_locked: bool = not lock.is_empty() and Game.stat(lock.stat) < lock.need
	var got: bool = Game.seen(id)
	var tip: String = Powers.relic_tip(id) if relic else d.name + "\n" + Powers.describe(id, 1)
	var recipe := _recipe(id)
	if recipe != "":
		tip += "\n" + recipe
	if is_locked:
		tip += "\n잠김: %s (%d/%d)" % [lock.text, mini(Game.stat(lock.stat), lock.need), lock.need]
	elif not got:
		tip += "\n아직 얻지 못했습니다"
	var p := PanelContainer.new()
	p.custom_minimum_size = TILE
	p.tooltip_text = tip
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	var edge := color if got else Color(color, 0.25)
	var sb := Style.box(Color(color.darkened(0.75), 0.9 if got else 0.6), 18, edge, 3 if got else 2, 6)
	sb.set_content_margin_all(10)
	p.add_theme_stylebox_override(&"panel", sb)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override(&"separation", 4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(v)
	var ic := Icon.medal(id, 66, Color("#F2C94C") if d.get("evo", false) else color, "", icon_kind)
	ic.dim = not got
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(ic)
	var name_l := _label(v, d.name, Style.BODY - 12, Style.IVORY if got else Color(Style.IVORY, 0.45))
	name_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if is_locked:
		var l := _label(v, "잠김 %d/%d" % [mini(Game.stat(lock.stat), lock.need), lock.need], Style.BODY - 14, Style.EMBER)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


static func _recipe(id: StringName) -> String:
	for e: Dictionary in Powers.EVOS:
		if e.to == id:
			return "진화: %s 최대 레벨 + %s" % [Powers.DEFS[e.a].name, Powers.DEFS[e.b].name]
	for f: Dictionary in Powers.FUSIONS:
		if f.to == id:
			return "합성: %s + %s (둘 다 최대 레벨)" % [Powers.DEFS[f.a].name, Powers.DEFS[f.b].name]
	return ""


func _process(delta: float) -> void:
	if not is_instance_valid(_world) or not _world.is_inside_tree():
		return
	_angle += delta * 0.08
	var at := Vector3(cos(_angle), 0, sin(_angle)) * 70.0 + Vector3(0, 48, 0)
	_world.camera.transform = Transform3D(Basis.looking_at(-at, Vector3.UP), at)
