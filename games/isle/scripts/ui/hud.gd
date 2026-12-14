class_name Hud
extends Control
## 판 화면 위 정보(기획서 6.3): 시간·체력·섬 체력, 침략 카드 줄, 공포, 경험치, 권능 칸, 원소·내재 권능, 알림.

const CARD_W := 260
const MARGIN := Vector2(96, 54)

var sim: Sim
var _xp: ProgressBar
var _level: Label
var _time: Label
var _hp: ProgressBar
var _island: ProgressBar
var _island_text: Label
var _cards: Array[PanelContainer] = []
var _card_land: Array[Label] = []
var _cycle: ProgressBar
var _cycle_text: Label
var _fear: ProgressBar
var _fear_text: Label
var _slots: HBoxContainer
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
	_toast = _label("", Style.HEADLINE)
	_toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast.position = Vector2(-800, 330)
	_toast.size = Vector2(1600, 100)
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
	b.add_theme_stylebox_override(&"background", Style.box(Color(0, 0, 0, 0.45), h / 2))
	b.add_theme_stylebox_override(&"fill", Style.box(color, h / 2))
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b


func _panel(at: Vector2, preset: int) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override(&"panel", Style.glass(20))
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	panel.set_anchors_preset(preset)
	panel.position = at
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 8)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(col)
	return col


func _build_xp() -> void:
	_xp = _bar(Style.SPIRIT, 16)
	_xp.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_xp.offset_bottom = 16
	add_child(_xp)
	_level = _label("", Style.BODY)
	_level.position = Vector2(MARGIN.x, 18)
	_level.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	add_child(_level)


func _build_left() -> void:
	var col := _panel(Vector2(MARGIN.x, MARGIN.y + 30), Control.PRESET_TOP_LEFT)
	col.custom_minimum_size = Vector2(420, 0)
	_time = _label("", Style.HEADLINE)
	col.add_child(_time)
	col.add_child(_label("정령", Style.BODY - 8, Color(Style.IVORY, 0.8)))
	_hp = _bar(Style.SPIRIT, 24)
	col.add_child(_hp)
	_island_text = _label("", Style.BODY - 8, Color(Style.IVORY, 0.8))
	col.add_child(_island_text)
	_island = _bar(Style.SPROUT, 24)
	_island.max_value = Sim.ISLAND_HP
	col.add_child(_island)


func _build_cards() -> void:
	var col := _panel(Vector2(-(CARD_W * 3 + 32 + 40) / 2.0, MARGIN.y + 30), Control.PRESET_CENTER_TOP)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 16)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(row)
	for title in ["약탈", "건설", "탐험"]:
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(CARD_W, 0)
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(card)
		var v := VBoxContainer.new()
		v.add_theme_constant_override(&"separation", 0)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(v)
		v.add_child(_label(title, Style.BODY - 8, Color(Style.IVORY, 0.85)))
		var land := _label("", Style.BODY)
		v.add_child(land)
		_cards.append(card)
		_card_land.append(land)
	_cycle = _bar(Style.EMBER, 14)
	col.add_child(_cycle)
	_cycle_text = _label("", Style.BODY - 8, Color(Style.IVORY, 0.85))
	col.add_child(_cycle_text)


func _build_fear() -> void:
	var col := _panel(Vector2(-MARGIN.x - 420, MARGIN.y + 30), Control.PRESET_TOP_RIGHT)
	col.custom_minimum_size = Vector2(420, 0)
	_fear_text = _label("", Style.BODY)
	col.add_child(_fear_text)
	_fear = _bar(Color("#B9B4E6"), 24)
	_fear.max_value = Sim.FEAR_PER_STAGE
	col.add_child(_fear)


func _build_bottom() -> void:
	_slots = HBoxContainer.new()
	_slots.add_theme_constant_override(&"separation", 16)
	_slots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slots.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_slots.position = Vector2(MARGIN.x, -MARGIN.y - 120)
	_slots.add_theme_constant_override(&"separation", 12)
	add_child(_slots)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override(&"panel", Style.glass(20))
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.offset_right = -MARGIN.x
	panel.offset_bottom = -MARGIN.y
	add_child(panel)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.alignment = BoxContainer.ALIGNMENT_END
	col.add_theme_constant_override(&"separation", 8)
	panel.add_child(col)
	_innate = VBoxContainer.new()
	_innate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_innate.add_theme_constant_override(&"separation", 0)
	col.add_child(_innate)
	_elements = HBoxContainer.new()
	_elements.alignment = BoxContainer.ALIGNMENT_END
	_elements.add_theme_constant_override(&"separation", 8)
	_elements.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_elements)


func _build_boss() -> void:
	_boss = VBoxContainer.new()
	_boss.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_boss.position = Vector2(-480, MARGIN.y + 300)
	_boss.custom_minimum_size = Vector2(960, 0)
	_boss.visible = false
	add_child(_boss)
	_boss_name = _label("", Style.BODY, Color("#F2C94C"))
	_boss.add_child(_boss_name)
	_boss_bar = _bar(Color("#E0B04A"), 28)
	_boss.add_child(_boss_bar)


func show_boss(name: String) -> void:
	_boss_name.text = name
	_boss.visible = true


## 권능·원소가 바뀔 때(레벨업 뒤) 다시 만든다.
func refresh_powers() -> void:
	for c in _slots.get_children():
		c.queue_free()
	for i in Powers.SLOTS:
		var box := PanelContainer.new()
		box.custom_minimum_size = Vector2(150, 120)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var v := VBoxContainer.new()
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(v)
		if i < sim.powers.size():
			var p: Dictionary = sim.powers[i]
			var d: Dictionary = Powers.DEFS[p.id]
			var el: int = d.el[0]
			box.add_theme_stylebox_override(&"panel", Style.box(Color(Powers.EL_COLORS[el].darkened(0.55), 0.85), 16, Powers.EL_COLORS[el], 3))
			var name_l := _label(d.name, 28)
			name_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			name_l.custom_minimum_size.x = 130
			v.add_child(name_l)
			v.add_child(_label("●".repeat(p.lv) + "○".repeat(Powers.MAX_LEVEL - p.lv), 24, Powers.EL_COLORS[el]))
		else:
			box.add_theme_stylebox_override(&"panel", Style.box(Color(0, 0, 0, 0.3), 16, Color(1, 1, 1, 0.2), 2))
		_slots.add_child(box)
	for c in _elements.get_children():
		c.queue_free()
	for e in Powers.El.size():
		if sim.elements[e] == 0:
			continue
		var chip := PanelContainer.new()
		chip.add_theme_stylebox_override(&"panel", Style.box(Color(Powers.EL_COLORS[e].darkened(0.5), 0.9), 28, Powers.EL_COLORS[e], 3))
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.add_child(_label(" %s %d " % [Powers.EL_NAMES[e], sim.elements[e]], Style.BODY - 4))
		_elements.add_child(chip)
	for c in _innate.get_children():
		c.queue_free()
	_innate.add_child(_label("내재 권능 「%s」" % sim.spirit.innate_name, Style.BODY - 8, Color(Style.IVORY, 0.85)))
	var tiers: Array = sim.spirit.innate
	for i in tiers.size():
		var need: Dictionary = tiers[i].need
		var parts: Array[String] = []
		for e: int in need:
			parts.append("%s%d" % [Powers.EL_NAMES[e], need[e]])
		var on := sim.innate_tier > i
		var l := _label("%s %s → %s" % ["◆" if on else "◇", " ".join(parts), tiers[i].text], 28, Style.SPIRIT if on else Color(Style.IVORY, 0.55))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_innate.add_child(l)


func toast(text: String, color := Style.IVORY) -> void:
	_toast.text = text
	_toast.add_theme_color_override(&"font_color", color)
	if _toast_tw:
		_toast_tw.kill()
	_toast.modulate.a = 1.0
	_toast.scale = Vector2.ONE
	_toast_tw = create_tween()
	_toast_tw.tween_interval(2.6)
	_toast_tw.tween_property(_toast, "modulate:a", 0.0, 0.5)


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
	var left := maxf(0.0, Sim.RUN_SECONDS - sim.t)
	_time.text = "%02d:%02d" % [int(left) / 60, int(left) % 60]
	_hp.max_value = sim.max_hp
	_hp.value = sim.hp
	_island.value = maxi(sim.island_hp, 0)
	_island_text.text = "섬 체력 %d" % maxi(sim.island_hp, 0)
	var lands := [sim.card_ravage, sim.card_build, sim.card_explore]
	for i in 3:
		var land: int = lands[i]
		if land < 0:
			_card_land[i].text = "—"
			_cards[i].add_theme_stylebox_override(&"panel", Style.box(Color(0, 0, 0, 0.35), 16))
		else:
			_card_land[i].text = Island.LAND_NAMES[land]
			var border := Style.EMBER if i == 0 else (Color("#F2C94C") if i == 1 else Color(1, 1, 1, 0.5))
			_cards[i].add_theme_stylebox_override(&"panel", Style.box(Color(Island.LAND_COLORS[land].darkened(0.35), 0.92), 16, border, 4))
	var until := maxf(0.0, sim.next_cycle - sim.t)
	_cycle.max_value = Sim.CYCLE
	_cycle.value = Sim.CYCLE - until
	_cycle_text.text = "침략까지 %d초" % ceili(until)
	if sim.fear_stage >= 3:
		_fear_text.text = "공포 3단계"
		_fear.value = Sim.FEAR_PER_STAGE
	else:
		_fear_text.text = "공포 %d단계  %s" % [sim.fear_stage, "●".repeat(sim.fear_stage) + "○".repeat(3 - sim.fear_stage)]
		_fear.value = sim.fear - Sim.FEAR_PER_STAGE * sim.fear_stage
