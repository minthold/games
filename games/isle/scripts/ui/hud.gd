class_name Hud
extends Control
## 판 화면 HUD(기획서 6.3). 섬을 덜 가리도록 작게, 글자 대신 아이콘으로.

const CHIP_W := 180
const MARGIN := Vector2(40, 36)
const FEAR_COLOR := Color("#B9B4E6")

var sim: Sim
var _xp: ProgressBar
var _level: Label
var _time: Label
var _hp: ProgressBar
var _island: ProgressBar
var _island_text: Label
var _cards: Array[PanelContainer] = []
var _card_land: Array[Label] = []
var _card_icon: Array[Icon] = []
var _cycle: ProgressBar
var _cycle_text: Label
var _fear: ProgressBar
var _fear_pips: Array[Icon] = []
var _slots: HBoxContainer
var _relics: HBoxContainer
var _elements: HBoxContainer
var _innate: VBoxContainer
var _toast: Label
var _boss: VBoxContainer
var _boss_bar: ProgressBar
var _boss_name: Label
var _toast_tw: Tween


func _init(sim_in: Sim) -> void:
	sim = sim_in
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_xp()
	_build_left()
	_build_cards()
	_build_fear()
	_build_bottom()
	_build_boss()
	_toast = _label("", Style.BODY + 4)
	_toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast.position = Vector2(-700, 250)
	_toast.size = Vector2(1400, 80)
	_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast.modulate.a = 0.0
	add_child(_toast)
	refresh_powers()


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
	b.add_theme_stylebox_override(&"background", Style.box(Color(0, 0, 0, 0.45), h / 2))
	b.add_theme_stylebox_override(&"fill", Style.box(color, h / 2))
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b


func _hrow(parent: Control, gap := 10) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", gap)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(row)
	return row


func _panel(at: Vector2, preset: int) -> VBoxContainer:
	var panel := PanelContainer.new()
	var sb := Style.glass(18)
	sb.set_content_margin_all(14)
	panel.add_theme_stylebox_override(&"panel", sb)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	panel.set_anchors_preset(preset)
	panel.position = at
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 6)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(col)
	return col


func _build_xp() -> void:
	_xp = _bar(Style.SPIRIT, 12)
	_xp.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_xp.offset_bottom = 12
	add_child(_xp)


func _build_left() -> void:
	var col := _panel(MARGIN, Control.PRESET_TOP_LEFT)
	col.custom_minimum_size = Vector2(330, 0)
	var top := _hrow(col)
	top.add_child(Icon.make(&"clock", 40))
	_time = _label("", Style.BODY)
	top.add_child(_time)
	_level = _label("", 30, Style.SPIRIT)
	_level.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_level.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	top.add_child(_level)
	var hp_row := _hrow(col)
	hp_row.add_child(Icon.make(&"heart", 36))
	_hp = _bar(Style.SPIRIT, 18)
	hp_row.add_child(_hp)
	var isl := _hrow(col)
	isl.add_child(Icon.make(&"island", 36))
	_island = _bar(Style.SPROUT, 18)
	_island.max_value = Sim.ISLAND_HP
	isl.add_child(_island)
	_island_text = _label("", 28)
	_island_text.custom_minimum_size.x = 40
	isl.add_child(_island_text)


func _build_cards() -> void:
	var w := CHIP_W * 3 + 20 + 28
	var col := _panel(Vector2(-w / 2.0, MARGIN.y), Control.PRESET_CENTER_TOP)
	var row := _hrow(col)
	for kind: StringName in [&"ravage", &"build", &"explore"]:
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(CHIP_W, 64)
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(card)
		var h := HBoxContainer.new()
		h.alignment = BoxContainer.ALIGNMENT_CENTER
		h.add_theme_constant_override(&"separation", 8)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(h)
		var ic := Icon.make(kind, 40)
		h.add_child(ic)
		var land := _label("", 32)
		h.add_child(land)
		_cards.append(card)
		_card_land.append(land)
		_card_icon.append(ic)
	var bottom := _hrow(col, 12)
	_cycle = _bar(Style.EMBER, 10)
	bottom.add_child(_cycle)
	_cycle_text = _label("", 24, Color(Style.IVORY, 0.85))
	bottom.add_child(_cycle_text)


func _build_fear() -> void:
	var col := _panel(Vector2(-MARGIN.x - 290, MARGIN.y), Control.PRESET_TOP_RIGHT)
	col.custom_minimum_size = Vector2(260, 0)
	var row := _hrow(col, 8)
	row.add_child(Icon.make(&"fear", 48))
	for i in 3:
		var pip := Icon.make(&"fear", 34)
		_fear_pips.append(pip)
		row.add_child(pip)
	_fear = _bar(FEAR_COLOR, 14)
	_fear.max_value = Sim.FEAR_PER_STAGE
	col.add_child(_fear)


func _build_bottom() -> void:
	var left := VBoxContainer.new()
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	left.grow_vertical = Control.GROW_DIRECTION_BEGIN
	left.offset_left = MARGIN.x
	left.offset_bottom = -MARGIN.y
	left.add_theme_constant_override(&"separation", 8)
	add_child(left)
	_relics = _hrow(left, 6)
	_slots = _hrow(left, 10)
	var panel := PanelContainer.new()
	var sb := Style.glass(18)
	sb.set_content_margin_all(14)
	panel.add_theme_stylebox_override(&"panel", sb)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.offset_right = -MARGIN.x
	panel.offset_bottom = -MARGIN.y
	add_child(panel)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override(&"separation", 6)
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
	_boss.position = Vector2(-400, 170)
	_boss.custom_minimum_size = Vector2(800, 0)
	_boss.visible = false
	add_child(_boss)
	_boss_name = _label("", 32, Color("#F2C94C"))
	_boss.add_child(_boss_name)
	_boss_bar = _bar(Color("#E0B04A"), 18)
	_boss.add_child(_boss_bar)


func show_boss(name: String) -> void:
	_boss_name.text = name
	_boss.visible = true


## 권능·원소·유물이 바뀔 때(레벨업 뒤) 다시 만든다.
func refresh_powers() -> void:
	for c in _slots.get_children():
		c.queue_free()
	for i in Powers.SLOTS:
		var box := PanelContainer.new()
		box.custom_minimum_size = Vector2(112, 112)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
			box.add_theme_stylebox_override(&"panel", Style.box(Color(Powers.EL_COLORS[el].darkened(0.6), 0.8), 16, border, 3))
			var ic := Icon.make(el, 46)
			ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			v.add_child(ic)
			var name_l := _label(d.name, 20)
			name_l.clip_text = true
			name_l.custom_minimum_size.x = 100
			v.add_child(name_l)
			v.add_child(_label("●".repeat(p.lv) + "○".repeat(Powers.MAX_LEVEL - p.lv), 16, Powers.EL_COLORS[el].lightened(0.2)))
		else:
			box.add_theme_stylebox_override(&"panel", Style.box(Color(0, 0, 0, 0.25), 16, Color(1, 1, 1, 0.15), 2))
		_slots.add_child(box)
	for c in _relics.get_children():
		c.queue_free()
	for id: StringName in sim.relics:
		var r: Dictionary = Powers.RELICS[id]
		var chip := PanelContainer.new()
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.add_theme_stylebox_override(&"panel", Style.box(Color(Style.SEA, 0.8), 12, Color("#F2C94C"), 2))
		chip.add_child(Icon.make(r.icon, 40))
		_relics.add_child(chip)
	for c in _elements.get_children():
		c.queue_free()
	var gap := sim.innate_gap()
	for e in Powers.El.size():
		if sim.elements[e] == 0 and not (not gap.is_empty() and gap.need.has(e)):
			continue
		var chip := PanelContainer.new()
		chip.add_theme_stylebox_override(&"panel", Style.box(Color(Powers.EL_COLORS[e].darkened(0.6), 0.85), 24, Powers.EL_COLORS[e], 2))
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var h := HBoxContainer.new()
		h.add_theme_constant_override(&"separation", 2)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.add_child(h)
		h.add_child(Icon.make(e, 32))
		h.add_child(_label("%d " % sim.elements[e], 28))
		_elements.add_child(chip)
	for c in _innate.get_children():
		c.queue_free()
	var tiers: Array = sim.spirit.innate
	var head := _label("내재 「%s」 %s" % [sim.spirit.innate_name, "◆".repeat(sim.innate_tier) + "◇".repeat(tiers.size() - sim.innate_tier)], 24, Style.SPIRIT)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_innate.add_child(head)
	if gap.is_empty():
		var done := _label("모두 깨어났습니다", 24, Color(Style.IVORY, 0.8))
		done.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_innate.add_child(done)
		return
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override(&"separation", 4)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_innate.add_child(row)
	row.add_child(_label("다음:", 24, Color(Style.IVORY, 0.75)))
	for e: int in gap.need:
		row.add_child(Icon.make(e, 28))
		var have: int = sim.elements[e]
		row.add_child(_label("%d/%d" % [mini(have, gap.need[e]), gap.need[e]], 24, Style.SPROUT if have >= gap.need[e] else Style.IVORY))
	var fx := _label(gap.text, 24, Color(Style.IVORY, 0.85))
	fx.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_innate.add_child(fx)


func toast(text: String, color := Style.IVORY) -> void:
	_toast.text = text
	_toast.add_theme_color_override(&"font_color", color)
	if _toast_tw:
		_toast_tw.kill()
	_toast.modulate.a = 1.0
	_toast_tw = create_tween()
	_toast_tw.tween_interval(1.8)
	_toast_tw.tween_property(_toast, "modulate:a", 0.0, 0.4)


func _process(_delta: float) -> void:
	if _boss.visible:
		var bh := sim.boss_hp()
		_boss_bar.max_value = sim.boss_max
		_boss_bar.value = bh
		if bh <= 0.0:
			_boss.visible = false
	_xp.max_value = sim.xp_next
	_xp.value = sim.xp
	_level.text = "Lv %d" % sim.level
	var left := maxf(0.0, sim.run_seconds - sim.t)
	_time.text = "%02d:%02d" % [int(left) / 60, int(left) % 60]
	_hp.max_value = sim.max_hp
	_hp.value = sim.hp
	_island.value = maxi(sim.island_hp, 0)
	_island_text.text = "%d" % maxi(sim.island_hp, 0)
	var lands := [sim.card_ravage, sim.card_build, sim.card_explore]
	for i in 3:
		var land: int = lands[i]
		_card_icon[i].dim = land < 0
		_card_icon[i].queue_redraw()
		if land < 0:
			_card_land[i].text = "—"
			_cards[i].add_theme_stylebox_override(&"panel", Style.box(Color(0, 0, 0, 0.3), 14))
		else:
			_card_land[i].text = Island.LAND_NAMES[land]
			var border := Style.EMBER if i == 0 else (Color("#F2C94C") if i == 1 else Color(1, 1, 1, 0.5))
			_cards[i].add_theme_stylebox_override(&"panel", Style.box(Color(Island.LAND_COLORS[land].darkened(0.35), 0.9), 14, border, 3))
	var until := maxf(0.0, sim.next_cycle - sim.t)
	_cycle.max_value = Sim.CYCLE
	_cycle.value = Sim.CYCLE - until
	_cycle_text.text = "%d초" % ceili(until)
	for i in 3:
		var on := sim.fear_stage > i
		if _fear_pips[i].dim == on:
			_fear_pips[i].dim = not on
			_fear_pips[i].queue_redraw()
	_fear.value = Sim.FEAR_PER_STAGE if sim.fear_stage >= 3 else sim.fear - Sim.FEAR_PER_STAGE * sim.fear_stage
