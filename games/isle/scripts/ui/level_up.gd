class_name LevelUpPanel
extends Control
## 레벨업 카드 3장(기획서 2.4). 판은 멈춘다. 마우스·터치·1/2/3·패드로 고른다.

signal picked(i: int)

const KIND_TEXT := {
	&"power": "새 권능", &"upgrade": "권능 강화", &"totem": "존재 놓기",
	&"element": "깨달음", &"evolve": "진화", &"vigor": "정령의 숨", &"magnet": "끌어당김",
}

var _row: HBoxContainer
var _buttons: Array[Button] = []


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(Style.SEA.darkened(0.4), 0.7)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override(&"separation", 48)
	add_child(col)
	var title := Label.new()
	title.text = "레벨 업! 하나를 고르세요"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override(&"font", Style.bold())
	title.add_theme_font_size_override(&"font_size", Style.HEADLINE)
	col.add_child(title)
	_row = HBoxContainer.new()
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.add_theme_constant_override(&"separation", Style.GAP)
	col.add_child(_row)


func show_choices(sim: Sim) -> void:
	for b in _buttons:
		b.queue_free()
	_buttons.clear()
	for i in sim.choices.size():
		var b := _card(sim, sim.choices[i], i)
		_row.add_child(b)
		_buttons.append(b)
	visible = true
	if not _buttons.is_empty():
		_buttons[0].grab_focus.call_deferred()


func _card(sim: Sim, c: Dictionary, i: int) -> Button:
	var color := Style.SPIRIT
	var name := ""
	var desc := ""
	var els: Array = []
	match c.type:
		&"power":
			var d: Dictionary = Powers.DEFS[c.id]
			name = d.name
			desc = Powers.describe(c.id, 1)
			els = d.el
			if d.spirit != &"":
				desc += "\n(%s 고유)" % sim.spirit.name
		&"upgrade":
			var d: Dictionary = Powers.DEFS[c.id]
			var lv := sim.power_level(c.id)
			name = "%s Lv%d" % [d.name, lv + 1]
			desc = "피해 +30%, 재사용 -7%\n" + Powers.describe(c.id, lv + 1)
			els = d.el
		&"evolve":
			var d: Dictionary = Powers.DEFS[c.id]
			name = d.name
			desc = "%s → %s\n%s" % [Powers.DEFS[c.from].name, d.name, Powers.describe(c.id, 1)]
			els = d.el
		&"totem":
			name = "존재 토템"
			desc = "지금 자리에 토템을 세웁니다\n둘레 적 피해 +25%, 탐험가가 정착하지 못함\n한 지역에 둘이면 성지"
		&"element":
			name = "%s의 깨달음" % Powers.EL_NAMES[c.el]
			desc = "%s 원소 +1\n내재 권능 단계에 보탭니다" % Powers.EL_NAMES[c.el]
			els = [c.el]
		&"vigor":
			name = "정령의 숨"
			desc = "최대 체력 +20, 모두 회복"
			color = Style.SPROUT
		&"magnet":
			name = "끌어당김"
			desc = "에너지 구슬을 더 멀리서 당깁니다"
	if not els.is_empty():
		color = Powers.EL_COLORS[els[0]]
	var b := Button.new()
	b.custom_minimum_size = Vector2(480, 600)
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_stylebox_override(&"normal", Style.box(Color(color.darkened(0.6), 0.95), 28, color, 4, 12))
	b.add_theme_stylebox_override(&"hover", Style.box(Color(color.darkened(0.45), 0.98), 28, Style.IVORY, 6, 16))
	b.add_theme_stylebox_override(&"focus", Style.box(Color(0, 0, 0, 0), 28, Style.IVORY, 6))
	b.add_theme_stylebox_override(&"pressed", Style.box(Color(color.darkened(0.3), 1.0), 28, Style.IVORY, 6))
	b.pressed.connect(func() -> void:
		Sfx.play(&"chime")
		picked.emit(i))
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 32
	v.offset_right = -32
	v.offset_top = 32
	v.offset_bottom = -32
	v.add_theme_constant_override(&"separation", 24)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	v.add_child(_text("%d  %s" % [i + 1, KIND_TEXT[c.type]], Style.BODY - 4, Color(color.lightened(0.3), 1.0)))
	var n := _text(name, Style.HEADLINE, Style.IVORY)
	n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(n)
	if not els.is_empty():
		var chips := HBoxContainer.new()
		chips.alignment = BoxContainer.ALIGNMENT_CENTER
		chips.add_theme_constant_override(&"separation", 12)
		chips.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for e: int in els:
			var chip := PanelContainer.new()
			chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
			chip.add_theme_stylebox_override(&"panel", Style.box(Color(Powers.EL_COLORS[e].darkened(0.4), 1), 24, Powers.EL_COLORS[e], 3))
			chip.add_child(_text("  %s  " % Powers.EL_NAMES[e], Style.BODY - 4, Style.IVORY))
			chips.add_child(chip)
		v.add_child(chips)
	var d_label := _text(desc, Style.BODY - 4, Color(Style.IVORY, 0.9))
	d_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(d_label)
	return b


func _text(t: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override(&"font", Style.bold())
	l.add_theme_font_size_override(&"font_size", size)
	l.add_theme_color_override(&"font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if not visible or not key or not key.pressed or key.echo:
		return
	var i := [KEY_1, KEY_2, KEY_3].find(key.keycode)
	if i >= 0 and i < _buttons.size():
		get_viewport().set_input_as_handled()
		_buttons[i].pressed.emit()
