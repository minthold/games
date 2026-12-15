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


func _init(sim_in: Sim, camera_in: Camera3D) -> void:
	sim = sim_in
	camera = camera_in
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func number(at: Vector3, text: String, color: Color, size := 44) -> void:
	if _numbers.size() > 40:
		_numbers.pop_front()
	_numbers.append({at = at, text = text, color = color, age = 0.0, size = size})


func _process(delta: float) -> void:
	_time += delta
	_tick += delta
	if _tick >= 0.3:
		_tick = 0.0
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


func _draw() -> void:
	_arrows.clear()
	_huts.clear()
	if not camera.is_inside_tree():
		return
	var font := Style.bold()
	var rect := get_viewport_rect()
	var center := rect.size / 2.0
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
		if rect.has_point(vp):
			var col := Style.SPROUT if v.people > 0 else Color(Style.IVORY, 0.5)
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
