class_name Style
extends RefCounted
## 해 질 녘 바다 섬 색상표(기획서 6.1)와 공용 테마. 크기는 docs/game-guide.md 2.1을 따른다.

const SEA := Color("#14304A")
const MOSS := Color("#4F7A4A")
const IVORY := Color("#F4EBD6")
const SPIRIT := Color("#5FD3E0")
const SPROUT := Color("#9BD46A")
const EMBER := Color("#E0563B")
const GOLD := Color("#E3C07A")
## 테두리 무늬(Kenney Fantasy UI Borders, 96px). 판·카드·작은 칸
const FRAMES := {
	&"panel": ["res://assets/art/ui/panel-border-006.png", 0.9],
	&"card": ["res://assets/art/ui/panel-border-018.png", 1.3],
	&"chip": ["res://assets/art/ui/panel-border-001.png", 0.6],
}

const HEADLINE := 64
const BODY := 40
const SCORE := 120
const BUTTON_H := 160
const GAP := 32

static var _bold: Font
static var _regular: Font
static var _title: FontFile
static var _frames := {}


static func bold() -> Font:
	if _bold == null:
		_bold = load("res://assets/fonts/Pretendard-Bold.otf")
	return _bold


static func regular() -> Font:
	if _regular == null:
		_regular = load("res://assets/fonts/Pretendard-Regular.otf")
	return _regular


## 제목·큰 숫자용(도현체). 없는 글자는 Pretendard로.
static func title() -> Font:
	if _title == null:
		_title = load("res://assets/fonts/DoHyeon-Regular.ttf")
		_title.fallbacks = [bold()]
	return _title


## 글자 크기에 맞는 글꼴: 제목은 도현체, 본문 크기는 굵게, 작은 설명은 보통
static func font_for(size: int) -> Font:
	if size >= HEADLINE - 12:
		return title()
	return bold() if size >= 30 else regular()


## 테두리가 있는 판은 장식 테두리(FrameBox), 없는 판은 단색 판.
static func box(color: Color, radius := 16, border := Color(0, 0, 0, 0), border_w := 0, shadow := 0) -> StyleBox:
	if border_w >= 2 and border.a > 0.0:
		var kind := &"card" if radius >= 26 else (&"panel" if radius >= 16 else &"chip")
		return frame(color, border, kind, shadow, border_w >= 5)
	return flat(color, radius, border, border_w, shadow)


static func frame(color: Color, edge: Color, kind := &"panel", shadow := 0, bright := false) -> FrameBox:
	var fb := FrameBox.new()
	var info: Array = FRAMES[kind]
	fb.border = _frame_tex(info[0], info[1])
	fb.corner = 96.0 * info[1] * 0.42
	fb.edge = edge.lightened(0.25) if bright else edge
	fb.fill = flat(color, 0, Color(0, 0, 0, 0), 0, shadow)
	fb.fill.corner_detail = 1
	fb.fill.set_corner_radius_all(int(fb.corner * 0.6))
	if color.a > 0.0:
		fb.fill.border_color = Color(color.darkened(0.5), color.a)
		fb.fill.set_border_width_all(2)
	fb.set_content_margin_all(fb.corner * 0.75)
	return fb


static func _frame_tex(path: String, scale: float) -> Texture2D:
	var key := "%s@%s" % [path, scale]
	if not _frames.has(key):
		var img := (load(path) as Texture2D).get_image()
		img.decompress()
		img.resize(roundi(img.get_width() * scale), roundi(img.get_height() * scale), Image.INTERPOLATE_BILINEAR)
		_frames[key] = ImageTexture.create_from_image(img)
	return _frames[key]


## 제목 띠 장식 선(Kenney Fantasy UI Borders). 오른쪽 끝 장식이 글자 쪽을 향한다.
static func divider(width: float, color: Color, toward_right: bool) -> TextureRect:
	var r := TextureRect.new()
	r.texture = preload("res://assets/art/ui/divider-fade-004.png")
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.custom_minimum_size = Vector2(width, 44)
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.flip_h = not toward_right
	r.modulate = color
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## 체력·경험치 막대: 위쪽 밝은 줄과 어두운 테두리로 볼록하게
static func bar(color: Color, h: int, back := false) -> StyleBoxFlat:
	var sb := flat(Color(0.05, 0.07, 0.1, 0.75) if back else color, h / 3, Color(0, 0, 0, 0), 0)
	if back:
		sb.border_color = Color(GOLD, 0.55)
		sb.set_border_width_all(2)
	else:
		sb.border_color = color.lightened(0.45)
		sb.border_width_top = maxi(2, h / 4)
		sb.border_blend = true
	return sb


static func flat(color: Color, radius := 16, border := Color(0, 0, 0, 0), border_w := 0, shadow := 0) -> StyleBoxFlat:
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
static func glass(radius := 24) -> StyleBox:
	var sb := frame(Color(SEA.darkened(0.25), 0.84), Color(GOLD, 0.9), &"panel" if radius >= 20 else &"chip", 18)
	sb.set_content_margin_all(maxf(20.0, sb.get_content_margin(SIDE_LEFT)))
	return sb


static func make_theme() -> Theme:
	var t := Theme.new()
	t.set_stylebox(&"normal", &"Button", box(Color(SEA.darkened(0.2), 0.9), 20, Color(GOLD, 0.8), 3, 12))
	t.set_stylebox(&"hover", &"Button", box(SEA.lightened(0.08), 20, GOLD, 6, 16))
	t.set_stylebox(&"pressed", &"Button", box(SEA.darkened(0.3), 20, SPIRIT, 3, 4))
	t.set_stylebox(&"disabled", &"Button", box(Color(SEA, 0.5), 20, Color(IVORY, 0.15), 3))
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
	var tip := frame(Color(SEA.darkened(0.3), 0.97), Color(GOLD, 0.85), &"chip")
	tip.set_content_margin_all(16)
	t.set_stylebox(&"panel", &"TooltipPanel", tip)
	t.set_font(&"font", &"TooltipLabel", regular())
	t.set_font_size(&"font_size", &"TooltipLabel", 28)
	t.set_color(&"font_color", &"TooltipLabel", IVORY)
	return t
