class_name Coach
extends Control
## 처음 할 때 안내 6단계(기획서 6.6). 할 일을 하면 다음 단계로 넘어간다.

signal finished

const STEPS: Array[String] = [
	"WASD · 방향키 · 화면 끌기로 움직이세요. 권능은 저절로 나갑니다",
	"쓰러진 적이 남긴 빛 구슬을 주우세요",
	"레벨 업! 카드 세 장 가운데 하나를 고르세요",
	"위 카드 줄: 「건설」 땅의 정착지가 커지고, 「약탈」 땅은 오염됩니다",
	"정착지를 부수면 공포가 오릅니다. 화면 가장자리 화살표를 따라가세요",
	"오른쪽 아래: 권능의 원소가 모이면 내재 권능이 깨어납니다",
]

var sim: Sim
var step := 0
var _start := Vector2.ZERO
var _shown := 0.0
var _panel: PanelContainer
var _count: Label
var _text: Label


func _init(sim_in: Sim) -> void:
	sim = sim_in
	_start = sim.pos
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override(&"panel", Style.box(Color(Style.SEA, 0.92), 24, Style.SPIRIT, 4))
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.custom_minimum_size = Vector2(1000, 0)
	_panel.position = Vector2(-500, 230)
	add_child(_panel)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(col)
	_count = _label(Style.BODY - 12, Style.SPIRIT)
	col.add_child(_count)
	_text = _label(Style.BODY - 6, Style.IVORY)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_text)
	_show()


func _label(size: int, color: Color) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override(&"font", Style.bold())
	l.add_theme_font_size_override(&"font_size", size)
	l.add_theme_color_override(&"font_color", color)
	return l


func done() -> bool:
	match step:
		0:
			return sim.pos.distance_to(_start) > 4.0
		1:
			return sim.xp > 0 or sim.level > 1
		2:
			return sim.level > 1 and sim.pending_levelups == 0
		3:
			return _shown > 7.0
		4:
			return sim.razed > 0 or _shown > 60.0
	return _shown > 7.0


func _process(delta: float) -> void:
	if sim.paused() and step != 2:
		return
	_shown += delta
	if _shown > 0.8 and done():
		step += 1
		if step >= STEPS.size():
			finished.emit()
			queue_free()
			return
		_show()
		Sfx.play(&"chime", 0.5, 1.5)


func _show() -> void:
	_shown = 0.0
	_count.text = "안내 %d / %d" % [step + 1, STEPS.size()]
	_text.text = STEPS[step]
	_panel.scale = Vector2(0.9, 0.9)
	_panel.pivot_offset = Vector2(500, 50)
	_panel.create_tween().tween_property(_panel, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
