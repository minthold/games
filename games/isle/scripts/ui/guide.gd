class_name Guide
extends Control
## 「하는 법」 그림 안내 7장. 첫 판 앞과 정령 고르기의 「하는 법」 단추에서 연다.

signal closed

const PAGES: Array[Dictionary] = [
	{icons = [&"heart", &"orb"], title = "움직이기만 하세요", text = "권능은 저절로 나갑니다. 빛 구슬을 주우면 레벨 업. Space: 대시, Tab: 화면 표시 줄이기, F: 게임 속도, Esc: 멈춤"},
	{icons = [&"explore", &"build", &"ravage"], title = "침략 카드", text = "위 카드 줄이 탐험 → 건설 → 약탈로 흐릅니다. 약탈당한 땅은 오염되고 섬 체력이 줄어듭니다"},
	{icons = [&"build", &"fear"], title = "정착지를 부수면 공포", text = "천막·마을·도시를 부수면 공포가 쌓이고 공포 카드가 나옵니다. 공포 3단계 또는 20분을 버티면 승리"},
	{icons = [5, 0, 7], title = "원소 → 내재 권능", text = "권능마다 원소가 붙어 있고, 적이 원소 결정을 떨굽니다. 오른쪽 아래에 보이는 만큼 원소가 모이면 정령만의 힘이 깨어납니다"},
	{icons = [&"totem", &"sacred", &"villager"], title = "토템·성지·섬사람", text = "한 땅에 토템 2개면 성지(빨리 회복). 섬사람 마을은 함께 싸우니 약탈에서 지켜 주세요"},
	{icons = [&"relic"], title = "보스와 유물", text = "5·10·15분에 보스가 옵니다. 보스나 도시를 쓰러뜨리면 유물 3개 중 하나를 얻습니다"},
	{icons = [&"relic", &"chest", &"villager"], title = "섬의 사건", text = "1~2분마다 제단, 저주 상자, 길 잃은 섬사람이 나타납니다. 화면 가장자리 화살표를 따라가세요"},
]

var _start: Button


func _init(start_text := "시작") -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(Style.SEA.darkened(0.45), 0.92)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override(&"separation", 40)
	add_child(col)
	col.add_child(_text("하는 법", Style.HEADLINE, Style.SPIRIT))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override(&"h_separation", 28)
	grid.add_theme_constant_override(&"v_separation", 28)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(grid)
	for i in PAGES.size():
		grid.add_child(_page(i, PAGES[i]))
	_start = Button.new()
	_start.text = start_text
	_start.theme_type_variation = &"AccentButton"
	_start.custom_minimum_size = Vector2(480, Style.BUTTON_H)
	_start.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_start.add_theme_font_override(&"font", Style.bold())
	_start.pressed.connect(func() -> void:
		Sfx.play(&"click")
		closed.emit()
		queue_free())
	col.add_child(_start)


func _ready() -> void:
	var self_path := NodePath(".")
	_start.focus_next = self_path
	_start.focus_previous = self_path
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		_start.set_focus_neighbor(side, self_path)
	_start.grab_focus.call_deferred()


func _page(i: int, p: Dictionary) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(540, 330)
	panel.add_theme_stylebox_override(&"panel", Style.glass(24))
	var v := VBoxContainer.new()
	v.add_theme_constant_override(&"separation", 12)
	panel.add_child(v)
	var icons := HBoxContainer.new()
	icons.alignment = BoxContainer.ALIGNMENT_CENTER
	icons.add_theme_constant_override(&"separation", 18)
	for k: Variant in p.icons:
		icons.add_child(Icon.make(k, 88))
	v.add_child(icons)
	v.add_child(_text("%d  %s" % [i + 1, p.title], Style.BODY, Style.IVORY))
	var t := _text(p.text, 28, Color(Style.IVORY, 0.85))
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.custom_minimum_size.x = 490
	v.add_child(t)
	return panel


func _text(t: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override(&"font", Style.font_for(size))
	l.add_theme_font_size_override(&"font_size", size)
	l.add_theme_color_override(&"font_color", color)
	return l
