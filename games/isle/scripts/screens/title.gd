extends ScreenBase
## 제목: 천천히 도는 섬 위, 왼쪽에 제목과 메뉴, 오른쪽에 정령 넷.

var _sound: Button
var _world: IslandView
var _angle := 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_world = IslandView.new(Island.new(Game.next_seed()))
	get_tree().root.get_node("Main").add_child.call_deferred(_world)
	tree_exiting.connect(_world.queue_free)
	_edge_shade(0.1, 0.7, 0.85)
	var spirits := SpiritPortrait.new(Powers.SPIRIT_ORDER, 0, 0.0, 1.15)
	spirits.anchor_left = 0.4
	spirits.anchor_right = 1.0
	spirits.anchor_top = 0.3
	spirits.anchor_bottom = 1.0
	add_child(spirits)
	var names := HBoxContainer.new()
	names.anchor_left = 0.4
	names.anchor_right = 1.0
	names.anchor_top = 0.88
	names.anchor_bottom = 0.95
	names.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(names)
	for id in Powers.SPIRIT_ORDER:
		var l := _label(names, Powers.SPIRITS[id].name, 34, (Powers.SPIRITS[id].color as Color).lightened(0.35))
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override(&"margin_left", 120)
	margin.add_theme_constant_override(&"margin_top", 56)
	margin.add_theme_constant_override(&"margin_bottom", 40)
	add_child(margin)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override(&"separation", 14)
	col.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	margin.add_child(col)
	var logo := _label(col, "섬의 분노", 136, Style.GOLD)
	logo.add_theme_constant_override(&"shadow_offset_y", 10)
	logo.add_theme_color_override(&"font_shadow_color", Color(0, 0, 0, 0.7))
	logo.add_theme_constant_override(&"outline_size", 12)
	logo.add_theme_color_override(&"font_outline_color", Color(Style.SEA.darkened(0.5), 0.9))
	_banner(col, "섬의 정령이 되어 침략자를 몰아내세요", 34, Color(Style.IVORY, 0.9), 90)
	_spacer(col).custom_minimum_size.y = 16
	var start := _menu(col, Art.ICON_NEXT, "정령 고르기", Game.goto.bind(&"select"), 620, 112)
	start.theme_type_variation = &"AccentButton"
	start.grab_focus()
	_menu(col, Art.ICON_SETTINGS, "성장 · 기억 %d" % Game.memory(), Game.goto.bind(&"grow"), 560, 96)
	_menu(col, Art.ICON_HELP, "도감", Game.goto.bind(&"codex"), 560, 96)
	_menu(col, Art.ICON_HELP, "하는 법", func() -> void: add_child(Guide.new("닫기")), 560, 96)
	var small := _row(col, 16)
	small.alignment = BoxContainer.ALIGNMENT_BEGIN
	_sound = _menu(small, Art.ICON_SOUND_ON, "", _on_toggle_sound, 272, 88)
	_menu(small, Art.ICON_SETTINGS, "성능 시험", Game.goto.bind(&"bench"), 272, 88)
	_show_sound()
	_spacer(col)
	var credit := _label(col, "아이콘: game-icons.net (CC BY 3.0)  ·  모델·효과: Kenney, Quaternius (CC0)", 22, Color(Style.IVORY, 0.55))
	credit.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT


func _process(delta: float) -> void:
	if not is_instance_valid(_world) or not _world.is_inside_tree():
		return
	_angle += delta * 0.08
	var cam := _world.camera
	var at := Vector3(cos(_angle), 0, sin(_angle)) * 70.0 + Vector3(0, 48, 0)
	cam.transform = Transform3D(Basis.looking_at(-at, Vector3.UP), at)


func _show_sound() -> void:
	_sound.icon = Art.ICON_SOUND_OFF if Sfx.muted else Art.ICON_SOUND_ON
	_sound.text = "소리 끄기" if not Sfx.muted else "소리 켜기"


func _on_toggle_sound() -> void:
	Sfx.set_muted(not Sfx.muted)
	_show_sound()
