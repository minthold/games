class_name LevelUpPanel
extends Control
## 레벨업 카드 3장(기획서 2.4). 판은 멈춘다. 마우스·터치·1/2/3·패드로 고른다.
## 원소가 붙은 카드는 다음 내재 권능 단계까지 얼마나 가까워지는지 보여 준다.

signal picked(i: int)
signal rerolled

const KIND_TEXT := {
	&"power": "새 권능", &"upgrade": "권능 강화", &"totem": "존재 놓기",
	&"element": "깨달음", &"evolve": "진화", &"fuse": "합성", &"vigor": "정령의 숨", &"magnet": "끌어당김",
	&"relic": "유물", &"rule": "섬 규칙", &"hone": "단련", &"mod": "수정", &"focus": "집중",
}
const GOLD := Color("#F2C94C")

var _row: HBoxContainer
var _title: Label
var _buttons: Array[Button] = []
var _reroll: Button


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
	_title = _text("", Style.HEADLINE, Style.IVORY)
	col.add_child(_title)
	_row = HBoxContainer.new()
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.add_theme_constant_override(&"separation", Style.GAP)
	col.add_child(_row)
	_reroll = Button.new()
	_reroll.custom_minimum_size = Vector2(420, Style.BUTTON_H)
	_reroll.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_reroll.add_theme_font_override(&"font", Style.bold())
	_reroll.add_theme_font_size_override(&"font_size", Style.BODY - 4)
	_reroll.pressed.connect(func() -> void:
		Sfx.play(&"click")
		rerolled.emit())
	col.add_child(_reroll)


func show_choices(sim: Sim) -> void:
	for b in _buttons:
		b.queue_free()
	_buttons.clear()
	var offer: bool = not sim.choices.is_empty() and sim.choices[0].get("offer", false)
	var rule: bool = offer and sim.choices[0].type == &"rule"
	_title.text = "섬 규칙 고르기" if rule else ("유물 고르기" if offer else "레벨 업")
	_title.add_theme_color_override(&"font_color", GOLD if offer else Style.IVORY)
	for i in sim.choices.size():
		var b := _card(sim, sim.choices[i], i)
		_row.add_child(b)
		_buttons.append(b)
	_reroll.visible = sim.rerolls > 0 and not offer
	_reroll.text = "R  다시 뽑기 ×%d" % sim.rerolls
	visible = true
	if not _buttons.is_empty():
		_buttons[0].grab_focus.call_deferred()


func _card(sim: Sim, c: Dictionary, i: int) -> Button:
	var color := Style.SPIRIT
	var name := ""
	var desc := ""
	var tip := ""
	var kind_text: String = KIND_TEXT[c.type]
	var els: Array = []
	var rows: Array = []
	var show_els := true
	var icon: Variant = &"orb"
	match c.type:
		&"power":
			var d: Dictionary = Powers.DEFS[c.id]
			name = d.name
			desc = Powers.describe(c.id, 1)
			rows = Powers.stats(c.id, 1)
			els = d.el
			if d.spirit != &"":
				kind_text += " · 고유"
		&"upgrade":
			var d: Dictionary = Powers.DEFS[c.id]
			var lv := sim.power_level(c.id)
			name = "%s Lv%d" % [d.name, lv + 1]
			rows = Powers.stats(c.id, lv + 1, lv)
			tip = Powers.describe(c.id, lv + 1)
			icon = d.el[0]
			color = Powers.EL_COLORS[d.el[0]]
		&"evolve":
			var d: Dictionary = Powers.DEFS[c.id]
			name = d.name
			desc = "%s → %s\n%s" % [Powers.DEFS[c.from].name, d.name, Powers.describe(c.id, 1)]
			rows = Powers.stats(c.id, 1)
			els = d.el
		&"fuse":
			var d: Dictionary = Powers.DEFS[c.id]
			name = d.name
			desc = "%s + %s → %s\n%s" % [Powers.DEFS[c.from].name, Powers.DEFS[c.with].name, d.name, Powers.describe(c.id, 1)]
			rows = Powers.stats(c.id, 1)
			els = d.el
		&"totem":
			name = "존재 토템"
			desc = "지금 자리에 세웁니다"
			rows = [[&"dmg", "+25%", "토템 둘레 적 피해 +25%"], [&"build", "막음", "토템 둘레에는 천막이 서지 못합니다"], [&"sacred", "2개", "한 땅에 토템 2개면 성지(빨리 회복)"]]
			icon = &"totem"
		&"element":
			name = "깨달음"
			rows = [[c.el, "+1", "%s 원소 +1 (내재 권능에 보탬)" % Powers.EL_NAMES[c.el], ""]]
			els = [c.el]
			show_els = false
		&"vigor":
			name = "정령의 숨"
			desc = "모두 회복"
			rows = [[&"heart", "+20", "최대 체력 +20"]]
			color = Style.SPROUT
			icon = &"heart"
		&"magnet":
			name = "끌어당김"
			rows = [[&"magnet", "+1.5", "빛 구슬을 더 멀리서 당깁니다"]]
			icon = &"magnet"
		&"hone":
			name = "권능 단련"
			rows = [[&"dmg", "+%d%%" % int(Sim.HONE * 100), "모든 권능 피해 +%d%%" % int(Sim.HONE * 100)]]
			color = Style.EMBER
			icon = &"dmg"
		&"mod":
			var m: Dictionary = Powers.MODS[c.id]
			name = m.name
			rows = m.rows
			icon = m.icon
			kind_text += " %d/%d" % [sim.mod(c.id) + 1, m.max]
		&"focus":
			var d: Dictionary = Powers.DEFS[c.id]
			name = "%s 집중" % d.name
			rows = [[&"cd", "-%d%%" % roundi((1.0 - Powers.FOCUS_CD) * 100.0), "이 권능만 재사용 시간 감소"], [&"dmg", "+%d%%" % roundi(Powers.FOCUS_DMG * 100.0), "이 권능만 피해 증가"]]
			icon = d.el[0]
			color = Powers.EL_COLORS[d.el[0]]
		&"rule":
			var ru: Dictionary = Powers.RULES[c.id]
			name = ru.name
			rows = ru.rows.map(func(r: Array) -> Array: return [r[0], r[1], r[2], r[2]])
			icon = ru.icon
			color = GOLD
		&"relic":
			var r: Dictionary = Powers.RELICS[c.id]
			name = r.name
			rows = Powers.fx_stats(r.fx)
			desc = r.text
			tip = r.text
			color = GOLD
			icon = r.icon
	if not els.is_empty():
		color = Powers.EL_COLORS[els[0]]
		icon = els[0]
	var b := Button.new()
	b.custom_minimum_size = Vector2(460, 790)
	b.focus_mode = Control.FOCUS_ALL
	b.tooltip_text = tip if tip != "" else desc
	match c.type:
		&"power", &"evolve", &"fuse":
			Tips.attach(b, Tips.power_card.bind(c.id, 1))
		&"upgrade":
			Tips.attach(b, Tips.power_card.bind(c.id, sim.power_level(c.id) + 1))
		&"relic":
			Tips.attach(b, Tips.relic_card.bind(c.id, sim.relics.duplicate()))
	b.add_theme_stylebox_override(&"normal", Style.box(Color(Style.SEA.darkened(0.45).lerp(color, 0.16), 0.96), 28, Color(color, 0.85), 4, 12))
	b.add_theme_stylebox_override(&"hover", Style.box(Color(Style.SEA.darkened(0.3).lerp(color, 0.24), 0.98), 28, Style.IVORY, 6, 16))
	b.add_theme_stylebox_override(&"focus", Style.box(Color(0, 0, 0, 0), 28, Style.IVORY, 6))
	b.add_theme_stylebox_override(&"pressed", Style.box(Color(Style.SEA.darkened(0.2).lerp(color, 0.32), 1.0), 28, Style.IVORY, 6))
	b.pressed.connect(func() -> void:
		Sfx.play(&"chime")
		picked.emit(i))
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 24
	v.offset_right = -24
	v.offset_top = 22
	v.offset_bottom = -22
	v.add_theme_constant_override(&"separation", 8)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	v.add_child(_text("%d  %s" % [i + 1, kind_text], Style.BODY - 10, Color(color.lightened(0.3), 1.0)))
	var big := Icon.medal(StringName(c.get("id", &"")), 128, color, "", icon) if c.type != &"element" else Icon.make(icon, 72)
	if not big.art:
		big.custom_minimum_size = Vector2(72, 72)
		big.color = GOLD if c.type == &"relic" and not (icon is int) else Icon.default_color(icon)
	big.mouse_filter = Control.MOUSE_FILTER_IGNORE
	big.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(big)
	var n := _text(name, Style.HEADLINE - 10, Style.IVORY)
	n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	n.custom_minimum_size.y = 64
	n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	v.add_child(n)
	if show_els and not els.is_empty():
		var chips := HBoxContainer.new()
		chips.alignment = BoxContainer.ALIGNMENT_CENTER
		chips.add_theme_constant_override(&"separation", 10)
		chips.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for e: int in els:
			chips.add_child(Icon.make(e, 42))
		v.add_child(chips)
	if desc != "":
		var d_label := _text(desc, 28, Color(Style.IVORY, 0.85))
		d_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d_label.custom_minimum_size.y = 120
		d_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		v.add_child(d_label)
	if not rows.is_empty():
		v.add_child(Icon.row(rows, 38, 30))
	if c.type in [&"power", &"upgrade"]:
		for rc: Dictionary in Powers.recipes_with(c.id):
			var mate: StringName = rc.b if rc.a == c.id else rc.a
			var l := _text("%s → %s\n짝: %s" % [rc.kind, Powers.DEFS[rc.to].name, Powers.DEFS[mate].name], 24, Color("#F2C94C"))
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			v.add_child(l)
	if c.type == &"relic":
		for k in Powers.synergies_with(c.id):
			var s: Dictionary = Powers.SYNERGIES[k]
			var mate: StringName = s.b if s.a == c.id else s.a
			var have := sim.relics.has(mate)
			var l := _text(("조합 완성: %s\n%s" % [s.name, s.text]) if have else ("조합 %s\n짝: %s" % [s.name, Powers.RELICS[mate].name]), 24, GOLD if have else Color(GOLD, 0.7))
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			v.add_child(l)
	var hint := _hint(sim, els)
	if hint:
		v.add_child(hint)
	return b


## 원소 카드: 다음 내재 권능 단계를 여는지, 얼마나 남는지
func _hint(sim: Sim, els: Array) -> Control:
	if els.is_empty():
		return null
	var now := sim.innate_gap()
	if now.is_empty():
		return null
	var helps := false
	for e: int in els:
		if now.missing.has(e):
			helps = true
	if not helps:
		return null
	var after := sim.innate_gap(els)
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var opens: bool = after.missing.is_empty()
	var tint := GOLD if opens else Style.SPIRIT
	panel.add_theme_stylebox_override(&"panel", Style.box(Color(0, 0, 0, 0.35), 12, tint, 3))
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override(&"separation", 2)
	panel.add_child(col)
	if opens:
		col.add_child(_text("내재 권능 %d단계 깨어남" % now.tier, 28, GOLD))
	else:
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override(&"separation", 6)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(_text("내재 %d단계까지" % now.tier, 26, tint))
		for e: int in after.missing:
			row.add_child(Icon.make(e, 30))
			row.add_child(_text("%d" % after.missing[e], 26, Style.IVORY))
		col.add_child(row)
	var fx := _text(now.text, 24, Color(Style.IVORY, 0.8))
	fx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(fx)
	return panel


func _text(t: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override(&"font", Style.font_for(size))
	l.add_theme_font_size_override(&"font_size", size)
	l.add_theme_color_override(&"font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if not visible or not key or not key.pressed or key.echo:
		return
	if key.keycode == KEY_R and _reroll.visible:
		get_viewport().set_input_as_handled()
		_reroll.pressed.emit()
		return
	var i := [KEY_1, KEY_2, KEY_3].find(key.keycode)
	if i >= 0 and i < _buttons.size():
		get_viewport().set_input_as_handled()
		_buttons[i].pressed.emit()
