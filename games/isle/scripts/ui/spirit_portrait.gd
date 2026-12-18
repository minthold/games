class_name SpiritPortrait
extends Control
## Blender Cycles로 프리렌더한 정령 초상화(단일) 또는 타이틀 디오라마(여럿)를 띄운다.

const SINGLE := "res://assets/art/portraits/spirit_%s.png"
const GROUP := "res://assets/art/portraits/title_spirits.png"

var _tex: TextureRect
var _time := 0.0
var _amp := 4.0


func _init(ids: Array, height: float, _spin := 0.0, _zoom := 1.0) -> void:
	custom_minimum_size = Vector2(0, height)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_amp = 3.0 if ids.size() > 1 else 5.0
	_tex = TextureRect.new()
	_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var path := GROUP if ids.size() > 1 else (SINGLE % ids[0])
	if ResourceLoader.exists(path):
		_tex.texture = load(path)
	add_child(_tex)


func _process(delta: float) -> void:
	_time += delta
	if _tex:
		_tex.position.y = sin(_time * 1.9) * _amp
