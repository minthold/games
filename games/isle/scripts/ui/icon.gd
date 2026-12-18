class_name Icon
extends Control
## 그려서 만드는 아이콘. kind: 원소(int 0~7) 또는 &"heart" &"island" &"fear" &"ravage" &"build" &"explore"
## &"totem" &"relic" &"clock" &"orb" &"sacred" &"villager". 아래에 어두운 그림자를 깔아 섬 위에서도 읽힌다.

var kind: Variant
var color: Color
var dim := false
var art: Texture2D
## Blender 3D 렌더 PNG 여부(이미 금테·에나멜·부조 조명이 구워져 있어 그대로 그린다)
var art_3d := false
## 유물: 둥근 메달 대신 육각 보석 모양
var gem := false

const ART_3D := "res://assets/art/icons_3d/%s.png"
const EL_3D := "res://assets/art/icons_3d/el_%d.png"
const ART := "res://assets/art/icons/%s.svg"


const TIPS := {
	&"heart": "정령 체력", &"island": "섬 체력 (0이 되면 패배)", &"fear": "공포", &"ravage": "약탈",
	&"build": "건설·정착지", &"explore": "탐험", &"totem": "존재 토템", &"relic": "유물", &"clock": "남은 시간",
	&"orb": "경험치", &"sacred": "성지", &"villager": "섬사람", &"dmg": "피해", &"cd": "재사용 시간",
	&"count": "개수", &"area": "범위", &"range": "사거리", &"pierce": "관통", &"root": "얼리기",
	&"speed": "이동 속도", &"guard": "받는 피해", &"regen": "체력 회복", &"magnet": "끌어당김", &"blight": "오염",
	&"tent": "천막", &"village": "마을", &"city": "도시", &"crown": "보스", &"chest": "보물상자",
}
const SHORT := {
	&"heart": "체력", &"island": "섬 체력", &"build": "정착지", &"totem": "토템", &"relic": "원소", &"orb": "경험치",
	&"cd": "재사용", &"area": "범위", &"magnet": "끌기",
}


## tip이 비면 기본 설명(원소 이름 등). 마우스를 올리면 뜬다.
static func make(k: Variant, px: float, c := Color(0, 0, 0, 0), tip := "") -> Icon:
	var i := Icon.new()
	i.kind = k
	i.color = c if c.a > 0.0 else default_color(k)
	i.custom_minimum_size = Vector2(px, px)
	i.tooltip_text = tip if tip != "" else default_tip(k)
	i.mouse_filter = Control.MOUSE_FILTER_PASS
	if k is int and ResourceLoader.exists(EL_3D % k):
		i.art = load(EL_3D % k)
		i.art_3d = true
	return i


## 권능·유물·수정·성장 강화 그림을 3D 메달/보석 PNG로 띄운다. 없으면 SVG/기본 아이콘.
static func medal(id: StringName, px: float, c: Color, tip := "", fallback: Variant = &"relic") -> Icon:
	if not has_art(id):
		return make(fallback, px, c, tip)
	var i := make(fallback, px, c, tip)
	if ResourceLoader.exists(ART_3D % id):
		i.art = load(ART_3D % id)
		i.art_3d = true
	else:
		i.art = load(ART % id)
		i.art_3d = false
	if Powers.RELICS.has(id):
		i.gem = true
		i.color = relic_color(id)
	return i


## 유물 색: 원소 유물은 원소색, 나머지는 금색
static func relic_color(id: StringName) -> Color:
	var k: Variant = Powers.RELICS[id].icon
	return Powers.EL_COLORS[k] if k is int else Color("#E8B84A")


static func has_art(id: StringName) -> bool:
	return id != &"" and (ResourceLoader.exists(ART_3D % id) or ResourceLoader.exists(ART % id))


static func default_tip(k: Variant) -> String:
	if k is int:
		return "%s 원소" % Powers.EL_NAMES[k]
	return TIPS.get(k, "")


## [아이콘 종류, 값, (설명), (이름)] 를 한 줄에 하나씩. 이름을 안 주면 아이콘 기본 이름.
static func row(rows: Array, px := 38, font_size := 28, color := Style.IVORY) -> VBoxContainer:
	var f := VBoxContainer.new()
	f.add_theme_constant_override(&"separation", 2)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for r: Array in rows:
		var h := HBoxContainer.new()
		h.alignment = BoxContainer.ALIGNMENT_CENTER
		h.add_theme_constant_override(&"separation", 8)
		h.mouse_filter = Control.MOUSE_FILTER_PASS
		h.tooltip_text = r[2] if r.size() > 2 else default_tip(r[0])
		var ic := make(r[0], px)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(ic)
		var name: String = r[3] if r.size() > 3 else short_name(r[0])
		if name != "":
			h.add_child(_row_label(name, font_size - 4, Color(color, 0.7)))
		h.add_child(_row_label(r[1], font_size, color))
		f.add_child(h)
	return f


static func _row_label(text: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override(&"font", Style.bold())
	l.add_theme_font_size_override(&"font_size", font_size)
	l.add_theme_color_override(&"font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func short_name(k: Variant) -> String:
	if k is int:
		return "원소"
	return SHORT.get(k, TIPS.get(k, ""))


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
		&"dmg": return Color("#F08A5D")
		&"cd": return Color("#9FEFF5")
		&"area": return Color("#E8DCC0")
		&"range": return Color("#F2C94C")
		&"root": return Color("#B9E6F5")
		&"speed": return Color("#9FEFF5")
		&"guard": return Color("#D9A85B")
		&"regen": return Style.SPROUT
		&"magnet": return Color("#E05A5A")
		&"blight": return Color("#A65FD0")
		&"crown", &"chest": return Color("#F2C94C")
	return Style.IVORY


func _draw() -> void:
	var s := minf(size.x, size.y) * 0.5
	var c := size * 0.5
	if art:
		if art_3d:
			var r := Rect2(c - Vector2(s, s), Vector2(s, s) * 2.0)
			draw_texture_rect(art, Rect2(r.position + Vector2(0, s * 0.08), r.size), false, Color(0.02, 0.04, 0.08, 0.55))
			draw_texture_rect(art, r, false, Color(0.5, 0.52, 0.58, 0.55) if dim else Color.WHITE)
		elif gem:
			_gem_badge(c, s)
		else:
			_medal(c, s)
		return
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
		&"dmg": _sword(c, s, col)
		&"cd": _hourglass(c, s, col)
		&"count": _dots(c, s, col)
		&"area": _ring(c, s, col)
		&"range": _target(c, s, col)
		&"pierce": _arrow(c, s, col)
		&"root": _snow(c, s, col)
		&"speed": _chevrons(c, s, col)
		&"guard": _shield(c, s, col, hi)
		&"regen": _regen(c, s, col)
		&"magnet": _magnet(c, s, col)
		&"blight": _blot(c, s, col)
		&"tent": _tent(c, s, col)
		&"village": _house(c, s, col)
		&"city": _city(c, s, col)
		&"crown": _crown(c, s, col)
		&"chest": _chest(c, s, col)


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


func _poly(c: Vector2, s: float, pts: Array, col: Color) -> void:
	var out := PackedVector2Array()
	for p: Vector2 in pts:
		out.append(c + p * s)
	draw_colored_polygon(out, col)


func _sword(c: Vector2, s: float, col: Color) -> void:
	draw_line(c + Vector2(-0.45, 0.45) * s, c + Vector2(0.75, -0.75) * s, col, s * 0.24, true)
	draw_line(c + Vector2(-0.75, 0.15) * s, c + Vector2(-0.15, 0.75) * s, col, s * 0.18, true)
	draw_line(c + Vector2(-0.45, 0.45) * s, c + Vector2(-0.85, 0.85) * s, col, s * 0.2, true)


func _hourglass(c: Vector2, s: float, col: Color) -> void:
	_poly(c, s, [Vector2(-0.55, -0.75), Vector2(0.55, -0.75), Vector2(0, 0)], col)
	_poly(c, s, [Vector2(0, 0), Vector2(0.55, 0.75), Vector2(-0.55, 0.75)], col)
	draw_line(c + Vector2(-0.7, -0.82) * s, c + Vector2(0.7, -0.82) * s, col, s * 0.16, true)
	draw_line(c + Vector2(-0.7, 0.82) * s, c + Vector2(0.7, 0.82) * s, col, s * 0.16, true)


func _dots(c: Vector2, s: float, col: Color) -> void:
	for p: Vector2 in [Vector2(-0.5, 0.35), Vector2(0.5, 0.35), Vector2(0, -0.45)]:
		draw_circle(c + p * s, s * 0.3, col)


func _ring(c: Vector2, s: float, col: Color) -> void:
	draw_arc(c, s * 0.7, 0, TAU, 32, col, s * 0.18, true)
	draw_circle(c, s * 0.2, col)


func _target(c: Vector2, s: float, col: Color) -> void:
	draw_arc(c, s * 0.55, 0, TAU, 32, col, s * 0.15, true)
	for d: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		draw_line(c + d * s * 0.3, c + d * s * 0.95, col, s * 0.14, true)


func _arrow(c: Vector2, s: float, col: Color) -> void:
	draw_line(c + Vector2(-0.85, 0) * s, c + Vector2(0.4, 0) * s, col, s * 0.2, true)
	_poly(c, s, [Vector2(0.9, 0), Vector2(0.3, -0.45), Vector2(0.3, 0.45)], col)
	draw_line(c + Vector2(-0.85, 0) * s, c + Vector2(-0.6, -0.3) * s, col, s * 0.14, true)
	draw_line(c + Vector2(-0.85, 0) * s, c + Vector2(-0.6, 0.3) * s, col, s * 0.14, true)


func _snow(c: Vector2, s: float, col: Color) -> void:
	for i in 3:
		var d := Vector2.from_angle(PI / 2.0 + PI * i / 3.0) * s * 0.85
		draw_line(c - d, c + d, col, s * 0.15, true)
	draw_circle(c, s * 0.18, col)


func _chevrons(c: Vector2, s: float, col: Color) -> void:
	for x: float in [-0.35, 0.3]:
		var pts := PackedVector2Array([c + Vector2(x - 0.3, -0.6) * s, c + Vector2(x + 0.25, 0) * s, c + Vector2(x - 0.3, 0.6) * s])
		draw_polyline(pts, col, s * 0.24, true)


func _shield(c: Vector2, s: float, col: Color, hi: Color) -> void:
	_poly(c, s, [Vector2(-0.7, -0.75), Vector2(0.7, -0.75), Vector2(0.7, 0.05), Vector2(0, 0.9), Vector2(-0.7, 0.05)], col)
	_poly(c, s, [Vector2(-0.12, -0.75), Vector2(0.12, -0.75), Vector2(0.12, 0.6), Vector2(0, 0.7), Vector2(-0.12, 0.6)], hi)


func _regen(c: Vector2, s: float, col: Color) -> void:
	_heart(c, s * 0.92, col)
	if col.a > 0.9:
		draw_line(c + Vector2(-0.35, -0.05) * s, c + Vector2(0.35, -0.05) * s, Style.SEA, s * 0.16, true)
		draw_line(c + Vector2(0, -0.4) * s, c + Vector2(0, 0.3) * s, Style.SEA, s * 0.16, true)


func _magnet(c: Vector2, s: float, col: Color) -> void:
	draw_arc(c + Vector2(0, 0.05) * s, s * 0.5, 0, PI, 16, col, s * 0.3, true)
	for x: float in [-0.5, 0.5]:
		draw_line(c + Vector2(x, 0.05) * s, c + Vector2(x, -0.55) * s, col, s * 0.3, true)
		draw_line(c + Vector2(x, -0.55) * s, c + Vector2(x, -0.85) * s, Style.IVORY if col.a > 0.9 else col, s * 0.3, true)


func _blot(c: Vector2, s: float, col: Color) -> void:
	draw_circle(c + Vector2(0, -0.15) * s, s * 0.6, col)
	for p: Vector2 in [Vector2(-0.45, 0.55), Vector2(0.05, 0.75), Vector2(0.5, 0.5)]:
		draw_circle(c + p * s, s * 0.17, col)
	if col.a > 0.9:
		draw_circle(c + Vector2(-0.22, -0.2) * s, s * 0.12, Style.SEA)
		draw_circle(c + Vector2(0.22, -0.2) * s, s * 0.12, Style.SEA)


func _tent(c: Vector2, s: float, col: Color) -> void:
	_poly(c, s, [Vector2(0, -0.85), Vector2(0.9, 0.75), Vector2(-0.9, 0.75)], col)
	if col.a > 0.9:
		_poly(c, s, [Vector2(0, -0.1), Vector2(0.28, 0.75), Vector2(-0.28, 0.75)], Style.SEA)


func _city(c: Vector2, s: float, col: Color) -> void:
	draw_rect(Rect2(c + Vector2(-0.85, -0.85) * s, Vector2(0.75, 1.7) * s), col)
	_poly(c, s, [Vector2(-0.05, 0.0), Vector2(0.45, -0.5), Vector2(0.95, 0.0)], col)
	draw_rect(Rect2(c + Vector2(0.0, -0.05) * s, Vector2(0.9, 0.9) * s), col)
	if col.a > 0.9:
		for y: float in [-0.6, -0.2, 0.2]:
			draw_rect(Rect2(c + Vector2(-0.65, y) * s, Vector2(0.35, 0.22) * s), Style.SEA)
		draw_rect(Rect2(c + Vector2(0.32, 0.35) * s, Vector2(0.26, 0.5) * s), Style.SEA)


func _crown(c: Vector2, s: float, col: Color) -> void:
	_poly(c, s, [Vector2(-0.85, 0.6), Vector2(-0.85, -0.5), Vector2(-0.4, 0.0), Vector2(0, -0.75), Vector2(0.4, 0.0), Vector2(0.85, -0.5), Vector2(0.85, 0.6)], col)
	if col.a > 0.9:
		draw_rect(Rect2(c + Vector2(-0.85, 0.35) * s, Vector2(1.7, 0.12) * s), Style.SEA)


func _chest(c: Vector2, s: float, col: Color) -> void:
	draw_rect(Rect2(c + Vector2(-0.85, -0.2) * s, Vector2(1.7, 0.95) * s), col)
	_poly(c, s, [Vector2(-0.85, -0.2), Vector2(-0.6, -0.7), Vector2(0.6, -0.7), Vector2(0.85, -0.2)], col.darkened(0.25))
	if col.a > 0.9:
		draw_rect(Rect2(c + Vector2(-0.14, -0.3) * s, Vector2(0.28, 0.4) * s), Style.SEA)


func _gem_badge(c: Vector2, s: float) -> void:
	var col := color if not dim else Color(color.darkened(0.5), 0.6)
	var gold := Color("#F2D48A") if not dim else Color("#8A7A5A", 0.6)
	var outer := _hex(c, s * 0.98)
	draw_colored_polygon(_hex(c + Vector2(0, s * 0.08), s * 0.98), Color(0, 0, 0, 0.45))
	draw_colored_polygon(outer, col.darkened(0.55))
	var top := PackedVector2Array([c, outer[5], outer[0], outer[1]])
	draw_colored_polygon(top, Color(col.lightened(0.25), 0.35))
	draw_colored_polygon(PackedVector2Array([c, outer[2], outer[3], outer[4]]), Color(0, 0, 0, 0.25))
	draw_colored_polygon(_hex(c, s * 0.7), Color(col.darkened(0.7), 0.85))
	var rim := outer.duplicate()
	rim.append(outer[0])
	draw_polyline(rim, gold, maxf(1.5, s * 0.09), true)
	var inner := _hex(c, s * 0.7)
	inner.append(inner[0])
	draw_polyline(inner, Color(col.lightened(0.3), 0.7), maxf(1.0, s * 0.035), true)
	var r := s * 0.52
	var glyph := col.lightened(0.7) if not dim else Color(0.6, 0.6, 0.6, 0.5)
	draw_texture_rect(art, Rect2(c - Vector2(r, r) + Vector2(0, s * 0.05), Vector2(r, r) * 2.0), false, Color(0, 0, 0, 0.5))
	draw_texture_rect(art, Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), false, glyph)


## 꼭짓점이 위로 향한 육각형
static func _hex(c: Vector2, r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in 6:
		out.append(c + Vector2.from_angle(-PI / 2.0 + TAU * k / 6.0) * r)
	return out


func _medal(c: Vector2, s: float) -> void:
	var col := color if not dim else Color(color.darkened(0.5), 0.6)
	var gold := Color("#E3C07A") if not dim else Color("#8A7A5A", 0.6)
	draw_circle(c + Vector2(0, s * 0.08), s, Color(0, 0, 0, 0.45))
	draw_circle(c, s * 0.97, col.darkened(0.72))
	for k in 6:
		var t := float(k) / 6.0
		draw_circle(c - Vector2(0, s * 0.18 * t), s * (0.86 - t * 0.5), Color(col.darkened(0.35), 0.16))
	draw_arc(c, s * 0.9, 0.0, TAU, 48, gold, maxf(1.5, s * 0.09), true)
	draw_arc(c, s * 0.78, 0.0, TAU, 48, Color(col, 0.55), maxf(1.0, s * 0.03), true)
	var r := s * 0.64
	var glyph := col.lightened(0.6) if not dim else Color(0.6, 0.6, 0.6, 0.5)
	draw_texture_rect(art, Rect2(c - Vector2(r, r) + Vector2(0, s * 0.05), Vector2(r, r) * 2.0), false, Color(0, 0, 0, 0.5))
	draw_texture_rect(art, Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), false, glyph)
