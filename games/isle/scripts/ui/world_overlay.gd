class_name WorldOverlay
extends Control
## 3D 위에 2D로 겹쳐 그리는 것: 정착지 체력 막대, 약탈 경고, 화면 밖 정착지 화살표, 피해 숫자.

const BAR_W: Array[float] = [72.0, 104.0, 140.0]
const BAR_Y: Array[float] = [2.2, 2.6, 4.2]
const EDGE := 64.0
const STAGE_ICONS: Array[StringName] = [&"tent", &"village", &"city"]

var sim: Sim
var camera: Camera3D
var _last_hp := {}
var _tick := 0.0
var _numbers: Array[Dictionary] = []
var _time := 0.0
var _arrows: Array[Dictionary] = []
var _huts: Array[Dictionary] = []
var _icons: Array[Icon] = []
var _pulses: Array[Dictionary] = []
var _threat: Array[int] = []


func _init(sim_in: Sim, camera_in: Camera3D) -> void:
	sim = sim_in
	camera = camera_in
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func number(at: Vector3, text: String, color: Color, size := 44) -> void:
	if _numbers.size() > 40:
		_numbers.pop_front()
	_numbers.append({at = at, text = text, color = color, age = 0.0, size = size})


## 땅 위로 퍼지는 고리(오염 등)
func pulse(at: Vector2, color: Color) -> void:
	_pulses.append({at = at, color = color, age = 0.0})


func _process(delta: float) -> void:
	_time += delta
	_tick += delta
	for p in _pulses:
		p.age += delta
	_pulses = _pulses.filter(func(p: Dictionary) -> bool: return p.age < 1.6)
	if _tick >= 0.3:
		_tick = 0.0
		_threat = sim.threatened_villages()
		var seen := {}
		for s in sim.settlements:
			seen[s.id] = true
			var last: float = _last_hp.get(s.id, s.hp)
			if last - s.hp >= 1.0:
				number(Vector3(s.pos.x, BAR_Y[s.stage] + 0.6, s.pos.y), str(int(last - s.hp)), Color("#FFD27A"))
			_last_hp[s.id] = s.hp
		for id in _last_hp.keys():
			if not seen.has(id):
				_last_hp.erase(id)
	var i := 0
	while i < _numbers.size():
		_numbers[i].age += delta
		if _numbers[i].age > 0.8:
			_numbers.remove_at(i)
		else:
			i += 1
	_place_icons()
	queue_redraw()


## 화면 밖 정착지 화살표 속 단계 아이콘, 섬사람 마을 아이콘. _draw에서 모은 자리에 놓는다.
func _place_icons() -> void:
	var need := _arrows.size() + _huts.size()
	while _icons.size() < need:
		var ic := Icon.make(&"tent", 32)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(ic)
		_icons.append(ic)
	var marks: Array[Dictionary] = _arrows + _huts
	for i in _icons.size():
		var ic := _icons[i]
		ic.visible = i < need
		if not ic.visible:
			continue
		var m: Dictionary = marks[i]
		ic.kind = m.kind
		ic.color = m.color
		ic.custom_minimum_size = Vector2(m.size, m.size)
		ic.size = ic.custom_minimum_size
		ic.position = m.at - ic.size / 2.0
		ic.queue_redraw()


func _ground_circle(at: Vector2, r: float, color: Color, width := 0.0) -> void:
	var pts := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		var w := Vector3(at.x + cos(a) * r, 0.1, at.y + sin(a) * r)
		if camera.is_position_behind(w):
			return
		pts.append(camera.unproject_position(w))
	if width > 0.0:
		pts.append(pts[0])
		draw_polyline(pts, color, width, true)
	else:
		draw_colored_polygon(pts, color)


const SITE_COLORS := {&"altar": Color("#F2C94C"), &"curse": Color("#B05CFF"), &"rescue": Color("#7FD38A")}
const SITE_ICONS := {&"altar": &"relic", &"curse": &"chest", &"rescue": &"villager"}
const HAZARD_COLORS := {&"arrow": Color("#F2E3A0"), &"bomb": Color("#FF9A3A"), &"ring": Color("#D59BFF")}


## 보스·엘리트: 발밑 고리, 머리 위 왕관과 체력 막대. 보스가 화면 밖이면 금빛 화살표.
func _draw_big(rect: Rect2, center: Vector2) -> void:
	for h in sim.hazards:
		var k := 1.0 - clampf(h.left / h.get("full", Sim.SLAM_DELAY), 0.0, 1.0)
		var hc: Color = HAZARD_COLORS.get(h.get("kind", &"slam"), Style.EMBER)
		_ground_circle(h.at, h.r, Color(hc, 0.15 + 0.35 * k))
		_ground_circle(h.at, h.r * k, Color(hc, 0.45))
		_ground_circle(h.at, h.r, Color(hc, 0.9), 4.0)
	for s: Dictionary in sim.sites:
		var sc: Color = SITE_COLORS[s.kind]
		var sw := Vector3(s.pos.x, 3.4, s.pos.y)
		if camera.is_position_behind(sw):
			continue
		var ssp := camera.unproject_position(sw)
		if rect.grow(-EDGE).has_point(ssp):
			_ground_circle(s.pos, Sim.SITE_R, Color(sc, 0.8), 4.0)
			if s.hold > 0.0:
				_ground_circle(s.pos, Sim.SITE_R * s.hold / Sim.ALTAR_HOLD, Color(sc, 0.5))
			_huts.append({at = ssp - Vector2(0, 30), size = 56.0, kind = SITE_ICONS[s.kind], color = sc})
		else:
			var sd := (ssp - center).normalized()
			var se := _edge_point(center, sd, rect.size / 2.0 - Vector2(EDGE + 24, EDGE + 24))
			draw_colored_polygon(PackedVector2Array([se + sd * 40.0, se - Vector2(-sd.y, sd.x) * 24.0, se + Vector2(-sd.y, sd.x) * 24.0]), sc)
			draw_circle(se - sd * 24.0, 25.0, Color(Style.SEA, 0.9))
			_arrows.append({at = se - sd * 24.0, size = 32.0, kind = SITE_ICONS[s.kind], color = sc})
	if sim.escort:
		for v in sim.villages:
			_ground_circle(v.pos, Sim.VILLAGE_R, Color("#7FD38A", 0.5 + 0.4 * sin(_time * 6.0)), 5.0)
	for c in sim.chests:
		var cw := Vector3(c.pos.x, 2.2, c.pos.y)
		if not camera.is_position_behind(cw):
			_huts.append({at = camera.unproject_position(cw), size = 44.0, kind = &"chest", color = Color("#F2C94C")})
	var en := sim.enemies
	for i in en.count:
		var k: int = en.kind[i]
		if k != EnemySim.Kind.BOSS and k != EnemySim.Kind.ELITE:
			continue
		var boss := k == EnemySim.Kind.BOSS
		var p := en.pos[i]
		var head := Vector3(p.x, 5.6 if boss else 3.4, p.y)
		if camera.is_position_behind(head):
			continue
		var sp := camera.unproject_position(head)
		var gold := Color("#F2C94C")
		if rect.grow(-EDGE).has_point(sp):
			_ground_circle(p, EnemySim.RADIUS[k] * 1.4, Color(Style.EMBER if boss else gold, 0.6 + 0.3 * sin(_time * 6.0)), 5.0)
			var w := 180.0 if boss else 110.0
			var frac := clampf(en.hp[i] / maxf(sim.boss_max if boss else sim.elite_max, 1.0), 0.0, 1.0)
			var r := Rect2(sp - Vector2(w / 2, 0), Vector2(w, 14))
			draw_rect(r.grow(3), Color(Style.SEA, 0.85))
			draw_rect(Rect2(r.position, Vector2(w * frac, 14)), Style.EMBER if boss else gold)
			_huts.append({at = sp - Vector2(0, 34), size = 56.0 if boss else 34.0, kind = &"crown" if boss else &"chest", color = gold})
		elif boss:
			var dir := (sp - center).normalized()
			var edge := _edge_point(center, dir, rect.size / 2.0 - Vector2(EDGE + 24, EDGE + 24))
			var size := 52.0
			var tip := edge + dir * size
			var side := Vector2(-dir.y, dir.x) * size * 0.6
			draw_colored_polygon(PackedVector2Array([tip, edge - side, edge + side]), gold)
			draw_circle(edge - dir * size * 0.6, size * 0.62, Color(Style.SEA, 0.9))
			_arrows.append({at = edge - dir * size * 0.6, size = size * 0.8, kind = &"crown", color = gold})


func _draw() -> void:
	_arrows.clear()
	_huts.clear()
	if not camera.is_inside_tree():
		return
	var font := Style.bold()
	var rect := get_viewport_rect()
	var center := rect.size / 2.0
	_draw_big(rect, center)
	for pl in _pulses:
		var k: float = pl.age / 1.6
		_ground_circle(pl.at, 4.0 + 14.0 * k, Color(pl.color, 0.9 * (1.0 - k)), 8.0)
	var arrows := 0
	for s in sim.settlements:
		var world := Vector3(s.pos.x, BAR_Y[s.stage], s.pos.y)
		var danger := sim.island.region_land[sim.island.region_at(s.pos)] == sim.card_ravage
		if camera.is_position_behind(world):
			continue
		var p := camera.unproject_position(world)
		if rect.grow(-EDGE).has_point(p):
			var w := BAR_W[s.stage]
			var frac := clampf(s.hp / Sim.STAGE_HP[s.stage], 0.0, 1.0)
			var r := Rect2(p - Vector2(w / 2, 0), Vector2(w, 14))
			draw_rect(r.grow(3), Color(Style.SEA, 0.85))
			draw_rect(Rect2(r.position, Vector2(w * frac, 14)), Style.EMBER if danger else Style.IVORY)
			if danger:
				var pulse := 0.6 + 0.4 * sin(_time * 8.0)
				draw_string(font, p + Vector2(-14, -16), "!", HORIZONTAL_ALIGNMENT_CENTER, -1, 56, Color(Style.EMBER, pulse))
		elif arrows < 8:
			arrows += 1
			var dir := (p - center).normalized()
			var edge := _edge_point(center, dir, rect.size / 2.0 - Vector2(EDGE + 24, EDGE + 24))
			var color := Color(Style.EMBER, 0.6 + 0.4 * sin(_time * 8.0)) if danger else Color(Style.IVORY, 0.9)
			var size := 36.0 + 10.0 * float(s.stage)
			var tip := edge + dir * size
			var side := Vector2(-dir.y, dir.x) * size * 0.6
			draw_colored_polygon(PackedVector2Array([tip, edge - side, edge + side]), color)
			draw_circle(edge - dir * size * 0.6, size * 0.62, Color(Style.SEA, 0.85))
			_arrows.append({at = edge - dir * size * 0.6, size = size * 0.8, kind = STAGE_ICONS[s.stage], color = color})
	for v in sim.villages:
		var vw := Vector3(v.pos.x, 2.4, v.pos.y)
		if camera.is_position_behind(vw):
			continue
		var vp := camera.unproject_position(vw)
		var threat := _threat.has(v.id)
		if v.people > 0:
			_ground_circle(v.pos, Sim.VILLAGE_R, Color(Style.EMBER, 0.5 + 0.4 * sin(_time * 8.0)) if threat else Color(Style.SPROUT, 0.35), 5.0 if threat else 3.0)
		if rect.has_point(vp):
			var col := Style.SPROUT if v.people > 0 else Color(Style.IVORY, 0.5)
			if threat:
				_huts.append({at = vp - Vector2(-44, 46), size = 34.0, kind = &"ravage", color = Style.EMBER})
			_huts.append({at = vp - Vector2(18, 10), size = 40.0, kind = &"villager", color = col})
			if v.people > 0:
				draw_string_outline(font, vp + Vector2(4, 4), str(v.people), HORIZONTAL_ALIGNMENT_LEFT, 60, 32, 8, Color(Style.SEA, 0.9))
				draw_string(font, vp + Vector2(4, 4), str(v.people), HORIZONTAL_ALIGNMENT_LEFT, 60, 32, col)
	for n in _numbers:
		var w: Vector3 = n.at + Vector3(0, n.age * 1.5, 0)
		if camera.is_position_behind(w):
			continue
		var p := camera.unproject_position(w)
		var a := 1.0 - maxf(0.0, n.age - 0.4) / 0.4
		draw_string_outline(font, p - Vector2(60, 0), n.text, HORIZONTAL_ALIGNMENT_CENTER, 120, n.size, 8, Color(Style.SEA, a))
		draw_string(font, p - Vector2(60, 0), n.text, HORIZONTAL_ALIGNMENT_CENTER, 120, n.size, Color(n.color, a))


func _edge_point(c: Vector2, dir: Vector2, half: Vector2) -> Vector2:
	var tx := half.x / maxf(absf(dir.x), 0.0001)
	var ty := half.y / maxf(absf(dir.y), 0.0001)
	return c + dir * minf(tx, ty)
