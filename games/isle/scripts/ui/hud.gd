class_name Hud
extends Control
## 판 화면 HUD(기획서 6.3). 섬을 덜 가리도록 작게, 글자 대신 아이콘(마우스를 올리면 설명).
## Tab 또는 \ : 전체 → 간단히(시간·체력·섬·공포·미니맵) → 숨김.

signal pause_pressed
signal auto_pick_changed(on: bool)
signal hold_levelups_changed(on: bool)
signal auto_chest_changed(on: bool)
signal open_held_pressed
signal stats_pressed

const MODE_NAMES: Array[String] = ["전체", "간단히", "숨김"]
## F: 게임 속도. 틱을 더 돌릴 뿐이라 결과는 1배와 같다.
const SPEEDS: Array[float] = [1.0, 1.5, 2.0, 3.0, 5.0, 10.0]
static var speed_i := 0
static var auto_pick := false
static var hold_levelups := false
static var auto_chest := true
static var stats_overlay := false
const CHIP_W := 150
const MARGIN := Vector2(36, 32)
const FEAR_COLOR := Color("#B9B4E6")
const MAP := 236.0
const CARD_TIPS: Array[String] = [
	"약탈: %s 땅의 정착지가 땅을 오염시키고 섬 체력을 깎습니다",
	"건설: %s 땅의 정착지가 한 단계 자랍니다",
	"탐험: 탐험가가 %s 땅으로 가서 천막을 세웁니다",
]

static var saved_mode := 0

var sim: Sim
var mode := 0
var _xp: ProgressBar
var _level: Label
var _time: Label
var _hp: ProgressBar
var _island: ProgressBar
var _island_text: Label
var _blight_row: HBoxContainer
var _blight_icon: Icon
var _blight_text: Label
var _blight_seen := -1
var _cards: Array[PanelContainer] = []
var _card_land: Array[Label] = []
var _card_icon: Array[Icon] = []
var _card_seen: Array[int] = [-9, -9, -9]
var _cycle: ProgressBar
var _cycle_text: Label
var _fear: ProgressBar
var _fear_pips: Array[Icon] = []
var _dash: ProgressBar
var _dash_icon: Icon
var _dash_n: Label
var _style: ProgressBar
var _slots: HBoxContainer
var _cd_rings: Array[Control] = []
var _relics: HBoxContainer
var _elements: HBoxContainer
var _innate: VBoxContainer
var _left_panel: Control
var _cards_panel: Control
var _innate_panel: Control
var _bottom_left: Control
var _minimap: Minimap
var _mode_btn: Button
var _speed_btn: Button
var _auto_btn: Button
var _hold_btn: Button
var _chest_btn: Button
var _stats_btn: Button
var _bank_btn: Button
var _bank_seen := -1
var _totem_btn: Button
var _totem_seen := -1
var _toast: Label
var _boss: VBoxContainer
var _boss_bar: ProgressBar
var _boss_name: Label
var _danger_box: PanelContainer
var _danger_label: Label
var _hp_warn_style := 0
var _island_warn_style := 0
var _danger_t := 0.0
var _toast_tw: Tween


func _init(sim_in: Sim) -> void:
	sim = sim_in
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_xp()
	_build_left()
	_build_cards()
	_build_corner()
	_build_bottom()
	_build_boss()
	_build_danger()
	_toast = _label("", Style.BODY)
	_toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast.position = Vector2(-700, 250)
	_toast.size = Vector2(1400, 80)
	_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast.modulate.a = 0.0
	add_child(_toast)
	refresh_powers()
	mode = saved_mode
	_apply_mode()


## 권능 칸 툴팁: 설명, 수치 한 줄에 하나, 다음 레벨 변화, 합성 조건
static func power_tip(id: StringName, lv: int) -> String:
	var d: Dictionary = Powers.DEFS[id]
	var kind := "합성" if d.get("evo", false) else ("정령 권능" if d.spirit != &"" else "공용 권능")
	var lines: Array[String] = ["%s  Lv %d/%d · %s" % [d.name, lv, Powers.MAX_LEVEL, kind], Powers.describe(id, lv), ""]
	for row: Array in Powers.stats(id, lv):
		lines.append("%s  %s" % [row[2] if row.size() > 2 else Icon.TIPS.get(row[0], ""), row[1]])
	if lv < Powers.MAX_LEVEL:
		var next: Array[String] = []
		for row: Array in Powers.stats(id, lv + 1, lv):
			if (row[1] as String).contains("→"):
				next.append("%s %s" % [row[3] if row.size() > 3 else Icon.TIPS.get(row[0], ""), row[1]])
		if not next.is_empty():
			lines.append("")
			lines.append("다음 레벨")
			lines.append_array(next)
	var recipes: Array[String] = []
	for f: Dictionary in Powers.FUSIONS:
		if f.a == id or f.b == id:
			recipes.append("합성 → %s: %s + %s 둘 다 최대 레벨" % [Powers.DEFS[f.to].name, Powers.DEFS[f.a].name, Powers.DEFS[f.b].name])
	if not recipes.is_empty():
		lines.append("")
		lines.append_array(recipes)
	return "\n".join(lines)


func _label(text: String, size := Style.BODY, color := Style.IVORY) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override(&"font", Style.bold())
	l.add_theme_font_size_override(&"font_size", size)
	l.add_theme_color_override(&"font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _bar(color: Color, h: int) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.custom_minimum_size = Vector2(0, h)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.add_theme_stylebox_override(&"background", Style.bar(color, h, true))
	b.add_theme_stylebox_override(&"fill", Style.bar(color, h))
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b


func _hrow(parent: Control, gap := 8) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", gap)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(row)
	return row


func _panel(at: Vector2, preset: int) -> VBoxContainer:
	var panel := PanelContainer.new()
	var sb := Style.glass(16)
	sb.set_content_margin_all(12)
	panel.add_theme_stylebox_override(&"panel", sb)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	panel.set_anchors_preset(preset)
	panel.position = at
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 4)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(col)
	return col


func _build_xp() -> void:
	_xp = _bar(Style.SPIRIT, 10)
	_xp.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_xp.offset_bottom = 10
	add_child(_xp)


func _build_left() -> void:
	var col := _panel(MARGIN, Control.PRESET_TOP_LEFT)
	_left_panel = col.get_parent()
	col.custom_minimum_size = Vector2(320, 0)
	var top := _hrow(col)
	top.add_child(Icon.make(&"clock", 34))
	_time = _label("", Style.BODY - 4)
	top.add_child(_time)
	_level = _label("", 28, Style.SPIRIT)
	_level.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_level.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	top.add_child(_level)
	var hp_row := _hrow(col)
	hp_row.add_child(Icon.make(&"heart", 30))
	_hp = _bar(Style.SPIRIT, 16)
	hp_row.add_child(_hp)
	var isl := _hrow(col)
	isl.add_child(Icon.make(&"island", 30))
	_island = _bar(Style.SPROUT, 16)
	_island.max_value = Sim.ISLAND_HP
	isl.add_child(_island)
	_island_text = _label("", 26)
	_island_text.custom_minimum_size.x = 34
	isl.add_child(_island_text)
	_blight_row = _hrow(isl, 2)
	_blight_row.mouse_filter = Control.MOUSE_FILTER_PASS
	_blight_icon = Icon.make(&"blight", 30)
	_blight_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_blight_row.add_child(_blight_icon)
	_blight_text = _label("0", 26, Color("#D9A6F0"))
	_blight_row.add_child(_blight_text)
	var fear_row := _hrow(col, 6)
	fear_row.add_child(Icon.make(&"fear", 30, Color(0, 0, 0, 0), "공포: 정착지를 부수면 오릅니다. 3단계면 승리"))
	_fear = _bar(FEAR_COLOR, 12)
	_fear.max_value = Sim.FEAR_PER_STAGE
	fear_row.add_child(_fear)
	for i in 3:
		var pip := Icon.make(&"fear", 26, Color(0, 0, 0, 0), Sim.FEAR_TEXT[i + 1])
		_fear_pips.append(pip)
		fear_row.add_child(pip)
	var dash_row := _hrow(col, 6)
	dash_row.mouse_filter = Control.MOUSE_FILTER_PASS
	dash_row.tooltip_text = "%s (Space · 패드 A)\n%s" % [sim.spirit.dash_name, sim.spirit.dash_text]
	_dash_icon = Icon.make(&"speed", 30)
	_dash_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dash_row.add_child(_dash_icon)
	_dash = _bar(Color("#9FEFF5"), 12)
	_dash.max_value = Sim.DASH_CD
	dash_row.add_child(_dash)
	_dash_n = _label("Space", 22, Color(Style.IVORY, 0.7))
	dash_row.add_child(_dash_n)
	var style_row := _hrow(col, 6)
	style_row.mouse_filter = Control.MOUSE_FILTER_PASS
	style_row.tooltip_text = "%s\n%s" % [sim.spirit.play_name, sim.spirit.play_text]
	var style_icon := Icon.make(sim.spirit.play_icon, 30)
	style_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	style_row.add_child(style_icon)
	_style = _bar(sim.spirit.color, 12)
	_style.max_value = 1.0
	style_row.add_child(_style)


func _build_cards() -> void:
	var w := CHIP_W * 3 + 16 + 24
	var col := _panel(Vector2(-w / 2.0, MARGIN.y), Control.PRESET_CENTER_TOP)
	_cards_panel = col.get_parent()
	var row := _hrow(col)
	for kind: StringName in [&"ravage", &"build", &"explore"]:
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(CHIP_W, 54)
		card.mouse_filter = Control.MOUSE_FILTER_PASS
		row.add_child(card)
		var h := HBoxContainer.new()
		h.alignment = BoxContainer.ALIGNMENT_CENTER
		h.add_theme_constant_override(&"separation", 6)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(h)
		var ic := Icon.make(kind, 34)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(ic)
		var land := _label("", 28)
		h.add_child(land)
		_cards.append(card)
		_card_land.append(land)
		_card_icon.append(ic)
	var bottom := _hrow(col, 10)
	bottom.mouse_filter = Control.MOUSE_FILTER_PASS
	bottom.tooltip_text = "다음 침략까지 남은 시간. 카드가 한 칸씩 왼쪽으로 밀립니다"
	_cycle = _bar(Style.EMBER, 8)
	bottom.add_child(_cycle)
	_cycle_text = _label("", 22, Color(Style.IVORY, 0.85))
	bottom.add_child(_cycle_text)


func _small_button(text: String, at: Vector2, tip: String) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = tip
	b.add_theme_font_size_override(&"font_size", 24)
	b.add_theme_font_override(&"font", Style.bold())
	b.add_theme_stylebox_override(&"normal", Style.box(Color(Style.SEA, 0.8), 14, Color(Style.IVORY, 0.3), 2))
	b.add_theme_stylebox_override(&"hover", Style.box(Color(Style.SEA.lightened(0.1), 0.9), 14, Style.IVORY, 2))
	b.add_theme_stylebox_override(&"pressed", Style.box(Color(Style.SEA, 0.9), 14, Style.SPIRIT, 2))
	b.custom_minimum_size = Vector2(84, 52)
	add_child(b)
	b.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	b.position = at
	return b


func _build_corner() -> void:
	_minimap = Minimap.new(sim, MAP)
	add_child(_minimap)
	_minimap.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_minimap.position = Vector2(-MARGIN.x - MAP, MARGIN.y)
	var x := -MARGIN.x - MAP - 12 - 84
	_mode_btn = _small_button("Tab", Vector2(x, MARGIN.y), "")
	_mode_btn.pressed.connect(cycle_mode)
	var pause := _small_button("Esc", Vector2(x, MARGIN.y + 62), "Esc: 멈춤")
	pause.pressed.connect(func() -> void: pause_pressed.emit())
	_speed_btn = _small_button("", Vector2(x, MARGIN.y + 124), "F: 게임 속도 (×1 ~ ×10)")
	_speed_btn.pressed.connect(cycle_speed)
	_speed_btn.text = "×%s" % _speed_text()
	_auto_btn = _small_button("자동", Vector2(x, MARGIN.y + 186), "G: 레벨업·유물 자동 선택 켜기/끄기")
	_auto_btn.pressed.connect(toggle_auto_pick)
	_hold_btn = _small_button("모으기", Vector2(x, MARGIN.y + 248), "L: 레벨업 보류 후 한꺼번에 선택 켜기/끄기")
	_hold_btn.pressed.connect(toggle_hold_levelups)
	_chest_btn = _small_button("상자", Vector2(x, MARGIN.y + 310), "C: 엘리트 보물상자 자동 획득 켜기/끄기")
	_chest_btn.pressed.connect(toggle_auto_chest)
	_stats_btn = _small_button("통계", Vector2(x, MARGIN.y + 372), "I: 실시간 스탯·피해량 오버레이 켜기/끄기 (게임 멈춤 없음)")
	_stats_btn.pressed.connect(func() -> void:
		Sfx.play(&"click")
		stats_pressed.emit())
	_bank_btn = _small_button("", Vector2(-MARGIN.x - MAP, MARGIN.y + MAP + 12), "U: 모아둔 레벨업을 지금 한꺼번에 선택합니다")
	_bank_btn.custom_minimum_size = Vector2(MAP, 54)
	_bank_btn.add_theme_stylebox_override(&"normal", Style.box(Color("#3B2E12", 0.92), 14, Color("#F2C94C"), 3))
	_bank_btn.add_theme_stylebox_override(&"hover", Style.box(Color("#544018", 0.95), 14, Style.IVORY, 3))
	_bank_btn.add_theme_color_override(&"font_color", Color("#F2C94C"))
	_bank_btn.visible = false
	_bank_btn.pressed.connect(func() -> void:
		Sfx.play(&"click")
		open_held_pressed.emit())
	_totem_btn = _small_button("", Vector2(-MARGIN.x - MAP, MARGIN.y + MAP + 74), "Q키 또는 우클릭: 보유 중인 토템을 지금 자리에 설치합니다")
	_totem_btn.custom_minimum_size = Vector2(MAP, 50)
	_totem_btn.add_theme_stylebox_override(&"normal", Style.box(Color("#12363B", 0.92), 14, Style.SPIRIT, 3))
	_totem_btn.add_theme_stylebox_override(&"hover", Style.box(Color("#1A4E55", 0.95), 14, Style.IVORY, 3))
	_totem_btn.add_theme_color_override(&"font_color", Style.SPIRIT)
	_totem_btn.visible = false
	_totem_btn.pressed.connect(func() -> void:
		sim.place_totem())
	_style_toggles()


func _build_bottom() -> void:
	var left := VBoxContainer.new()
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	left.grow_vertical = Control.GROW_DIRECTION_BEGIN
	left.offset_left = MARGIN.x
	left.offset_bottom = -MARGIN.y
	left.add_theme_constant_override(&"separation", 6)
	add_child(left)
	_bottom_left = left
	_relics = _hrow(left, 6)
	_slots = _hrow(left, 8)
	var panel := PanelContainer.new()
	var sb := Style.glass(16)
	sb.set_content_margin_all(12)
	panel.add_theme_stylebox_override(&"panel", sb)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.offset_right = -MARGIN.x
	panel.offset_bottom = -MARGIN.y
	add_child(panel)
	_innate_panel = panel
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override(&"separation", 4)
	panel.add_child(col)
	_innate = VBoxContainer.new()
	_innate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_innate.add_theme_constant_override(&"separation", 2)
	col.add_child(_innate)
	_elements = HBoxContainer.new()
	_elements.alignment = BoxContainer.ALIGNMENT_END
	_elements.add_theme_constant_override(&"separation", 6)
	_elements.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_elements)


func _build_boss() -> void:
	_boss = VBoxContainer.new()
	_boss.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_boss.position = Vector2(-400, 160)
	_boss.custom_minimum_size = Vector2(800, 0)
	_boss.visible = false
	add_child(_boss)
	_boss_name = _label("", 30, Color("#F2C94C"))
	_boss.add_child(_boss_name)
	_boss_bar = _bar(Color("#E0B04A"), 16)
	_boss.add_child(_boss_bar)


func _build_danger() -> void:
	_danger_box = PanelContainer.new()
	_danger_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_danger_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_danger_box.position = Vector2(-340, 146)
	_danger_box.custom_minimum_size = Vector2(680, 44)
	_danger_box.visible = false
	add_child(_danger_box)
	var m := MarginContainer.new()
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_theme_constant_override(&"margin_left", 18)
	m.add_theme_constant_override(&"margin_right", 18)
	m.add_theme_constant_override(&"margin_top", 6)
	m.add_theme_constant_override(&"margin_bottom", 6)
	_danger_box.add_child(m)
	_danger_label = _label("", 24, Style.IVORY)
	m.add_child(_danger_label)


func show_boss(name: String) -> void:
	_boss_name.text = name
	_boss.visible = true


func cycle_mode() -> void:
	mode = (mode + 1) % MODE_NAMES.size()
	saved_mode = mode
	_apply_mode()
	Sfx.play(&"click")
	toast("화면 표시: %s (Tab)" % MODE_NAMES[mode], Color(Style.IVORY, 0.85))


func speed() -> float:
	return SPEEDS[speed_i]


func cycle_speed() -> void:
	speed_i = (speed_i + 1) % SPEEDS.size()
	_speed_btn.text = "×%s" % _speed_text()
	Sfx.play(&"click")
	toast("게임 속도 ×%s (F)" % _speed_text(), Color(Style.IVORY, 0.85))


func _speed_text() -> String:
	return ("%.1f" % speed()).trim_suffix(".0")


func _style_toggle(btn: Button, on: bool, accent: Color) -> void:
	var bg := Color(accent.darkened(0.65), 0.92) if on else Color(Style.SEA, 0.8)
	var border := accent if on else Color(Style.IVORY, 0.3)
	btn.add_theme_stylebox_override(&"normal", Style.box(bg, 14, border, 3 if on else 2))
	btn.add_theme_color_override(&"font_color", accent.lightened(0.25) if on else Color(Style.IVORY, 0.72))


func _style_toggles() -> void:
	_style_toggle(_auto_btn, auto_pick, Style.SPIRIT)
	_style_toggle(_hold_btn, hold_levelups, Color("#F2C94C"))
	_style_toggle(_chest_btn, auto_chest, Color("#7FD38A"))
	if _stats_btn:
		_style_toggle(_stats_btn, stats_overlay, Style.SPIRIT)


func sync_stats_toggle() -> void:
	if _stats_btn:
		_style_toggle(_stats_btn, stats_overlay, Style.SPIRIT)


func toggle_auto_pick() -> void:
	auto_pick = not auto_pick
	_style_toggles()
	Sfx.play(&"click")
	toast("자동 선택: %s (G)" % ("켜짐" if auto_pick else "꺼짐"), Style.SPIRIT if auto_pick else Color(Style.IVORY, 0.85))
	auto_pick_changed.emit(auto_pick)


func toggle_hold_levelups() -> void:
	hold_levelups = not hold_levelups
	_style_toggles()
	Sfx.play(&"click")
	toast("레벨업 모으기: %s (L)" % ("켜짐 · U로 열기" if hold_levelups else "꺼짐"), Color("#F2C94C") if hold_levelups else Color(Style.IVORY, 0.85))
	hold_levelups_changed.emit(hold_levelups)


func toggle_auto_chest() -> void:
	auto_chest = not auto_chest
	_style_toggles()
	Sfx.play(&"click")
	toast("엘리트 상자 자동 획득: %s (C)" % ("켜짐" if auto_chest else "꺼짐"), Color("#7FD38A") if auto_chest else Color(Style.IVORY, 0.85))
	auto_chest_changed.emit(auto_chest)


func _apply_mode() -> void:
	var compact := mode != 2
	var full := mode == 0
	_left_panel.visible = compact
	_minimap.visible = compact
	_cards_panel.visible = full
	_bottom_left.visible = full
	_innate_panel.visible = full
	_mode_btn.tooltip_text = "Tab 또는 \\ : 화면 표시 바꾸기 (지금: %s)" % MODE_NAMES[mode]


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if not key or not key.pressed or key.echo or not is_visible_in_tree():
		return
	var code := Game.key_of(key)
	if code == KEY_TAB or code == KEY_BACKSLASH:
		get_viewport().set_input_as_handled()
		cycle_mode()
	elif code == KEY_F:
		get_viewport().set_input_as_handled()
		cycle_speed()
	elif code == KEY_G:
		get_viewport().set_input_as_handled()
		toggle_auto_pick()
	elif code == KEY_L:
		get_viewport().set_input_as_handled()
		toggle_hold_levelups()
	elif code == KEY_C:
		get_viewport().set_input_as_handled()
		toggle_auto_chest()
	elif code == KEY_U and _bank_btn.visible:
		get_viewport().set_input_as_handled()
		Sfx.play(&"click")
		open_held_pressed.emit()


## 권능·원소·유물이 바뀔 때(레벨업 뒤) 다시 만든다.
func refresh_powers() -> void:
	for c in _slots.get_children():
		c.queue_free()
	_cd_rings.clear()
	for i in Powers.SLOTS:
		var box := PanelContainer.new()
		box.custom_minimum_size = Vector2(84, 84)
		box.mouse_filter = Control.MOUSE_FILTER_PASS
		var v := VBoxContainer.new()
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_theme_constant_override(&"separation", 0)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(v)
		if i < sim.powers.size():
			var p: Dictionary = sim.powers[i]
			var d: Dictionary = Powers.DEFS[p.id]
			var el: int = d.el[0]
			var border := Color("#F2C94C") if d.get("evo", false) else Powers.EL_COLORS[el]
			box.add_theme_stylebox_override(&"panel", StyleBoxEmpty.new())
			Tips.attach(box, Tips.power_card.bind(p.id, p.lv))
			var ic := Icon.medal(p.id, 60, border, "", el)
			ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			v.add_child(ic)
			ic.add_child(_cd_ring(i))
			v.add_child(_label("●".repeat(p.lv) + "○".repeat(Powers.MAX_LEVEL - p.lv), 14, Powers.EL_COLORS[el].lightened(0.2)))
		else:
			box.add_theme_stylebox_override(&"panel", StyleBoxEmpty.new())
			var hole := Panel.new()
			hole.custom_minimum_size = Vector2(60, 60)
			hole.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			hole.mouse_filter = Control.MOUSE_FILTER_IGNORE
			hole.add_theme_stylebox_override(&"panel", Style.flat(Color(0, 0, 0, 0.25), 30))
			v.add_child(hole)
			box.tooltip_text = "빈 칸: 레벨 업에서 새 권능을 고르면 채워집니다"
		_slots.add_child(box)
	for c in _relics.get_children():
		c.queue_free()
	for id: StringName in sim.relics:
		var r: Dictionary = Powers.RELICS[id]
		var chip := PanelContainer.new()
		chip.mouse_filter = Control.MOUSE_FILTER_PASS
		Tips.attach(chip, Tips.relic_card.bind(id, sim.relics.duplicate()))
		chip.add_theme_stylebox_override(&"panel", StyleBoxEmpty.new())
		var ic := Icon.medal(id, 44, Color("#F2C94C"), "", r.icon)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.add_child(ic)
		_relics.add_child(chip)
	for c in _elements.get_children():
		c.queue_free()
	var gap := sim.innate_gap()
	for e in Powers.El.size():
		if sim.elements[e] == 0 and not (not gap.is_empty() and gap.need.has(e)):
			continue
		var chip := PanelContainer.new()
		chip.add_theme_stylebox_override(&"panel", Style.box(Color(Powers.EL_COLORS[e].darkened(0.6), 0.85), 22, Powers.EL_COLORS[e], 2))
		chip.mouse_filter = Control.MOUSE_FILTER_PASS
		chip.tooltip_text = "%s 원소 %d개" % [Powers.EL_NAMES[e], sim.elements[e]]
		var h := HBoxContainer.new()
		h.add_theme_constant_override(&"separation", 2)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.add_child(h)
		var ic := Icon.make(e, 30)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(ic)
		h.add_child(_label("%d " % sim.elements[e], 26))
		_elements.add_child(chip)
	for c in _innate.get_children():
		c.queue_free()
	var tiers: Array = sim.spirit.innate
	var head := _label("내재 %s %d/%d" % [sim.spirit.innate_name, sim.innate_tier, tiers.size()], 22, Style.SPIRIT)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	head.mouse_filter = Control.MOUSE_FILTER_PASS
	Tips.attach(head, Tips.innate_card.bind(sim.spirit_id, sim.innate_tier))
	_innate.add_child(head)
	if gap.is_empty():
		var done := _label("모두 깨어났습니다", 22, Color(Style.IVORY, 0.8))
		done.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_innate.add_child(done)
		return
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override(&"separation", 4)
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.tooltip_text = "%d단계: %s" % [gap.tier, gap.text]
	_innate.add_child(row)
	row.add_child(_label("다음", 22, Color(Style.IVORY, 0.75)))
	for e: int in gap.need:
		var ic := Icon.make(e, 26)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(ic)
		var have: int = sim.elements[e]
		row.add_child(_label("%d/%d" % [mini(have, gap.need[e]), gap.need[e]], 22, Style.SPROUT if have >= gap.need[e] else Style.IVORY))
	var fx := _label(gap.text, 22, Color(Style.IVORY, 0.85))
	fx.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_innate.add_child(fx)


func toast(text: String, color := Style.IVORY) -> void:
	_toast.text = text
	_toast.add_theme_color_override(&"font_color", color)
	if _toast_tw:
		_toast_tw.kill()
	_toast.modulate.a = 1.0
	_toast_tw = create_tween()
	_toast_tw.tween_interval(1.6)
	_toast_tw.tween_property(_toast, "modulate:a", 0.0, 0.4)


## 권능 재사용 시간: 남은 만큼 메달을 어둡게 덮고 시계 방향으로 걷힌다. 남은 초도 적는다.
func _cd_ring(i: int) -> Control:
	var ring := Control.new()
	ring.set_anchors_preset(Control.PRESET_FULL_RECT)
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.draw.connect(func() -> void:
		if i >= sim.powers.size():
			return
		var p: Dictionary = sim.powers[i]
		var full: float = p.get("cd_full", 0.0)
		if full < 0.8 or p.cd <= 0.0:
			return
		var frac := clampf(p.cd / full, 0.0, 1.0)
		var c := ring.size * 0.5
		var r := minf(c.x, c.y) * 0.97
		var pts := PackedVector2Array([c])
		var seg := maxi(3, ceili(32 * frac))
		for k in seg + 1:
			pts.append(c + Vector2.from_angle(-PI / 2.0 + TAU * (1.0 - frac) + TAU * frac * k / seg) * r)
		ring.draw_colored_polygon(pts, Color(0.02, 0.05, 0.1, 0.62))
		if p.cd >= 1.0:
			ring.draw_string(Style.bold(), Vector2(0, c.y + 8), "%d" % ceili(p.cd), HORIZONTAL_ALIGNMENT_CENTER, ring.size.x, 22, Style.IVORY))
	_cd_rings.append(ring)
	return ring


func _process(delta: float) -> void:
	_danger_t += delta
	for r in _cd_rings:
		r.queue_redraw()
	if _boss.visible:
		var bh := sim.boss_hp()
		_boss_bar.max_value = sim.boss_max
		_boss_bar.value = bh
		if bh <= 0.0:
			_boss.visible = false
	_dash.value = Sim.DASH_CD if sim.dash_charges >= sim.dash_max else Sim.DASH_CD - sim.dash_cd
	var ready := sim.dash_charges > 0
	if sim.dash_max > 1:
		_dash_n.text = "Space ×%d" % sim.dash_charges
	_style.value = sim.style_gauge()
	if _dash_icon.dim == ready:
		_dash_icon.dim = not ready
		_dash_icon.queue_redraw()
	_xp.max_value = sim.xp_next
	_xp.value = sim.xp
	_level.text = "Lv %d" % sim.level
	var banked := sim.pending_levelups if (sim.result == &"" and sim.hold_levelups and not sim.is_rule_offer()) else 0
	if banked != _bank_seen:
		_bank_seen = banked
		_bank_btn.visible = banked > 0
		if banked > 0:
			_bank_btn.text = "레벨업 ×%d (U)" % banked
	if sim.totem_charges != _totem_seen:
		_totem_seen = sim.totem_charges
		_totem_btn.visible = sim.totem_charges > 0
		if sim.totem_charges > 0:
			_totem_btn.text = "토템 설치 ×%d (Q)" % sim.totem_charges
	var left := maxf(0.0, sim.run_seconds - sim.t)
	if sim.endless:
		left = sim.t - sim.endless_from
	_time.text = ("+%02d:%02d" if sim.endless else "%02d:%02d") % [int(left) / 60, int(left) % 60]
	_hp.max_value = sim.max_hp
	_hp.value = sim.hp
	_island.value = maxi(sim.island_hp, 0)
	_island_text.text = "%d" % maxi(sim.island_hp, 0)
	var hd := sim.hp_danger()
	var id := sim.island_danger()
	if hd != _hp_warn_style:
		_hp_warn_style = hd
		var hc := Style.EMBER if hd > 0 else Style.SPIRIT
		_hp.add_theme_stylebox_override(&"fill", Style.bar(hc, 16))
	if id != _island_warn_style:
		_island_warn_style = id
		var ic := Color("#C76CF0") if id > 0 else Style.SPROUT
		_island.add_theme_stylebox_override(&"fill", Style.bar(ic, 16))
		_island_text.add_theme_color_override(&"font_color", Color("#E3A6FF") if id > 0 else Style.IVORY)
	if sim.result == &"" and (hd > 0 or id > 0):
		var parts: Array[String] = []
		if hd > 0:
			var pct := int(ceilf(sim.hp / maxf(sim.max_hp, 1.0) * 100.0))
			parts.append("체력 치명 %d%%" % pct if hd >= 2 else "체력 위험 %d%%" % pct)
		if id > 0:
			parts.append("섬 붕괴 임박 (섬 체력 %d)" % maxi(sim.island_hp, 0) if id >= 2 else "오염 경고 (섬 체력 %d)" % maxi(sim.island_hp, 0))
		_danger_label.text = "경고 · " + "  |  ".join(parts)
		var accent := Style.EMBER if hd >= id else Color("#C76CF0")
		_danger_label.add_theme_color_override(&"font_color", accent.lightened(0.32))
		_danger_box.add_theme_stylebox_override(&"panel", Style.box(Color(accent.darkened(0.75), 0.9), 14, accent, 2))
		_danger_box.position.y = 214.0 if _boss.visible else 146.0
		_danger_box.modulate.a = 0.72 + 0.28 * (0.5 + 0.5 * sin(_danger_t * 6.5))
		_danger_box.visible = true
	else:
		_danger_box.visible = false
	var blighted := 0
	var total := 0
	for b in sim.region_blight:
		total += b
		if b > 0:
			blighted += 1
	if total != _blight_seen:
		_blight_seen = total
		_blight_text.text = "%d" % blighted
		_blight_icon.dim = blighted == 0
		_blight_icon.queue_redraw()
		_blight_row.tooltip_text = "오염된 땅 %d/%d곳 (오염 %d)\n오염된 땅이 또 오염되면 옆 땅으로 번집니다. 미니맵의 보라색이 오염입니다" % [blighted, Island.REGIONS, total]
	var lands := [sim.card_ravage, sim.card_build, sim.card_explore]
	for i in 3:
		var land: int = lands[i]
		if land == _card_seen[i]:
			continue
		_card_seen[i] = land
		_card_icon[i].dim = land < 0
		_card_icon[i].queue_redraw()
		if land < 0:
			_card_land[i].text = "—"
			_cards[i].tooltip_text = CARD_TIPS[i].split(":")[0] + ": 아직 없음"
			_cards[i].add_theme_stylebox_override(&"panel", Style.box(Color(0, 0, 0, 0.3), 12))
		else:
			_card_land[i].text = Island.LAND_NAMES[land]
			_cards[i].tooltip_text = CARD_TIPS[i] % Island.LAND_NAMES[land]
			var border := Style.EMBER if i == 0 else (Color("#F2C94C") if i == 1 else Color(1, 1, 1, 0.5))
			_cards[i].add_theme_stylebox_override(&"panel", Style.box(Color(Island.LAND_COLORS[land].darkened(0.35), 0.9), 12, border, 3))
	var until := maxf(0.0, sim.next_cycle - sim.t)
	_cycle.max_value = sim.cycle_span
	_cycle.value = sim.cycle_span - until
	_cycle_text.text = "%d초" % ceili(until)
	for i in 3:
		var on := sim.fear_stage > i
		if _fear_pips[i].dim == on:
			_fear_pips[i].dim = not on
			_fear_pips[i].queue_redraw()
	_fear.value = Sim.FEAR_PER_STAGE if sim.fear_stage >= 3 else sim.fear - Sim.FEAR_PER_STAGE * sim.fear_stage
