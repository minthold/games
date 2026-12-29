extends Node2D
## 도형 시제품 화면. 규칙은 Sim이 갖고, 여기서는 입력을 넘기고 그리기만 한다.

const FONT := preload("res://assets/fonts/Pretendard-Bold.otf")
const ORIGIN := Vector2(160, 40)
const SLOT := 170.0
const TRAY := 130.0
const BENCH_X := [220.0, 1090.0]
const BENCH_Y := 250.0
const TRAY_Y := 700.0

var sim: Sim
var acc := 0.0
var time := 0.0
var bench := false
var drag := {}
var effects: Array = []
var shake := 0.0
var hitstop := 0.0
var pulse := [0.0, 0.0]
var dash_pressed := false

func _ready() -> void:
	_restart()

func _restart() -> void:
	sim = Sim.new(int(Time.get_unix_time_from_system()))
	effects = []
	bench = true
	drag = {}

func _mouse() -> Vector2:
	return get_global_mouse_position()

func _process(delta: float) -> void:
	time += delta
	shake = max(0.0, shake - delta * 30.0)
	for b in 2:
		pulse[b] = max(0.0, pulse[b] - delta * 4.0)
	if hitstop > 0.0:
		hitstop -= delta
	elif sim.state == "fight":
		acc += delta * (0.1 if bench else 1.0)
		while acc >= Sim.TICK:
			acc -= Sim.TICK
			sim.step(_input_now())
			dash_pressed = false
	_read_fx()
	for e in effects:
		e.age += delta
	effects = effects.filter(func(e): return e.age < e.life)
	if sim.state == "dead" or sim.state == "won":
		bench = false
	queue_redraw()

func _input_now() -> Dictionary:
	if bench:
		return {"aim": sim.player.pos}
	var mv := Vector2(
		float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A)),
		float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W)))
	return {
		"move": mv,
		"aim": _mouse() - ORIGIN,
		"throw": [Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT), Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)],
		"dash": dash_pressed,
	}

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_SPACE:
				dash_pressed = true
			KEY_TAB, KEY_E:
				if sim.state == "fight" or sim.state == "prep":
					_toggle_bench()
			KEY_R:
				if sim.state == "dead" or sim.state == "won":
					_restart()
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_on_press(event.position)
		else:
			_on_release(event.position)

func _toggle_bench() -> void:
	bench = not bench
	drag = {}
	if not bench and sim.state == "prep":
		sim.start_stage()

func _on_press(pos: Vector2) -> void:
	if sim.state == "reward":
		for i in 3:
			if _reward_rect(i).has_point(pos):
				sim.choose_reward(i)
				bench = true
		return
	if not bench:
		return
	if _close_rect().has_point(pos):
		_toggle_bench()
		return
	for spot in _spots():
		if spot.id != "" and spot.rect.has_point(pos):
			drag = {"loc": spot.loc, "id": spot.id}
			return

func _on_release(pos: Vector2) -> void:
	if drag.is_empty():
		return
	var dst: Array = ["inv", -1]
	var found := false
	for spot in _spots():
		if spot.loc[0] == "slot" and spot.rect.grow(12).has_point(pos):
			dst = spot.loc
			found = true
	if found or pos.y > TRAY_Y - 60.0:
		if dst != drag.loc:
			sim.move(drag.loc, dst)
	drag = {}

## 작업대에서 집을 수 있는 자리 전부.
func _spots() -> Array:
	var out: Array = []
	for b in 2:
		for s in Sim.SLOTS:
			out.append({"loc": ["slot", b, s], "id": sim.bottles[b][s], "rect": Rect2(BENCH_X[b] + s * (SLOT + 30.0), BENCH_Y, SLOT, SLOT)})
	for i in sim.inventory.size():
		out.append({"loc": ["inv", i], "id": sim.inventory[i], "rect": Rect2(220.0 + i * (TRAY + 24.0), TRAY_Y, TRAY, TRAY)})
	return out

func _reward_rect(i: int) -> Rect2:
	return Rect2(330.0 + i * 440.0, 330.0, 380.0, 460.0)

func _close_rect() -> Rect2:
	return Rect2(1480.0, 900.0, 320.0, 110.0)

func _read_fx() -> void:
	for f in sim.fx:
		match f.t:
			"burst":
				effects.append({"t": "burst", "pos": f.pos, "r": f.r, "color": Color(Pieces.DATA[f.ing].color), "age": 0.0, "life": 0.4})
				hitstop = max(hitstop, 0.03)
			"arc", "hop":
				effects.append({"t": f.t, "from": f.from, "to": f.to, "age": 0.0, "life": 0.25})
			"kill":
				effects.append({"t": "kill", "pos": f.pos, "chain": f.chain, "r": f.r, "age": 0.0, "life": 0.9})
				if f.chain >= 3:
					shake = max(shake, 4.0 + f.chain * 2.0)
			"shatter":
				effects.append({"t": "shatter", "pos": f.pos, "age": 0.0, "life": 0.35})
			"hurt":
				shake = max(shake, 14.0)
				hitstop = max(hitstop, 0.08)
				effects.append({"t": "hurt", "age": 0.0, "life": 0.3})
			"throw":
				pulse[f.bottle] = 1.0
	sim.fx.clear()

# --- 그리기 ---

func _text(pos: Vector2, text: String, size: int, color: Color = Style.PARCHMENT, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	draw_string(FONT, pos, text, align, width, size, color)

func _center_text(center: Vector2, text: String, size: int, color: Color = Style.PARCHMENT) -> void:
	_text(Vector2(center.x - 600.0, center.y + size * 0.35), text, size, color, HORIZONTAL_ALIGNMENT_CENTER, 1200.0)

func _draw() -> void:
	var off := ORIGIN + Vector2(randf_range(-shake, shake), randf_range(-shake, shake))
	draw_set_transform(off)
	_draw_arena()
	draw_set_transform(Vector2.ZERO)
	_draw_hud()
	for e in effects:
		if e.t == "hurt":
			draw_rect(Rect2(0, 0, 1920, 1080), Color(Style.EMBER, 0.35 * (1.0 - e.age / e.life)))
	match sim.state:
		"reward":
			_draw_reward()
		"dead":
			_draw_end("쓰러졌다", Style.EMBER)
		"won":
			_draw_end("숲을 지나왔다!", Style.LIME)
	if bench:
		_draw_bench()

func _draw_arena() -> void:
	var rect := Rect2(Vector2.ZERO, Sim.ARENA)
	draw_rect(rect, Style.MOSS.darkened(0.55))
	for x in range(0, int(Sim.ARENA.x) + 1, 160):
		draw_line(Vector2(x, 0), Vector2(x, Sim.ARENA.y), Color(Style.MOSS, 0.18), 2.0)
	for y in range(0, int(Sim.ARENA.y) + 1, 160):
		draw_line(Vector2(0, y), Vector2(Sim.ARENA.x, y), Color(Style.MOSS, 0.18), 2.0)
	draw_rect(rect, Style.MOSS, false, 6.0)
	var p: Dictionary = sim.player
	# 조준: 떨어질 자리
	if sim.state == "fight" and not bench:
		var aim: Vector2 = p.pos + (_mouse() - ORIGIN - p.pos).limit_length(Sim.THROW_RANGE)
		draw_arc(p.pos, Sim.THROW_RANGE, 0, TAU, 96, Color(Style.PARCHMENT, 0.06), 2.0)
		draw_circle(aim, 26.0, Color(Style.NIGHT, 0.45))
		draw_arc(aim, 26.0, 0, TAU, 32, Color(Style.PARCHMENT, 0.8), 3.0)
		draw_circle(aim, 4.0, Style.PARCHMENT)
	for e in effects:
		var k: float = e.age / e.life
		match e.t:
			"burst":
				draw_circle(e.pos, e.r * (0.6 + 0.4 * ease(k, 0.3)), Color(e.color, 0.45 * (1.0 - k)))
				draw_arc(e.pos, e.r * (0.6 + 0.4 * ease(k, 0.3)), 0, TAU, 48, Color(e.color, 1.0 - k), 6.0)
	for e in sim.enemies:
		_draw_enemy(e)
	for s in sim.shots:
		draw_circle(s.pos, 12.0, Style.EMBER)
		draw_circle(s.pos, 6.0, Style.PARCHMENT)
	for f in sim.flasks:
		var k: float = f.t / f.dur
		var ground: Vector2 = f.from.lerp(f.to, k)
		var height: float = sin(k * PI) * (80.0 + f.from.distance_to(f.to) * 0.25)
		draw_circle(f.to, 22.0 * k + 6.0, Color(Style.NIGHT, 0.5))
		var color := Color(Pieces.DATA[f.plan.payloads[0].ing].color)
		draw_set_transform(ORIGIN + ground - Vector2(0, height), k * 12.0)
		draw_rect(Rect2(-11, -14, 22, 28), color)
		draw_rect(Rect2(-5, -24, 10, 10), Style.PARCHMENT)
		draw_set_transform(ORIGIN)
	# 마녀
	var blink: bool = p.inv > 0.0 and int(time * 20.0) % 2 == 0
	draw_circle(p.pos + Vector2(0, 18), 22.0, Color(Style.NIGHT, 0.5))
	if not blink:
		draw_circle(p.pos, 22.0, Style.VIOLET)
		draw_colored_polygon(PackedVector2Array([p.pos + Vector2(-26, -12), p.pos + Vector2(26, -12), p.pos + Vector2(4, -52)]), Style.VIOLET.darkened(0.35))
	if p.dash_cd > 0.0:
		draw_arc(p.pos, 30.0, -PI / 2, -PI / 2 + TAU * (1.0 - p.dash_cd / 0.8), 24, Color(Style.PARCHMENT, 0.5), 3.0)
	for e in effects:
		var k: float = e.age / e.life
		match e.t:
			"arc":
				draw_line(e.from, e.to, Color(Color(Pieces.DATA.bolt.color), 1.0 - k), 8.0 * (1.0 - k) + 2.0)
			"hop":
				draw_dashed_line(e.from, e.to, Color(Style.PARCHMENT, 1.0 - k), 4.0, 14.0)
			"shatter":
				for i in 6:
					var d := Vector2.RIGHT.rotated(i * TAU / 6.0) * (20.0 + 70.0 * k)
					draw_line(e.pos + d * 0.6, e.pos + d, Color(Pieces.DATA.frost.color, 1.0 - k), 5.0)
			"kill":
				draw_arc(e.pos, e.r + 40.0 * k, 0, TAU, 24, Color(Style.PARCHMENT, 1.0 - k), 4.0)
				if e.chain >= 2:
					var size: int = int(min(120.0, 40.0 + e.chain * 12.0) * (1.0 + 0.4 * (1.0 - ease(min(1.0, k * 4.0), 0.4))))
					_center_text(e.pos - Vector2(0, 40.0 + 60.0 * k), "×%d" % e.chain, size, Color(Style.LIME, 1.0 - k * k))

func _draw_enemy(e: Dictionary) -> void:
	var pos: Vector2 = e.pos
	if e.spawn_t > 0.0:
		draw_arc(pos, e.r, 0, TAU, 24, Color(Style.EMBER, 0.6), 3.0)
		draw_circle(pos, e.r * (1.0 - min(1.0, e.spawn_t)), Color(Style.EMBER, 0.25))
		return
	var color := Color("#C9B8A0")
	match e.kind:
		"toad":
			color = Color("#7A8F4E")
		"shaman":
			color = Color("#B56A8C")
	if e.frozen_t > 0.0:
		color = Color(Pieces.DATA.frost.color)
	elif e.chill_t > 0.0:
		color = color.lerp(Color(Pieces.DATA.frost.color), 0.5)
	if e.flash > 0.0:
		color = Color.WHITE
	draw_circle(pos + Vector2(0, e.r * 0.7), e.r * 0.9, Color(Style.NIGHT, 0.5))
	if e.kind == "shaman":
		draw_colored_polygon(PackedVector2Array([pos + Vector2(0, -e.r * 1.3), pos + Vector2(e.r * 1.1, e.r), pos + Vector2(-e.r * 1.1, e.r)]), color)
	elif e.kind == "toad":
		draw_rect(Rect2(pos - Vector2(e.r, e.r * 0.8), Vector2(e.r * 2.0, e.r * 1.6)), color)
	else:
		draw_circle(pos, e.r, color)
	draw_circle(pos + Vector2(-e.r * 0.35, -e.r * 0.1), 3.5, Style.NIGHT)
	draw_circle(pos + Vector2(e.r * 0.35, -e.r * 0.1), 3.5, Style.NIGHT)
	if e.burn_t > 0.0:
		for i in 3:
			var a := time * 6.0 + i * 2.1
			draw_circle(pos + Vector2(cos(a) * e.r * 0.6, -e.r - 6.0 - absf(sin(a * 1.7)) * 10.0), 6.0, Style.EMBER)
	if e.hp < e.max_hp:
		draw_rect(Rect2(pos + Vector2(-e.r, -e.r - 16.0), Vector2(e.r * 2.0, 6.0)), Style.NIGHT)
		draw_rect(Rect2(pos + Vector2(-e.r, -e.r - 16.0), Vector2(e.r * 2.0 * e.hp / e.max_hp, 6.0)), Style.EMBER)

func _draw_piece(center: Vector2, size: float, id: String, dead: bool = false) -> void:
	var d: Dictionary = Pieces.DATA[id]
	var color := Color(d.color)
	if dead:
		color = Color(0.4, 0.42, 0.4)
	var h := size * 0.5
	draw_set_transform(center)
	match d.kind:
		Pieces.ING:
			draw_circle(Vector2(0, 4), h, Color(Style.NIGHT, 0.6))
			draw_circle(Vector2.ZERO, h, color)
			draw_arc(Vector2.ZERO, h, 0, TAU, 48, color.darkened(0.4), 5.0)
		Pieces.MOD:
			var tri := PackedVector2Array([Vector2(-h, -h), Vector2(h, 0), Vector2(-h, h)])
			draw_colored_polygon(tri, color)
			draw_polyline(PackedVector2Array([tri[0], tri[1], tri[2], tri[0]]), color.darkened(0.4), 5.0)
		Pieces.CAP:
			draw_rect(Rect2(-h, -h, size, size), color)
			draw_rect(Rect2(-h, -h, size, size), color.darkened(0.4), false, 5.0)
	draw_set_transform(Vector2.ZERO)
	var text_center := center + (Vector2(-size * 0.14, 0) if d.kind == Pieces.MOD else Vector2.ZERO)
	_center_text(text_center, d.name, int(size * 0.2), Style.NIGHT if not dead else Style.PARCHMENT)

func _draw_hud() -> void:
	var p: Dictionary = sim.player
	for i in p.max_hp:
		var c := Vector2(760.0 + i * 56.0, 900.0)
		draw_circle(c, 20.0, Style.EMBER if i < p.hp else Color(Style.PARCHMENT, 0.15))
	_text(Vector2(760, 990), "방 %d / 3   무리 %d / 2" % [min(3, sim.room()), sim.stage % 2 + 1], 40)
	_text(Vector2(760, 1045), "정수 %d   가장 큰 연쇄 ×%d" % [sim.essence, sim.best_chain], 40, Style.LIME)
	for b in 2:
		var x := 160.0 if b == 0 else 1760.0 - 3 * 100.0
		_text(Vector2(x, 890), "왼쪽 클릭" if b == 0 else "오른쪽 클릭", 32, Color(Style.PARCHMENT, 0.7))
		var plan: Dictionary = sim.plans[b]
		for s in Sim.SLOTS:
			var rect := Rect2(x + s * 100.0, 905.0 - pulse[b] * 10.0, 92.0, 92.0)
			draw_rect(rect, Color(Style.NIGHT, 0.9))
			draw_rect(rect, Style.MOSS, false, 3.0)
			var id: String = sim.bottles[b][s]
			if id != "":
				_draw_piece(rect.get_center(), 72.0, id, plan.dead.has(s))
		var total: float = Sim.BASE_COOLDOWN * plan.cooldown
		draw_rect(Rect2(x, 1010, 292.0, 10), Color(Style.PARCHMENT, 0.15))
		draw_rect(Rect2(x, 1010, 292.0 * (1.0 - sim.cooldown[b] / total), 10), Style.VIOLET)
	if sim.state == "fight" and not bench:
		_text(Vector2(160, 1060), "WASD 이동 · 스페이스 대시 · Tab 작업대", 32, Color(Style.PARCHMENT, 0.6))

func _draw_bench() -> void:
	draw_rect(Rect2(0, 0, 1920, 1080), Color(Style.NIGHT, 0.88))
	_text(Vector2(220, 130), "병에 조각을 끌어다 꽂으세요", 64)
	_text(Vector2(220, 190), "둥근 조각 = 재료   세모 = 오른쪽 재료를 바꿈   네모 = 오른쪽 전부를 나중에 터뜨림", 36, Color(Style.PARCHMENT, 0.75))
	var hover := ""
	for b in 2:
		var plan: Dictionary = sim.plans[b]
		_text(Vector2(BENCH_X[b], BENCH_Y - 20.0), "왼손 병 (왼쪽 클릭)" if b == 0 else "오른손 병 (오른쪽 클릭)", 36, Style.VIOLET.lightened(0.3))
		for s in Sim.SLOTS:
			var rect := Rect2(BENCH_X[b] + s * (SLOT + 30.0), BENCH_Y, SLOT, SLOT)
			var over := rect.grow(12).has_point(_mouse())
			draw_rect(rect, Style.MOSS.darkened(0.6))
			draw_rect(rect, Style.LIME if over and not drag.is_empty() else Style.MOSS, false, 6.0 if over else 4.0)
			if s < Sim.SLOTS - 1:
				_center_text(rect.get_center() + Vector2(SLOT * 0.5 + 15.0, 0), "›", 48, Color(Style.PARCHMENT, 0.4))
			var id: String = sim.bottles[b][s]
			if id != "" and not _dragging(["slot", b, s]):
				_draw_piece(rect.get_center(), SLOT - 30.0, id, plan.dead.has(s))
				if over:
					hover = id
		var summary := BottleParser.describe(plan)
		draw_multiline_string(FONT, Vector2(BENCH_X[b], BENCH_Y + SLOT + 60.0), summary, HORIZONTAL_ALIGNMENT_LEFT, 600.0, 36, 2, Style.LIME)
		if not plan.dead.is_empty():
			_text(Vector2(BENCH_X[b], BENCH_Y + SLOT + 160.0), "회색 조각은 지금 자리에서 아무 일도 하지 않습니다", 30, Style.EMBER)
	_text(Vector2(220, TRAY_Y - 30.0), "주머니", 36, Color(Style.PARCHMENT, 0.75))
	draw_rect(Rect2(200, TRAY_Y - 16.0, 1520, TRAY + 32.0), Color(Style.MOSS, 0.25))
	for i in sim.inventory.size():
		var rect := Rect2(220.0 + i * (TRAY + 24.0), TRAY_Y, TRAY, TRAY)
		if not _dragging(["inv", i]):
			_draw_piece(rect.get_center(), TRAY - 14.0, sim.inventory[i])
			if rect.has_point(_mouse()):
				hover = sim.inventory[i]
	if not drag.is_empty():
		hover = drag.id
		_draw_piece(_mouse(), SLOT - 30.0, drag.id)
	if hover != "":
		_text(Vector2(220, 940), "%s — %s" % [Pieces.DATA[hover].name, Pieces.DATA[hover].desc], 40)
	var close := _close_rect()
	var hot := close.has_point(_mouse())
	draw_rect(close, Style.VIOLET.lightened(0.15) if hot else Style.VIOLET)
	draw_rect(close, Style.PARCHMENT, false, 4.0)
	_center_text(close.get_center(), "싸우러 가기" if sim.state == "prep" else "돌아가기", 44, Style.NIGHT)
	_text(Vector2(1480, 1050), "Tab으로도 열고 닫습니다", 28, Color(Style.PARCHMENT, 0.6))
	if sim.state == "fight":
		_text(Vector2(1300, 130), "시간이 느리게 흐르는 중", 40, Style.EMBER)

func _dragging(loc: Array) -> bool:
	return not drag.is_empty() and drag.loc == loc

func _draw_reward() -> void:
	draw_rect(Rect2(0, 0, 1920, 1080), Color(Style.NIGHT, 0.88))
	_center_text(Vector2(960, 200), "조각 하나를 고르세요", 64)
	for i in 3:
		var rect := _reward_rect(i)
		var hot := rect.has_point(_mouse())
		var id: String = sim.reward[i]
		draw_rect(rect.grow(8.0 if hot else 0.0), Style.MOSS.darkened(0.45))
		draw_rect(rect.grow(8.0 if hot else 0.0), Style.LIME if hot else Style.MOSS, false, 8.0 if hot else 4.0)
		_draw_piece(rect.position + Vector2(190, 150), 200.0, id)
		draw_multiline_string(FONT, rect.position + Vector2(24, 320), Pieces.DATA[id].desc, HORIZONTAL_ALIGNMENT_CENTER, 332.0, 32, 3, Style.PARCHMENT)

func _draw_end(title: String, color: Color) -> void:
	draw_rect(Rect2(0, 0, 1920, 1080), Color(Style.NIGHT, 0.88))
	_center_text(Vector2(960, 300), title, 96, color)
	_center_text(Vector2(960, 500), "%d" % sim.score(), 160, Style.LIME)
	_center_text(Vector2(960, 640), "깬 무리 %d · 정수 %d · 가장 큰 연쇄 ×%d" % [sim.stage, sim.essence, sim.best_chain], 44)
	_center_text(Vector2(960, 800), "R 키로 다시 하기", 56, Style.VIOLET.lightened(0.3))
