extends Node
## 화면 전환. 규칙은 scripts/sim이 정하고, 여기서는 화면 순서만 정한다.

signal screen_changed(screen: StringName, scene: PackedScene)

const SCREENS := {
	&"title": preload("res://scenes/screens/title.tscn"),
	&"bench": preload("res://scenes/screens/bench.tscn"),
	&"run": preload("res://scenes/screens/run.tscn"),
}

var screen: StringName = &""
var _seed_rng := RandomNumberGenerator.new()


## 판마다 새 섬. 시작 인자 seed=N 이면 그 섬(테스트·스크린샷).
func next_seed() -> int:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("seed="):
			return int(a.substr(5))
	return _seed_rng.randi() % 100000


func _ready() -> void:
	_seed_rng.randomize()
	_add_inputs()


func goto(to: StringName) -> void:
	screen = to
	screen_changed.emit(to, SCREENS[to])


## 이동: WASD·화살표·패드 왼쪽 스틱
static func _add_inputs() -> void:
	var keys := {
		&"move_left": [KEY_A, KEY_LEFT], &"move_right": [KEY_D, KEY_RIGHT],
		&"move_up": [KEY_W, KEY_UP], &"move_down": [KEY_S, KEY_DOWN],
	}
	var axes := {
		&"move_left": [JOY_AXIS_LEFT_X, -1.0], &"move_right": [JOY_AXIS_LEFT_X, 1.0],
		&"move_up": [JOY_AXIS_LEFT_Y, -1.0], &"move_down": [JOY_AXIS_LEFT_Y, 1.0],
	}
	for action: StringName in keys:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action, 0.2)
		for k: Key in keys[action]:
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(action, e)
		var j := InputEventJoypadMotion.new()
		j.axis = axes[action][0]
		j.axis_value = axes[action][1]
		InputMap.action_add_event(action, j)


static func move_input() -> Vector2:
	return Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
