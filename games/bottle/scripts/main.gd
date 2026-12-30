extends Node2D
## 화면. 규칙은 Sim이 갖고, 여기서는 입력을 넘기고 그리기만 한다.

const FONT := preload("res://assets/fonts/Pretendard-Bold.otf")
const ORIGIN := Vector2(160, 40)
const SLOT := 100.0
const GAP := 8.0
const BENCH_X := [90.0, 990.0]
const BENCH_Y := 290.0
const SHOP_Y := 580.0
const TRAY_Y := 810.0
const TRAY := 96.0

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
const SFX := ["throw", "burst", "glass", "kill", "chain", "zap", "shatter", "hurt", "orb", "dash", "click", "place", "merge", "buy", "slam", "boss", "reward", "lose"]
var sounds := {}
var voices: Array = []
var voice_i := 0
var last_played := {}
var last_state := ""
var codex := false
var last_essence := 0
var arena_off := ORIGIN
var face := false
var walk := 0.0
var sparks: Array = []
var fast := false

func _ready() -> void:
	for n in SFX:
		sounds[n] = load("res://assets/sfx/%s.wav" % n)
	for i in 12:
		var pl := AudioStreamPlayer.new()
		add_child(pl)
		voices.append(pl)
	var music := AudioStreamPlayer.new()
	var track: AudioStreamOggVorbis = load("res://assets/sfx/music.ogg")
	track.loop = true
	music.stream = track
	music.volume_db = -14.0
	add_child(music)
	music.play()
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
	for sp in sparks:
		sp.age += delta
		sp.pos += sp.vel * delta
		sp.vel *= 0.9
	sparks = sparks.filter(func(sp): return sp.age < sp.life)
	if sim.state == "fight" and not bench:
		var mv: Vector2 = _input_now().get("move", Vector2.ZERO)
		if mv.x != 0.0:
			face = mv.x < 0.0
		walk = walk + delta if mv != Vector2.ZERO else 0.0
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
	if bench or codex:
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
			KEY_C:
				codex = not codex
				_play("click")
			KEY_ESCAPE:
				codex = false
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
	_play("click")
	if codex:
		codex = false
		return
	if _codex_rect().has_point(pos) and (bench or sim.state == "map"):
		codex = true
		return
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
	if not drag.is_empty():
		_play("place")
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

func _codex_rect() -> Rect2:
	return Rect2(1640.0, 24.0, 240.0, 64.0)

## 첫 판에만 뜨는 한 줄 안내.
func _hint() -> String:
	if meta.runs > 0 or auto:
		return ""
	match sim.state:
		"prep":
			return "주머니의 조각을 병 칸으로 끌어다 꽂고 「싸우러 가기」를 누르세요"
		"fight":
			if sim.zone == 0 and sim.node == 0:
				if not sim.herbs.is_empty():
					return "빛나는 풀을 밟으면 10초 동안 병이 훨씬 세집니다"
				if sim.wave == 0:
					return "WASD로 움직이고 스페이스로 피하세요. 병은 스스로 던져집니다"
				if not sim.inventory.is_empty():
					return "주머니에 조각이 있습니다. Tab으로 작업대를 열어 꽂으세요"
			elif sim.room_t > 50.0 and sim.room_kind != "boss":
				return "오래 끌면 어둠이 내려 체력이 깎입니다"
		"reward":
			return "고른 조각은 주머니로 갑니다. 작업대에서 병에 꽂아야 쓰입니다"
		"map":
			return "문마다 방 종류와 보상이 다릅니다. 지금 병에 필요한 것을 고르세요"
		"shop":
			return "같은 조각 둘을 겹치면 Ⅱ단계가 됩니다. 칸을 늘리면 마나도 더 듭니다"
	return ""

func _draw_hint() -> void:
	var text := _hint()
	if text == "":
		return
	var rect := Rect2(960.0 - 560.0, 100.0, 1120.0, 64.0)
	draw_rect(rect, Color("#14100F", 0.88))
	draw_rect(rect, Style.LIME, false, 3.0)
	_center_text(rect.get_center(), text, 28, Style.LIME.lightened(0.3))

func _draw_codex() -> void:
	draw_rect(Rect2(0, 0, 1920, 1080), Color("#0E1210", 0.97))
	var seen: Array = meta.seen + Meta.found(sim)
	var groups := [
		["조각", Pieces.DATA.keys()],
		["병", Content.FLASKS.keys().map(func(k): return "f_" + k)],
		["유물", Content.RELICS.keys()],
		["숲의 것들", Content.KINDS.keys() + Content.BOSSES.keys()],
	]
	var total := 0
	var got := 0
	var y := 150.0
	for g in groups:
		_text(Vector2(100, y), g[0], 30, Style.VIOLET.lightened(0.3))
		var i := 0
		for id in g[1]:
			var c := Vector2(260.0 + (i % 14) * 114.0, y + 30.0 + (i / 14) * 124.0)
			var known: bool = seen.has(id)
			total += 1
			got += int(known)
			draw_rect(Rect2(c - Vector2(52, 50), Vector2(104, 114)), Color("#1F1E26"))
			draw_rect(Rect2(c - Vector2(52, 50), Vector2(104, 114)), Style.MOSS if known else Color("#2A2A30"), false, 3.0)
			var label := "?"
			var tint := Color.WHITE if known else Color(0, 0, 0, 0.75)
			if Pieces.DATA.has(id):
				if known:
					_draw_piece(c, 76.0, id)
				else:
					_icon(id if Pieces.DATA[id].kind == Pieces.ING else ("tag" if Pieces.DATA[id].kind == Pieces.MOD else "cork"), c - Vector2(0, 0), 70.0, tint)
				label = ""
			elif Content.RELICS.has(id):
				_icon("relic", c - Vector2(0, 10), 60.0, tint)
				label = Content.RELICS[id].name
			elif id.begins_with("f_"):
				_icon(id, c - Vector2(0, 10), 66.0, tint)
				label = Content.FLASKS[id.substr(2)].name
			else:
				_icon(id, c - Vector2(0, 10), 72.0, tint)
				label = (Content.KINDS[id] if Content.KINDS.has(id) else Content.BOSSES[id]).name
			if label != "":
				_center_text(c + Vector2(0, 48), label if known else "?", 18, Style.PARCHMENT if known else Color(Style.PARCHMENT, 0.4))
			i += 1
		y += 34.0 + ceil(g[1].size() / 14.0) * 124.0
	_text(Vector2(100, 90), "도감  %d / %d" % [got, total], 52)
	_text(Vector2(1300, 90), "아무 곳이나 누르면 닫힙니다 (C)", 26, Color(Style.PARCHMENT, 0.6))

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
				_puff(f.pos, Color(Pieces.DATA[f.ing].color).lightened(0.3), 10, f.r * 2.4)
				_play("glass", 1.0, -8.0)
				_play("zap" if f.ing == "bolt" else "burst", {"frost": 1.5, "poison": 0.8, "thorn": 1.25, "glue": 0.65}.get(f.ing, 1.0), -4.0)
				hitstop = max(hitstop, 0.02)
			"arc", "hop", "mend":
				effects.append({"t": f.t, "from": f.from, "to": f.to, "age": 0.0, "life": 0.25})
			"kill":
				effects.append({"t": "kill", "pos": f.pos, "chain": f.chain, "r": f.r, "age": 0.0, "life": 0.9})
				_puff(f.pos, Style.PARCHMENT, 8 if not f.boss else 60, 260.0 if not f.boss else 700.0, 9.0)
				_play("kill", 1.0 + min(1.0, f.chain * 0.06))
				if f.chain >= 3:
					_play("chain", 1.0 + min(1.0, f.chain * 0.05), -4.0)
				if f.chain >= 3:
					shake = max(shake, 4.0 + f.chain * 2.0)
				if f.boss:
					shake = 30.0
					hitstop = 0.4
			"shatter":
				effects.append({"t": "shatter", "pos": f.pos, "age": 0.0, "life": 0.35})
				_puff(f.pos, Color(Pieces.DATA.frost.color).lightened(0.4), 14, 420.0, 8.0)
				_play("shatter")
			"fuse":
				effects.append({"t": "fuse", "pos": f.pos, "age": 0.0, "life": f.life})
			"slam":
				effects.append({"t": "burst", "pos": f.pos, "r": f.r, "color": Style.EMBER, "age": 0.0, "life": 0.5})
				shake = max(shake, 10.0)
				_play("slam")
			"hurt":
				shake = max(shake, 14.0)
				hitstop = max(hitstop, 0.08)
				effects.append({"t": "hurt", "age": 0.0, "life": 0.3})
				_play("hurt")
			"throw":
				pulse[f.bottle] = 1.0
				_play("throw", 1.0 + f.bottle * 0.15, -6.0)
			"herb":
				_play("merge", 1.3)
				_puff(f.pos, Style.LIME, 18, 420.0, 9.0)
				_say("생재료! %d초 동안 병이 세집니다" % int(Sim.HERB_TIME), 2.5)
			"orb":
				_play("orb", 1.0, -6.0)
			"dash":
				_play("dash")
				_puff(f.pos, Style.VIOLET.lightened(0.4), 8, 200.0)
			"merge":
				_play("merge")
			"clang":
				_play("click", 2.2)
			"boss":
				_say("%s 등장" % f.name, 3.0)
				_play("boss")
			"gold":
				_say("정수 주머니를 얻었습니다")
			"relic":
				_say("유물 「%s」 — %s" % [Content.RELICS[f.id].name, Content.RELICS[f.id].desc], 6.0)
	sim.fx.clear()
	if sim.state != last_state:
		match sim.state:
			"reward":
				_play("reward")
			"dead":
				_play("lose")
			"won":
				_play("reward", 0.8)
			"map", "shop", "rest":
				_play("click", 0.8)
		last_state = sim.state
	if sim.state == "shop" and sim.essence < last_essence:
		_play("buy")
	last_essence = sim.essence

# --- 그리기 ---

func _text(pos: Vector2, text: String, size: int, color: Color = Style.PARCHMENT, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	draw_string(FONT, pos, text, align, width, size, color)

func _center_text(center: Vector2, text: String, size: int, color: Color = Style.PARCHMENT) -> void:
	_text(Vector2(center.x - 600.0, center.y + size * 0.35), text, size, color, HORIZONTAL_ALIGNMENT_CENTER, 1200.0)

func _wrap(pos: Vector2, text: String, width: float, size: int, color: Color = Style.PARCHMENT) -> void:
	draw_multiline_string(FONT, pos, text, HORIZONTAL_ALIGNMENT_LEFT, width, size, 4, color)

## 발끝(foot)을 기준으로 그림을 세운다. size는 긴 변.
func _sprite(name: String, foot: Vector2, size: float, flip: bool = false, mod: Color = Color.WHITE, squash: float = 1.0) -> void:
	var d := Art.fit(name, size) * Vector2(1.0 / squash, squash)
	var pv: float = Art.PIVOT.get(name, 0.5)
	draw_texture_rect(Art.tex(name), Rect2(foot.x - d.x * (1.0 - pv if flip else pv), foot.y - d.y, d.x * (-1.0 if flip else 1.0), d.y), false, mod)

## 가운데(center)에 맞춰 그림을 놓는다.
func _icon(name: String, center: Vector2, size: float, mod: Color = Color.WHITE) -> void:
	var d := Art.fit(name, size)
	draw_texture_rect(Art.tex(name), Rect2(center - d / 2.0, d), false, mod)

func _shadow(pos: Vector2, w: float, alpha: float = 0.45) -> void:
	draw_set_transform(arena_off + pos, 0.0, Vector2(1.0, 0.38))
	draw_circle(Vector2.ZERO, w, Color(0, 0, 0, alpha))
	draw_set_transform(arena_off)

func _label(center: Vector2, text: String, size: int, color: Color = Style.PARCHMENT) -> void:
	var pos := Vector2(center.x - 300.0, center.y + size * 0.35)
	draw_string_outline(FONT, pos, text, HORIZONTAL_ALIGNMENT_CENTER, 600.0, size, 8, Color("#14100F"))
	draw_string(FONT, pos, text, HORIZONTAL_ALIGNMENT_CENTER, 600.0, size, color)

## 카드·칸 바탕: 그림자 + 어두운 판 + 테두리.
func _panel(rect: Rect2, edge: Color, hot: bool = false, width: float = 5.0) -> void:
	draw_rect(Rect2(rect.position + Vector2(0, 8), rect.size), Color(0, 0, 0, 0.45))
	draw_rect(rect, Color("#2B2A33") if hot else Color("#1F1E26"))
	draw_rect(Rect2(rect.position, Vector2(rect.size.x, rect.size.y * 0.45)), Color(1, 1, 1, 0.03))
	draw_rect(rect, edge, false, width)

func _play(name: String, pitch: float = 1.0, db: float = 0.0) -> void:
	# 같은 소리가 한 프레임에 여러 번 겹치지 않게 한다.
	if time - last_played.get(name, -1.0) < 0.05:
		return
	last_played[name] = time
	var pl: AudioStreamPlayer = voices[voice_i]
	voice_i = (voice_i + 1) % voices.size()
	pl.stream = sounds[name]
	pl.pitch_scale = pitch * randf_range(0.94, 1.06)
	pl.volume_db = db
	pl.play()

func _puff(pos: Vector2, color: Color, n: int, speed: float, size: float = 7.0) -> void:
	for i in n:
		var a := randf() * TAU
		sparks.append({"pos": pos, "vel": Vector2(cos(a), sin(a) * 0.7) * speed * randf_range(0.4, 1.0), "age": 0.0, "life": randf_range(0.3, 0.6), "color": color, "size": size * randf_range(0.6, 1.2)})

func _button(rect: Rect2, label: String, can: bool, size: int = 28) -> void:
	var hot := can and rect.has_point(_mouse())
	_panel(rect, Style.LIME if hot else (Style.MOSS if can else Style.MOSS.darkened(0.4)), hot, 4.0)
	_center_text(rect.get_center(), label, size, Style.PARCHMENT if can else Color(Style.PARCHMENT, 0.35))

func _big_button(rect: Rect2, label: String) -> void:
	var hot := rect.has_point(_mouse())
	draw_rect(Rect2(rect.position + Vector2(0, 8), rect.size), Color(0, 0, 0, 0.5))
	draw_rect(rect, Style.VIOLET.lightened(0.15) if hot else Style.VIOLET)
	draw_rect(Rect2(rect.position, Vector2(rect.size.x, rect.size.y * 0.5)), Color(1, 1, 1, 0.08))
	draw_rect(rect, Color("#14100F"), false, 6.0)
	_center_text(rect.get_center(), label, 40, Style.NIGHT)

func _draw() -> void:
	var off := ORIGIN + Vector2(randf_range(-shake, shake), randf_range(-shake, shake))
	arena_off = off
	draw_rect(Rect2(0, 0, 1920, 1080), Color("#0E1210"))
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
	if not codex and not ["dead", "won"].has(sim.state):
		_draw_hint()
		if bench or sim.state == "map":
			_button(_codex_rect(), "도감 (C)", true, 26)
	if codex:
		_draw_codex()
	if auto or fast:
		_text(Vector2(20, 30), "디버그:%s%s" % [" 자동(F9)" if auto else "", " 3배속(F10)" if fast else ""], 22, Style.EMBER)
	if notice_t > 0.0 and sim.state != "dead" and sim.state != "won" and not bench:
		_center_text(Vector2(960, 800.0 if sim.state == "fight" else 248.0), notice, 30, Color(Style.LIME, min(1.0, notice_t)))

func _draw_arena() -> void:
	var rect := Rect2(Vector2.ZERO, Sim.ARENA)
	var dusk: float = (sim.dusk() - 1.0) / 2.0 if sim.state == "fight" else 0.0
	draw_texture_rect(Art.BG[min(sim.zone, Art.BG.size() - 1)], rect, false)
	if dusk > 0.0:
		draw_rect(rect, Color("#3A0E1E", min(0.55, dusk * 1.4)))
	draw_rect(rect.grow(6.0), Color("#14100F"), false, 12.0)
	var p: Dictionary = sim.player
	for h in sim.hazards:
		var k: float = 1.0 - h.t / h.dur
		draw_circle(h.pos, h.r, Color(Style.EMBER, 0.12 + 0.2 * k))
		draw_circle(h.pos, h.r * k, Color(Style.EMBER, 0.3))
		draw_arc(h.pos, h.r, 0, TAU, 48, Style.EMBER, 5.0)
	for h in sim.herbs:
		var glow: float = 0.5 + 0.5 * sin(time * 5.0)
		draw_circle(h.pos, 46.0 + glow * 10.0, Color(Style.LIME, 0.12 + glow * 0.12))
		_icon("herb", h.pos + Vector2(0, -6.0 - glow * 4.0), 74.0)
	if sim.herb_t > 0.0:
		draw_arc(sim.player.pos + Vector2(0, 20), 46.0, -PI / 2.0, -PI / 2.0 + TAU * sim.herb_t / Sim.HERB_TIME, 40, Style.LIME, 6.0)
	for o in sim.orbs:
		_icon("essence", o.pos + Vector2(0, sin(time * 6.0 + o.pos.x) * 4.0), 26.0 + min(14.0, o.worth * 2.0), Color(1, 1, 1, min(1.0, o.life)))
	for e in effects:
		var k: float = e.age / e.life
		match e.t:
			"burst":
				draw_circle(e.pos, e.r * (0.6 + 0.4 * ease(k, 0.3)), Color(e.color, 0.45 * (1.0 - k)))
				draw_arc(e.pos, e.r * (0.6 + 0.4 * ease(k, 0.3)), 0, TAU, 48, Color(e.color, 1.0 - k), 6.0)
			"fuse":
				draw_arc(e.pos, 26.0, -PI / 2, -PI / 2 + TAU * (1.0 - k), 32, Style.VIOLET.lightened(0.3), 6.0)
				draw_circle(e.pos, 8.0, Style.VIOLET.lightened(0.3))
	var order: Array = sim.enemies.duplicate()
	order.sort_custom(func(a, b): return a.pos.y < b.pos.y)
	for e in order:
		_draw_enemy(e)
	for sp in sparks:
		var k: float = sp.age / sp.life
		draw_circle(sp.pos, sp.size * (1.0 - k * 0.6), Color(sp.color, 1.0 - k))
	for s in sim.shots:
		draw_circle(s.pos, 12.0, Style.EMBER)
		draw_circle(s.pos, 6.0, Style.PARCHMENT)
	for f in sim.thrown:
		if f.t < 0.0:
			continue
		var k: float = f.t / f.dur
		var ground: Vector2 = f.from.lerp(f.to, k)
		var height: float = sin(k * PI) * (80.0 + f.from.distance_to(f.to) * 0.25)
		_shadow(f.to, 22.0 * k + 6.0)
		var color := Color(Pieces.DATA[f.plan.payloads[0].ing].color)
		var name: String = "f_" + sim.hands[f.ctx.get("bottle", 0)].type
		draw_set_transform(arena_off + ground - Vector2(0, height), k * 12.0)
		_icon(name, Vector2.ZERO, 54.0, color.lightened(0.45))
		draw_set_transform(arena_off)
	# 마녀
	var blink: bool = p.inv > 0.0 and int(time * 20.0) % 2 == 0
	_shadow(p.pos + Vector2(0, 24), 30.0)
	if p.dash_t > 0.0:
		for i in 3:
			_sprite("witch", p.pos + Vector2(0, 28) - p.dash_dir * 34.0 * (i + 1), 104.0, face, Color(Style.VIOLET.lightened(0.4), 0.3 - i * 0.08))
	_sprite("witch", p.pos + Vector2(0, 28 - absf(sin(walk * 11.0)) * 5.0), 104.0, face, Color(1, 1, 1, 0.35 if blink else 1.0), 1.0 + sin(walk * 11.0) * 0.03)
	if p.dash_cd > 0.0:
		draw_arc(p.pos + Vector2(0, 24), 36.0, -PI / 2, -PI / 2 + TAU * (1.0 - p.dash_cd / 0.8), 24, Color(Style.PARCHMENT, 0.5), 3.0)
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
	var mod := Color.WHITE
	if e.poison_t > 0.0:
		mod = Color(0.82, 0.72, 1.0)
	if e.vuln_t > 0.0:
		mod = mod * Color(1.0, 0.8, 0.9)
	if e.frozen_t > 0.0:
		mod = Color(0.45, 0.8, 1.25)
	elif e.chill_t > 0.0:
		mod = mod * Color(0.7, 0.9, 1.15)
	if e.flash > 0.0:
		mod = Color(6, 6, 6)
	var size: float = r * Art.SCALE.get(e.kind, 3.0)
	var fly: float = (r * 1.2 + sin(time * 9.0 + e.id) * 6.0) if e.kind == "bat" else 0.0
	var foot := pos + Vector2(0, r * 0.95 - fly)
	_shadow(pos + Vector2(0, r * 0.85), r * (0.7 if fly > 0.0 else 1.05))
	if e.elite:
		draw_set_transform(arena_off + pos + Vector2(0, r * 0.85), 0.0, Vector2(1.0, 0.38))
		draw_arc(Vector2.ZERO, r * 1.35 + sin(time * 6.0) * 3.0, 0, TAU, 32, Style.LIME, 6.0)
		draw_set_transform(arena_off)
	if e.kind == "boar" and e.st == "windup":
		draw_line(pos, pos + e.dir * 430.0, Color(Style.EMBER, 0.6), 8.0)
	var still: bool = e.frozen_t > 0.0
	var hop: float = 0.0 if still or fly > 0.0 else absf(sin(time * (5.0 + e.speed / 30.0) + e.id * 1.7)) * r * 0.22
	var squash: float = 1.0 if still else 1.0 + sin(time * (5.0 + e.speed / 30.0) * 2.0 + e.id * 1.7) * 0.04
	if e.st == "windup":
		squash = 0.88
	_sprite(e.kind, foot - Vector2(0, hop), size, sim.player.pos.x < pos.x, mod, squash)
	if e.burn_t > 0.0:
		for i in 3:
			var a := time * 6.0 + i * 2.1
			draw_circle(pos + Vector2(cos(a) * r * 0.6, -r - 6.0 - absf(sin(a * 1.7)) * 10.0), 6.0, Style.EMBER)
	if e.hp < e.max_hp and not e.boss:
		draw_rect(Rect2(pos + Vector2(-r, -r - 16.0), Vector2(r * 2.0, 6.0)), Style.NIGHT)
		draw_rect(Rect2(pos + Vector2(-r, -r - 16.0), Vector2(r * 2.0 * e.hp / e.max_hp, 6.0)), Style.EMBER)

func _draw_piece(center: Vector2, size: float, id: String, dead: bool = false) -> void:
	var d: Dictionary = Pieces.info(id)
	var mod := Color(0.45, 0.45, 0.5) if dead else Color.WHITE
	var base := Pieces.base(id)
	match d.kind:
		Pieces.ING:
			_icon(base, center - Vector2(0, size * 0.08), size * 1.05, mod)
			_label(center + Vector2(0, size * 0.4), d.name, int(max(15.0, size * 0.2)), Color(d.color).lightened(0.55) if not dead else Color(0.7, 0.7, 0.7))
		Pieces.MOD:
			_icon("tag", center, size * 1.12, mod)
			_center_text(center - Vector2(size * 0.04, 0), d.name, int(max(14.0, size * 0.2)), Color("#2A1D14"))
		Pieces.CAP:
			_icon("cork", center, size * 1.08, mod)
			_label(center + Vector2(0, size * 0.14), d.name, int(max(14.0, size * 0.19)), Style.PARCHMENT)
	var lvl := Pieces.level(id)
	if lvl > 1:
		var c := center + Vector2(-size * 0.5 + 14.0, size * 0.5 - 12.0)
		draw_circle(c, 15.0, Style.LIME)
		draw_arc(c, 15.0, 0, TAU, 16, Style.NIGHT, 2.0)
		_center_text(c, ["", "Ⅱ", "Ⅲ"][lvl - 1], 20, Style.NIGHT)

func _draw_hud() -> void:
	var p: Dictionary = sim.player
	for i in p.max_hp:
		_icon("heart", Vector2(740.0 + i * 52.0, 890.0), 46.0, Color.WHITE if i < p.hp else Color(0.2, 0.2, 0.22, 0.8))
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
			draw_rect(rect, Color("#1F1E26"))
			draw_rect(rect, Color("#14100F"), false, 3.0)
			var id: String = sim.hands[b].slots[s]
			if id != "":
				_draw_piece(rect.get_center(), cell - 16.0, id, plan.dead.has(s))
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
				draw_rect(Rect2(460, 60, 1000, 30), Color("#14100F"))
				draw_rect(Rect2(460, 60, 1000.0 * max(0.0, e.hp) / e.max_hp, 30), Style.EMBER)
				draw_rect(Rect2(460, 60, 1000.0 * max(0.0, e.hp) / e.max_hp, 10), Color(1, 1, 1, 0.2))
				draw_rect(Rect2(460, 60, 1000, 30), Color("#14100F"), false, 5.0)
				_label(Vector2(960, 118), Content.BOSSES[e.kind].name, 34)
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
		_panel(rect, Style.LIME if hot else Style.MOSS, hot, 6.0)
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
				_icon("relic", Vector2(rect.get_center().x, rect.position.y + 116.0), 170.0)
				_text(at + Vector2(0, 240), r.name, 44)
				_wrap(at + Vector2(0, 300), r.desc, rect.size.x - 72.0, 32)
			"flask":
				_icon("f_" + opts[i], Vector2(rect.end.x - 110.0, rect.position.y + 130.0), 170.0)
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
		_panel(rect, color if not hot else Style.PARCHMENT, hot, 8.0)
		var pic: String = {"fight": "shroom", "elite": "beetle", "shop": "merchant", "rest": "fountain", "boss": z.boss}[d.kind]
		_icon("door", Vector2(rect.get_center().x - 90.0, rect.position.y + 135.0), 220.0, Color(1, 1, 1, 0.9))
		_icon(pic, Vector2(rect.get_center().x + 80.0, rect.position.y + 150.0), 190.0)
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
		_panel(rect, Style.LIME if hot else Color("#7FC8E8"), hot, 8.0)
		_icon(["fountain", "heart"][i], Vector2(rect.get_center().x, rect.position.y + 140.0), 200.0)
		_center_text(rect.get_center() + Vector2(0, 80), ["체력 +3", "최대 체력 +1"][i], 64)
		_center_text(rect.get_center() + Vector2(0, 160), ["지금 다친 만큼 낫는다", "남은 판 내내 더 버틴다"][i], 30, Color(Style.PARCHMENT, 0.8))

func _draw_bench() -> void:
	var shopping: bool = sim.state == "shop"
	draw_rect(Rect2(0, 0, 1920, 1080), Color("#0E1210", 0.93))
	if shopping:
		_icon("merchant", Vector2(1420, 96), 170.0)
	elif sim.state == "prep":
		_icon("witch", Vector2(1420, 96), 170.0)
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
		w += 34.0
		chip.size.x = w
		draw_rect(chip, Color("#F2D94B").darkened(0.6 if not chip.has_point(_mouse()) else 0.35))
		draw_rect(chip, Color("#F2D94B"), false, 2.0)
		_icon("relic", chip.position + Vector2(22, 19), 34.0)
		_text(chip.position + Vector2(46, 28), label, 24)
		if chip.has_point(_mouse()):
			hover = "유물 「%s」 — %s" % [label, Content.RELICS[r].desc]
		rx += w + 8.0
	for b in 2:
		var plan: Dictionary = sim.plans[b]
		var f: Dictionary = sim.flask(b)
		var x: float = BENCH_X[b]
		_icon("f_" + sim.hands[b].type, Vector2(x - 44.0, BENCH_Y - 30.0), 84.0)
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
			_panel(rect, Style.LIME if over and not drag.is_empty() else Style.MOSS, over, 6.0 if over else 4.0)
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
			_panel(rect, Style.LIME if hot else Style.MOSS, hot, 4.0)
			if it.sold:
				_center_text(rect.get_center(), "팔림", 36, Color(Style.PARCHMENT, 0.35))
				continue
			var at := rect.position
			match it.type:
				"heal":
					_icon("heart", at + Vector2(56, 60), 76.0)
					_label(at + Vector2(56, 60), "+2", 30)
					_text(at + Vector2(104, 56), "체력", 28)
				"piece":
					_draw_piece(at + Vector2(56, 60), 88.0, it.id)
					_text(at + Vector2(108, 56), "마나 %d" % Pieces.mana(it.id), 24, Color(Style.PARCHMENT, 0.7))
					if rect.has_point(_mouse()):
						hover = _piece_text(it.id)
				"relic":
					_icon("relic", at + Vector2(40, 44), 64.0)
					_wrap(at + Vector2(76, 36), Content.RELICS[it.id].name, 126.0, 24)
					if rect.has_point(_mouse()):
						hover = "유물 「%s」 — %s" % [Content.RELICS[it.id].name, Content.RELICS[it.id].desc]
				"flask":
					var fl: Dictionary = Content.FLASKS[it.id]
					_icon("f_" + it.id, at + Vector2(166, 50), 76.0)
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
			_panel(rect, Style.LIME if on else (Style.MOSS if open else Style.MOSS.darkened(0.4)), on, 6.0 if on else 3.0)
			_icon("f_" + types[i], Vector2(rect.end.x - 50.0, rect.get_center().y), 92.0, Color.WHITE if open else Color(0.25, 0.25, 0.28))
			_text(rect.position + Vector2(16, 42), fl.name, 30, Style.PARCHMENT if open else Color(Style.PARCHMENT, 0.4))
			if open:
				_text(rect.position + Vector2(16, 76), "%d칸 · 통 %d · %.1f초" % [fl.slots, fl.mana, fl.cd], 22, Color(Style.PARCHMENT, 0.7))
				if rect.has_point(_mouse()):
					hover = "%s — %d칸, 마나 통 %d, 회복 초당 %d, 간격 %.1f초. %s" % [fl.name, fl.slots, fl.mana, fl.regen, fl.cd, fl.desc]
			else:
				_text(rect.position + Vector2(16, 76), "잠김", 22, Style.EMBER)
				_text(rect.position + Vector2(16, 104), Meta.UNLOCKS[types[i]], 22, Color(Style.PARCHMENT, 0.6))
	_text(Vector2(90, TRAY_Y - 18.0), "주머니", 30, Color(Style.PARCHMENT, 0.75))
	draw_rect(Rect2(76, TRAY_Y - 8.0, 1768, TRAY + 16.0), Color("#1F1E26"))
	draw_rect(Rect2(76, TRAY_Y - 8.0, 1768, TRAY + 16.0), Color("#14100F"), false, 4.0)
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
	_icon("witch", Vector2(960, 130), 180.0, Color.WHITE if sim.state == "won" else Color(0.6, 0.6, 0.7))
	_center_text(Vector2(960, 290), title, 96, color)
	_center_text(Vector2(960, 450), "%d" % sim.score(), 160, Style.LIME)
	var z: Dictionary = Content.ZONES[min(sim.zone, Content.ZONES.size() - 1)]
	_center_text(Vector2(960, 590), "%s 방 %d · 쓰러뜨린 적 %d · 가장 큰 연쇄 ×%d · %d분 %d초" % [z.name, sim.node + 1, sim.kills, sim.best_chain, int(sim.tick * Sim.TICK) / 60, int(sim.tick * Sim.TICK) % 60], 40)
	for b in 2:
		_center_text(Vector2(960, 670 + b * 50), "%s: %s" % [sim.flask(b).name, BottleParser.describe(sim.plans[b])], 30, Color(Style.PARCHMENT, 0.8))
	_center_text(Vector2(960, 780), "최고 점수 %d  ·  %d판 중 %d번 지나옴" % [meta.best, meta.runs, meta.wins], 32, Color(Style.PARCHMENT, 0.7))
	if not fresh.is_empty():
		_center_text(Vector2(960, 840), "새 시작 병이 열렸다: %s" % ", ".join(fresh.map(func(id): return Content.FLASKS[id].name)), 40, Style.LIME)
	_center_text(Vector2(960, 930), "R 키로 다시 하기", 56, Style.VIOLET.lightened(0.3))
