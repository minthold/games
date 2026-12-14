extends ScreenBase
## 제목: 섬 위에 제목과 시작 버튼.

var _sound: Button


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dim(0.35)
	var col := _frame()
	_label(col, "섬의 분노", Style.SCORE)
	_label(col, "Wrath of the Isle", Style.BODY, Color(Style.IVORY, 0.8))
	_spacer(col)
	var bench := _button(col, Art.ICON_NEXT, "대량 적 성능 시험", Game.goto.bind(&"bench"), 640)
	bench.theme_type_variation = &"AccentButton"
	bench.grab_focus()
	_sound = _button(col, Art.ICON_SOUND_ON, "", _on_toggle_sound, 640)
	_show_sound()


func _show_sound() -> void:
	_sound.icon = Art.ICON_SOUND_OFF if Sfx.muted else Art.ICON_SOUND_ON
	_sound.text = "소리 끄기" if not Sfx.muted else "소리 켜기"


func _on_toggle_sound() -> void:
	Sfx.set_muted(not Sfx.muted)
	_show_sound()
