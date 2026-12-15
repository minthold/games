class_name Style
extends RefCounted
## 해 질 녘 바다 섬 색상표(기획서 6.1)와 공용 테마. 크기는 docs/game-guide.md 2.1을 따른다.

const SEA := Color("#14304A")
const MOSS := Color("#4F7A4A")
const IVORY := Color("#F4EBD6")
const SPIRIT := Color("#5FD3E0")
const SPROUT := Color("#9BD46A")
const EMBER := Color("#E0563B")

const HEADLINE := 64
const BODY := 40
const SCORE := 120
const BUTTON_H := 160
const GAP := 32

static var _bold: Font


static func bold() -> Font:
	if _bold == null:
		_bold = load("res://assets/fonts/Pretendard-Bold.otf")
	return _bold


static func box(color: Color, radius := 16, border := Color(0, 0, 0, 0), border_w := 0, shadow := 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.shadow_size = shadow
	sb.shadow_offset = Vector2(0, shadow / 2.0)
	sb.shadow_color = Color(0, 0, 0, 0.4)
	sb.bg_color = color
	sb.set_corner_radius_all(radius)
	sb.border_color = border
	sb.set_border_width_all(border_w)
	return sb


## 섬 위에 뜨는 반투명 판.
static func glass(radius := 24) -> StyleBoxFlat:
	var sb := box(Color(SEA, 0.8), radius, Color(IVORY, 0.25), 2, 18)
	sb.set_content_margin_all(20)
	return sb


static func make_theme() -> Theme:
	var t := Theme.new()
	t.set_stylebox(&"normal", &"Button", box(Color(SEA, 0.85), 20, Color(IVORY, 0.35), 3, 12))
	t.set_stylebox(&"hover", &"Button", box(SEA.lightened(0.12), 20, IVORY, 3, 16))
	t.set_stylebox(&"pressed", &"Button", box(SEA.darkened(0.1), 20, SPIRIT, 3, 4))
	t.set_stylebox(&"disabled", &"Button", box(Color(SEA, 0.5), 20, Color(IVORY, 0.12), 3))
	t.set_stylebox(&"focus", &"Button", box(Color(0, 0, 0, 0), 20, SPIRIT, 6))
	t.set_color(&"font_disabled_color", &"Button", Color(IVORY, 0.3))
	t.set_constant(&"icon_max_width", &"Button", 64)
	t.set_constant(&"h_separation", &"Button", 20)
	for c in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_focus_color"]:
		t.set_color(c, &"Button", IVORY)
	t.set_font_size(&"font_size", &"Button", BODY)
	t.set_color(&"font_color", &"Label", IVORY)
	t.set_font_size(&"font_size", &"Label", BODY)
	t.set_color(&"font_shadow_color", &"Label", Color(SEA, 0.8))
	t.set_constant(&"shadow_offset_x", &"Label", 0)
	t.set_constant(&"shadow_offset_y", &"Label", 4)
	t.set_type_variation(&"AccentButton", &"Button")
	t.set_stylebox(&"normal", &"AccentButton", box(SPIRIT, 20, SPIRIT.lightened(0.35), 3, 12))
	t.set_stylebox(&"hover", &"AccentButton", box(SPIRIT.lightened(0.12), 20, IVORY, 3, 16))
	t.set_stylebox(&"pressed", &"AccentButton", box(SPIRIT.darkened(0.15), 20, SPIRIT, 3, 4))
	for c in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_focus_color"]:
		t.set_color(c, &"AccentButton", SEA)
	var tip := box(Color(SEA, 0.96), 14, Color(IVORY, 0.4), 2)
	tip.set_content_margin_all(14)
	t.set_stylebox(&"panel", &"TooltipPanel", tip)
	t.set_font(&"font", &"TooltipLabel", bold())
	t.set_font_size(&"font_size", &"TooltipLabel", 28)
	t.set_color(&"font_color", &"TooltipLabel", IVORY)
	return t
