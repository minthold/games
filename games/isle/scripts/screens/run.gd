extends ScreenBase
## 한 판: 고정 틱으로 Sim을 돌리고 RunView·Hud로 보여 준다. 이동은 키보드·패드·화면 끌기.

const END_TEXT := {
	&"fear": ["승리", "침략자들이 겁에 질려 섬을 떠났습니다"],
	&"survive": ["승리", "%d분을 버텨 섬을 지켰습니다"],
	&"death": ["패배", "정령의 빛이 꺼졌습니다"],
	&"blight": ["패배", "섬이 오염으로 무너졌습니다"],
}
const NIGHT_TEXT := ["끝없는 밤", "이긴 뒤 %d분 %d초를 더 버텼습니다"]
const LAND_TIP := "%s 지역이 붉게 빛나면 곧 약탈입니다. 그 전에 정착지를 부수세요"

var sim: Sim
var view: RunView
var hud: Hud
var levelup: LevelUpPanel
var stats_panel: StatsPanel
var _acc := 0.0
var _drag_from := Vector2.INF
var _drag_to := Vector2.INF
var _stick: Control
var _end: Control
var _ask: Control
var _tips := {}
var overlay: WorldOverlay
var _god := false
var _vignette: TextureRect
var _hp_vignette: TextureRect
var _blight_vignette: TextureRect
var _warn_t := 0.0
var _hp_warn_cd := 0.0
var _hp_danger_seen := 0
var _island_warn_seen := Sim.ISLAND_HP
var _pause: Control


const SITE_HINTS := {&"altar": "고리 안에 2초 서 있으면 체력 15%를 바치고 유물", &"curse": "열면 30초 저주, 버티면 유물과 큰 구슬", &"rescue": "데려가서 마을로 가면 회복과 공포"}
const SITE_TINT := {&"altar": Color("#F2C94C"), &"curse": Color("#D59BFF"), &"rescue": Color("#7FD38A")}

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var cap := 600 if OS.has_feature("web") else 1500
	sim = Sim.new(Game.next_seed(), Game.spirit, cap, Game.practice, Game.meta_levels(), Game.locked())
	sim.hold_levelups = Hud.hold_levelups
	sim.auto_chest = Hud.auto_chest
	if not OS.get_cmdline_user_args().has("norule"):
		sim.offer_rules()
	view = RunView.new(sim)
	get_tree().root.get_node("Main").add_child.call_deferred(view)
	tree_exiting.connect(view.queue_free)
	overlay = WorldOverlay.new(sim, view.world.camera)
	add_child(overlay)
	_vignette = _make_vignette(Style.EMBER, 0.55)
	add_child(_vignette)
	_hp_vignette = _make_vignette(Style.EMBER, 0.62)
	add_child(_hp_vignette)
	_blight_vignette = _make_vignette(IslandView.BLIGHT_COLOR, 0.65)
	add_child(_blight_vignette)
	_island_warn_seen = sim.island_hp
	hud = Hud.new(sim)
	hud.pause_pressed.connect(_toggle_pause)
	hud.auto_pick_changed.connect(func(on: bool) -> void:
		if on and sim.pending_levelups > 0 and not sim.is_rule_offer():
			_auto_pick_pending())
	hud.hold_levelups_changed.connect(func(on: bool) -> void:
		sim.hold_levelups = on
		if not on and sim.pending_levelups > 0 and not levelup.visible:
			_open_levelup())
	hud.auto_chest_changed.connect(func(on: bool) -> void:
		sim.auto_chest = on)
	hud.open_held_pressed.connect(_open_levelup)
	hud.stats_pressed.connect(_toggle_stats)
	add_child(hud)
	_stick = _make_stick()
	add_child(_stick)
	levelup = LevelUpPanel.new()
	levelup.visible = false
	levelup.picked.connect(_on_pick)
	levelup.rerolled.connect(func() -> void:
		if sim.reroll():
			levelup.show_choices(sim))
	levelup.skipped.connect(func() -> void:
		if sim.skip():
			_after_choice())
	levelup.banished.connect(func(i: int) -> void:
		if sim.banish(i):
			levelup.show_choices(sim))
	levelup.auto_all_requested.connect(_auto_pick_pending)
	if Game.needs_coach() and not Array(OS.get_cmdline_user_args()).any(func(a: String) -> bool: return a.begins_with("warp=")):
		var coach := Coach.new(sim)
		coach.finished.connect(Game.set_coached)
		add_child(coach)
	else:
		hud.toast("%s · 움직이면 권능이 저절로 나갑니다" % sim.spirit.name, Style.SPIRIT)
	add_child(levelup)
	stats_panel = StatsPanel.new()
	add_child(stats_panel)
	if Hud.stats_overlay:
		stats_panel.open_overlay(sim)
	_warp()


## 스크린샷용: 시작 인자 warp=초 이면 그만큼 원을 그리며 미리 돌린다(레벨업은 첫 카드).
func _warp() -> void:
	_god = OS.get_cmdline_user_args().has("god")
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("warp="):
			continue
		var until := float(a.substr(5))
		while sim.t < until and sim.result == &"":
			if sim.pending_levelups > 0:
				sim.choose(0)
			if OS.get_cmdline_user_args().has("god"):
				sim.hp = sim.max_hp
				sim.island_hp = maxi(sim.island_hp, 10)
			sim.step(Vector2(cos(sim.t * 0.3), sin(sim.t * 0.3)))
		while sim.pending_levelups > 0:
			sim.choose(0)
		for g in OS.get_cmdline_user_args():
			if g.begins_with("give="):
				for id in g.substr(5).split(","):
					sim._add_power(StringName(id))
			if g.begins_with("relics="):
				for k in g.substr(7).split(","):
					sim._take_relic(StringName(k))
			if g.begins_with("site="):
				for k in g.substr(5).split(","):
					sim._spawn_site(StringName(k))
		if OS.get_cmdline_user_args().has("peek=village") and not sim.villages.is_empty():
			sim.pos = sim.villages[0].pos + Vector2(0, -6)
			sim.prev_pos = sim.pos
			sim.totems.append(sim.pos)
			sim.events.append({type = &"totem", at = sim.pos})
			sim._recount_sacred()
		if OS.get_cmdline_user_args().has("escort"):
			sim.escort = true
		if OS.get_cmdline_user_args().has("offer=relic"):
			sim._offer_relic()
		if OS.get_cmdline_user_args().has("offer=star"):
			sim.stars.append(Powers.STARS[sim.spirit_id][0][0].id)
			sim.star_offers += 1
			sim.pending_levelups += 1
			sim._roll_choices()
			sim.events.append({type = &"levelup"})
		if OS.get_cmdline_user_args().has("offer=level"):
			sim.pending_levelups += 1
			sim._roll_choices()
			sim.events.append({type = &"levelup"})
		if OS.get_cmdline_user_args().has("fast"):
			hud.cycle_speed()
			hud.cycle_speed()
		if OS.get_cmdline_user_args().has("hud=compact"):
			hud.cycle_mode()
		if OS.get_cmdline_user_args().has("pause"):
			_toggle_pause.call_deferred()
		if OS.get_cmdline_user_args().has("end"):
			sim.result = &"survive"
			_show_end.call_deferred()
		if OS.get_cmdline_user_args().has("tools"):
			sim.rerolls = 2
			sim.banishes = 3
		if OS.get_cmdline_user_args().has("peek=cards"):
			get_tree().create_timer(0.5).timeout.connect(levelup._set_peek.bind(true))
		if OS.get_cmdline_user_args().has("win"):
			sim.result = &"fear"
			_ask_endless.call_deferred()
		if OS.get_cmdline_user_args().has("night"):
			sim.result = &"fear"
			sim.go_endless()
			sim.endless_from -= 95.0
		hud.refresh_powers()


func _process(delta: float) -> void:
	if not is_instance_valid(view) or not view.is_inside_tree() or _pause:
		return
	var choosing := levelup.visible or stats_panel.is_modal()
	if not choosing:
		_acc += minf(delta, 0.1) * hud.speed()
		var move := Game.move_input() + _drag_vector()
		if Input.is_action_just_pressed(&"dash"):
			sim.dash()
		var steps := 0
		while _acc >= Sim.TICK and steps < 32:
			_acc -= Sim.TICK
			steps += 1
			if _god:
				sim.hp = sim.max_hp
			sim.step(move)
			if Hud.auto_pick and sim.pending_levelups > 0 and not sim.is_rule_offer():
				_auto_pick_pending()
			if sim.paused():
				_acc = 0.0
				break
	var events := sim.events.duplicate()
	view.draw(clampf(_acc / Sim.TICK, 0.0, 1.0), 0.0 if choosing else delta * hud.speed())
	for e in events:
		_on_event(e)
	_update_danger_fx(delta)


func _update_danger_fx(delta: float) -> void:
	if sim.result != &"":
		_hp_vignette.modulate.a = move_toward(_hp_vignette.modulate.a, 0.0, delta * 4.0)
		_blight_vignette.modulate.a = move_toward(_blight_vignette.modulate.a, 0.0, delta * 4.0)
		return
	_warn_t += delta
	_hp_warn_cd = maxf(0.0, _hp_warn_cd - delta)
	var hd := sim.hp_danger()
	if hd > 0:
		var spd := 6.8 if hd >= 2 else 3.8
		var pulse := 0.5 + 0.5 * sin(_warn_t * spd)
		_hp_vignette.modulate.a = (0.50 + 0.42 * pulse) if hd >= 2 else (0.24 + 0.24 * pulse)
		if hd > _hp_danger_seen:
			Sfx.play(&"warn_hp", 0.9, 1.25 if hd >= 2 else 1.0)
			_hp_warn_cd = 2.4
			hud.toast("치명적 체력! Space 대시로 빠져나가세요" if hd >= 2 else "체력 위험! 성지·토템 근처에서 회복하세요", Style.EMBER)
		elif hd >= 2 and _hp_warn_cd <= 0.0:
			Sfx.play(&"warn_hp", 0.7, 1.25)
			_hp_warn_cd = 2.4
	else:
		_hp_vignette.modulate.a = move_toward(_hp_vignette.modulate.a, 0.0, delta * 3.0)
	_hp_danger_seen = hd

	var id := sim.island_danger()
	if id > 0:
		var bspd := 5.6 if id >= 2 else 3.2
		var bpulse := 0.5 + 0.5 * sin(_warn_t * bspd + 1.2)
		_blight_vignette.modulate.a = (0.48 + 0.42 * bpulse) if id >= 2 else (0.24 + 0.24 * bpulse)
		if sim.island_hp < _island_warn_seen:
			Sfx.play(&"warn_blight", 0.95, 0.82 if id >= 2 else 1.0)
			view.world.shake(0.55 if id >= 2 else 0.35)
			hud.toast("섬 붕괴 임박! 섬 체력 %d 남음 · 약탈 지역 정착지를 즉시 파괴하세요" % maxi(sim.island_hp, 0), Color("#E3A6FF"))
	else:
		_blight_vignette.modulate.a = move_toward(_blight_vignette.modulate.a, 0.0, delta * 3.0)
	_island_warn_seen = sim.island_hp


func _on_event(e: Dictionary) -> void:
	match e.type:
		&"levelup":
			if sim.pending_levelups == 0 or levelup.visible:
				return
			if OS.get_cmdline_user_args().has("autopick"):
				_on_pick(0)
				return
			if sim.is_rule_offer():
				levelup.show_choices(sim)
				Sfx.play(&"chime", 0.8, 1.2)
				return
			if Hud.auto_pick:
				_auto_pick_pending()
				return
			if sim.hold_levelups:
				return
			levelup.show_choices(sim)
			Sfx.play(&"chime", 0.8, 1.2)
		&"explore":
			_tip(&"explore", "탐험가(갈색 모자)가 %s에 천막을 세우러 갑니다" % Island.LAND_NAMES[e.land])
		&"blocked":
			_tip(&"blocked", "싹이 정착지가 자라는 것을 막았습니다", Style.SPROUT)
		&"build":
			_tip(&"build", "건설: %s의 정착지가 커집니다" % Island.LAND_NAMES[e.land], Color("#F2C94C"))
		&"cards":
			if sim.card_ravage >= 0:
				if _tips.has(&"ravage_warn") and not sim.threatened_villages().is_empty():
					_tip(&"village_threat", "붉은 고리 마을은 다음 약탈에 섬사람이 다칩니다", Style.EMBER)
				_tip(&"ravage_warn", LAND_TIP % Island.LAND_NAMES[sim.card_ravage], Style.EMBER)
		&"ravage":
			hud.toast("약탈: %s" % Island.LAND_NAMES[e.land], Style.EMBER)
		&"blight":
			Sfx.play(&"blight", 0.75, 0.95)
			overlay.pulse(sim.island.region_center[e.region], IslandView.BLIGHT_COLOR)
			if e.get("from", -1) >= 0:
				if _tips.has(&"blight_spread"):
					hud.toast("오염이 %s에서 %s(으)로 번졌습니다" % [Island.LAND_NAMES[sim.island.region_land[e.from]], Island.LAND_NAMES[sim.island.region_land[e.region]]], IslandView.BLIGHT_COLOR)
				_tip(&"blight_spread", "오염된 땅이 또 오염되면 옆 땅으로 번집니다", IslandView.BLIGHT_COLOR)
		&"fear":
			hud.toast(Sim.FEAR_TEXT[e.stage], Color("#B9B4E6"))
			Sfx.play(&"chime", 1.0, 0.8)
		&"innate":
			hud.toast("내재 권능 %d단계: %s" % [e.tier, sim.spirit.innate[e.tier - 1].text], Style.SPIRIT)
			hud.refresh_powers()
			Sfx.play(&"innate", 0.9, 1.0)
		&"totem_charge":
			hud.toast("토템 보유 ×%d · Q키나 우클릭으로 원하는 자리에 설치하세요" % e.count, Style.SPIRIT)
			Sfx.play(&"chime", 0.8, 1.3)
		&"totem":
			Sfx.play(&"totem", 0.9, 1.0)
			_tip(&"totem", "토템 둘레에선 적이 더 다치고 천막을 세우지 못합니다", Style.SPIRIT)
		&"boss_phase2":
			hud.toast("보스 2페이즈 · %s" % e.text, Style.EMBER)
			Sfx.play(&"boss_p2", 1.0, 1.0)
			_vignette.modulate.a = 1.0
			_vignette.create_tween().tween_property(_vignette, "modulate:a", 0.0, 1.2)
		&"crisis_start":
			hud.toast("위기 웨이브: %s (%d초 버티면 보상)" % [e.name, int(e.dur)], Style.EMBER)
			Sfx.play(&"crisis", 0.9, 1.0)
		&"crisis_clear":
			hud.toast("위기 돌파: %s · 공포 +%s + 대량 빛 구슬" % [e.name, String.num(e.fear, 1)], Color("#F2C94C"))
			Sfx.play(&"chime", 1.0, 1.4)
		&"end":
			if sim.result in [&"fear", &"survive"] and not sim.endless:
				_ask_endless()
			else:
				_show_end()
		&"endless":
			hud.toast("끝없는 밤: 시간이 갈수록 침략자가 세지고, 3분마다 보스가 옵니다", Style.GOLD)
		&"dash":
			Sfx.play(&"dash", 0.7, 1.0)
		&"hurt":
			_vignette.modulate.a = 1.0
			_vignette.create_tween().tween_property(_vignette, "modulate:a", 0.0, 0.35)
		&"boss_warn":
			hud.toast("5초 뒤 보스 상륙: %s · %s · 붉은 원은 Space로 피하기" % [e.name, e.skills], Style.EMBER)
			Sfx.play(&"place", 1.0, 0.4)
			_vignette.modulate.a = 1.0
			_vignette.create_tween().tween_property(_vignette, "modulate:a", 0.0, 1.5)
		&"elite":
			hud.toast("금빛 엘리트 출현 · 잡으면 보물상자", Color("#F2C94C"))
		&"site":
			hud.toast("%s: %s" % [Sim.SITE_NAMES[e.kind], SITE_HINTS[e.kind]], SITE_TINT[e.kind])
			Sfx.play(&"chime", 0.8, 1.2)
		&"site_use":
			match e.kind:
				&"curse":
					hud.toast("저주: 30초 동안 적이 많고 단단해집니다. 버티면 유물", SITE_TINT.curse)
				&"rescue":
					hud.toast("섬사람이 따라옵니다. 초록 고리 마을로 데려가세요", SITE_TINT.rescue)
				&"altar":
					hud.toast("제단에 체력을 바쳤습니다", SITE_TINT.altar)
		&"curse_end":
			hud.toast("저주를 버텼습니다: 유물 하나 고르기", Color("#F2C94C"))
			Sfx.play(&"chime", 1.0, 1.5)
		&"rescue":
			hud.toast("섬사람 구출: 마을 회복, 체력 회복, 공포 +3", Color("#7FD38A"))
			Sfx.play(&"chime", 1.0, 1.5)
		&"chest_open":
			hud.toast("보물상자: 유물을 고르세요" if e.relic else "보물상자: 체력 회복 + 빛 구슬", Color("#F2C94C"))
			Sfx.play(&"chime", 1.0, 1.5)
		&"slam":
			Sfx.play(&"place", 0.8, 0.7)
		&"boss":
			hud.show_boss(e.name)
			hud.toast("보스 상륙: %s" % e.name, Color("#F2C94C"))
			Sfx.play(&"place", 1.0, 0.5)
		&"boss_down":
			hud.toast("보스 처치 · 공포 +6, 유물 하나 고르기", Color("#F2C94C"))
			overlay.number(Vector3(e.at.x, 3.0, e.at.y), "+공포", Color("#B9B4E6"), 64)
			Sfx.play(&"chime", 1.0, 0.7)
		&"raze":
			overlay.number(Vector3(e.at.x, 2.5, e.at.y), "+공포 %s" % String.num(Sim.STAGE_FEAR[e.stage], 1), Color("#B9B4E6"), 52)
			Sfx.play(&"raze", 0.85, 0.95 + e.stage * 0.1)
		&"fear_card":
			hud.toast("공포 카드 %s · %s" % [e.name, e.text], Color("#B9B4E6"))
			Sfx.play(&"chime", 0.8, 0.9)
		&"build_halt":
			hud.toast("건설 취소: %s" % Island.LAND_NAMES[e.land], Color("#B9B4E6"))
		&"fuse":
			hud.toast("합성: %s" % Powers.DEFS[e.id].name, Color("#F2C94C"))
			hud.refresh_powers()
			Sfx.play(&"chime", 1.0, 1.5)
		&"shard":
			var c: Color = Powers.EL_COLORS[e.el]
			overlay.number(Vector3(sim.pos.x, 2.8, sim.pos.y), Powers.SHARD_TEXT[e.el] if e.boon else "%s +1" % Powers.EL_NAMES[e.el], c.lightened(0.3), 40)
			_tip(&"shard", "원소 결정: 모으면 내재 권능이 깨어나고, 다 깨운 뒤에는 기본 능력이 오릅니다", c.lightened(0.3))
			hud.refresh_powers()
		&"star":
			hud.toast("별자리: %s" % Powers.star(e.id).name, Powers.SPIRITS[sim.spirit_id].color)
			hud.refresh_powers()
		&"relic":
			var r: Dictionary = Powers.RELICS[e.id]
			hud.toast("유물 %s · %s" % [r.name, r.text], Color("#F2C94C"))
			hud.refresh_powers()
		&"synergy":
			var sy: Dictionary = Powers.SYNERGIES[e.id]
			hud.toast("유물 조합 %s · %s" % [sy.name, sy.text], Color("#F2C94C"))
			Sfx.play(&"chime", 1.0, 1.8)
		&"sacred":
			_tip(&"sacred", "성지가 생겼습니다: 안에서 체력이 빨리 차고, 천막이 서지 못하고, 섬사람이 늘어납니다", Style.SPROUT)
		&"dahan":
			_tip(&"dahan", "섬사람(초록 옷)이 마을 둘레 침략자와 천막에 맞서 싸웁니다", Style.SPROUT)
		&"dahan_hurt":
			overlay.number(Vector3(e.at.x, 2.5, e.at.y), "섬사람 -1", Style.EMBER, 44)
			_tip(&"dahan_hurt", "약탈당한 땅의 마을에서 섬사람이 쓰러집니다. 약탈 전에 정착지를 부수세요", Style.EMBER)


func _tip(key: StringName, text: String, color := Style.IVORY) -> void:
	if _tips.has(key):
		return
	_tips[key] = true
	hud.toast(text, color)


func _toggle_stats() -> void:
	if _end or _ask or _pause:
		if stats_panel.is_modal():
			stats_panel.hide_panel()
		else:
			move_child(stats_panel, get_child_count() - 1)
			stats_panel.open(sim)
		return
	if stats_panel.is_overlay():
		stats_panel.hide_panel()
		Hud.stats_overlay = false
		hud.sync_stats_toggle()
	else:
		move_child(stats_panel, hud.get_index() + 1)
		stats_panel.open_overlay(sim)
		Hud.stats_overlay = true
		hud.sync_stats_toggle()


func _open_levelup() -> void:
	if sim.result != &"" or sim.pending_levelups <= 0 or levelup.visible:
		return
	if sim.choices.is_empty():
		sim._roll_choices()
	levelup.show_choices(sim)
	Sfx.play(&"chime", 0.8, 1.2)


func _auto_pick_pending() -> void:
	if sim.result != &"":
		return
	var picked: Array[String] = []
	var guard := 64
	while sim.pending_levelups > 0 and not sim.is_rule_offer() and guard > 0:
		guard -= 1
		if sim.choices.is_empty():
			sim._roll_choices()
		var label := sim.auto_choose_one()
		if label == "":
			break
		picked.append(label)
	hud.refresh_powers()
	if sim.pending_levelups > 0 and sim.is_rule_offer():
		levelup.show_choices(sim)
	else:
		levelup.visible = false
	if picked.size() == 1:
		hud.toast("자동 선택: %s" % picked[0], Style.SPIRIT)
	elif picked.size() > 1:
		hud.toast("자동 선택 %d회 (%s 등)" % [picked.size(), picked[0]], Style.SPIRIT)


func _on_pick(i: int) -> void:
	sim.choose(i)
	_after_choice()


func _after_choice() -> void:
	hud.refresh_powers()
	if sim.pending_levelups > 0 and not OS.get_cmdline_user_args().has("autopick"):
		if Hud.auto_pick and not sim.is_rule_offer():
			_auto_pick_pending()
		else:
			levelup.show_choices(sim)
	else:
		levelup.visible = false


func _make_vignette(color := Style.EMBER, edge_a := 0.55) -> TextureRect:
	var g := Gradient.new()
	g.set_color(0, Color(color, 0.0))
	g.set_color(1, Color(color, edge_a))
	g.add_point(0.58, Color(color, 0.0))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 256
	tex.height = 256
	var r := TextureRect.new()
	r.texture = tex
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.modulate.a = 0.0
	return r


# ── 화면 끌기 이동(터치·마우스) ─────────────────────────

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch or event is InputEventMouseButton:
		if event.pressed:
			_drag_from = event.position
			_drag_to = event.position
		else:
			_drag_from = Vector2.INF
		_stick.queue_redraw()
	elif event is InputEventScreenDrag or (event is InputEventMouseMotion and _drag_from != Vector2.INF):
		_drag_to = event.position
		_stick.queue_redraw()


func _drag_vector() -> Vector2:
	if _drag_from == Vector2.INF:
		return Vector2.ZERO
	var off := _drag_to - _drag_from
	return off / 120.0 if off.length() < 120.0 else off.normalized()


func _make_stick() -> Control:
	var c := Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void:
		if _drag_from == Vector2.INF:
			return
		c.draw_circle(_drag_from, 120, Color(1, 1, 1, 0.12))
		c.draw_arc(_drag_from, 120, 0, TAU, 48, Color(1, 1, 1, 0.4), 4)
		c.draw_circle(_drag_from + _drag_vector() * 120, 48, Color(Style.SPIRIT, 0.7)))
	return c


# ── 끝 ──────────────────────────────────────────────────

func _add_end_reason_card(col: VBoxContainer, info: Dictionary, won: bool) -> void:
	var accent := Style.SPROUT if won else Style.EMBER
	var card := PanelContainer.new()
	card.add_theme_stylebox_override(&"panel", Style.box(Color(Style.SEA, 0.9), 16, Color(accent, 0.65), 2))
	col.add_child(card)
	var m := MarginContainer.new()
	m.add_theme_constant_override(&"margin_left", 28)
	m.add_theme_constant_override(&"margin_right", 28)
	m.add_theme_constant_override(&"margin_top", 14)
	m.add_theme_constant_override(&"margin_bottom", 14)
	card.add_child(m)
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 6)
	m.add_child(box)
	_label(box, "종료 사유 · %s" % info.badge, 24, accent.lightened(0.2))
	if info.reason != "":
		_label(box, info.reason, Style.BODY - 4, Style.IVORY)
	_label(box, info.metrics, 21, Color(Style.IVORY, 0.72))


## 이겼을 때: 여기서 끝낼지, 끝없는 밤으로 이어 갈지
func _ask_endless() -> void:
	if _ask or _end:
		return
	levelup.visible = false
	if stats_panel.is_overlay():
		stats_panel.hide_panel(true)
	_ask = Control.new()
	_ask.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_ask)
	var shade := ColorRect.new()
	shade.color = Color(Style.SEA.darkened(0.45), 0.72)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ask.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ask.add_child(center)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 20)
	center.add_child(col)
	var info := sim.end_summary()
	_banner(col, info.title, Style.SCORE, Style.SPROUT, 360)
	_add_end_reason_card(col, info, true)
	_label(col, "끝없는 밤: 침략자가 계속 오고 갈수록 세집니다. 버틴 시간만큼 점수를 더 받습니다", 26, Color(Style.IVORY, 0.7))
	var row := _row(col, 20)
	var go := _button(row, Art.ICON_NEXT, "끝없는 밤", func() -> void:
		_ask.queue_free()
		_ask = null
		sim.go_endless()
		if Hud.stats_overlay:
			stats_panel.open_overlay(sim)
		if not sim.choices.is_empty():
			if sim.is_rule_offer():
				levelup.show_choices(sim)
			elif Hud.auto_pick:
				_auto_pick_pending()
			elif not sim.hold_levelups:
				levelup.show_choices(sim), 420)
	go.theme_type_variation = &"AccentButton"
	_button(row, Art.ICON_HOME, "여기서 끝내기", func() -> void:
		_ask.queue_free()
		_ask = null
		_show_end(), 420)
	go.grab_focus.call_deferred()
	Sfx.play(&"chime", 1.0, 1.2)


func _show_end() -> void:
	if _end:
		return
	levelup.visible = false
	if stats_panel.is_overlay():
		stats_panel.hide_panel(true)
	hud.visible = false
	overlay.visible = false
	_end = Control.new()
	_end.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_end)
	var shade := ColorRect.new()
	shade.color = Color(Style.SEA.darkened(0.45), 0.0)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end.add_child(shade)
	shade.create_tween().tween_property(shade, "color:a", 0.8, 0.6)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end.add_child(center)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 18)
	center.add_child(col)
	var info := sim.end_summary()
	var won: bool = sim.won() and not (sim.endless and sim.result in [&"death", &"blight"])
	var big := _banner(col, info.title, Style.SCORE, Style.SPROUT if won else Style.EMBER, 360)
	big.pivot_offset = Vector2(120, 70)
	big.scale = Vector2(0.3, 0.3)
	big.create_tween().tween_property(big, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_add_end_reason_card(col, info, won)
	_score_burst(col)
	var row := _row(col, 20)
	var again := _button(row, Art.ICON_RETRY, "다시", Game.goto.bind(&"run"), 360)
	again.theme_type_variation = &"AccentButton"
	_button(row, Art.ICON_NEXT, "정령 바꾸기", Game.goto.bind(&"select"), 380)
	_button(row, Art.ICON_SETTINGS, "통계", _toggle_stats, 260)
	_button(row, Art.ICON_SETTINGS, "성장", Game.goto.bind(&"grow"), 300)
	_button(row, Art.ICON_HOME, "처음으로", Game.goto.bind(&"title"), 340)
	for b: Button in row.get_children():
		b.custom_minimum_size.y = 112
	again.grab_focus.call_deferred()
	Sfx.play(&"chime", 1.0, 1.2 if won else 0.6)


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	var pad := event as InputEventJoypadButton
	var mb := event as InputEventMouseButton
	if not _pause and not levelup.visible and not stats_panel.is_modal():
		if (key and key.pressed and not key.echo and Game.key_of(key) == KEY_Q) or (mb and mb.pressed and mb.button_index == MOUSE_BUTTON_RIGHT):
			if sim.place_totem():
				get_viewport().set_input_as_handled()
				return
	if key and key.pressed and not key.echo and Game.key_of(key) == KEY_I:
		get_viewport().set_input_as_handled()
		_toggle_stats()
		return
	var esc := key and key.pressed and not key.echo and Game.key_of(key) == KEY_ESCAPE
	var start := pad and pad.pressed and pad.button_index == JOY_BUTTON_START
	if esc or start:
		get_viewport().set_input_as_handled()
		if stats_panel.is_modal():
			stats_panel.hide_panel()
			return
		_toggle_pause()


## Esc·Start·HUD 단추: 멈춤 메뉴. 레벨업·끝 화면에서는 열지 않는다.
## 왼쪽에 메뉴, 오른쪽에 이번 판의 권능·유물·원소.
func _toggle_pause() -> void:
	if _pause:
		_pause.queue_free()
		_pause = null
		hud.visible = true
		Sfx.play(&"click")
		return
	if _end or _ask or levelup.visible:
		return
	_pause = Control.new()
	hud.visible = false
	_pause.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_pause)
	var shade := ColorRect.new()
	shade.color = Color(Style.SEA.darkened(0.45), 0.72)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause.add_child(center)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 24)
	center.add_child(col)
	_banner(col, "멈춤", Style.HEADLINE, Style.GOLD, 320)
	var body := _row(col, 28)
	var menu := _panel(body, Vector2(0, 640), 14)
	var resume := _menu(menu, Art.ICON_NEXT, "이어 하기", _toggle_pause, 480, 104)
	resume.theme_type_variation = &"AccentButton"
	_menu(menu, Art.ICON_HELP, "하는 법", func() -> void: _pause.add_child(Guide.new("닫기")), 480, 96)
	if sim.endless:
		_menu(menu, Art.ICON_HOME, "여기서 끝내기", _end_night, 480, 96)
	else:
		_menu(menu, Art.ICON_RETRY, "다시 시작", Game.goto.bind(&"run"), 480, 96)
		_menu(menu, Art.ICON_NEXT, "정령 바꾸기", Game.goto.bind(&"select"), 480, 96)
		_menu(menu, Art.ICON_HOME, "처음으로", Game.goto.bind(&"title"), 480, 96)
	_build_panel(body)
	resume.grab_focus.call_deferred()
	Sfx.play(&"click")


## 끝없는 밤은 이긴 판이라, 나갈 때도 끝 화면을 거쳐 기록과 기억을 남긴다
func _end_night() -> void:
	_toggle_pause()
	sim.result = sim.endless_won
	_show_end()


func _build_panel(parent: Control) -> void:
	var info := _panel(parent, Vector2(860, 640), 12)
	var head := HBoxContainer.new()
	head.add_theme_constant_override(&"separation", 20)
	info.add_child(head)
	var name := _label(head, sim.spirit.name, Style.HEADLINE - 4, (sim.spirit.color as Color).lightened(0.35))
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	head.add_child(Icon.row([[&"clock", "%d:%02d" % [int(sim.t) / 60, int(sim.t) % 60], "지난 시간", ""]], 40, 34))
	_label(head, "Lv %d" % sim.level, 36, Style.SPIRIT)
	info.add_child(_section("권능"))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 24)
	grid.add_theme_constant_override(&"v_separation", 10)
	info.add_child(grid)
	for p: Dictionary in sim.powers:
		var d: Dictionary = Powers.DEFS[p.id]
		var el: int = d.el[0]
		var color := Color("#F2C94C") if d.get("evo", false) else Powers.EL_COLORS[el]
		var h := HBoxContainer.new()
		h.custom_minimum_size.x = 390
		h.add_theme_constant_override(&"separation", 12)
		h.mouse_filter = Control.MOUSE_FILTER_PASS
		Tips.attach(h, Tips.power_card.bind(p.id, p.lv))
		var ic := Icon.medal(p.id, 64, color, "", el)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(ic)
		var v := VBoxContainer.new()
		v.add_theme_constant_override(&"separation", 0)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(v)
		var n := _label(v, d.name, 30, Style.IVORY)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var pips := _label(v, "●".repeat(p.lv) + "○".repeat(Powers.MAX_LEVEL - p.lv), 20, color.lightened(0.2))
		pips.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		grid.add_child(h)
	if sim.powers.is_empty():
		_label(info, "아직 없음", 28, Color(Style.IVORY, 0.5))
	var lines := _recipe_rows()
	if not lines.is_empty():
		info.add_child(_section("합성"))
		for line: Control in lines.slice(0, 4):
			info.add_child(line)
	info.add_child(_section("유물 · 원소"))
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 10)
	info.add_child(row)
	for id: StringName in sim.relics:
		var r: Dictionary = Powers.RELICS[id]
		var ic := Icon.medal(id, 56, Color("#F2C94C"), "", r.icon)
		Tips.attach(ic, Tips.relic_card.bind(id, sim.relics.duplicate()))
		row.add_child(ic)
	if not sim.relics.is_empty():
		var gap := Control.new()
		gap.custom_minimum_size.x = 20
		row.add_child(gap)
	for e in Powers.El.size():
		if sim.elements[e] == 0:
			continue
		row.add_child(Icon.make(e, 40, Color(0, 0, 0, 0), "%s 원소 %d개" % [Powers.EL_NAMES[e], sim.elements[e]]))
		_label(row, str(sim.elements[e]), 30, Powers.EL_COLORS[e].lightened(0.3))
	var tiers: Array = Powers.STARS.get(sim.spirit_id, [])
	if not tiers.is_empty():
		info.add_child(_section("별자리"))
		info.add_child(_star_row(tiers))
	if sim.rule != &"":
		var ru: Dictionary = Powers.RULES[sim.rule]
		var rl := _label(info, "섬 규칙 %s: %s" % [ru.name, ", ".join(ru.rows.map(func(r: Array) -> String: return "%s %s" % [r[2], r[1]]))], 24, Color("#F2C94C"))
		rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	for k in sim.synergies:
		var sy: Dictionary = Powers.SYNERGIES[k]
		var sl := _label(info, "조합 %s: %s" % [sy.name, sy.text], 24, Color("#F2C94C"))
		sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT


## 단마다 두 노드. 고른 것은 밝게, 안 고른 것은 흐리게, 아직 못 간 단은 더 흐리게.
func _star_row(tiers: Array) -> Control:
	var color: Color = Powers.SPIRITS[sim.spirit_id].color
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 6)
	for k in tiers.size():
		var gap := Label.new()
		gap.text = "Lv %d" % Powers.STAR_LEVELS[k]
		gap.add_theme_font_size_override(&"font_size", 20)
		gap.add_theme_color_override(&"font_color", Color(Style.IVORY, 0.5))
		gap.custom_minimum_size.x = 64
		gap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		gap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(gap)
		for s: Dictionary in tiers[k]:
			var ic := Icon.medal(s.id, 48, color, "", s.icon)
			ic.modulate.a = 1.0 if sim.stars.has(s.id) else (0.45 if k < sim.stars.size() else 0.25)
			Tips.attach(ic, Tips.star_card.bind(s.id, color))
			row.add_child(ic)
	return row


## 가진 권능으로 갈 수 있는 합성: (재료 Lv) + (짝 Lv) → (결과). 없는 재료는 흐리다.
func _recipe_rows() -> Array[Control]:
	var out: Array[Control] = []
	var seen := {}
	for p: Dictionary in sim.powers:
		for rc: Dictionary in Powers.recipes_with(p.id):
			if seen.has(rc.to) or sim.power_level(rc.to) > 0:
				continue
			seen[rc.to] = true
			var h := HBoxContainer.new()
			h.add_theme_constant_override(&"separation", 8)
			_label(h, rc.kind, 24, Color("#F2C94C"))
			_recipe_part(h, rc.a, "%d/%d" % [sim.power_level(rc.a), Powers.MAX_LEVEL])
			_label(h, "+", 26, Color(Style.IVORY, 0.7))
			var b_lv := sim.power_level(rc.b)
			var req_b := int(rc.get("sub_lv", Powers.MAX_LEVEL)) if not rc.both_max else Powers.MAX_LEVEL
			_recipe_part(h, rc.b, "%d/%d" % [b_lv, req_b])
			_label(h, "→", 26, Color(Style.IVORY, 0.7))
			_recipe_part(h, rc.to, Powers.DEFS[rc.to].name)
			out.append(h)
	return out


func _recipe_part(parent: Control, id: StringName, text: String) -> void:
	var lv := sim.power_level(id)
	var have := -1 if Powers.DEFS[id].get("evo", false) else (1 if lv > 0 else 0)
	parent.add_child(Tips.recipe_medal(id, 44, have, lv))
	_label(parent, text, 22, Color(Style.IVORY, 0.85))


## 판 안의 작은 소제목: 금색 글자와 옅은 선.
func _section(text: String) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override(&"separation", 14)
	var l := _label(h, text, 28, Style.GOLD)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var line := ColorRect.new()
	line.color = Color(Style.GOLD, 0.3)
	line.custom_minimum_size.y = 2
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(line)
	return h


const SCORE_ICONS: Array[StringName] = [
	&"clock", &"dmg", &"build", &"crown", &"chest", &"fear", &"villager", &"relic", &"count", &"relic", &"island", &"crown",
]


## 왼쪽 판에 점수 줄이 하나씩 올라가며 오른쪽 합계가 불어나고, 끝에 합계가 튄다.
func _score_burst(col: VBoxContainer) -> void:
	var body := _row(col, 28)
	var table := _panel(body, Vector2(820, 0), 8)
	var head := HBoxContainer.new()
	table.add_child(head)
	var who := _label(head, sim.spirit.name, 40, (sim.spirit.color as Color).lightened(0.35))
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_label(head, "%d:%02d  ·  Lv %d" % [int(sim.t) / 60, int(sim.t) % 60, sim.level], 32, Color(Style.IVORY, 0.8))
	table.add_child(_section("점수"))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override(&"h_separation", 18)
	grid.add_theme_constant_override(&"v_separation", 2)
	table.add_child(grid)
	var side := _panel(body, Vector2(520, 0), 10)
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	_label(side, "합계", 34, Color(Style.IVORY, 0.75))
	var total := _label(side, "0", Style.SCORE + 20, Color("#F2C94C"))
	var best_line := _label(side, " ", 32, Style.SPROUT)
	var memory_line := _label(side, " ", 34, Style.SPIRIT)
	var opened_line := _label(side, " ", 28, Style.GOLD)
	opened_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	opened_line.custom_minimum_size.x = 460
	var score := sim.score()
	var best := Game.best(sim.spirit_id)
	var is_best := not sim.practice and Game.record(sim.spirit_id, score)
	var opened := Game.add_run(sim)
	var gained := Meta.earned(score, sim.won(), sim.practice)
	Game.add_memory(gained)
	var tw := _end.create_tween()
	tw.tween_interval(0.6)
	var running := 0
	var parts := sim.score_parts()
	for i in parts.size():
		var p: Array = parts[i]
		var ic := Icon.make(SCORE_ICONS[mini(i, SCORE_ICONS.size() - 1)], 32)
		grid.add_child(ic)
		var row: Array[Control] = [ic,
			_label(grid, p[0], 28, Color(Style.IVORY, 0.85)),
			_label(grid, str(p[1]), 28),
			_label(grid, "+0", 28, Color("#F2C94C")),
		]
		(row[1] as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		(row[1] as Label).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		(row[2] as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		(row[3] as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		(row[3] as Label).custom_minimum_size.x = 130
		for c in row:
			c.modulate.a = 0.0
		var base := running
		running += int(p[2])
		var gain := row[3] as Label
		tw.tween_callback(func() -> void:
			for c in row:
				c.modulate.a = 1.0
			Sfx.play(&"click", 0.6, 1.0 + base / 4000.0))
		tw.tween_method(func(v: int) -> void:
			gain.text = "+%d" % v
			total.text = str(base + v), 0, int(p[2]), 0.25)
	tw.tween_callback(func() -> void:
		total.text = str(score)
		total.pivot_offset = total.size / 2.0
		total.scale = Vector2(1.5, 1.5)
		total.create_tween().tween_property(total, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		best_line.text = "최고 기록 경신" if is_best else "최고 기록 %d" % best
		memory_line.text = "기억 +%d · 보유 %d" % [gained, Game.memory()]
		opened_line.text = _opened_text(opened)
		Sfx.play(&"chime", 1.0, 1.4))


func _opened_text(opened: Array[StringName]) -> String:
	if opened.is_empty():
		return ""
	var names: Array[String] = []
	for id in opened:
		names.append(Powers.DEFS[id].name if Powers.DEFS.has(id) else Powers.RELICS[id].name)
	return "새로 열림: " + ", ".join(names)
