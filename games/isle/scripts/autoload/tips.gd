extends CanvasLayer
## 아이콘이 들어간 툴팁. Tips.attach(control, 만드는 함수)로 붙이면 마우스를 올리는 즉시 뜬다.
## 권능·유물·내재 설명은 모두 여기서 그려 레벨업 카드와 같은 아이콘 줄을 쓴다.

const WIDTH := 520.0
const OFFSET := Vector2(24, 28)

var _panel: PanelContainer
var _owner: Control
var _theme: Theme
## 스크린샷용: 0 이상이면 마우스 대신 이 자리를 가리킨 것으로 본다
var force_at := Vector2(-1, -1)
## 키보드·패드로 움직였으면 마우스 대신 포커스 받은 칸의 툴팁을 띄운다
var _keys := false


func _ready() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	_theme = Style.make_theme()


## 합성·조합 재료 메달. 가진 것은 밝게 초록 체크, 없는 것은 흐리게 빈 고리.
## have: 1 있음, 0 없음, -1 표시 안 함(결과). 올리면 권능·유물 툴팁.
static func recipe_medal(id: StringName, px: float, have: int, lv := 1, relics: Array[StringName] = []) -> Control:
	var box := Control.new()
	box.custom_minimum_size = Vector2(px, px)
	box.mouse_filter = Control.MOUSE_FILTER_PASS
	var ic: Icon
	if Powers.DEFS.has(id):
		var el: int = Powers.DEFS[id].el[0]
		ic = Icon.medal(id, px, Powers.EL_COLORS[el], "", el)
		attach(box, power_card.bind(id, maxi(lv, 1)))
	else:
		ic = Icon.medal(id, px, Color("#F2C94C"), "", Powers.RELICS[id].icon)
		attach(box, relic_card.bind(id, relics))
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if have == 0:
		ic.modulate = Color(0.55, 0.55, 0.6, 0.55)
	box.add_child(ic)
	if have < 0:
		return box
	var r := px * 0.2
	var badge := Control.new()
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.position = Vector2(px - r * 1.6, px - r * 1.6)
	badge.custom_minimum_size = Vector2(r * 2.0, r * 2.0)
	badge.draw.connect(func() -> void:
		var o := Vector2(r, r)
		if have > 0:
			badge.draw_circle(o, r, Color("#3FA34D"))
			badge.draw_arc(o, r, 0, TAU, 20, Color.WHITE, 1.5, true)
			badge.draw_polyline(PackedVector2Array([o + Vector2(-r * 0.5, 0), o + Vector2(-r * 0.1, r * 0.4), o + Vector2(r * 0.55, -r * 0.4)]), Color.WHITE, 2.5, true)
		else:
			badge.draw_circle(o, r, Color(0.1, 0.12, 0.16, 0.9))
			badge.draw_arc(o, r * 0.8, 0, TAU, 20, Color(1, 1, 1, 0.6), 1.5, true))
	box.add_child(badge)
	return box


## on_focus: 키보드·패드로 골랐을 때도 띄움(카드처럼 내용이 이미 보이는 칸은 끔)
static func attach(c: Control, build: Callable, on_focus := false) -> void:
	c.tooltip_text = ""
	c.set_meta(&"tip", build)
	if on_focus:
		c.set_meta(&"tip_focus", true)
	if c.mouse_filter == Control.MOUSE_FILTER_IGNORE:
		c.mouse_filter = Control.MOUSE_FILTER_PASS


func _input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		_keys = false
	elif e is InputEventKey or e is InputEventJoypadButton or e is InputEventJoypadMotion:
		_keys = true


func _process(_delta: float) -> void:
	var target: Control = null
	var focused := false
	if force_at.x >= 0.0:
		target = _find(get_tree().root, force_at)
	else:
		var n: Node = get_viewport().gui_get_hovered_control()
		while n is Control:
			if n.has_meta(&"tip"):
				target = n
				break
			n = n.get_parent()
		if target == null and _keys:
			n = get_viewport().gui_get_focus_owner()
			while n is Control:
				if n.has_meta(&"tip_focus"):
					target = n
					focused = true
					break
				n = n.get_parent()
	if target != _owner:
		_owner = target
		if is_instance_valid(_panel):
			_panel.queue_free()
		_panel = null
		if target != null:
			_panel = _wrap((target.get_meta(&"tip") as Callable).call())
			add_child(_panel)
	if _panel != null:
		var vp := get_viewport().get_visible_rect().size
		var at := (force_at if force_at.x >= 0.0 else get_viewport().get_mouse_position()) + OFFSET
		if focused:
			var r := _owner.get_global_rect()
			at = Vector2(r.end.x + OFFSET.x, r.position.y)
		var sz := _panel.get_combined_minimum_size()
		if at.x + sz.x > vp.x:
			at.x = at.x - sz.x - OFFSET.x * 2.0
		at.y = clampf(at.y, 0.0, maxf(vp.y - sz.y, 0.0))
		_panel.position = at.max(Vector2.ZERO)
		_panel.size = sz


func _find(n: Node, at: Vector2) -> Control:
	var found: Control = null
	if n is Control and (n as Control).is_visible_in_tree() and n.has_meta(&"tip") and ((n as Control).get_global_transform() * Rect2(Vector2.ZERO, (n as Control).size)).has_point(at):
		found = n
	for c in n.get_children():
		var f := _find(c, at)
		if f != null:
			found = f
	return found


func _wrap(content: Control) -> PanelContainer:
	var p := PanelContainer.new()
	p.theme = _theme
	p.theme_type_variation = &"TooltipPanel"
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(content)
	return p


static func _box() -> VBoxContainer:
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = WIDTH
	v.add_theme_constant_override(&"separation", 8)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return v


static func _text(parent: Control, text: String, size := 24, color := Style.IVORY, bold := false, wrap := true) -> Label:
	var l := Label.new()
	l.text = text
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_font_override(&"font", Style.bold() if bold else Style.regular())
	l.add_theme_font_size_override(&"font_size", size)
	l.add_theme_color_override(&"font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


static func _head(parent: Control, icon: Control, name: String, sub: String, color: Color) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override(&"separation", 14)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(h)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(icon)
	var v := VBoxContainer.new()
	v.add_theme_constant_override(&"separation", 0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(v)
	_text(v, name, 28, color, true)
	if sub != "":
		_text(v, sub, 20, Color(Style.IVORY, 0.65))


static func _rows(parent: Control, rows: Array) -> void:
	if rows.is_empty():
		return
	var r := Icon.row(rows, 30, 24)
	for h in r.get_children():
		(h as HBoxContainer).alignment = BoxContainer.ALIGNMENT_BEGIN
	parent.add_child(r)


static func _section(parent: Control, text: String) -> void:
	parent.add_child(HSeparator.new())
	_text(parent, text, 20, Color(Style.GOLD, 0.9), true)


## 아이콘 + 글 한 줄 (재료, 조합처럼 다른 권능·유물을 가리킬 때)
static func _ref(parent: Control, icon: Control, text: String, color := Style.IVORY) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override(&"separation", 10)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(h)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(icon)
	_text(h, text, 22, color)


static func _power_icon(id: StringName, px: float) -> Icon:
	var d: Dictionary = Powers.DEFS[id]
	var c := Color("#F2C94C") if d.get("evo", false) else Powers.EL_COLORS[d.el[0]]
	return Icon.medal(id, px, c, "", d.el[0])


static func power_card(id: StringName, lv: int, extra := "") -> Control:
	var d: Dictionary = Powers.DEFS[id]
	var kind := "합성" if d.get("evo", false) else ("정령 권능" if d.spirit != &"" else "공용 권능")
	var v := _box()
	var color := Color("#F2C94C") if d.get("evo", false) else (Powers.EL_COLORS[d.el[0]] as Color).lightened(0.3)
	_head(v, _power_icon(id, 64), d.name, "Lv %d/%d · %s" % [lv, Powers.MAX_LEVEL, kind], color)
	_text(v, Powers.describe(id, lv))
	_rows(v, Powers.stats(id, lv))
	if lv < Powers.MAX_LEVEL:
		var next: Array = Powers.stats(id, lv + 1, lv).filter(func(r: Array) -> bool: return (r[1] as String).contains("→"))
		if not next.is_empty():
			_section(v, "다음 레벨")
			_rows(v, next)
	var made := false
	for e: Dictionary in Powers.FUSIONS:
		if e.to != id:
			continue
		if not made:
			_section(v, "재료")
			made = true
		_ref(v, _power_icon(e.a, 36), Powers.DEFS[e.a].name + " 최대 레벨")
		_ref(v, _power_icon(e.b, 36), Powers.DEFS[e.b].name + " 최대 레벨")
	var into := false
	for e: Dictionary in Powers.FUSIONS:
		if e.a != id and e.b != id:
			continue
		if not into:
			_section(v, "합성")
			into = true
		var mate: StringName = e.b if e.a == id else e.a
		_ref(v, _power_icon(e.to, 36), "합성 → %s (이 권능 최대 레벨)" % Powers.DEFS[e.to].name, Color("#F2C94C"))
		_ref(v, _power_icon(mate, 28), "짝: %s 최대 레벨" % Powers.DEFS[mate].name, Color(Style.IVORY, 0.8))
	if extra != "":
		_section(v, extra)
	return v


## 섬의 나무 노드 한 레벨 효과
static func meta_rows(id: StringName) -> Array:
	var fx := Meta.fx_for({id: 1})
	var rows := Powers.fx_stats(fx)
	if fx.has("reroll"):
		rows.append([&"count", "+1", "레벨업·유물 카드 다시 뽑기 (R)", "다시 뽑기"])
	if fx.has("banish"):
		rows.append([&"blight", "+1", "카드 하나를 이번 판에서 빼기", "빼기"])
	if fx.has("dash"):
		rows.append([&"speed", "+1", "대시를 1번 더 모아 둠", "대시"])
	if fx.has("offer"):
		rows.append([&"relic", "1개", "판을 시작할 때 유물 하나를 고름", "시작 유물"])
	return rows


static func meta_card(id: StringName, levels: Dictionary) -> Control:
	var u: Dictionary = Meta.UPGRADES[id]
	var lv: int = levels.get(id, 0)
	var v := _box()
	_head(v, Icon.medal(id, 64, Icon.default_color(u.icon), "", u.icon), u.name, "Lv %d/%d" % [lv, u.max], Style.IVORY)
	_text(v, u.text)
	_rows(v, meta_rows(id))
	var cost := Meta.cost(id, lv)
	if cost > 0:
		_text(v, "다음 레벨: 기억 %d" % cost, 22, Color("#C9A8F0"))
	var req: StringName = u.get("req", &"")
	if not Meta.is_open(id, levels):
		_section(v, "먼저 찍을 노드")
		_ref(v, Icon.medal(req, 36, Icon.default_color(Meta.UPGRADES[req].icon), "", Meta.UPGRADES[req].icon), Meta.UPGRADES[req].name)
	var other: StringName = u.get("excl", &"")
	if other != &"":
		_section(v, "둘 중 하나")
		_ref(v, Icon.medal(other, 36, Icon.default_color(Meta.UPGRADES[other].icon), "", Meta.UPGRADES[other].icon), Meta.UPGRADES[other].name)
		_text(v, "바꾸면 쓴 기억을 모두 돌려받습니다", 20, Color(Style.IVORY, 0.7))
	return v


static func star_card(id: StringName, color: Color) -> Control:
	var s := Powers.star(id)
	var v := _box()
	_head(v, Icon.medal(id, 64, color, "", s.icon), s.name, "별자리", color)
	_rows(v, Powers.fx_stats(s.fx))
	return v


static func relic_card(id: StringName, owned: Array[StringName] = [], extra := "") -> Control:
	var r: Dictionary = Powers.RELICS[id]
	var v := _box()
	_head(v, Icon.medal(id, 64, Color("#F2C94C"), "", r.icon), r.name, "유물", Color("#F2C94C"))
	_text(v, r.text)
	_rows(v, Powers.fx_stats(r.fx))
	var first := true
	for k in Powers.synergies_with(id):
		var s: Dictionary = Powers.SYNERGIES[k]
		var mate: StringName = s.b if s.a == id else s.a
		if first:
			_section(v, "조합")
			first = false
		var on := owned.has(mate) and owned.has(id)
		_ref(v, Icon.medal(mate, 36, Color("#F2C94C"), "", Powers.RELICS[mate].icon),
				"%s + %s → %s%s" % [r.name, Powers.RELICS[mate].name, s.name, " (켜짐)" if on else ""],
				Color("#F2C94C") if on else Style.IVORY)
		_text(v, s.text, 20, Color(Style.IVORY, 0.75))
	if extra != "":
		_section(v, extra)
	return v


static func innate_card(spirit_id: StringName, tier := -1) -> Control:
	var sp: Dictionary = Powers.SPIRITS[spirit_id]
	var v := _box()
	_head(v, Icon.make(&"totem", 56, Style.GOLD), "내재 · " + sp.innate_name, "원소가 모이면 깨어납니다", Style.GOLD)
	var tiers: Array = sp.innate
	for i in tiers.size():
		var done := tier >= 0 and i < tier
		var h := HBoxContainer.new()
		h.add_theme_constant_override(&"separation", 6)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(h)
		_text(h, "%d단계" % (i + 1), 22, Style.GOLD if done else Color(Style.IVORY, 0.7), true, false)
		var need: Dictionary = tiers[i].need
		for e: int in need:
			var ic := Icon.make(e, 28)
			ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			h.add_child(ic)
			_text(h, str(need[e]), 22, Style.IVORY, false, false)
		_text(v, tiers[i].text, 22, Style.IVORY if done or tier < 0 else Color(Style.IVORY, 0.7))
	return v
