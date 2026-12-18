extends Control
## 3D 세계 위에 화면(2D UI)을 바꿔 끼운다. 세계는 화면마다 자기 것을 만든다.

const MAX_3D_LINES := 1080.0
const IDLE_FPS := 10

@onready var _screen_root: Control = $ScreenRoot

## F3: 프레임·그리기 호출 수 표시(웹 성능 확인용)
var _stats: Label


func _ready() -> void:
	theme = Style.make_theme()
	Game.screen_changed.connect(_show)
	Game.goto(&"title")
	_maybe_shot()
	get_window().size_changed.connect(_fit_3d)
	_fit_3d()


## 레티나·4K 화면에서 3D를 화면 해상도 그대로 그리면 너무 무겁다: 3D는 최대 1080줄로 그리고 늘린다.
func _fit_3d() -> void:
	var h := float(get_window().size.y)
	get_viewport().scaling_3d_scale = clampf(MAX_3D_LINES / maxf(h, 1.0), 0.5, 1.0)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		Engine.max_fps = IDLE_FPS
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		Engine.max_fps = ProjectSettings.get_setting("application/run/max_fps", 60)


func _show(_screen: StringName, scene: PackedScene) -> void:
	for child in _screen_root.get_children():
		child.queue_free()
	_screen_root.add_child(scene.instantiate())


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key and key.pressed and not key.echo and Game.key_of(key) == KEY_F3:
		if not _stats:
			_stats = Label.new()
			_stats.position = Vector2(24, 1000)
			_stats.z_index = 10
			add_child(_stats)
		else:
			_stats.visible = not _stats.visible


func _process(_delta: float) -> void:
	if _stats and _stats.visible:
		_stats.text = "FPS %d · 3D %d%% · draw %d · tris %dk" % [
			Engine.get_frames_per_second(),
			int(get_viewport().scaling_3d_scale * 100),
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000,
		]


## 스크린샷(문서·PR용): godot --path games/isle -- shot <화면> <파일> [프레임 수]
func _maybe_shot() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 3 or args[0] != "shot":
		return
	for a in args:
		if a.begins_with("spirit="):
			Game.spirit = StringName(a.substr(7))
	Game.goto(StringName(args[1]))
	for i in int(args[3]) if args.size() > 3 else 90:
		await get_tree().process_frame
	for a in args:
		if a.begins_with("hover="):
			var xy := a.substr(6).split(",")
			var at := Vector2(float(xy[0]), float(xy[1]))
			Tips.force_at = at
			for i in 6:
				await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(args[2])
	get_tree().quit()
