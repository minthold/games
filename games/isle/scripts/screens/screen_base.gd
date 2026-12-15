class_name ScreenBase
extends Control
## 화면 공용: 섬 위에 뜨는 글자·버튼·판.


func _label(parent: Control, text: String, size: int = Style.BODY, color: Color = Style.IVORY) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override(&"font_size", size)
	label.add_theme_font_override(&"font", Style.font_for(size))
	label.add_theme_color_override(&"font_color", color)
	parent.add_child(label)
	return label


func _button(parent: Control, icon: Texture2D, text: String, on_pressed: Callable, width := 480) -> Button:
	var button := Button.new()
	button.icon = icon
	button.text = text
	button.custom_minimum_size = Vector2(width, Style.BUTTON_H)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.add_theme_font_override(&"font", Style.bold())
	button.add_theme_font_size_override(&"font_size", Style.BODY)
	button.pressed.connect(func() -> void: Sfx.play(&"click"))
	button.pressed.connect(on_pressed)
	parent.add_child(button)
	return button


func _row(parent: Control, gap: int = Style.GAP) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", gap)
	parent.add_child(row)
	return row


## 가장자리 여백을 둔 세로 틀(위·가운데 빈칸·아래).
func _frame() -> VBoxContainer:
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in [&"margin_left", &"margin_right"]:
		margin.add_theme_constant_override(side, 72)
	for side in [&"margin_top", &"margin_bottom"]:
		margin.add_theme_constant_override(side, 48)
	add_child(margin)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override(&"separation", Style.GAP)
	margin.add_child(col)
	return col


func _spacer(parent: Control) -> Control:
	var s := Control.new()
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(s)
	return s


func _glass(parent: Control) -> HBoxContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override(&"panel", Style.glass())
	parent.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", Style.GAP)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(row)
	return row


## 섬을 어둡게 덮어 글자가 묻히지 않게 한다. 다른 자식보다 먼저 부른다.
func _dim(alpha := 0.55) -> void:
	var shade := ColorRect.new()
	shade.color = Color(Style.SEA.darkened(0.3), alpha)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)


## 가운데는 밝고 가장자리는 어두운 덮개. left는 왼쪽 메뉴 자리를 더 어둡게.
func _edge_shade(center := 0.25, edge := 0.85, left := 0.0) -> void:
	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/vignette.gdshader")
	m.set_shader_parameter(&"center", center)
	m.set_shader_parameter(&"edge", edge)
	m.set_shader_parameter(&"left", left)
	shade.material = m
	add_child(shade)


## 양옆에 장식 선을 단 제목 띠.
func _banner(parent: Control, text: String, size: int = Style.HEADLINE, color: Color = Style.GOLD, width := 260) -> Label:
	var row := _row(parent, 18)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(Style.divider(width, color, true))
	var l := _label(row, text, size, color)
	l.add_theme_constant_override(&"shadow_offset_y", 6)
	l.add_theme_color_override(&"font_shadow_color", Color(0, 0, 0, 0.6))
	row.add_child(Style.divider(width, color, false))
	return l


## 장식 테두리 판. 안쪽 세로 상자를 돌려준다.
func _panel(parent: Control, min_size := Vector2.ZERO, gap := 16) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = min_size
	panel.add_theme_stylebox_override(&"panel", Style.glass())
	parent.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", gap)
	panel.add_child(col)
	return col


## 왼쪽 정렬 메뉴 단추(아이콘 + 글자).
func _menu(parent: Control, icon: Texture2D, text: String, on_pressed: Callable, width := 560, height := 112) -> Button:
	var b := _button(parent, icon, text, on_pressed, width)
	b.custom_minimum_size.y = height
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return b
