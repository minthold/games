extends ScreenBase
## 대량 적 성능 시험(개발 단계 0-2): 적 수를 늘리며 틱 시간과 프레임을 잰다. +/- 키 또는 버튼으로 250마리씩.

const TICK := 1.0 / 30.0
const STEP := 250

var _island := Island.new(7)
var _flow := FlowField.new(_island)
var _sim := EnemySim.new(_island)
var _world: IslandView
var _view: EnemyView
var _info: Label
var _acc := 0.0
var _t := 0.0
var _spirit := Vector2.ZERO
var _tick_us := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rng.seed = 1
	_world = IslandView.new(_island)
	_view = EnemyView.new(_sim)
	_world.add_child(_view)
	get_tree().root.get_node("Main").add_child.call_deferred(_world)
	tree_exiting.connect(_world.queue_free)
	var col := _frame()
	_info = _label(col, "", Style.BODY)
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_spacer(col)
	var row := _row(col)
	_button(row, null, "−%d" % STEP, _add.bind(-STEP), 260)
	_button(row, null, "+%d" % STEP, _add.bind(STEP), 260)
	_button(row, Art.ICON_HOME, "처음으로", Game.goto.bind(&"title"), 360)
	_flow.build(_spirit)
	_add(1000)


func _add(n: int) -> void:
	if n < 0:
		_sim.count = maxi(0, _sim.count + n)
		_sim.sweep_dead()
		return
	var coast := _island.coast_cells()
	for i in n:
		var c: Vector2i = coast[_rng.randi() % coast.size()]
		_sim.spawn(EnemySim.Kind.SOLDIER if i % 20 else EnemySim.Kind.BRUTE, Island.center_of(c) + Vector2(_rng.randf(), _rng.randf()))


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key and key.pressed and not key.echo:
		var code := Game.key_of(key)
		if code in [KEY_EQUAL, KEY_KP_ADD]:
			_add(STEP)
		elif code in [KEY_MINUS, KEY_KP_SUBTRACT]:
			_add(-STEP)


func _process(delta: float) -> void:
	_acc += minf(delta, 0.25)
	while _acc >= TICK:
		_acc -= TICK
		_t += TICK
		# 가짜 정령: 섬 가운데를 크게 돈다. 적이 뭉쳐 밀어내기가 가장 바쁜 경우를 만든다.
		_spirit = Vector2(cos(_t * 0.3), sin(_t * 0.3)) * 14.0
		var t0 := Time.get_ticks_usec()
		if int(_t / TICK) % 30 == 0:
			_flow.build(_spirit)
		_sim.step(TICK, _flow, _spirit, 0.6)
		_tick_us = lerpf(_tick_us, float(Time.get_ticks_usec() - t0), 0.1)
	_view.draw(_acc / TICK)
	_world.follow(Vector3(_spirit.x, 0, _spirit.y), true)
	_info.text = "적 %d마리 · 틱 %.2fms (30Hz 예산 33ms) · FPS %d" % [_sim.count, _tick_us / 1000.0, Engine.get_frames_per_second()]
