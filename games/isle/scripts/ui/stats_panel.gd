class_name StatsPanel
extends Control
## 실시간 능력치 & 스킬별 피해량(DPS) 통계 (게임 중: 비차단 라이브 오버레이 / 결과·멈춤: 전체 모달)

signal closed

const LIVE_KEYS: Array[String] = [
	"체력", "초당 회복", "피해 배수", "치명타 확률",
	"재사용 가속", "권능 범위", "이동 속도", "피해 감소",
	"정착지 추가 피해", "개수 / 관통 / 튕김",
]
const LIVE_SHORT := {
	"체력": "체력",
	"초당 회복": "회복",
	"피해 배수": "피해",
	"치명타 확률": "치명타",
	"재사용 가속": "쿨감",
	"권능 범위": "범위",
	"이동 속도": "이속",
	"피해 감소": "피해감소",
	"정착지 추가 피해": "정착지",
	"개수 / 관통 / 튕김": "개/관/튕",
}

var _sim: Sim
var _overlay_mode := false
var _live_acc := 0.0

var _bg: ColorRect
var _modal_margin: MarginContainer
var _subtitle: Label
var _stats_box: VBoxContainer
var _dmg_box: VBoxContainer
var _tags_box: FlowContainer

var _live_panel: PanelContainer
var _live_head_r: Label
var _live_grid: GridContainer
var _live_combat: Label
var _live_dmg: VBoxContainer


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_modal()
	_build_live()


func _build_modal() -> void:
	_bg = ColorRect.new()
	_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg.color = Color(0.03, 0.06, 0.07, 0.82)
	_bg.mouse_filter = Control.MOUSE_FILTER_STOP
	_bg.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed:
			hide_panel())
	add_child(_bg)

	_modal_margin = MarginContainer.new()
	_modal_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_margin.add_theme_constant_override(&"margin_left", 96)
	_modal_margin.add_theme_constant_override(&"margin_right", 96)
	_modal_margin.add_theme_constant_override(&"margin_top", 56)
	_modal_margin.add_theme_constant_override(&"margin_bottom", 56)
	add_child(_modal_margin)

	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override(&"panel", Style.box(Color(Style.SEA, 0.96), 22, Color(Style.SPIRIT, 0.55), 2))
	_modal_margin.add_child(frame)

	var inner := MarginContainer.new()
	inner.add_theme_constant_override(&"margin_left", 32)
	inner.add_theme_constant_override(&"margin_right", 32)
	inner.add_theme_constant_override(&"margin_top", 24)
	inner.add_theme_constant_override(&"margin_bottom", 24)
	frame.add_child(inner)

	var root := VBoxContainer.new()
	root.add_theme_constant_override(&"separation", 18)
	inner.add_child(root)

	var header := HBoxContainer.new()
	header.add_theme_constant_override(&"separation", 16)
	root.add_child(header)

	var title_col := VBoxContainer.new()
	title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_col.add_theme_constant_override(&"separation", 4)
	header.add_child(title_col)

	var title := Label.new()
	title.text = "정령 능력치 & 스킬 피해량 통계"
	title.add_theme_font_size_override(&"font_size", 34)
	title.add_theme_color_override(&"font_color", Style.IVORY)
	title_col.add_child(title)

	_subtitle = Label.new()
	_subtitle.add_theme_font_size_override(&"font_size", 20)
	_subtitle.add_theme_color_override(&"font_color", Color(Style.IVORY, 0.72))
	title_col.add_child(_subtitle)

	var close_btn := Button.new()
	close_btn.text = "I / Esc  닫기"
	close_btn.custom_minimum_size = Vector2(180, 50)
	close_btn.add_theme_font_size_override(&"font_size", 22)
	close_btn.add_theme_stylebox_override(&"normal", Style.box(Color(Style.SEA.lightened(0.08), 0.9), 12, Color(Style.IVORY, 0.35), 2))
	close_btn.add_theme_stylebox_override(&"hover", Style.box(Color(Style.SEA.lightened(0.16), 0.95), 12, Style.SPIRIT, 2))
	close_btn.pressed.connect(hide_panel)
	header.add_child(close_btn)

	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override(&"separation", 28)
	root.add_child(cols)

	# ── 좌측: 능력치 요약 ──
	var left_panel := PanelContainer.new()
	left_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_panel.size_flags_stretch_ratio = 1.05
	left_panel.add_theme_stylebox_override(&"panel", Style.box(Color(0.04, 0.08, 0.1, 0.8), 16, Color(Style.IVORY, 0.16), 1))
	cols.add_child(left_panel)

	var left_scroll := ScrollContainer.new()
	left_scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	left_panel.add_child(left_scroll)

	var left_margin := MarginContainer.new()
	left_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_margin.add_theme_constant_override(&"margin_left", 20)
	left_margin.add_theme_constant_override(&"margin_right", 20)
	left_margin.add_theme_constant_override(&"margin_top", 16)
	left_margin.add_theme_constant_override(&"margin_bottom", 16)
	left_scroll.add_child(left_margin)

	var left_col := VBoxContainer.new()
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col.add_theme_constant_override(&"separation", 14)
	left_margin.add_child(left_col)

	_stats_box = VBoxContainer.new()
	_stats_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stats_box.add_theme_constant_override(&"separation", 6)
	left_col.add_child(_stats_box)

	var tag_head := Label.new()
	tag_head.text = "획득한 유물 · 별자리 · 계약"
	tag_head.add_theme_font_size_override(&"font_size", 20)
	tag_head.add_theme_color_override(&"font_color", Color("#F2C94C"))
	left_col.add_child(tag_head)

	_tags_box = FlowContainer.new()
	_tags_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tags_box.add_theme_constant_override(&"h_separation", 8)
	_tags_box.add_theme_constant_override(&"v_separation", 8)
	left_col.add_child(_tags_box)

	# ── 우측: 스킬별 피해량·DPS 미터 ──
	var right_panel := PanelContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_stretch_ratio = 1.0
	right_panel.add_theme_stylebox_override(&"panel", Style.box(Color(0.04, 0.08, 0.1, 0.8), 16, Color(Style.IVORY, 0.16), 1))
	cols.add_child(right_panel)

	var right_scroll := ScrollContainer.new()
	right_scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	right_panel.add_child(right_scroll)

	var right_margin := MarginContainer.new()
	right_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_margin.add_theme_constant_override(&"margin_left", 20)
	right_margin.add_theme_constant_override(&"margin_right", 20)
	right_margin.add_theme_constant_override(&"margin_top", 16)
	right_margin.add_theme_constant_override(&"margin_bottom", 16)
	right_scroll.add_child(right_margin)

	_dmg_box = VBoxContainer.new()
	_dmg_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dmg_box.add_theme_constant_override(&"separation", 12)
	right_margin.add_child(_dmg_box)


func _build_live() -> void:
	_live_panel = PanelContainer.new()
	var sb := Style.glass(14)
	sb.set_content_margin_all(12)
	_live_panel.add_theme_stylebox_override(&"panel", sb)
	_live_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_live_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_live_panel.position = Vector2(36, 312)
	_live_panel.custom_minimum_size = Vector2(360, 0)
	_live_panel.visible = false
	add_child(_live_panel)

	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override(&"separation", 8)
	_live_panel.add_child(col)

	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(head)
	var title := Label.new()
	title.text = "실시간 스탯 · 통계 (I)"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.add_theme_font_override(&"font", Style.bold())
	title.add_theme_font_size_override(&"font_size", 18)
	title.add_theme_color_override(&"font_color", Style.SPIRIT)
	head.add_child(title)
	_live_head_r = Label.new()
	_live_head_r.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_live_head_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_live_head_r.add_theme_font_override(&"font", Style.bold())
	_live_head_r.add_theme_font_size_override(&"font_size", 16)
	_live_head_r.add_theme_color_override(&"font_color", Color("#F2C94C"))
	head.add_child(_live_head_r)

	_live_grid = GridContainer.new()
	_live_grid.columns = 2
	_live_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_live_grid.add_theme_constant_override(&"h_separation", 14)
	_live_grid.add_theme_constant_override(&"v_separation", 3)
	col.add_child(_live_grid)

	_live_combat = Label.new()
	_live_combat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_live_combat.add_theme_font_size_override(&"font_size", 15)
	_live_combat.add_theme_color_override(&"font_color", Color(Style.IVORY, 0.78))
	col.add_child(_live_combat)

	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 1)
	sep.color = Color(Style.IVORY, 0.18)
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(sep)

	_live_dmg = VBoxContainer.new()
	_live_dmg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_live_dmg.add_theme_constant_override(&"separation", 5)
	col.add_child(_live_dmg)


func is_overlay() -> bool:
	return visible and _overlay_mode


func is_modal() -> bool:
	return visible and not _overlay_mode


func open(sim: Sim) -> void:
	_sim = sim
	_overlay_mode = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	_bg.visible = true
	_modal_margin.visible = true
	_live_panel.visible = false
	refresh()
	visible = true


func open_overlay(sim: Sim) -> void:
	_sim = sim
	_overlay_mode = true
	_live_acc = 0.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg.visible = false
	_modal_margin.visible = false
	_live_panel.visible = true
	refresh_live()
	visible = true


func hide_panel(silent := false) -> void:
	if not visible:
		return
	visible = false
	_overlay_mode = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not silent:
		Sfx.play(&"click")
	closed.emit()


func _process(delta: float) -> void:
	if not visible or not _overlay_mode or _sim == null:
		return
	_live_acc += delta
	if _live_acc >= 0.25:
		_live_acc = 0.0
		refresh_live()


func refresh_live() -> void:
	if _sim == null:
		return
	var avg_dps := _sim.total_dmg / maxf(_sim.t, 1.0)
	_live_head_r.text = "총 %s · %.0f/s" % [_fmt_num(_sim.total_dmg), avg_dps]

	for c in _live_grid.get_children():
		c.queue_free()
	var by_label := {}
	for r in _sim.stat_rows():
		by_label[r.label] = r.value
	for key in LIVE_KEYS:
		if not by_label.has(key):
			continue
		var row := HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var k := Label.new()
		k.text = LIVE_SHORT.get(key, key)
		k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		k.mouse_filter = Control.MOUSE_FILTER_IGNORE
		k.add_theme_font_size_override(&"font_size", 15)
		k.add_theme_color_override(&"font_color", Color(Style.IVORY, 0.7))
		var v := Label.new()
		v.text = str(by_label[key])
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_theme_font_override(&"font", Style.bold())
		v.add_theme_font_size_override(&"font_size", 15)
		v.add_theme_color_override(&"font_color", Style.IVORY)
		row.add_child(k)
		row.add_child(v)
		_live_grid.add_child(row)

	_live_combat.text = "처치 %d (엘 %d/보 %d) · 정착지 %d · 치명 %d" % [_sim.kills, _sim.elite_kills, _sim.boss_kills, _sim.razed, _sim.crit_hits]

	for c in _live_dmg.get_children():
		c.queue_free()
	var rows := _sim.damage_rows()
	if rows.is_empty():
		var none := Label.new()
		none.text = "스킬 피해 집계 대기 중..."
		none.mouse_filter = Control.MOUSE_FILTER_IGNORE
		none.add_theme_font_size_override(&"font_size", 14)
		none.add_theme_color_override(&"font_color", Color(Style.IVORY, 0.5))
		_live_dmg.add_child(none)
		return
	var top_dmg: float = maxf(rows[0].dmg, 1.0)
	var limit := mini(rows.size(), 6)
	for i in limit:
		var row: Dictionary = rows[i]
		var item := VBoxContainer.new()
		item.mouse_filter = Control.MOUSE_FILTER_IGNORE
		item.add_theme_constant_override(&"separation", 2)
		var top := HBoxContainer.new()
		top.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var name_l := Label.new()
		name_l.text = row.name
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		name_l.add_theme_font_size_override(&"font_size", 15)
		name_l.add_theme_color_override(&"font_color", Style.IVORY)
		var num_l := Label.new()
		num_l.text = "%s (%.0f/s · %.0f%%)" % [_fmt_num(row.dmg), row.dps, row.pct]
		num_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		num_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		num_l.add_theme_font_size_override(&"font_size", 14)
		num_l.add_theme_color_override(&"font_color", Color(row.color).lightened(0.25))
		top.add_child(name_l)
		top.add_child(num_l)
		item.add_child(top)
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(0, 7)
		bar.show_percentage = false
		bar.max_value = top_dmg
		bar.value = row.dmg
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.add_theme_stylebox_override(&"background", Style.box(Color(0.08, 0.13, 0.16, 0.85), 4))
		bar.add_theme_stylebox_override(&"fill", Style.box(Color(row.color, 0.92), 4))
		item.add_child(bar)
		_live_dmg.add_child(item)


func refresh() -> void:
	if _sim == null:
		return
	var sp_name: String = Powers.SPIRITS[_sim.spirit_id].name
	var mins := int(_sim.t) / 60
	var secs := int(_sim.t) % 60
	_subtitle.text = "%s · Lv %d · 경과 %02d:%02d · 총 피해 %s" % [sp_name, _sim.level, mins, secs, _fmt_num(_sim.total_dmg)]

	for c in _stats_box.get_children():
		c.queue_free()
	var current_group := ""
	for r in _sim.stat_rows():
		if r.group != current_group:
			current_group = r.group
			var gh := Label.new()
			gh.text = current_group
			gh.add_theme_font_size_override(&"font_size", 21)
			gh.add_theme_color_override(&"font_color", Style.SPIRIT)
			_stats_box.add_child(gh)
		var line := HBoxContainer.new()
		line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var k := Label.new()
		k.text = r.label
		k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		k.add_theme_font_size_override(&"font_size", 20)
		k.add_theme_color_override(&"font_color", Color(Style.IVORY, 0.78))
		var v := Label.new()
		v.text = r.value
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		v.add_theme_font_size_override(&"font_size", 20)
		v.add_theme_color_override(&"font_color", Style.IVORY)
		line.add_child(k)
		line.add_child(v)
		_stats_box.add_child(line)

	for c in _tags_box.get_children():
		c.queue_free()
	if _sim.rule != &"" and Powers.RULES.has(_sim.rule):
		_add_chip("규칙: %s" % Powers.RULES[_sim.rule].name, Color("#B9B4E6"))
	for pid in _sim.pacts:
		if Powers.PACTS.has(pid):
			_add_chip("계약: %s" % Powers.PACTS[pid].name, Color("#E06680"))
	for sid in _sim.stars:
		_add_chip("별자리: %s" % Powers.star(sid).name, Powers.SPIRITS[_sim.spirit_id].color)
	for rid in _sim.relics:
		if Powers.RELICS.has(rid):
			_add_chip(Powers.RELICS[rid].name, Color("#F2C94C"))
	if _tags_box.get_child_count() == 0:
		var empty := Label.new()
		empty.text = "아직 획득한 유물·별자리·계약이 없습니다"
		empty.add_theme_font_size_override(&"font_size", 18)
		empty.add_theme_color_override(&"font_color", Color(Style.IVORY, 0.5))
		_tags_box.add_child(empty)

	for c in _dmg_box.get_children():
		c.queue_free()
	var dmg_head := Label.new()
	dmg_head.text = "스킬별 누적 피해량 & 초당 피해 (DPS)"
	dmg_head.add_theme_font_size_override(&"font_size", 22)
	dmg_head.add_theme_color_override(&"font_color", Color("#F2C94C"))
	_dmg_box.add_child(dmg_head)

	var rows := _sim.damage_rows()
	if rows.is_empty():
		var none := Label.new()
		none.text = "아직 가한 피해가 없습니다"
		none.add_theme_font_size_override(&"font_size", 20)
		none.add_theme_color_override(&"font_color", Color(Style.IVORY, 0.55))
		_dmg_box.add_child(none)
		return

	var top_dmg: float = maxf(rows[0].dmg, 1.0)
	for row in rows:
		var item := VBoxContainer.new()
		item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		item.add_theme_constant_override(&"separation", 4)
		var top := HBoxContainer.new()
		top.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var name_l := Label.new()
		name_l.text = row.name
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_l.add_theme_font_size_override(&"font_size", 21)
		name_l.add_theme_color_override(&"font_color", Style.IVORY)
		var num_l := Label.new()
		num_l.text = "%s  (%.0f/s · %.1f%%)" % [_fmt_num(row.dmg), row.dps, row.pct]
		num_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		num_l.add_theme_font_size_override(&"font_size", 19)
		num_l.add_theme_color_override(&"font_color", Color(row.color).lightened(0.25))
		top.add_child(name_l)
		top.add_child(num_l)
		item.add_child(top)

		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(0, 14)
		bar.show_percentage = false
		bar.max_value = top_dmg
		bar.value = row.dmg
		bar.add_theme_stylebox_override(&"background", Style.box(Color(0.08, 0.13, 0.16, 0.9), 7))
		bar.add_theme_stylebox_override(&"fill", Style.box(Color(row.color, 0.92), 7))
		item.add_child(bar)
		_dmg_box.add_child(item)


func _add_chip(text: String, color: Color) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override(&"panel", Style.box(Color(color.darkened(0.72), 0.9), 10, Color(color, 0.7), 1))
	var m := MarginContainer.new()
	m.add_theme_constant_override(&"margin_left", 10)
	m.add_theme_constant_override(&"margin_right", 10)
	m.add_theme_constant_override(&"margin_top", 4)
	m.add_theme_constant_override(&"margin_bottom", 4)
	p.add_child(m)
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override(&"font_size", 17)
	l.add_theme_color_override(&"font_color", color.lightened(0.25))
	m.add_child(l)
	_tags_box.add_child(p)


func _fmt_num(v: float) -> String:
	var n := int(roundf(v))
	if n >= 1000000:
		return "%.1fM" % (v / 1000000.0)
	if n >= 10000:
		return "%.1fK" % (v / 1000.0)
	return str(n)


func _unhandled_key_input(event: InputEvent) -> void:
	if not is_modal():
		return
	var key := event as InputEventKey
	if not key or not key.pressed or key.echo:
		return
	var code := Game.key_of(key)
	if code == KEY_I or code == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		hide_panel()
