class_name Icon
extends Control
## 그려서 만드는 아이콘. kind: 원소(int 0~7) 또는 &"heart" &"island" &"fear" &"ravage" &"build" &"explore"
## &"totem" &"relic" &"clock" &"orb" &"sacred" &"villager". 아래에 어두운 그림자를 깔아 섬 위에서도 읽힌다.

var kind: Variant
var color: Color
var dim := false


static func make(k: Variant, px: float, c := Color(0, 0, 0, 0)) -> Icon:
	var i := Icon.new()
	i.kind = k
	i.color = c if c.a > 0.0 else default_color(k)
	i.custom_minimum_size = Vector2(px, px)
	i.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return i


static func default_color(k: Variant) -> Color:
	if k is int:
		return Powers.EL_COLORS[k]
	match k:
		&"heart": return Style.SPIRIT
		&"island": return Style.SPROUT
		&"fear": return Color("#B9B4E6")
		&"ravage": return Style.EMBER
		&"build": return Color("#F2C94C")
		&"explore": return Color("#E8DCC0")
		&"totem": return Style.SPIRIT
		&"relic": return Color("#F2C94C")
		&"orb": return Color("#9FEFF5")
		&"sacred": return Color("#FFF3B0")
		&"villager": return Color("#9BD46A")
	return Style.IVORY


func _draw() -> void:
	var s := minf(size.x, size.y) * 0.5
	var c := size * 0.5
	_paint(c + Vector2(0, s * 0.1), s, Color(Style.SEA.darkened(0.5), 0.75))
	_paint(c, s, color if not dim else Color(color.darkened(0.4), 0.5))


func _paint(c: Vector2, s: float, col: Color) -> void:
	var hi := col.lightened(0.45) if col.a > 0.9 or dim else col
	var k: Variant = kind
	if k is int:
		match k:
			0: _sun(c, s, col)
			1: _moon(c, s, col)
			2: _flame(c, s, col, hi)
			3: _wind(c, s, col)
			4: _drop(c, s, col, hi)
			5: _mountain(c, s, col, hi)
			6: _leaf(c, s, col, hi)
			7: _paw(c, s, col)
		return
	match k:
		&"heart": _heart(c, s, col)
		&"island": _island(c, s, col, hi)
		&"fear": _ghost(c, s, col)
		&"ravage": _flame(c, s, col, hi)
		&"build": _house(c, s, col)
		&"explore": _flag(c, s, col)
		&"totem": _totem(c, s, col, hi)
		&"relic": _gem(c, s, col, hi)
		&"clock": _clock(c, s, col)
		&"orb": _orb(c, s, col, hi)
		&"sacred": _sacred(c, s, col)
		&"villager": _person(c, s, col)


func _circle_pts(c: Vector2, r: float, n := 24) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		pts.append(c + Vector2.from_angle(TAU * i / n) * r)
	return pts


func _sun(c: Vector2, s: float, col: Color) -> void:
	draw_circle(c, s * 0.45, col)
	for i in 8:
		var d := Vector2.from_angle(TAU * i / 8.0)
		draw_line(c + d * s * 0.62, c + d * s * 0.92, col, s * 0.14, true)


func _moon(c: Vector2, s: float, col: Color) -> void:
	var outer := _circle_pts(c, s * 0.8, 32)
	var inner := _circle_pts(c + Vector2(s * 0.38, -s * 0.22), s * 0.66, 32)
	for poly in Geometry2D.clip_polygons(outer, inner):
		draw_colored_polygon(poly, col)


func _teardrop(c: Vector2, s: float, w: float, tip: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 17:
		var a := PI * i / 16.0
		pts.append(c + Vector2(cos(a), sin(a)) * s * w)
	for i in range(1, 8):
		var t := i / 8.0
		pts.append(c + Vector2(-s * w * (1.0 - t) * (1.0 - t * 0.3), -s * tip * t))
	pts.append(c + Vector2(0, -s * tip))
	for i in range(7, 0, -1):
		var t := i / 8.0
		pts.append(c + Vector2(s * w * (1.0 - t) * (1.0 - t * 0.3), -s * tip * t))
	return pts


const FLAME: Array[Vector2] = [
	Vector2(0, -1.0), Vector2(0.2, -0.55), Vector2(0.45, -0.8), Vector2(0.48, -0.35), Vector2(0.66, -0.48),
	Vector2(0.68, 0.1), Vector2(0.55, 0.5), Vector2(0.28, 0.78), Vector2(0, 0.85), Vector2(-0.28, 0.78),
	Vector2(-0.55, 0.5), Vector2(-0.68, 0.1), Vector2(-0.6, -0.32), Vector2(-0.42, -0.12), Vector2(-0.32, -0.62),
	Vector2(-0.12, -0.38),
]


## 혀가 셋인 불꽃(물방울과 헷갈리지 않게)
func _flame(c: Vector2, s: float, col: Color, hi: Color) -> void:
	var pts := PackedVector2Array()
	for p in FLAME:
		pts.append(c + p * s)
	draw_colored_polygon(pts, col)
	draw_colored_polygon(_teardrop(c + Vector2(0, s * 0.42), s, 0.3, 0.6), hi)


func _drop(c: Vector2, s: float, col: Color, hi: Color) -> void:
	draw_colored_polygon(_teardrop(c + Vector2(0, s * 0.25), s, 0.6, 1.1), col)
	draw_arc(c + Vector2(0, s * 0.25), s * 0.38, PI * 0.6, PI * 0.95, 8, hi, s * 0.1, true)


func _wind(c: Vector2, s: float, col: Color) -> void:
	var w := s * 0.14
	for row: Vector3 in [Vector3(-0.45, 0.8, 0.22), Vector3(-0.05, 1.0, 0.28), Vector3(0.38, 0.7, 0.2)]:
		var y := c.y + row.x * s
		var x0 := c.x - s * 0.85
		var x1 := c.x - s * 0.85 + s * 1.5 * row.y
		draw_line(Vector2(x0, y), Vector2(x1, y), col, w, true)
		draw_arc(Vector2(x1, y - s * row.z), s * row.z, PI * 0.5, PI * 2.0, 12, col, w, true)


func _mountain(c: Vector2, s: float, col: Color, hi: Color) -> void:
	draw_colored_polygon(PackedVector2Array([c + Vector2(-0.95, 0.7) * s, c + Vector2(-0.2, -0.75) * s, c + Vector2(0.55, 0.7) * s]), col)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-0.05, 0.7) * s, c + Vector2(0.45, -0.25) * s, c + Vector2(0.95, 0.7) * s]), col.darkened(0.2) if col.a > 0.9 else col)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-0.2, -0.75) * s, c + Vector2(-0.42, -0.32) * s, c + Vector2(-0.2, -0.4) * s, c + Vector2(0.02, -0.32) * s]), hi)


func _leaf(c: Vector2, s: float, col: Color, hi: Color) -> void:
	var pts := PackedVector2Array()
	var a := Vector2(-0.7, 0.7) * s
	var b := Vector2(0.75, -0.75) * s
	for i in 13:
		var t := i / 12.0
		pts.append(c + a.lerp(b, t) + Vector2(-1, -1).normalized() * sin(t * PI) * s * 0.5)
	for i in range(11, 0, -1):
		var t := i / 12.0
		pts.append(c + a.lerp(b, t) + Vector2(1, 1).normalized() * sin(t * PI) * s * 0.5)
	draw_colored_polygon(pts, col)
	draw_line(c + a * 1.1, c + b * 0.85, hi, s * 0.08, true)


func _paw(c: Vector2, s: float, col: Color) -> void:
	var pad := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		pad.append(c + Vector2(cos(a) * 0.48, sin(a) * 0.38 + 0.32) * s)
	draw_colored_polygon(pad, col)
	for t: Vector2 in [Vector2(-0.62, -0.2), Vector2(-0.24, -0.58), Vector2(0.24, -0.58), Vector2(0.62, -0.2)]:
		draw_circle(c + t * s, s * 0.19, col)


func _heart(c: Vector2, s: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 32:
		var t := TAU * i / 32.0
		var x := 16.0 * pow(sin(t), 3)
		var y := -(13.0 * cos(t) - 5.0 * cos(2 * t) - 2.0 * cos(3 * t) - cos(4 * t))
		pts.append(c + Vector2(x, y + 1.5) * s / 17.0)
	draw_colored_polygon(pts, col)


func _island(c: Vector2, s: float, col: Color, hi: Color) -> void:
	var pts := PackedVector2Array()
	for i in 17:
		var a := PI + PI * i / 16.0
		pts.append(c + Vector2(cos(a) * 0.85, sin(a) * 0.55 + 0.3) * s)
	draw_colored_polygon(pts, col)
	draw_line(c + Vector2(0.1, -0.2) * s, c + Vector2(0.15, -0.85) * s, hi, s * 0.1, true)
	draw_circle(c + Vector2(0.15, -0.88) * s, s * 0.22, hi)
	var wave := PackedVector2Array()
	for i in 13:
		var x := -0.95 + 1.9 * i / 12.0
		wave.append(c + Vector2(x, 0.55 + sin(i * 1.6) * 0.08) * s)
	draw_polyline(wave, Powers.EL_COLORS[Powers.El.WATER] if col.a > 0.9 else col, s * 0.14, true)


func _ghost(c: Vector2, s: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 17:
		var a := PI + PI * i / 16.0
		pts.append(c + Vector2(cos(a) * 0.7, sin(a) * 0.7 - 0.1) * s)
	for i in 7:
		var x := 0.7 - 1.4 * i / 6.0
		pts.append(c + Vector2(x, 0.8 - (0.18 if i % 2 == 1 else 0.0)) * s)
	draw_colored_polygon(pts, col)
	var eye := Style.SEA if col.a > 0.9 else col
	draw_circle(c + Vector2(-0.25, -0.15) * s, s * 0.14, eye)
	draw_circle(c + Vector2(0.25, -0.15) * s, s * 0.14, eye)
	draw_circle(c + Vector2(0, 0.25) * s, s * 0.12, eye)


func _house(c: Vector2, s: float, col: Color) -> void:
	draw_colored_polygon(PackedVector2Array([c + Vector2(-0.9, -0.05) * s, c + Vector2(0, -0.85) * s, c + Vector2(0.9, -0.05) * s]), col)
	draw_rect(Rect2(c + Vector2(-0.62, -0.1) * s, Vector2(1.24, 0.9) * s), col)
	if col.a > 0.9:
		draw_rect(Rect2(c + Vector2(-0.18, 0.3) * s, Vector2(0.36, 0.5) * s), Style.SEA)


func _flag(c: Vector2, s: float, col: Color) -> void:
	draw_line(c + Vector2(-0.55, 0.9) * s, c + Vector2(-0.55, -0.85) * s, col, s * 0.14, true)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-0.5, -0.85) * s, c + Vector2(0.8, -0.5) * s, c + Vector2(-0.5, -0.1) * s]), col)


func _totem(c: Vector2, s: float, col: Color, hi: Color) -> void:
	draw_rect(Rect2(c + Vector2(-0.3, -0.5) * s, Vector2(0.6, 1.4) * s), col)
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -0.95) * s, c + Vector2(0.4, -0.55) * s, c + Vector2(-0.4, -0.55) * s]), hi)
	if col.a > 0.9:
		draw_circle(c + Vector2(0, -0.05) * s, s * 0.14, Style.SEA)


func _gem(c: Vector2, s: float, col: Color, hi: Color) -> void:
	var top := [Vector2(-0.85, -0.25), Vector2(-0.45, -0.75), Vector2(0.45, -0.75), Vector2(0.85, -0.25)]
	var pts := PackedVector2Array()
	for p: Vector2 in top:
		pts.append(c + p * s)
	pts.append(c + Vector2(0, 0.9) * s)
	draw_colored_polygon(pts, col)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-0.45, -0.75) * s, c + Vector2(0.45, -0.75) * s, c + Vector2(0.25, -0.25) * s, c + Vector2(-0.25, -0.25) * s]), hi)


func _clock(c: Vector2, s: float, col: Color) -> void:
	draw_arc(c, s * 0.75, 0, TAU, 32, col, s * 0.16, true)
	draw_line(c, c + Vector2(0, -0.48) * s, col, s * 0.14, true)
	draw_line(c, c + Vector2(0.36, 0.12) * s, col, s * 0.14, true)


func _orb(c: Vector2, s: float, col: Color, hi: Color) -> void:
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -0.85) * s, c + Vector2(0.6, 0) * s, c + Vector2(0, 0.85) * s, c + Vector2(-0.6, 0) * s]), col)
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -0.85) * s, c + Vector2(0.25, -0.1) * s, c + Vector2(-0.25, -0.1) * s]), hi)


func _sacred(c: Vector2, s: float, col: Color) -> void:
	draw_arc(c + Vector2(0, 0.45) * s, s * 0.75, PI, TAU, 16, col, s * 0.12, true)
	draw_line(c + Vector2(0, 0.45) * s, c + Vector2(0, -0.9) * s, col, s * 0.22, true)
	for i in 5:
		var d := Vector2.from_angle(PI + PI * (i + 0.5) / 5.0)
		draw_line(c + Vector2(0, 0.1) * s + d * s * 0.4, c + Vector2(0, 0.1) * s + d * s * 0.62, col, s * 0.1, true)


func _person(c: Vector2, s: float, col: Color) -> void:
	draw_circle(c + Vector2(0, -0.52) * s, s * 0.3, col)
	var pts := PackedVector2Array()
	for i in 17:
		var a := PI + PI * i / 16.0
		pts.append(c + Vector2(cos(a) * 0.62, sin(a) * 0.62 + 0.85) * s)
	draw_colored_polygon(pts, col)
