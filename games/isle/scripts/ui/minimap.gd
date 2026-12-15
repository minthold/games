class_name Minimap
extends Control
## 섬 미니맵: 땅 색 위에 오염(보라), 정착지(빨강 = 약탈 차례, 노랑 = 건설 차례), 섬사람 마을(초록),
## 토템(하늘색), 보스(노란 고리), 정령(흰 점).

const BLIGHT := Color("#8A3FB0")
const PAD := 8.0

var sim: Sim
var _img: Image
var _tex: ImageTexture
var _blight_seen := -1
var _boss := PackedVector2Array()
var _elite := PackedVector2Array()
var _scan := 0.0
var _time := 0.0
var _frame: StyleBox
var _icons: Array[Icon] = []


func _init(sim_in: Sim, px: float) -> void:
	sim = sim_in
	custom_minimum_size = Vector2(px, px)
	size = Vector2(px, px)
	mouse_filter = Control.MOUSE_FILTER_PASS
	tooltip_text = "미니맵\n천막·마을·도시 아이콘: 빨강 = 다음 약탈 땅, 노랑 = 다음 건설 땅\n초록 점: 섬사람 마을 · 하늘색: 토템\n보라색 땅: 오염(진할수록 심함) · 노란 고리: 보스 · 금빛 점: 엘리트 · 금빛 상자: 보물상자"
	_frame = Style.frame(Color(Style.SEA.darkened(0.25), 0.84), Color(Style.GOLD, 0.9))
	_img = Image.create(Island.N, Island.N, false, Image.FORMAT_RGBA8)
	_tex = ImageTexture.create_from_image(_img)
	_paint()


func _paint() -> void:
	_img.fill(Color(0, 0, 0, 0))
	for c in sim.island.land_cells():
		var r := sim.island.region_at(Island.center_of(c))
		var col: Color = Island.LAND_COLORS[sim.island.region_land[r]] if r >= 0 else Island.LAND_COLORS[0]
		var b: int = sim.region_blight[r] if r >= 0 else 0
		if b > 0:
			col = col.lerp(BLIGHT, minf(0.45 + 0.18 * b, 0.95))
		_img.set_pixel(c.x, c.y, col)
	_tex.update(_img)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	_scan -= delta
	if _scan <= 0.0:
		_scan = 0.25
		var sum := 0
		for b in sim.region_blight:
			sum += b
		if sum != _blight_seen:
			_blight_seen = sum
			_paint()
		_boss.clear()
		_elite.clear()
		for i in sim.enemies.count:
			if sim.enemies.kind[i] == EnemySim.Kind.BOSS:
				_boss.append(sim.enemies.pos[i])
			elif sim.enemies.kind[i] == EnemySim.Kind.ELITE:
				_elite.append(sim.enemies.pos[i])
	_place_settlements()
	queue_redraw()


func _place_settlements() -> void:
	while _icons.size() < sim.settlements.size():
		var ic := Icon.make(&"tent", 18)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(ic)
		_icons.append(ic)
	var pulse := 0.6 + 0.4 * sin(_time * 8.0)
	for i in _icons.size():
		var ic := _icons[i]
		ic.visible = i < sim.settlements.size()
		if not ic.visible:
			continue
		var s: Dictionary = sim.settlements[i]
		var land: int = sim.island.region_land[s.region]
		ic.kind = WorldOverlay.STAGE_ICONS[s.stage]
		ic.color = Color(Style.EMBER, pulse) if land == sim.card_ravage else (Color("#F2C94C") if land == sim.card_build else Style.IVORY)
		var px := 16.0 + 4.0 * float(s.stage)
		ic.custom_minimum_size = Vector2(px, px)
		ic.size = ic.custom_minimum_size
		ic.position = _to_map(s.pos) - ic.size / 2.0
		ic.queue_redraw()


func _inner() -> Rect2:
	return Rect2(Vector2(PAD, PAD), size - Vector2(PAD, PAD) * 2.0)


func _to_map(p: Vector2) -> Vector2:
	var r := _inner()
	return r.position + (p + Vector2(Island.HALF, Island.HALF)) / (Island.HALF * 2.0) * r.size


func _draw() -> void:
	draw_style_box(_frame, Rect2(Vector2.ZERO, size))
	draw_texture_rect(_tex, _inner(), false)
	var dark := Color(Style.SEA, 0.9)
	for v in sim.villages:
		var vp := _to_map(v.pos)
		draw_circle(vp, 7.0, dark)
		draw_circle(vp, 5.0, Style.SPROUT if v.people > 0 else Color(Style.IVORY, 0.4))
	for t in sim.totems:
		var tp := _to_map(t)
		draw_colored_polygon(PackedVector2Array([tp + Vector2(0, -6), tp + Vector2(5, 0), tp + Vector2(0, 6), tp + Vector2(-5, 0)]), Style.SPIRIT)
	var pulse := 0.6 + 0.4 * sin(_time * 8.0)
	for c in sim.chests:
		var cp := _to_map(c.pos)
		draw_rect(Rect2(cp - Vector2(6, 5), Vector2(12, 10)), Color("#F2C94C"))
	for s: Dictionary in sim.sites:
		var sp := _to_map(s.pos)
		var sc: Color = {&"altar": Color("#F2C94C"), &"curse": Color("#B05CFF"), &"rescue": Color("#7FD38A")}[s.kind]
		draw_colored_polygon(PackedVector2Array([sp + Vector2(0, -8), sp + Vector2(7, 0), sp + Vector2(0, 8), sp + Vector2(-7, 0)]), sc)
		draw_polyline(PackedVector2Array([sp + Vector2(0, -8), sp + Vector2(7, 0), sp + Vector2(0, 8), sp + Vector2(-7, 0), sp + Vector2(0, -8)]), Style.SEA, 2.0)
	for el in _elite:
		draw_circle(_to_map(el), 6.0, Color("#F2C94C"))
		draw_arc(_to_map(el), 6.0, 0, TAU, 12, Style.SEA, 2.0, true)
	for b in _boss:
		var bp := _to_map(b)
		draw_arc(bp, 11.0 + 3.0 * pulse, 0, TAU, 24, Color("#F2C94C"), 3.0, true)
		draw_circle(bp, 6.0, Color("#F2C94C"))
	var me := _to_map(sim.pos)
	draw_circle(me, 8.0, dark)
	draw_circle(me, 6.0, Color.WHITE)
	draw_arc(me, 8.0, 0, TAU, 20, sim.spirit.color, 2.0, true)
