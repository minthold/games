extends Node2D
## 도형 시제품 화면. 규칙은 Sim이 갖고, 여기서는 입력을 넘기고 그리기만 한다.

const FONT := preload("res://assets/fonts/Pretendard-Bold.otf")
const ORIGIN := Vector2(160, 40)
const SLOT := 130.0
const TRAY := 116.0
const GAP := 12.0
const BENCH_X := [90.0, 990.0]
const BENCH_Y := 250.0
const SHOP_Y := 560.0
const TRAY_Y := 770.0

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
var notice := ""
var notice_t := 0.0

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
	notice_t = max(0.0, notice_t - delta)
	for b in 2:
		pulse[b] = max(0.0, pulse[b] - delta * 4.0)
	if hitstop > 0.0:
		hitstop -= delta
	elif sim.state == "shop":
		bench = true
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
		return {}
	var mv := Vector2(
		float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),
		float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)))
	return {"move": mv, "dash": dash_pressed}

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_SPACE:
				dash_pressed = true
			KEY_TAB, KEY_E:
				if sim.state == "fight" or sim.state == "prep" or sim.state == "shop":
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
	drag = {}
	if sim.state == "shop":
		sim.leave_shop()
		bench = false
		return
	bench = not bench
	if not bench and sim.state == "prep":
		sim.start_stage()

func _on_press(pos: Vector2) -> void:
	if not bench:
		return
	if _close_rect().has_point(pos):
		_toggle_bench()
		return
	if sim.state == "shop":
		for i in sim.shop.size():
			if _shop_rect(i).has_point(pos):
				sim.buy(i)
				return
		if _shop_rect(sim.shop.size()).has_point(pos):
			sim.reroll()
			return
		for b in 2:
			if _upgrade_rect(b, 0).has_point(pos):
				sim.buy_slot(b)
				return
			if _upgrade_rect(b, 1).has_point(pos):
				sim.buy_regen(b)
				return
	for spot in _spots():
		if spot.id != "" and spot.rect.has_point(pos):
			drag = {"loc": spot.loc, "id": spot.id}
			return

func _on_release(pos: Vector2) -> void:
	if drag.is_empty():
		return
	for spot in _spots():
		if not spot.rect.grow(6).has_point(pos) or spot.loc == drag.loc:
			continue
		if spot.loc[0] == "slot":
			sim.move(drag.loc, spot.loc)
		elif drag.loc[0] == "inv":
			sim.merge_inventory(drag.loc[1], spot.loc[1])
		elif spot.id == drag.id:
			# 병의 조각을 주머니의 같은 조각 위에 놓아도 합쳐진다.
			sim.move(spot.loc, drag.loc)
		else:
			sim.move(drag.loc, ["inv", -1])
		drag = {}
		return
	if pos.y > TRAY_Y - 40.0 and drag.loc[0] == "slot":
		sim.move(drag.loc, ["inv", -1])
	drag = {}

func _slot_rect(b: int, s: int) -> Rect2:
	return Rect2(BENCH_X[b] + s * (SLOT + GAP), BENCH_Y, SLOT, SLOT)

func _shop_rect(i: int) -> Rect2:
	return Rect2(90.0 + i * 250.0, SHOP_Y, 234.0, 150.0)

## 병 강화 버튼: 0 = 칸 늘리기, 1 = 마나 회복.
func _upgrade_rect(b: int, which: int) -> Rect2:
	return Rect2(BENCH_X[b] + which * 420.0, BENCH_Y + SLOT + 16.0, 400.0, 64.0)

## 작업대에서 집을 수 있는 자리 전부.
func _spots() -> Array:
	var out: Array = []
	for b in 2:
		for s in sim.bottles[b].size():
			out.append({"loc": ["slot", b, s], "id": sim.bottles[b][s], "rect": _slot_rect(b, s)})
	for i in sim.inventory.size():
		out.append({"loc": ["inv", i], "id": sim.inventory[i], "rect": _tray_rect(i)})
	return out

func _close_rect() -> Rect2:
	return Rect2(1500.0, 950.0, 320.0, 100.0)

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
			"pick":
				notice = "%s 획득 — Tab으로 작업대를 열어 꽂으세요" % Pieces.label(f.id)
				notice_t = 4.0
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
	if sim.state == "fight":
		draw_arc(p.pos, Sim.THROW_RANGE, 0, TAU, 96, Color(Style.PARCHMENT, 0.07), 2.0)
	for o in sim.orbs:
		draw_circle(o.pos, 9.0 + sin(time * 8.0 + o.pos.x) * 2.0, Color(Style.VIOLET.lightened(0.3), min(1.0, o.life)))
	for l in sim.loot:
		var bob := Vector2(0, sin(time * 4.0 + l.pos.x) * 5.0)
		draw_arc(l.pos, 40.0 + sin(time * 5.0) * 4.0, 0, TAU, 32, Color(Style.LIME, 0.8), 4.0)
		draw_set_transform(Vector2.ZERO)
		_draw_piece(ORIGIN + l.pos + bob, 56.0, l.id)
		draw_set_transform(ORIGIN)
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
	if e.elite:
		draw_arc(pos, e.r + 10.0 + sin(time * 6.0) * 2.0, 0, TAU, 32, Style.LIME, 4.0)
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
	var d: Dictionary = Pieces.info(id)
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
	_center_text(text_center, Pieces.label(id), int(size * 0.2), Style.NIGHT if not dead else Style.PARCHMENT)
	for i in Pieces.level(id) - 1:
		draw_circle(center + Vector2(-size * 0.5 + 12.0 + i * 20.0, size * 0.5 - 10.0), 8.0, Style.LIME)
		draw_arc(center + Vector2(-size * 0.5 + 12.0 + i * 20.0, size * 0.5 - 10.0), 8.0, 0, TAU, 16, Style.NIGHT, 2.0)

func _draw_hud() -> void:
	var p: Dictionary = sim.player
	for i in p.max_hp:
		var c := Vector2(780.0 + i * 56.0, 890.0)
		draw_circle(c, 20.0, Style.EMBER if i < p.hp else Color(Style.PARCHMENT, 0.15))
	var wave: int = min(sim.stage, Sim.STAGES.size() - 1)
	_text(Vector2(760, 960), "방 %d / 3   무리 %d / %d" % [wave / Sim.WAVES_PER_ROOM + 1, wave % Sim.WAVES_PER_ROOM + 1, Sim.WAVES_PER_ROOM], 36)
	_text(Vector2(760, 1010), "정수 %d   가장 큰 연쇄 ×%d" % [sim.essence, sim.best_chain], 36, Style.LIME)
	if not sim.inventory.is_empty() and sim.state == "fight":
		_text(Vector2(760, 1056), "주머니에 조각 %d개 · Tab" % sim.inventory.size(), 30, Style.VIOLET.lightened(0.35))
	for b in 2:
		var n: int = sim.bottles[b].size()
		var x := 160.0 if b == 0 else 1760.0 - n * 84.0
		var plan: Dictionary = sim.plans[b]
		_text(Vector2(x, 890), "%s 병   마나 %d" % ["왼손" if b == 0 else "오른손", plan.mana if not plan.payloads.is_empty() else 0], 30, Color(Style.PARCHMENT, 0.7))
		for s in n:
			var rect := Rect2(x + s * 84.0, 905.0 - pulse[b] * 10.0, 78.0, 78.0)
			draw_rect(rect, Color(Style.NIGHT, 0.9))
			draw_rect(rect, Style.MOSS, false, 3.0)
			var id: String = sim.bottles[b][s]
			if id != "":
				_draw_piece(rect.get_center(), 62.0, id, plan.dead.has(s))
		var width: float = n * 84.0 - 6.0
		draw_rect(Rect2(x, 993, width, 14), Color(Style.PARCHMENT, 0.15))
		if not plan.payloads.is_empty():
			var full: float = min(1.0, sim.mana[b] / plan.mana)
			draw_rect(Rect2(x, 993, width * full, 14), Style.LIME if full >= 1.0 else Style.VIOLET)
	if notice_t > 0.0:
		_center_text(Vector2(960, 800), notice, 36, Color(Style.LIME, min(1.0, notice_t)))
	if sim.state == "fight" and not bench:
		_text(Vector2(160, 1050), "WASD 이동 · 스페이스 대시 · Tab 작업대", 28, Color(Style.PARCHMENT, 0.6))

func _button(rect: Rect2, label: String, can: bool) -> void:
	var hot := can and rect.has_point(_mouse())
	draw_rect(rect, Style.MOSS.darkened(0.2 if hot else 0.5))
	draw_rect(rect, Style.LIME if hot else (Style.MOSS if can else Style.MOSS.darkened(0.4)), false, 4.0)
	_center_text(rect.get_center(), label, 28, Style.PARCHMENT if can else Color(Style.PARCHMENT, 0.35))

func _draw_bench() -> void:
	var shopping: bool = sim.state == "shop"
	draw_rect(Rect2(0, 0, 1920, 1080), Color(Style.NIGHT, 0.92))
	_text(Vector2(90, 110), "떠돌이 상인 — 정수로 사고, 병을 키우세요" if shopping else "병에 조각을 끌어다 꽂으세요", 64)
	_text(Vector2(90, 168), "둥근 = 재료   세모 = 오른쪽 재료를 바꿈   네모 = 오른쪽 전부를 나중에 터뜨림   같은 조각끼리 겹치면 한 단계 올라감", 32, Color(Style.PARCHMENT, 0.75))
	_text(Vector2(1500, 110), "정수 %d" % sim.essence, 56, Style.LIME)
	var hover := ""
	for b in 2:
		var plan: Dictionary = sim.plans[b]
		var cost: int = plan.mana if not plan.payloads.is_empty() else 0
		var every: float = max(Sim.BASE_COOLDOWN, cost / sim.regen[b])
		_text(Vector2(BENCH_X[b], BENCH_Y - 20.0), "왼손 병" if b == 0 else "오른손 병", 36, Style.VIOLET.lightened(0.3))
		_text(Vector2(BENCH_X[b] + 170.0, BENCH_Y - 20.0), "마나 %d  ·  회복 초당 %d  ·  %.1f초마다 던짐" % [cost, sim.regen[b], every], 30, Style.EMBER if every > 3.0 else Style.PARCHMENT)
		for s in sim.bottles[b].size():
			var rect := _slot_rect(b, s)
			var over := rect.grow(6).has_point(_mouse())
			draw_rect(rect, Style.MOSS.darkened(0.6))
			draw_rect(rect, Style.LIME if over and not drag.is_empty() else Style.MOSS, false, 6.0 if over else 4.0)
			var id: String = sim.bottles[b][s]
			if id != "" and not _dragging(["slot", b, s]):
				_draw_piece(rect.get_center(), SLOT - 24.0, id, plan.dead.has(s))
				_draw_cost(rect, id, plan.dead.has(s))
				if over:
					hover = id
		var text_y := BENCH_Y + SLOT + 50.0
		if shopping:
			var full: bool = sim.bottles[b].size() >= Sim.MAX_SLOTS
			_button(_upgrade_rect(b, 0), "칸 다 참" if full else "칸 +1  ·  정수 %d" % sim.slot_price(b), not full and sim.essence >= sim.slot_price(b))
			_button(_upgrade_rect(b, 1), "마나 회복 +%d  ·  정수 %d" % [Sim.REGEN_STEP, sim.regen_price(b)], sim.essence >= sim.regen_price(b))
			text_y += 80.0
		draw_multiline_string(FONT, Vector2(BENCH_X[b], text_y), BottleParser.describe(plan), HORIZONTAL_ALIGNMENT_LEFT, 840.0, 30, 2, Style.LIME)
	if shopping:
		for i in sim.shop.size():
			var it: Dictionary = sim.shop[i]
			var rect := _shop_rect(i)
			var can: bool = not it.sold and sim.essence >= it.price
			var hot := can and rect.has_point(_mouse())
			draw_rect(rect, Style.MOSS.darkened(0.3 if hot else 0.6))
			draw_rect(rect, Style.LIME if hot else Style.MOSS, false, 4.0)
			if it.sold:
				_center_text(rect.get_center(), "팔림", 36, Color(Style.PARCHMENT, 0.35))
				continue
			if it.id == "heal":
				draw_circle(rect.position + Vector2(64, 64), 34.0, Style.EMBER)
				_center_text(rect.position + Vector2(64, 64), "+2", 30, Style.NIGHT)
			else:
				_draw_piece(rect.position + Vector2(64, 64), 96.0, it.id)
				if rect.has_point(_mouse()):
					hover = it.id
			_text(rect.position + Vector2(128, 60), "체력" if it.id == "heal" else "마나 %d" % Pieces.mana(it.id), 24, Color(Style.PARCHMENT, 0.7))
			_text(rect.position + Vector2(128, 104), "정수 %d" % it.price, 30, Style.LIME if can else Style.EMBER)
		_button(_shop_rect(sim.shop.size()), "다시 뽑기 · %d" % sim.reroll_price(), sim.essence >= sim.reroll_price())
	_text(Vector2(90, TRAY_Y - 22.0), "주머니", 32, Color(Style.PARCHMENT, 0.75))
	draw_rect(Rect2(76, TRAY_Y - 10.0, 1768, TRAY + 20.0), Color(Style.MOSS, 0.25))
	for i in sim.inventory.size():
		var rect := _tray_rect(i)
		if not _dragging(["inv", i]):
			_draw_piece(rect.get_center(), TRAY - 12.0, sim.inventory[i])
			_draw_cost(rect, sim.inventory[i], false)
			if rect.has_point(_mouse()):
				hover = sim.inventory[i]
	if not drag.is_empty():
		hover = drag.id
		_draw_piece(_mouse(), SLOT - 24.0, drag.id)
	if hover != "":
		var extra := Pieces.level_text(hover)
		_text(Vector2(90, 950), "%s — %s (마나 %d%s)" % [Pieces.label(hover), Pieces.info(hover).desc, Pieces.mana(hover), "" if extra == "" else ", " + extra], 34)
	else:
		_text(Vector2(90, 950), "병마다 마나가 차면 스스로 던져집니다. 많이 꽂을수록 세지만 드물게 던집니다.", 30, Color(Style.PARCHMENT, 0.7))
	_text(Vector2(90, 1010), "잔챙이는 정수를, 초록 테 두른 우두머리는 조각을 떨어뜨립니다. 방을 깨면 상인이 옵니다.", 28, Color(Style.PARCHMENT, 0.55))
	var close := _close_rect()
	var hot := close.has_point(_mouse())
	draw_rect(close, Style.VIOLET.lightened(0.15) if hot else Style.VIOLET)
	draw_rect(close, Style.PARCHMENT, false, 4.0)
	_center_text(close.get_center(), "돌아가기" if sim.state == "fight" else ("다음 방으로" if shopping else "싸우러 가기"), 44, Style.NIGHT)
	if sim.state == "fight":
		_text(Vector2(1400, 168), "시간이 느리게 흐르는 중", 32, Style.EMBER)

func _tray_rect(i: int) -> Rect2:
	return Rect2(90.0 + i * (TRAY + 10.0), TRAY_Y, TRAY, TRAY)

func _draw_cost(rect: Rect2, id: String, dead: bool) -> void:
	var c := rect.position + Vector2(rect.size.x - 18.0, 18.0)
	draw_circle(c, 18.0, Style.NIGHT)
	_center_text(c, "0" if dead else str(Pieces.mana(id)), 20, Style.VIOLET.lightened(0.4))

func _dragging(loc: Array) -> bool:
	return not drag.is_empty() and drag.loc == loc

func _draw_end(title: String, color: Color) -> void:
	draw_rect(Rect2(0, 0, 1920, 1080), Color(Style.NIGHT, 0.88))
	_center_text(Vector2(960, 300), title, 96, color)
	_center_text(Vector2(960, 500), "%d" % sim.score(), 160, Style.LIME)
	_center_text(Vector2(960, 640), "깬 무리 %d · 정수 %d · 가장 큰 연쇄 ×%d" % [sim.stage, sim.essence, sim.best_chain], 44)
	_center_text(Vector2(960, 800), "R 키로 다시 하기", 56, Style.VIOLET.lightened(0.3))
