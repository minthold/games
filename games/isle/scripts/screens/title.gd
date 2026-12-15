extends ScreenBase
## 제목: 천천히 도는 섬 위에 제목과 시작 버튼.

var _sound: Button
var _world: IslandView
var _angle := 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_world = IslandView.new(Island.new(Game.next_seed()))
	get_tree().root.get_node("Main").add_child.call_deferred(_world)
	tree_exiting.connect(_world.queue_free)
	_dim(0.3)
	var col := _frame()
	_label(col, "섬의 분노", Style.SCORE)
	_label(col, "섬의 정령이 되어 몰려오는 침략자를 막으세요", Style.BODY, Color(Style.IVORY, 0.9))
	_spacer(col)
	_label(col, "이동: WASD · 방향키 · 패드 · 화면 끌기    권능은 저절로", Style.BODY, Color(Style.IVORY, 0.85))
	var row := _row(col)
	var start := _button(row, Art.ICON_NEXT, "정령 고르기", Game.goto.bind(&"select"), 640)
	start.theme_type_variation = &"AccentButton"
	start.grab_focus()
	_button(row, Art.ICON_SETTINGS, "성능 시험", Game.goto.bind(&"bench"), 400)
	_sound = _button(row, Art.ICON_SOUND_ON, "", _on_toggle_sound, 400)
	_show_sound()
	_label(col, "아이콘: game-icons.net (CC BY 3.0) · 모델·효과: Kenney, Quaternius (CC0)", 24, Color(Style.IVORY, 0.6))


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
