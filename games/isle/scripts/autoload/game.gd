extends Node
## 화면 전환. 규칙은 scripts/sim이 정하고, 여기서는 화면 순서만 정한다.

signal screen_changed(screen: StringName, scene: PackedScene)

const SCREENS := {
	&"title": preload("res://scenes/screens/title.tscn"),
	&"bench": preload("res://scenes/screens/bench.tscn"),
	&"run": preload("res://scenes/screens/run.tscn"),
	&"select": preload("res://scenes/screens/select.tscn"),
	&"grow": preload("res://scenes/screens/grow.tscn"),
	&"codex": preload("res://scenes/screens/codex.tscn"),
}

const SAVE_PATH := "user://isle.cfg"

var screen: StringName = &""
## 고른 정령(판 시작 때 씀). 시작 인자 spirit=ID 가 있으면 그것.
var spirit: StringName = &"bolt"
## 연습 섬으로 할지(처음이면 정령 고르기에서 켜 둔다). 연습 판은 최고 기록에 넣지 않는다.
var practice := false
var _save := ConfigFile.new()
var _seed_rng := RandomNumberGenerator.new()


## 판마다 새 섬. 시작 인자 seed=N 이면 그 섬(테스트·스크린샷).
func next_seed() -> int:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("seed="):
			return int(a.substr(5))
	return _seed_rng.randi() % 100000


func _ready() -> void:
	_seed_rng.randomize()
	_save.load(SAVE_PATH)
	spirit = StringName(_save.get_value("run", "spirit", "bolt"))
	for a in OS.get_cmdline_user_args():
		if a.begins_with("spirit="):
			spirit = StringName(a.substr(7))
	if not Powers.SPIRITS.has(spirit):
		spirit = &"bolt"
	_add_inputs()


func pick_spirit(id: StringName) -> void:
	spirit = id
	_save.set_value("run", "spirit", String(id))
	_save.save(SAVE_PATH)


func best(id: StringName) -> int:
	return _save.get_value("best", String(id), 0)


## 최고 기록이면 저장하고 true
func record(id: StringName, score: int) -> bool:
	if score <= best(id):
		return false
	_save.set_value("best", String(id), score)
	_save.save(SAVE_PATH)
	return true


## 누적 기록과 도감(본 권능·유물)
func stat(id: StringName) -> int:
	return _save.get_value("stats", String(id), 0)


func stats() -> Dictionary:
	var out := {}
	for k in _save.get_section_keys("stats") if _save.has_section("stats") else []:
		out[StringName(k)] = _save.get_value("stats", k)
	return out


func locked() -> Array[StringName]:
	return Meta.locked(stats())


## 판 기록을 더하고 도감을 채운다. 새로 열린 해금 id를 돌려준다.
func add_run(sim: Sim) -> Array[StringName]:
	var before := locked()
	var add := Meta.run_stats(sim)
	for k: StringName in add:
		var v: int = add[k]
		_save.set_value("stats", String(k), maxi(stat(k), v) if k in Meta.STAT_MAX else stat(k) + v)
	for id: StringName in sim.seen:
		_save.set_value("seen", String(id), true)
	_save.save(SAVE_PATH)
	var after := locked()
	return before.filter(func(id: StringName) -> bool: return not after.has(id))


func seen(id: StringName) -> bool:
	return _save.get_value("seen", String(id), false)


## 영구 성장: 모은 기억과 강화 레벨
func memory() -> int:
	return _save.get_value("meta", "memory", 0)


func add_memory(n: int) -> void:
	_save.set_value("meta", "memory", memory() + n)
	_save.save(SAVE_PATH)


func meta_level(id: StringName) -> int:
	return _save.get_value("meta_lv", String(id), 0)


func meta_levels() -> Dictionary:
	var out := {}
	for id: StringName in Meta.UPGRADES:
		var lv := meta_level(id)
		if lv > 0:
			out[id] = lv
	return out


## 짝 노드(excl)를 가졌으면 그 기억을 돌려주고 바꾼다
func buy(id: StringName) -> bool:
	var lv := meta_level(id)
	var c := Meta.cost(id, lv)
	var other: StringName = Meta.UPGRADES[id].get("excl", &"")
	var back := Meta.spent(other, meta_level(other)) if other != &"" else 0
	if c <= 0 or memory() + back < c or not Meta.is_open(id, meta_levels()):
		return false
	if back > 0:
		_save.set_value("meta_lv", String(other), 0)
	_save.set_value("meta", "memory", memory() + back - c)
	_save.set_value("meta_lv", String(id), lv + 1)
	_save.save(SAVE_PATH)
	return true


## 처음 하는 사람 안내를 볼 차례인가(시작 인자 coach 면 늘)
func needs_coach() -> bool:
	return OS.get_cmdline_user_args().has("coach") or not _save.get_value("run", "coached", false)


## 처음 판 앞에 「하는 법」 그림 안내를 볼 차례인가
func needs_guide() -> bool:
	return not _save.get_value("run", "guided", false)


func set_guided() -> void:
	_save.set_value("run", "guided", true)
	_save.save(SAVE_PATH)


func set_coached() -> void:
	_save.set_value("run", "coached", true)
	_save.save(SAVE_PATH)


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
	if not InputMap.has_action(&"dash"):
		InputMap.add_action(&"dash")
		var space := InputEventKey.new()
		space.physical_keycode = KEY_SPACE
		InputMap.action_add_event(&"dash", space)
		var a := InputEventJoypadButton.new()
		a.button_index = JOY_BUTTON_A
		InputMap.action_add_event(&"dash", a)


static func move_input() -> Vector2:
	return Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")


## 한글 IME 등 비영문 자판 상태에서도 단축키가 동작하도록 물리 키코드를 우선 사용한다.
static func key_of(key: InputEventKey) -> Key:
	return key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
