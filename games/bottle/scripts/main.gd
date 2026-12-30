extends Node2D
## 도형 시제품 화면. 규칙은 Sim이 갖고, 여기서는 입력을 넘기고 그리기만 한다.

const FONT := preload("res://assets/fonts/Pretendard-Bold.otf")
const ORIGIN := Vector2(160, 40)
const SLOT := 100.0
const GAP := 8.0
const BENCH_X := [90.0, 990.0]
const BENCH_Y := 290.0
const SHOP_Y := 580.0
const TRAY_Y := 810.0
const TRAY := 96.0
const KIND_COLOR := {
	"shroom": "#C9B8A0", "bat": "#6E5A7A", "toad": "#7A8F4E", "shaman": "#B56A8C",
	"spore": "#A98BC4", "beetle": "#5E6B73", "boar": "#9A6B4A", "mender": "#6FB58A",
	"toadking": "#7A8F4E", "elder": "#B56A8C", "mother": "#8E6BBF",
}

var sim: Sim
var meta: Meta
var fresh: Array = []
var recorded := false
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
## 디버그: F9 = 싸움을 봇이 대신 움직임, F10 = 3배속.
var auto := false
var fast := false

func _ready() -> void:
	meta = Meta.load_from()
	_restart()

func _restart() -> void:
	sim = Sim.new(int(Time.get_unix_time_from_system()))
	effects = []
	bench = true
	drag = {}
	recorded = false
	fresh = []

func _mouse() -> Vector2:
	return get_global_mouse_position()

func _process(delta: float) -> void:
	time += delta
	shake = max(0.0, shake - delta * 30.0)
	notice_t = max(0.0, notice_t - delta)
	for b in 2:
		pulse[b] = max(0.0, pulse[b] - delta * 4.0)
	if sim.state == "shop":
		bench = true
	if hitstop > 0.0:
		hitstop -= delta
	elif sim.state == "fight":
		acc += delta * (0.1 if bench else (3.0 if fast else 1.0))
		while acc >= Sim.TICK and sim.state == "fight":
			acc -= Sim.TICK
			sim.step(_input_now())
			dash_pressed = false
	_read_fx()
	for e in effects:
		e.age += delta
	effects = effects.filter(func(e): return e.age < e.life)
	if sim.state == "dead" or sim.state == "won" or sim.state == "rest":
		bench = false
	if (sim.state == "dead" or sim.state == "won") and not recorded:
		recorded = true
		fresh = meta.record(sim)
		meta.save()
	queue_redraw()

func _input_now() -> Dictionary:
	if bench:
		return {}
	if auto:
		return Autopilot.input(sim)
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
				if not ["dead", "won", "rest"].has(sim.state):
					_toggle_bench()
			KEY_R:
				if sim.state == "dead" or sim.state == "won":
					_restart()
			KEY_F9:
				auto = not auto
			KEY_F10:
				fast = not fast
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
		sim.start()

func _on_press(pos: Vector2) -> void:
	if bench:
		_press_bench(pos)
		return
	match sim.state:
		"reward":
			var opts: Array = sim.reward.options
			for i in opts.size():
				if sim.reward.kind == "flask":
					for h in 2:
						if _hand_button(_card_rect(i, opts.size()), h).has_point(pos):
							sim.take_reward(i, h)
							_after_flask()
							return
				elif _card_rect(i, opts.size()).has_point(pos):
					sim.take_reward(i)
					return
			if _skip_rect().has_point(pos):
				sim.skip_reward()
			elif _bench_rect().has_point(pos):
				_toggle_bench()
		"map":
			for i in sim.doors.size():
				if _card_rect(i, sim.doors.size()).has_point(pos):
					sim.choose_door(i)
					return
			if _map_bench_rect().has_point(pos):
				_toggle_bench()
		"rest":
			for i in 2:
				if _card_rect(i, 2).has_point(pos):
					sim.rest(i)
					return

func _after_flask() -> void:
	notice = "병을 바꿨습니다. Tab으로 작업대를 열어 조각을 다시 꽂으세요"
	notice_t = 5.0

func _press_bench(pos: Vector2) -> void:
	if _close_rect().has_point(pos):
		_toggle_bench()
		return
	if sim.state == "prep":
		for i in Meta.UNLOCKS.size() + 1:
			var type: String = (["round"] + Meta.UNLOCKS.keys())[i]
			if _start_rect(i).has_point(pos) and meta.unlocked.has(type):
				sim.swap_flask(0, type)
				return
	if sim.state == "shop":
		for i in sim.shop.size():
			var rect := _shop_rect(i)
			if sim.shop[i].type == "flask":
				for h in 2:
					if _hand_button(rect, h).has_point(pos):
						sim.buy(i, h)
						return
			elif rect.has_point(pos):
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
		if not spot.rect.grow(4).has_point(pos) or spot.loc == drag.loc:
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

# --- 자리 ---

func _slot_rect(b: int, s: int) -> Rect2:
	return Rect2(BENCH_X[b] + s * (SLOT + GAP), BENCH_Y, SLOT, SLOT)

func _shop_rect(i: int) -> Rect2:
	return Rect2(90.0 + i * 218.0, SHOP_Y, 206.0, 160.0)

## 첫 화면의 시작 병 고르기.
func _start_rect(i: int) -> Rect2:
	return Rect2(90.0 + i * 348.0, SHOP_Y + 40.0, 332.0, 120.0)

## 병 카드 아래쪽의 "왼손"/"오른손" 단추.
func _hand_button(card: Rect2, h: int) -> Rect2:
	var w: float = card.size.x / 2.0
	return Rect2(card.position.x + h * w + 4.0, card.end.y - 52.0, w - 8.0, 46.0)

## 병 강화 단추: 0 = 칸 늘리기, 1 = 마나 회복.
func _upgrade_rect(b: int, which: int) -> Rect2:
	return Rect2(BENCH_X[b] + which * 420.0, BENCH_Y + SLOT + 106.0, 400.0, 56.0)

func _tray_rect(i: int) -> Rect2:
	return Rect2(90.0 + i * (TRAY + 8.0), TRAY_Y, TRAY, TRAY)

## 보상·문·샘 카드.
func _card_rect(i: int, n: int) -> Rect2:
	var w := 500.0
	var total: float = n * w + (n - 1) * 40.0
	return Rect2(960.0 - total / 2.0 + i * (w + 40.0), 300.0, w, 470.0)

func _skip_rect() -> Rect2:
	return Rect2(560.0, 830.0, 360.0, 80.0)

func _bench_rect() -> Rect2:
	return Rect2(1000.0, 830.0, 360.0, 80.0)

func _map_bench_rect() -> Rect2:
	return Rect2(780.0, 830.0, 360.0, 80.0)

func _close_rect() -> Rect2:
	return Rect2(1500.0, 950.0, 320.0, 100.0)

## 작업대에서 집을 수 있는 자리 전부.
func _spots() -> Array:
	var out: Array = []
	for b in 2:
		for s in sim.hands[b].slots.size():
			out.append({"loc": ["slot", b, s], "id": sim.hands[b].slots[s], "rect": _slot_rect(b, s)})
	for i in sim.inventory.size():
		out.append({"loc": ["inv", i], "id": sim.inventory[i], "rect": _tray_rect(i)})
	return out

func _dragging(loc: Array) -> bool:
	return not drag.is_empty() and drag.loc == loc

# --- 효과 ---

func _say(text: String, secs: float = 4.0) -> void:
	notice = text
	notice_t = secs

func _read_fx() -> void:
	for f in sim.fx:
		match f.t:
			"burst":
				effects.append({"t": "burst", "pos": f.pos, "r": f.r, "color": Color(Pieces.DATA[f.ing].color), "age": 0.0, "life": 0.4})
				hitstop = max(hitstop, 0.02)
			"arc", "hop", "mend":
				effects.append({"t": f.t, "from": f.from, "to": f.to, "age": 0.0, "life": 0.25})
			"kill":
				effects.append({"t": "kill", "pos": f.pos, "chain": f.chain, "r": f.r, "age": 0.0, "life": 0.9})
				if f.chain >= 3:
					shake = max(shake, 4.0 + f.chain * 2.0)
				if f.boss:
					shake = 30.0
					hitstop = 0.4
			"shatter":
				effects.append({"t": "shatter", "pos": f.pos, "age": 0.0, "life": 0.35})
			"fuse":
				effects.append({"t": "fuse", "pos": f.pos, "age": 0.0, "life": f.life})
			"slam":
				effects.append({"t": "burst", "pos": f.pos, "r": f.r, "color": Style.EMBER, "age": 0.0, "life": 0.5})
				shake = max(shake, 10.0)
			"hurt":
				shake = max(shake, 14.0)
				hitstop = max(hitstop, 0.08)
				effects.append({"t": "hurt", "age": 0.0, "life": 0.3})
			"throw":
				pulse[f.bottle] = 1.0
			"boss":
				_say("%s 등장" % f.name, 3.0)
			"gold":
				_say("정수 주머니를 얻었습니다")
			"relic":
				_say("유물 「%s」 — %s" % [Content.RELICS[f.id].name, Content.RELICS[f.id].desc], 6.0)
	sim.fx.clear()

# --- 그리기 ---

func _text(pos: Vector2, text: String, size: int, color: Color = Style.PARCHMENT, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	draw_string(FONT, pos, text, align, width, size, color)

func _center_text(center: Vector2, text: String, size: int, color: Color = Style.PARCHMENT) -> void:
	_text(Vector2(center.x - 600.0, center.y + size * 0.35), text, size, color, HORIZONTAL_ALIGNMENT_CENTER, 1200.0)

func _wrap(pos: Vector2, text: String, width: float, size: int, color: Color = Style.PARCHMENT) -> void:
	draw_multiline_string(FONT, pos, text, HORIZONTAL_ALIGNMENT_LEFT, width, size, 4, color)

func _button(rect: Rect2, label: String, can: bool, size: int = 28) -> void:
	var hot := can and rect.has_point(_mouse())
	draw_rect(rect, Style.MOSS.darkened(0.2 if hot else 0.5))
	draw_rect(rect, Style.LIME if hot else (Style.MOSS if can else Style.MOSS.darkened(0.4)), false, 4.0)
	_center_text(rect.get_center(), label, size, Style.PARCHMENT if can else Color(Style.PARCHMENT, 0.35))

func _big_button(rect: Rect2, label: String) -> void:
	var hot := rect.has_point(_mouse())
	draw_rect(rect, Style.VIOLET.lightened(0.15) if hot else Style.VIOLET)
	draw_rect(rect, Style.PARCHMENT, false, 4.0)
	_center_text(rect.get_center(), label, 40, Style.NIGHT)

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
		"reward":
			if not bench:
				_draw_reward()
		"map":
			if not bench:
				_draw_map()
		"rest":
			_draw_rest()
	if bench:
		_draw_bench()
	if auto or fast:
		_text(Vector2(20, 30), "디버그:%s%s" % [" 자동(F9)" if auto else "", " 3배속(F10)" if fast else ""], 22, Style.EMBER)
	if notice_t > 0.0 and sim.state != "dead" and sim.state != "won" and not bench:
		_center_text(Vector2(960, 800.0 if sim.state == "fight" else 248.0), notice, 30, Color(Style.LIME, min(1.0, notice_t)))

func _draw_arena() -> void:
	var rect := Rect2(Vector2.ZERO, Sim.ARENA)
	var dusk: float = (sim.dusk() - 1.0) / 2.0 if sim.state == "fight" else 0.0
	draw_rect(rect, Style.MOSS.darkened(0.55).lerp(Color("#2A1420"), min(1.0, dusk * 2.0)))
	for x in range(0, int(Sim.ARENA.x) + 1, 160):
		draw_line(Vector2(x, 0), Vector2(x, Sim.ARENA.y), Color(Style.MOSS, 0.18), 2.0)
	for y in range(0, int(Sim.ARENA.y) + 1, 160):
		draw_line(Vector2(0, y), Vector2(Sim.ARENA.x, y), Color(Style.MOSS, 0.18), 2.0)
	draw_rect(rect, Style.MOSS, false, 6.0)
	var p: Dictionary = sim.player
	for h in sim.hazards:
		var k: float = 1.0 - h.t / h.dur
		draw_circle(h.pos, h.r, Color(Style.EMBER, 0.12 + 0.2 * k))
		draw_circle(h.pos, h.r * k, Color(Style.EMBER, 0.3))
		draw_arc(h.pos, h.r, 0, TAU, 48, Style.EMBER, 5.0)
	for o in sim.orbs:
		draw_circle(o.pos, 7.0 + min(6.0, o.worth) + sin(time * 8.0 + o.pos.x) * 2.0, Color(Style.VIOLET.lightened(0.3), min(1.0, o.life)))
	for e in effects:
		var k: float = e.age / e.life
		match e.t:
			"burst":
				draw_circle(e.pos, e.r * (0.6 + 0.4 * ease(k, 0.3)), Color(e.color, 0.45 * (1.0 - k)))
				draw_arc(e.pos, e.r * (0.6 + 0.4 * ease(k, 0.3)), 0, TAU, 48, Color(e.color, 1.0 - k), 6.0)
			"fuse":
				draw_arc(e.pos, 26.0, -PI / 2, -PI / 2 + TAU * (1.0 - k), 32, Style.VIOLET.lightened(0.3), 6.0)
				draw_circle(e.pos, 8.0, Style.VIOLET.lightened(0.3))
	for e in sim.enemies:
		_draw_enemy(e)
	for s in sim.shots:
		draw_circle(s.pos, 12.0, Style.EMBER)
		draw_circle(s.pos, 6.0, Style.PARCHMENT)
	for f in sim.thrown:
		if f.t < 0.0:
			continue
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
			"mend":
				draw_line(e.from, e.to, Color(Style.LIME, 1.0 - k), 5.0)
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
	var r: float = e.r
	if e.spawn_t > 0.0:
		draw_arc(pos, r, 0, TAU, 24, Color(Style.EMBER, 0.6), 3.0)
		draw_circle(pos, r * (1.0 - min(1.0, e.spawn_t)), Color(Style.EMBER, 0.25))
		return
	var color := Color(KIND_COLOR.get(e.kind, "#C9B8A0"))
	if e.poison_t > 0.0:
		color = color.lerp(Color(Pieces.DATA.poison.color), 0.45)
	if e.frozen_t > 0.0:
		color = Color(Pieces.DATA.frost.color)
	elif e.chill_t > 0.0:
		color = color.lerp(Color(Pieces.DATA.frost.color), 0.5)
	if e.flash > 0.0:
		color = Color.WHITE
	draw_circle(pos + Vector2(0, r * 0.7), r * 0.9, Color(Style.NIGHT, 0.5))
	if e.elite:
		draw_arc(pos, r + 10.0 + sin(time * 6.0) * 2.0, 0, TAU, 32, Style.LIME, 4.0)
	match e.kind:
		"shaman", "mender", "elder":
			draw_colored_polygon(PackedVector2Array([pos + Vector2(0, -r * 1.3), pos + Vector2(r * 1.1, r), pos + Vector2(-r * 1.1, r)]), color)
			if e.kind == "mender":
				draw_line(pos + Vector2(-8, 4), pos + Vector2(8, 4), Style.PARCHMENT, 4.0)
				draw_line(pos + Vector2(0, -4), pos + Vector2(0, 12), Style.PARCHMENT, 4.0)
		"toad", "toadking":
			draw_rect(Rect2(pos - Vector2(r, r * 0.8), Vector2(r * 2.0, r * 1.6)), color)
		"beetle":
			draw_circle(pos, r, color)
			draw_arc(pos, r, 0, TAU, 24, Style.PARCHMENT, 5.0)
		"bat":
			var flap: float = sin(time * 22.0 + e.id) * 8.0
			draw_colored_polygon(PackedVector2Array([pos + Vector2(-r * 2.0, -flap), pos + Vector2(0, -4), pos + Vector2(r * 2.0, -flap), pos + Vector2(0, r)]), color)
		"boar":
			draw_rect(Rect2(pos - Vector2(r, r * 0.7), Vector2(r * 2.0, r * 1.4)), color)
			if e.st == "windup":
				draw_line(pos, pos + e.dir * 430.0, Color(Style.EMBER, 0.6), 8.0)
		"spore":
			draw_circle(pos, r, color)
			for i in 4:
				draw_circle(pos + Vector2.RIGHT.rotated(i * TAU / 4.0 + 0.6) * r * 0.5, 4.0, Style.NIGHT)
		_:
			draw_circle(pos, r, color)
	if e.boss:
		draw_colored_polygon(PackedVector2Array([pos + Vector2(-24, -r * 0.8 - 8), pos + Vector2(-24, -r * 0.8 - 34), pos + Vector2(-10, -r * 0.8 - 20), pos + Vector2(0, -r * 0.8 - 38), pos + Vector2(10, -r * 0.8 - 20), pos + Vector2(24, -r * 0.8 - 34), pos + Vector2(24, -r * 0.8 - 8)]), Color("#F2D94B"))
	draw_circle(pos + Vector2(-r * 0.35, -r * 0.1), 3.5 + r * 0.03, Style.NIGHT)
	draw_circle(pos + Vector2(r * 0.35, -r * 0.1), 3.5 + r * 0.03, Style.NIGHT)
	if e.burn_t > 0.0:
		for i in 3:
			var a := time * 6.0 + i * 2.1
			draw_circle(pos + Vector2(cos(a) * r * 0.6, -r - 6.0 - absf(sin(a * 1.7)) * 10.0), 6.0, Style.EMBER)
	if e.hp < e.max_hp and not e.boss:
		draw_rect(Rect2(pos + Vector2(-r, -r - 16.0), Vector2(r * 2.0, 6.0)), Style.NIGHT)
		draw_rect(Rect2(pos + Vector2(-r, -r - 16.0), Vector2(r * 2.0 * e.hp / e.max_hp, 6.0)), Style.EMBER)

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
	_center_text(text_center, d.name, int(size * 0.2), Style.NIGHT if not dead else Style.PARCHMENT)
	var lvl := Pieces.level(id)
	if lvl > 1:
		var c := center + Vector2(-size * 0.5 + 14.0, size * 0.5 - 12.0)
		draw_circle(c, 15.0, Style.LIME)
		draw_arc(c, 15.0, 0, TAU, 16, Style.NIGHT, 2.0)
		_center_text(c, ["", "Ⅱ", "Ⅲ"][lvl - 1], 20, Style.NIGHT)

func _draw_hud() -> void:
	var p: Dictionary = sim.player
	for i in p.max_hp:
		var c := Vector2(740.0 + i * 50.0, 890.0)
		draw_circle(c, 18.0, Style.EMBER if i < p.hp else Color(Style.PARCHMENT, 0.15))
	var z: Dictionary = Content.ZONES[min(sim.zone, Content.ZONES.size() - 1)]
	var where := "%s  ·  방 %d / %d" % [z.name, sim.node + 1, Sim.NODES]
	if sim.state == "fight" and sim.room_kind != "boss":
		where += "  ·  무리 %d / %d" % [sim.wave + 1, Sim.WAVES]
	_text(Vector2(720, 960), where, 36)
	_text(Vector2(720, 1010), "정수 %d   유물 %d   가장 큰 연쇄 ×%d" % [sim.essence, sim.relics.size(), sim.best_chain], 32, Style.LIME)
	if not sim.inventory.is_empty() and sim.state == "fight":
		_text(Vector2(720, 1056), "주머니에 조각 %d개 · Tab" % sim.inventory.size(), 30, Style.VIOLET.lightened(0.35))
	for b in 2:
		var n: int = sim.hands[b].slots.size()
		var cell := 64.0
		var x := 160.0 if b == 0 else 1760.0 - n * cell
		var plan: Dictionary = sim.plans[b]
		_text(Vector2(x, 890), "%s · %s" % ["왼손" if b == 0 else "오른손", sim.flask(b).name], 28, Color(Style.PARCHMENT, 0.7))
		for s in n:
			var rect := Rect2(x + s * cell, 905.0 - pulse[b] * 10.0, cell - 6.0, cell - 6.0)
			draw_rect(rect, Color(Style.NIGHT, 0.9))
			draw_rect(rect, Style.MOSS, false, 3.0)
			var id: String = sim.hands[b].slots[s]
			if id != "":
				_draw_piece(rect.get_center(), cell - 20.0, id, plan.dead.has(s))
		var width: float = n * cell - 6.0
		draw_rect(Rect2(x, 975, width, 14), Color(Style.PARCHMENT, 0.15))
		draw_rect(Rect2(x, 975, width * sim.mana[b] / sim.cap(b), 14), Style.VIOLET)
		if not plan.payloads.is_empty():
			var need: float = min(1.0, sim.cost(b) / sim.cap(b))
			draw_line(Vector2(x + width * need, 970), Vector2(x + width * need, 994), Style.LIME, 3.0)
			if sim.too_heavy(b):
				_text(Vector2(x, 1024), "마나 통보다 무거워 못 던짐!", 26, Style.EMBER)
	if sim.state == "fight":
		for e in sim.enemies:
			if e.boss:
				draw_rect(Rect2(460, 60, 1000, 26), Style.NIGHT)
				draw_rect(Rect2(460, 60, 1000.0 * max(0.0, e.hp) / e.max_hp, 26), Style.EMBER)
				draw_rect(Rect2(460, 60, 1000, 26), Style.PARCHMENT, false, 3.0)
				_center_text(Vector2(960, 110), Content.BOSSES[e.kind].name, 32)
		if sim.dusk() > 1.0:
			_center_text(Vector2(960, 150), "어둠이 내렸다 — %d초마다 체력이 깎인다. 서둘러라!" % Sim.DUSK_HURT, 32, Style.EMBER)
		elif sim.room_t > sim.dusk_at() - 10.0:
			_center_text(Vector2(960, 150), "곧 어둠이 내린다 (%d초)" % ceil(sim.dusk_at() - sim.room_t), 30, Color(Style.EMBER, 0.8))
		if not bench:
			_text(Vector2(160, 1056), "WASD 이동 · 스페이스 대시 · Tab 작업대", 26, Color(Style.PARCHMENT, 0.6))

func _draw_flask_info(pos: Vector2, type: String, width: float) -> void:
	var f: Dictionary = Content.FLASKS[type]
	_text(pos, f.name, 40)
	_text(pos + Vector2(0, 46), "%d칸 · 마나 통 %d" % [f.slots, f.mana], 28, Color(Style.PARCHMENT, 0.8))
	_text(pos + Vector2(0, 82), "회복 초당 %d · 간격 %.1f초" % [f.regen, f.cd], 28, Color(Style.PARCHMENT, 0.8))
	_wrap(pos + Vector2(0, 124), f.desc, width, 28, Style.LIME)

func _draw_reward() -> void:
	draw_rect(Rect2(0, 0, 1920, 1080), Color(Style.NIGHT, 0.9))
	var kind: String = sim.reward.kind
	_center_text(Vector2(960, 130), "방을 깼다 — %s" % {"piece": "조각 하나를 고르세요", "relic": "유물 하나를 고르세요", "flask": "병을 바꿀 수 있습니다"}[kind], 60)
	_center_text(Vector2(960, 200), "정수 %d" % sim.essence, 36, Style.LIME)
	var opts: Array = sim.reward.options
	var owned: Array = sim.owned_pieces().map(func(id): return Pieces.base(id))
	for i in opts.size():
		var rect := _card_rect(i, opts.size())
		var hot := rect.has_point(_mouse())
		draw_rect(rect, Style.MOSS.darkened(0.35 if hot else 0.6))
		draw_rect(rect, Style.LIME if hot else Style.MOSS, false, 6.0)
		var at := rect.position + Vector2(36, 0)
		match kind:
			"piece":
				var d: Dictionary = Pieces.DATA[opts[i]]
				_draw_piece(Vector2(rect.get_center().x, rect.position.y + 110.0), 130.0, opts[i])
				_text(at + Vector2(0, 240), d.name, 44)
				_text(at + Vector2(0, 284), "%s · 마나 %d" % [["재료", "손질", "마개"][d.kind], d.mana], 28, Style.VIOLET.lightened(0.35))
				_wrap(at + Vector2(0, 330), d.desc, rect.size.x - 72.0, 30)
				if owned.has(opts[i]):
					_text(at + Vector2(0, 446), "이미 있음 → 겹치면 단계가 오름", 28, Style.LIME)
			"relic":
				var r: Dictionary = Content.RELICS[opts[i]]
				draw_circle(Vector2(rect.get_center().x, rect.position.y + 110.0), 56.0, Color("#F2D94B"))
				draw_arc(Vector2(rect.get_center().x, rect.position.y + 110.0), 56.0, 0, TAU, 32, Style.NIGHT, 5.0)
				_text(at + Vector2(0, 240), r.name, 44)
				_wrap(at + Vector2(0, 300), r.desc, rect.size.x - 72.0, 32)
			"flask":
				_draw_flask_info(at + Vector2(0, 80), opts[i], rect.size.x - 72.0)
				for h in 2:
					_button(_hand_button(rect, h), "%s(%s)과 바꾸기" % ["왼손" if h == 0 else "오른손", sim.flask(h).name], true, 22)
	_button(_skip_rect(), "받지 않기", true, 34)
	_button(_bench_rect(), "작업대 (Tab)", true, 34)

func _draw_map() -> void:
	draw_rect(Rect2(0, 0, 1920, 1080), Color(Style.NIGHT, 0.9))
	var z: Dictionary = Content.ZONES[sim.zone]
	_center_text(Vector2(960, 130), "%s  ·  방 %d / %d — 다음 문을 고르세요" % [z.name, sim.node + 1, Sim.NODES], 60)
	_center_text(Vector2(960, 200), "체력 %d / %d   정수 %d" % [sim.player.hp, sim.player.max_hp, sim.essence], 36, Style.LIME)
	var notes := {
		"fight": "무리 %d번" % Sim.WAVES,
		"elite": "정예가 섞여 온다. 더 세다",
		"shop": "정수로 조각·유물·병을 사고 병을 키운다",
		"rest": "체력 +3 또는 최대 체력 +1",
		"boss": "%s. 이기면 체력 +3" % Content.BOSSES[z.boss].name,
	}
	for i in sim.doors.size():
		var d: Dictionary = sim.doors[i]
		var rect := _card_rect(i, sim.doors.size())
		var hot := rect.has_point(_mouse())
		var color: Color = {"fight": Style.MOSS, "elite": Style.LIME, "shop": Color("#F2D94B"), "rest": Color("#7FC8E8"), "boss": Style.EMBER}[d.kind]
		draw_rect(rect, Style.MOSS.darkened(0.35 if hot else 0.6))
		draw_rect(rect, color if not hot else Style.PARCHMENT, false, 8.0)
		draw_rect(Rect2(rect.position.x + 170.0, rect.position.y + 50.0, 160.0, 190.0), color.darkened(0.3))
		draw_circle(rect.position + Vector2(250, 50), 80.0, color.darkened(0.3))
		_center_text(Vector2(rect.get_center().x, rect.position.y + 300.0), Content.DOORS[d.kind], 56)
		_center_text(Vector2(rect.get_center().x, rect.position.y + 360.0), notes[d.kind], 28, Color(Style.PARCHMENT, 0.8))
		var rw: String = d.get("reward", "")
		if rw != "":
			_center_text(Vector2(rect.get_center().x, rect.position.y + 420.0), "보상: %s" % Content.REWARDS[rw], 34, Style.LIME)
	_button(_map_bench_rect(), "작업대 (Tab)", true, 34)

func _draw_rest() -> void:
	draw_rect(Rect2(0, 0, 1920, 1080), Color(Style.NIGHT, 0.9))
	_center_text(Vector2(960, 130), "맑은 샘 — 하나를 고르세요", 60)
	_center_text(Vector2(960, 200), "체력 %d / %d" % [sim.player.hp, sim.player.max_hp], 36, Style.LIME)
	for i in 2:
		var rect := _card_rect(i, 2)
		var hot := rect.has_point(_mouse())
		draw_rect(rect, Style.MOSS.darkened(0.35 if hot else 0.6))
		draw_rect(rect, Style.LIME if hot else Color("#7FC8E8"), false, 8.0)
		_center_text(rect.get_center() - Vector2(0, 40), ["체력 +3", "최대 체력 +1"][i], 64)
		_center_text(rect.get_center() + Vector2(0, 50), ["지금 다친 만큼 낫는다", "남은 판 내내 더 버틴다"][i], 30, Color(Style.PARCHMENT, 0.8))

func _draw_bench() -> void:
	var shopping: bool = sim.state == "shop"
	draw_rect(Rect2(0, 0, 1920, 1080), Color(Style.NIGHT, 0.94))
	_text(Vector2(90, 100), "떠돌이 상인 — 정수로 사고, 병을 키우세요" if shopping else "병에 조각을 끌어다 꽂으세요", 56)
	_text(Vector2(90, 150), "둥근 = 재료   세모 = 오른쪽 재료를 바꿈   네모 = 오른쪽 전부를 나중에 터뜨림   같은 조각끼리 겹치면 단계가 오름", 28, Color(Style.PARCHMENT, 0.75))
	_text(Vector2(1560, 100), "정수 %d" % sim.essence, 52, Style.LIME)
	var hover := ""
	# 유물
	var rx := 90.0
	for r in sim.relics:
		var label: String = Content.RELICS[r].name
		var w: float = FONT.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 28.0
		var chip := Rect2(rx, 162.0, w, 38.0)
		draw_rect(chip, Color("#F2D94B").darkened(0.55 if not chip.has_point(_mouse()) else 0.3))
		draw_rect(chip, Color("#F2D94B"), false, 2.0)
		_text(chip.position + Vector2(14, 28), label, 24)
		if chip.has_point(_mouse()):
			hover = "유물 「%s」 — %s" % [label, Content.RELICS[r].desc]
		rx += w + 8.0
	for b in 2:
		var plan: Dictionary = sim.plans[b]
		var f: Dictionary = sim.flask(b)
		var x: float = BENCH_X[b]
		_text(Vector2(x, BENCH_Y - 52.0), "%s · %s" % ["왼손" if b == 0 else "오른손", f.name], 34, Style.VIOLET.lightened(0.3))
		_text(Vector2(x + 330.0, BENCH_Y - 52.0), f.desc, 26, Style.LIME)
		var heavy: bool = sim.too_heavy(b)
		var stat := "마나 %d / 통 %d  ·  회복 초당 %d  ·  %.1f초마다 던짐" % [sim.cost(b), sim.cap(b), sim.regen(b), sim.interval(b)]
		if heavy:
			stat = "마나 %d / 통 %d  ·  통보다 무거워 던질 수 없음!" % [sim.cost(b), sim.cap(b)]
		_text(Vector2(x, BENCH_Y - 14.0), stat, 28, Style.EMBER if heavy or sim.interval(b) > 3.0 else Style.PARCHMENT)
		for s in sim.hands[b].slots.size():
			var rect := _slot_rect(b, s)
			var over := rect.grow(4).has_point(_mouse())
			draw_rect(rect, Style.MOSS.darkened(0.6))
			draw_rect(rect, Style.LIME if over and not drag.is_empty() else Style.MOSS, false, 6.0 if over else 4.0)
			var id: String = sim.hands[b].slots[s]
			if id != "" and not _dragging(["slot", b, s]):
				_draw_piece(rect.get_center(), SLOT - 20.0, id, plan.dead.has(s))
				_draw_cost(rect, id, plan.dead.has(s))
				if over:
					hover = _piece_text(id)
		_wrap(Vector2(x, BENCH_Y + SLOT + 40.0), BottleParser.describe(plan), 860.0, 28, Style.LIME)
		if shopping:
			var full: bool = sim.hands[b].slot_up >= Content.EXTRA_SLOTS
			_button(_upgrade_rect(b, 0), "칸 다 늘림" if full else "칸 +1  ·  정수 %d" % sim.slot_price(b), not full and sim.essence >= sim.slot_price(b))
			_button(_upgrade_rect(b, 1), "마나 회복 +%d  ·  정수 %d" % [Sim.REGEN_STEP, sim.regen_price(b)], sim.essence >= sim.regen_price(b))
	if shopping:
		for i in sim.shop.size():
			var it: Dictionary = sim.shop[i]
			var rect := _shop_rect(i)
			var can: bool = not it.sold and sim.essence >= it.price
			var hot: bool = can and rect.has_point(_mouse()) and it.type != "flask"
			draw_rect(rect, Style.MOSS.darkened(0.3 if hot else 0.6))
			draw_rect(rect, Style.LIME if hot else Style.MOSS, false, 4.0)
			if it.sold:
				_center_text(rect.get_center(), "팔림", 36, Color(Style.PARCHMENT, 0.35))
				continue
			var at := rect.position
			match it.type:
				"heal":
					draw_circle(at + Vector2(56, 60), 34.0, Style.EMBER)
					_center_text(at + Vector2(56, 60), "+2", 30, Style.NIGHT)
					_text(at + Vector2(104, 56), "체력", 28)
				"piece":
					_draw_piece(at + Vector2(56, 60), 88.0, it.id)
					_text(at + Vector2(108, 56), "마나 %d" % Pieces.mana(it.id), 24, Color(Style.PARCHMENT, 0.7))
					if rect.has_point(_mouse()):
						hover = _piece_text(it.id)
				"relic":
					draw_circle(at + Vector2(40, 40), 26.0, Color("#F2D94B"))
					_wrap(at + Vector2(76, 36), Content.RELICS[it.id].name, 126.0, 24)
					if rect.has_point(_mouse()):
						hover = "유물 「%s」 — %s" % [Content.RELICS[it.id].name, Content.RELICS[it.id].desc]
				"flask":
					var fl: Dictionary = Content.FLASKS[it.id]
					_text(at + Vector2(14, 38), fl.name, 28)
					_text(at + Vector2(14, 70), "%d칸" % fl.slots, 22, Color(Style.PARCHMENT, 0.7))
					if rect.has_point(_mouse()):
						hover = "%s — %d칸, 마나 통 %d, 회복 초당 %d, 간격 %.1f초. %s" % [fl.name, fl.slots, fl.mana, fl.regen, fl.cd, fl.desc]
					for h in 2:
						_button(_hand_button(rect, h), "왼손과" if h == 0 else "오른손과", can, 22)
			_text(at + (Vector2(118, 72) if it.type == "flask" else Vector2(108, 104)), "정수 %d" % it.price, 26 if it.type == "flask" else 28, Style.LIME if can else Style.EMBER)
		_button(_shop_rect(sim.shop.size()), "다시 뽑기 · %d" % sim.reroll_price(), sim.essence >= sim.reroll_price())
	if sim.state == "prep":
		_text(Vector2(90, SHOP_Y + 20.0), "왼손 시작 병", 30, Color(Style.PARCHMENT, 0.75))
		var types: Array = ["round"] + Meta.UNLOCKS.keys()
		for i in types.size():
			var rect := _start_rect(i)
			var open: bool = meta.unlocked.has(types[i])
			var on: bool = sim.hands[0].type == types[i]
			var fl: Dictionary = Content.FLASKS[types[i]]
			draw_rect(rect, Style.MOSS.darkened(0.3 if on else 0.6))
			draw_rect(rect, Style.LIME if on else (Style.MOSS if open else Style.MOSS.darkened(0.4)), false, 6.0 if on else 3.0)
			_text(rect.position + Vector2(16, 42), fl.name, 30, Style.PARCHMENT if open else Color(Style.PARCHMENT, 0.4))
			if open:
				_text(rect.position + Vector2(16, 76), "%d칸 · 통 %d · %.1f초" % [fl.slots, fl.mana, fl.cd], 22, Color(Style.PARCHMENT, 0.7))
				if rect.has_point(_mouse()):
					hover = "%s — %d칸, 마나 통 %d, 회복 초당 %d, 간격 %.1f초. %s" % [fl.name, fl.slots, fl.mana, fl.regen, fl.cd, fl.desc]
			else:
				_text(rect.position + Vector2(16, 76), "잠김", 22, Style.EMBER)
				_text(rect.position + Vector2(16, 104), Meta.UNLOCKS[types[i]], 22, Color(Style.PARCHMENT, 0.6))
	_text(Vector2(90, TRAY_Y - 18.0), "주머니", 30, Color(Style.PARCHMENT, 0.75))
	draw_rect(Rect2(76, TRAY_Y - 8.0, 1768, TRAY + 16.0), Color(Style.MOSS, 0.25))
	for i in sim.inventory.size():
		var rect := _tray_rect(i)
		if not _dragging(["inv", i]):
			_draw_piece(rect.get_center(), TRAY - 12.0, sim.inventory[i])
			_draw_cost(rect, sim.inventory[i], false)
			if rect.has_point(_mouse()):
				hover = _piece_text(sim.inventory[i])
	if not drag.is_empty():
		hover = _piece_text(drag.id)
		_draw_piece(_mouse(), SLOT - 20.0, drag.id)
	if hover != "":
		_wrap(Vector2(90, 960), hover, 1360.0, 32)
	else:
		_wrap(Vector2(90, 960), "병마다 마나가 차면 스스로 던져집니다. 많이 꽂을수록 세지만 드물게 던지고, 마나 통을 넘기면 아예 못 던집니다.", 1360.0, 28, Color(Style.PARCHMENT, 0.7))
	_big_button(_close_rect(), {"fight": "돌아가기", "shop": "가게 나가기", "prep": "싸우러 가기"}.get(sim.state, "닫기"))
	if sim.state == "fight":
		_text(Vector2(1500, 150), "시간이 느리게 흐르는 중", 28, Style.EMBER)

func _piece_text(id: String) -> String:
	var extra := Pieces.level_text(id)
	return "%s — %s (마나 %d%s)" % [Pieces.label(id), Pieces.info(id).desc, Pieces.mana(id), "" if extra == "" else ", " + extra]

func _draw_cost(rect: Rect2, id: String, dead: bool) -> void:
	var c := rect.position + Vector2(rect.size.x - 16.0, 16.0)
	draw_circle(c, 16.0, Style.NIGHT)
	_center_text(c, "0" if dead else str(Pieces.mana(id)), 18, Style.VIOLET.lightened(0.4))

func _draw_end(title: String, color: Color) -> void:
	draw_rect(Rect2(0, 0, 1920, 1080), Color(Style.NIGHT, 0.88))
	_center_text(Vector2(960, 260), title, 96, color)
	_center_text(Vector2(960, 450), "%d" % sim.score(), 160, Style.LIME)
	var z: Dictionary = Content.ZONES[min(sim.zone, Content.ZONES.size() - 1)]
	_center_text(Vector2(960, 590), "%s 방 %d · 쓰러뜨린 적 %d · 가장 큰 연쇄 ×%d · %d분 %d초" % [z.name, sim.node + 1, sim.kills, sim.best_chain, int(sim.tick * Sim.TICK) / 60, int(sim.tick * Sim.TICK) % 60], 40)
	for b in 2:
		_center_text(Vector2(960, 670 + b * 50), "%s: %s" % [sim.flask(b).name, BottleParser.describe(sim.plans[b])], 30, Color(Style.PARCHMENT, 0.8))
	_center_text(Vector2(960, 780), "최고 점수 %d  ·  %d판 중 %d번 지나옴" % [meta.best, meta.runs, meta.wins], 32, Color(Style.PARCHMENT, 0.7))
	if not fresh.is_empty():
		_center_text(Vector2(960, 840), "새 시작 병이 열렸다: %s" % ", ".join(fresh.map(func(id): return Content.FLASKS[id].name)), 40, Style.LIME)
	_center_text(Vector2(960, 930), "R 키로 다시 하기", 56, Style.VIOLET.lightened(0.3))
