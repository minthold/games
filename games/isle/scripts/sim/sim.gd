class_name Sim
extends RefCounted
## 한 판의 규칙 전체(기획서 2·5장). 화면을 모른다: 화면은 값을 읽고 events를 받아 그린다.
## 같은 seed와 같은 입력이면 같은 판이 나온다(고정 틱 30Hz).

const TICK := 1.0 / 30.0
const DASH_CD := 3.0
const DASH_TIME := 0.2
const DASH_MULT := 3.5
## 정령마다 다른 조작
const BOLT_CHARGE_PER_M := 4.0
const BOLT_NOVA_DMG := 60.0
const BOLT_NOVA_R := 7.0
const BOLT_NOVA_N := 12
const BOLT_DASH_R := 1.5
const BOLT_DASH_DMG := 12.0
const RIVER_DROP := 0.3
const RIVER_LIFE := 5.0
const RIVER_MAX := 30
const RIVER_R := 1.4
const RIVER_DPS := 12.0
const RIVER_STILL_REGEN := 6.0
const RIVER_DASH_HEAL := 10.0
const RIVER_CLEANSE_CD := 15.0
const EARTH_STAND_MAX := 3.0
const EARTH_GUARD := 0.4
const EARTH_QUAKE_EVERY := 2.0
const EARTH_SLAM_R := 4.5
const EARTH_SLAM_DMG := 45.0
const EARTH_SLAM_PUSH := 3.0
const EARTH_SLAM_GUARD := 0.3
const SHADE_DASH_TIME := 0.35
const SHADE_DASH_R := 1.6
const SHADE_ROOT := 1.5
const SHADE_VEIL := 1.5
const SHADE_CRIT := 2.5
const SHADE_ROOT_FEAR := 0.015
const GREEN_SPROUT_EVERY := 2.5
const GREEN_SPROUT_LIFE := 20.0
const GREEN_SPROUT_MAX := 10
const GREEN_SPROUT_R := 1.8
const GREEN_SPROUT_DMG := 8.0
const GREEN_BLOCK_R := 4.0
const GREEN_DASH_HEAL := 6.0
const THUNDER_WARRIORS := 3
const THUNDER_HIT_EVERY := 0.6
const THUNDER_HIT_DMG := 11.0
const THUNDER_REACH := 2.6
const THUNDER_RING := 1.8
const THUNDER_FALL := 0.15
const THUNDER_DASH_R := 3.0
const THUNDER_DASH_DMG := 25.0
const OCEAN_COAST := 3.0
const OCEAN_BOOST := 1.4
const OCEAN_BITE_DMG := 22.0
const OCEAN_BITE_R := 12.0
const OCEAN_PULL_R := 6.0
const OCEAN_DASH_R := 3.2
const OCEAN_DASH_DMG := 40.0
const DREAM_BLINK := 6.0
const DREAM_BLINK_R := 4.0
const DREAM_BLINK_DMG := 20.0
const DREAM_DREAD := 2.0
const DREAM_PULSE_EVERY := 4.0
const DREAM_PULSE_R := 5.0
const DREAM_FEAR_PER_DMG := 0.00025
const DREAM_VEIL := 0.5
const RUN_SECONDS := 20.0 * 60.0
## 연습 섬: 10분, 쫓는 적 60%·체력 75%, 보스는 5분에 한 번(약하게)
const PRACTICE_SECONDS := 10.0 * 60.0
const PRACTICE_RATE := 0.6
const PRACTICE_HP := 0.75
## 침략 카드 한 바퀴(약탈 → 건설 → 탐험 실행 후 카드가 한 칸씩 밀림)
## 시간이 지날수록 사이클이 짧아져(40초 → 최소 24초) 중후반 압박을 유지한다.
const CYCLE := 40.0
const CYCLE_MIN := 24.0
const CYCLE_DECAY := 1.0
const FIRST_CYCLE := 24.0
const ISLAND_HP := 16
const HP_WARN_RATIO := 0.30
const HP_CRIT_RATIO := 0.15
const ISLAND_WARN_HP := 4
const ISLAND_CRIT_HP := 2
const BLIGHT_CASCADE_MAX := 1
const FEAR_PER_STAGE := 35.0
const TOTEM_R := 5.5
const TOTEM_PLACE_R := 4.0
const TOTEM_PLACE_DMG := 28.0
const TOTEM_PLACE_PUSH := 3.5
const MAX_TOTEMS := 6
const SPIRIT_R := 0.6
const ORB_CAP := 300
## 구슬 값이 이 이상이면 한 단계 큰 구슬(화면: 하늘 → 초록 → 금 → 붉은 보라)
const ORB_TIERS: Array[int] = [1, 5, 20, 60]
## 정착지 단계: 천막, 마을, 도시
const STAGE_NAMES: Array[String] = ["천막", "마을", "도시"]
const STAGE_HP: Array[float] = [40.0, 110.0, 260.0]
const STAGE_FEAR: Array[float] = [1.0, 2.5, 5.0]
const STAGE_XP: Array[int] = [4, 10, 24]
const SETTLE_GAP := 4.0
## 정령 체력 자연 회복(초당)
const REGEN := 1.0
## 보스가 나오는 때(초). 기획서 5.3
const BOSS_TIMES: Array[float] = [300.0, 600.0, 900.0]
## 끝없는 밤: 1분마다 곱으로 쌓인다(5분이면 체력 약 6.4배)
const NIGHT_RATE := 0.25
const NIGHT_HP := 0.45
const NIGHT_DMG := 0.3
const NIGHT_BOSS_EVERY := 120.0
const BOSS_NAMES: Array[String] = ["개척단장", "총독", "정복 함대 제독"]
## 1분마다 금빛 엘리트. 잡으면 보물상자(홀수 번째는 유물, 짝수 번째는 회복 + 빛 구슬)
const ELITE_EVERY := 60.0
const CHEST_R := 1.5
const ELITE_MAX := 3
## 보스 기술: 내려찍기 예고 원(1.2초 뒤 터짐, 대시로 피함)과 부하 부르기를 번갈아
const BOSS_SKILL_CD := 5.0
const SLAM_DELAY := 1.2
const SLAM_R := 3.0
const SLAM_DMG := 28.0
## 보스마다 다른 기술 차례(번갈아 씀)
const BOSS_SKILLS: Array = [[&"slam", &"summon"], [&"charge", &"slam", &"runners"], [&"ring", &"charge", &"guards"]]
const BOSS_SKILL_TEXT: Array[String] = ["내려찍기 · 부하 부르기", "돌진 · 내려찍기 · 날쌘 부하", "불의 고리 · 돌진 · 궁수와 방패병"]
## 보스 2페이즈(체력 50% 이하 도달 시 1회 발동, 침략 기믹 연동)
const BOSS_PHASE2: Array[Dictionary] = [
	{name = "긴급 상륙", kind = &"explorers", n = 6, text = "개척단장이 해안에 탐험가 6명을 긴급 상륙시켰습니다!"},
	{name = "요새 증축", kind = &"promote", n = 3, text = "총독이 정착지를 승급시키고 방패병 호위대를 불렀습니다!"},
	{name = "함대 포격", kind = &"barrage", n = 6, text = "제독이 정령과 약탈 지역에 함대 포격을 퍼붓습니다!"},
]
## 중반 위기 웨이브(3분 / 8분 / 14분): 특수 부대 돌격, 버티면 공포·구슬 보상
const CRISIS_WAVES: Array[Dictionary] = [
	{time = 180.0, dur = 25.0, name = "해안 포위 상륙", kind = EnemySim.Kind.RUNNER, count = 24, fear = 3.0, orbs = 6, xp = 8},
	{time = 480.0, dur = 30.0, name = "폭탄병 돌격대", kind = EnemySim.Kind.BOMBER, count = 16, fear = 4.0, orbs = 8, xp = 12},
	{time = 840.0, dur = 30.0, name = "철갑 정예 부대", kind = EnemySim.Kind.SHIELD, count = 14, fear = 5.0, orbs = 10, xp = 16},
]
const CHARGE_DELAY := 1.0
const RING_DELAY := 1.5
## 궁수: 몇 초마다 정령 자리에 화살비 예고 원. 폭탄병: 가까이 오면 터지는 예고 원(침략자도 다침).
const ARCHER_CD := 3.5
const ARROW_R := 1.2
const ARROW_DELAY := 0.9
const ARROW_DMG := 7.0
const BOMB_TRIGGER := 2.2
const BOMB_R := 2.6
const BOMB_DELAY := 0.8
const BOMB_DMG := 18.0
const HAZARD_MAX := 48
## 섬의 사건: 1~2분마다 지도 어딘가에 생긴다
const SITE_FIRST := 75.0
const SITE_GAP := Vector2(70.0, 110.0)
const SITE_LIFE := 50.0
const SITE_R := 2.4
const ALTAR_HOLD := 2.0
const ALTAR_COST := 0.15
const CURSE_TIME := 30.0
const CURSE_HP := 1.5
const CURSE_RATE := 1.6
const RESCUE_HEAL := 0.3
const RESCUE_FEAR := 3.0
const SITE_KINDS: Array[StringName] = [&"altar", &"curse", &"rescue"]
const SITE_NAMES := {&"altar": "성지 제단", &"curse": "저주 상자", &"rescue": "길 잃은 섬사람"}
## 공포가 한 단계의 1/3 찰 때마다 공포 카드 1장(단계가 오르는 칸은 단계 효과로 대신)
const FEAR_PER_CARD := FEAR_PER_STAGE / 3.0
const FEAR_CARDS := {
	&"flee": {name = "겁에 질린 무리", text = "4초 동안 침략자가 정령에게서 달아납니다"},
	&"freeze": {name = "얼어붙은 탐험", text = "탐험가가 모두 8초 동안 멈춥니다"},
	&"halt": {name = "주저하는 일꾼", text = "다음 건설 1번이 취소됩니다"},
	&"rout": {name = "무너진 기세", text = "다친 침략자가 겁에 질려 쓰러집니다"},
	&"abandon": {name = "버려진 천막", text = "가장 가까운 천막 하나가 버려집니다"},
	&"shriek": {name = "공포의 비명", text = "정령 둘레 8m 적이 모두 3초 동안 묶입니다"},
	&"shrink": {name = "무너지는 마을", text = "가장 가까운 마을이 천막으로 줄어듭니다"},
	&"harvest": {name = "흩어진 전리품", text = "섬의 빛 구슬이 모두 정령에게 날아옵니다"},
	&"omen": {name = "불길한 징조", text = "다음 약탈 1번이 취소됩니다"},
	&"rally": {name = "용기 얻은 섬사람", text = "섬사람 마을마다 섬사람 +1"},
	&"calm": {name = "숨 고르기", text = "정령 체력이 가득 찹니다"},
	&"spoils": {name = "버려진 보급품", text = "유물 하나를 고릅니다"},
	&"stampede": {name = "짓밟힌 진영", text = "정령 둘레 10m 침략자가 모두 25 피해를 받습니다"},
	&"disarm": {name = "버려진 무기", text = "궁수와 폭탄병이 모두 달아납니다"},
	&"hush": {name = "고요한 바다", text = "다음 탐험 1번이 취소됩니다"},
	&"renew": {name = "되살아나는 땅", text = "가장 오염된 땅의 오염 하나가 사라집니다"},
	&"collapse": {name = "갈라지는 성벽", text = "가장 가까운 도시 체력이 절반이 됩니다"},
	&"ward": {name = "정령의 장막", text = "4초 동안 침략자에게 다치지 않습니다"},
	&"panic": {name = "겁먹은 일꾼들", text = "모든 정착지 체력이 4분의 1 깎입니다"},
	&"insight": {name = "흩어진 기억", text = "정령 둘레에 큰 빛 구슬 6개가 떨어집니다"},
}
## 섬사람 마을: 둘레 침략자와 정착지에 맞서 싸운다
const VILLAGE_R := 4.0
## 성지(한 지역 토템 2개) 안에서 정령 초당 회복
const SACRED_REGEN := 2.5
## 「권능 단련」 카드: 모든 권능 피해 +
const HONE := 0.08

var rng := RandomNumberGenerator.new()
var island: Island
var flow: FlowField
var enemies: EnemySim
var spirit_id: StringName
var spirit: Dictionary
var max_enemies := 1500

const HURT_NAMES := {
	&"contact": "침략자 접촉",
	&"arrow": "궁수 화살",
	&"bomb": "폭탄병 자폭",
	&"charge": "보스 돌진",
	&"ring": "보스 고리 강타",
	&"slam": "보스 포격·충격파",
}

var t := 0.0
var tick_n := 0
var result: StringName = &""
var last_hurt_kind: StringName = &""
var last_hurt_dmg := 0.0
var last_hurt_blight := false
var last_blight_region := -1
var last_blight_from := -1

var pos := Vector2.ZERO
var prev_pos := Vector2.ZERO
var facing := Vector2.RIGHT
var hp := 120.0
var max_hp := 120.0
var hurt := 0.0
var dash_cd := 0.0
var dash_t := 0.0
var dash_dir := Vector2.RIGHT
var dash_max := 1
var dash_charges := 1
var charge := 0.0
var trail: Array[Dictionary] = []
var stand := 0.0
var veil := 0.0
var _trail_acc := 0.0
var _quake_acc := 0.0
var _river_cleanse_cd := 0.0
var sprouts: Array[Dictionary] = []
var _sprout_acc := 0.0
var _sprout_id := 0
var warriors := 0
var _warrior_acc := 0.0
var coastal := false
var _bite_acc := 0.0
var _dread_acc := 0.0
var speed_bonus := 0.0
var magnet := 3.0
var dmg_bonus := 0.0
var mod_lv := {}

var xp := 0
var level := 1
var xp_next := 6
## 고를 레벨업이 남아 있으면 판이 멈춘다(hold_levelups=true면 모았다가 한꺼번에 선택)
var pending_levelups := 0
var choices: Array[Dictionary] = []
var hold_levelups := false
var auto_chest := false

## 가진 권능: {id, lv, cd}
var powers: Array[Dictionary] = []
## 원소 결정·유물로 더한 원소
var bonus_el := PackedInt32Array()
var elements := PackedInt32Array()
var innate_tier := 0
var _innate_cd := 6.0

var totems := PackedVector2Array()
## 카드로 얻어 보유 중인 토템(Q키·우클릭으로 원하는 자리에 설치)
var totem_charges := 0
## 정착지: {id, pos, stage, hp, region, spawn, hit}
var settlements: Array[Dictionary] = []
var _next_id := 1
var region_blight := PackedInt32Array()
var island_hp := ISLAND_HP

## 침략 카드: 땅 종류(-1 = 비어 있음)
var card_ravage := -1
var card_build := -1
var card_explore := -1
var next_cycle := FIRST_CYCLE
var cycle_span := FIRST_CYCLE
var cycles := 0
var _deck: Array[int] = []
var crisis_n := 0
var crisis_t := 0.0
var crisis_idx := -1
## 별자리 3단계 메커니즘 변형 플래그
var star_charge_dash := false
var star_totem_arc := false
var star_trail_heal := 0.0
var star_stand_siege := 0.0
var star_slam_heal := 0.0
var star_veil_nova := false
var star_sprout_boom := false
var star_forest_surge := 0.0
var star_war_rally := false
var star_coast_surge := false
var star_inland_tide := false
var star_dread_burst := 0.0

var fear := 0.0
var fear_stage := 0

var orb_pos := PackedVector2Array()
var orb_val := PackedInt32Array()
## 원소 결정: 적이 떨구고, 주우면 원소 +1(다 깨운 뒤엔 기본 능력)
var shard_pos := PackedVector2Array()
var shard_el := PackedInt32Array()
var shards_got := 0

var proj_pos := PackedVector2Array()
var proj_vel := PackedVector2Array()
var proj_dmg := PackedFloat32Array()
var proj_life := PackedFloat32Array()
var proj_pierce := PackedInt32Array()
var proj_bounce := PackedInt32Array()
var proj_last := PackedInt32Array()
## 그림용: 원소 번호, 합성 권능이면 Powers.LOOK_EVO를 더한다
var proj_look := PackedInt32Array()
## 투사체 비행 궤도(0=직선, 1=나선 회오리, 2=부메랑, 3=유도 추적) 및 명중 밀치기·소폭발 반경
var proj_flight := PackedInt32Array()
var proj_push := PackedFloat32Array()
var proj_pop := PackedFloat32Array()
var proj_src: Array[StringName] = []

## 장판: {pos, r, dps, life}
var zones: Array[Dictionary] = []
var _area_tick := 0.0

var kills := 0
var razed := 0
## 화면에 알릴 일들. 화면이 take_events()로 가져간다.
var events: Array[Dictionary] = []

var _spawn_acc := 0.0
var practice := false
var run_seconds := RUN_SECONDS
var boss_n := 0
var boss_kills := 0
var elite_kills := 0
var next_elite := ELITE_EVERY
var elite_max := 0.0
var chests: Array[Dictionary] = []
var chests_opened := 0
var hazards: Array[Dictionary] = []
var _chest_id := 0
var sites: Array[Dictionary] = []
var next_site := SITE_FIRST
var curse_t := 0.0
var escort := false
var sites_done := 0
var _site_id := 0
var _boss_cd := 3.0
var _boss_skill_n := 0
var _boss_warned := 0
## 열린 내재 권능 효과(_recount_elements가 채움)
var innate_speed := 0.0
var innate_regen := 0.0
var innate_contact := 1.0
var innate_guard := 1.0
var innate_cast: Dictionary = {}
var fear_mult := 1.0
var reach_mult := 1.0
var _cleanse_cd := 0.0
var boss_max := 0.0
var _flow_at := Vector2(INF, INF)

var villages: Array[Dictionary] = []
var sacred := PackedByteArray()
var fear_cards := 0
var cards_played := 0
var skip_build := 0
var skip_ravage := 0
var skip_explore := 0
## 공포 카드 덮음(판마다 섞어 겹치지 않게 뽑는다)
var _fear_deck: Array[StringName] = []
var vacuum := 0.0
var fused := 0
## 레벨업·유물 카드 다시 뽑기, 카드 빼기(영구 강화). 뺀 카드는 이번 판에 다시 안 나온다.
var rerolls := 0
var banishes := 0
var banished := {}
## 끝없는 밤: 이긴 뒤에도 이어 간다. 시간이 갈수록 침략자가 세지고 보스가 다시 온다.
var endless := false
var endless_from := 0.0
var endless_won := &""
var _night_boss := 0.0
## 아직 해금하지 않은 권능·유물(카드에 안 나옴), 이번 판에 얻은 권능·유물(도감)
var locked: Array[StringName] = []
var seen := {}
var _card_rng := RandomNumberGenerator.new()
## 유물(보스·도시를 부수면 3개 가운데 하나, 레벨업 카드로도 가끔)
var relics: Array[StringName] = []
var relic_offers := 0
## 정령 별자리: 고른 노드, 아직 안 고른 단 수
var stars: Array[StringName] = []
var star_offers := 0
var synergies: Array[StringName] = []
var rule := &""
var rule_spawn := 1.0
var rule_hp := 1.0
var rule_cycle := 1.0
var shard_mult := 1.0
var elite_every := ELITE_EVERY
var site_gap := 1.0
var max_totems := MAX_TOTEMS
var cd_relic := 1.0
var regen_relic := 0.0
var taken_relic := 1.0
## 권능 모양·조건 유물 (Powers.RELICS fx)
var relic_forks := 0
var relic_strikes := 0
var relic_pierce := 0
var relic_orbs := 0
var relic_bounce := 0
var rush_dmg := 0.0
var rush_t := 0.0
var low_dmg := 0.0
var still_cd := 0.0
var run_cd := 0.0
var pop_chance := 0.0
var leech := 0.0
var siege_relic := 0.0
var xp_mult := 1.0
var _xp_carry := 0.0
## 치명타 · 범위 보너스 · 계약 · 스킬별 피해량 집계
var crit_chance := 0.08
var crit_mult := 1.75
var crit_hits := 0
var area_bonus := 0.0
var pacts: Array[StringName] = []
var dmg_by := {}
var total_dmg := 0.0


func _init(seed_value: int, spirit_in: StringName = &"bolt", enemy_cap := 1500, practice_in := false, meta := {}, locked_in: Array[StringName] = []) -> void:
	locked = locked_in
	rng.seed = seed_value
	practice = practice_in
	run_seconds = PRACTICE_SECONDS if practice else RUN_SECONDS
	island = Island.new(seed_value)
	flow = FlowField.new(island)
	enemies = EnemySim.new(island)
	spirit_id = spirit_in
	spirit = Powers.SPIRITS[spirit_in]
	max_enemies = enemy_cap
	max_hp = spirit.hp
	fear_mult = spirit.get("fear_mult", 1.0)
	reach_mult = spirit.get("reach", 1.0)
	dash_max = spirit.get("dash_max", 1)
	dash_charges = dash_max
	if spirit_in == &"shade":
		enemies.crit_rooted = SHADE_CRIT
	if spirit_in == &"thunder":
		warriors = THUNDER_WARRIORS
	hp = max_hp
	bonus_el.resize(Powers.El.size())
	elements.resize(Powers.El.size())
	region_blight.resize(Island.REGIONS)
	sacred.resize(Island.REGIONS)
	_card_rng.seed = seed_value * 31 + 7
	pos = _nearest_land(Vector2.ZERO)
	prev_pos = pos
	totems.append(pos)
	_place_villages(seed_value)
	_recount_sacred()
	if spirit.has("fx"):
		_apply_fx(spirit.fx)
	_add_power(spirit.start)
	_refill_deck()
	card_explore = _deck.pop_back()
	flow.build(pos)
	_flow_at = pos
	if not meta.is_empty():
		var fx := Meta.fx_for(meta)
		_apply_fx(fx)
		rerolls = int(fx.get("reroll", 0))
		banishes = int(fx.get("banish", 0))
		dash_charges = dash_max
		if fx.get("offer", 0) > 0:
			_offer_relic()


func take_events() -> Array[Dictionary]:
	var out := events
	events = []
	return out


func is_rule_offer() -> bool:
	return not choices.is_empty() and choices[0].type == &"rule"


func paused() -> bool:
	return result != &"" or (pending_levelups > 0 and (not hold_levelups or is_rule_offer()))


# ── 한 틱 ────────────────────────────────────────────────

func step(move: Vector2) -> void:
	if paused():
		return
	tick_n += 1
	t += TICK
	_move_spirit(move)
	if pos.distance_squared_to(_flow_at) > 4.0 or tick_n % 15 == 0:
		flow.build(pos)
		_flow_at = pos
	_spawn_chasers()
	_tick_crisis()
	_spawn_boss()
	_spawn_elite()
	_boss_skills()
	_invader_skills()
	_tick_hazards()
	_open_chests()
	_tick_sites()
	enemies.step(TICK, flow, pos, SPIRIT_R, region_blight)
	for at in enemies.settle_arrived(0.9):
		_found(at)
	_take_contact()
	_settlement_spawns()
	_villagers_fight()
	_run_powers()
	_run_style()
	_run_innate()
	_move_projectiles()
	_area_tick += TICK
	if _area_tick >= 0.25:
		_tick_zones(_area_tick)
		_area_tick = 0.0
	_sweep()
	_move_orbs()
	_move_shards()
	if t >= next_cycle:
		_invade()
	_check_end()


## Space·패드 A: 바라보는 쪽으로 짧게 돌진, 그동안 접촉 피해 없음.
func dash() -> bool:
	if dash_charges <= 0 or paused() or result != &"":
		return false
	dash_charges -= 1
	if rush_dmg > 0.0:
		rush_t = Powers.RUSH_TIME
	if dash_cd <= 0.0:
		dash_cd = DASH_CD
	match spirit_id:
		&"earth":
			dash_t = EARTH_SLAM_GUARD
			dash_dir = Vector2.ZERO
			_shock(EARTH_SLAM_R, EARTH_SLAM_DMG, EARTH_SLAM_PUSH, 0.8)
			if star_slam_heal > 0.0:
				hp = minf(max_hp, hp + star_slam_heal)
			events.append({type = &"earth_slam", at = pos, r = EARTH_SLAM_R})
			return true
		&"shade":
			dash_t = SHADE_DASH_TIME
			veil = SHADE_VEIL
		&"river":
			dash_t = DASH_TIME
			hp = minf(max_hp, hp + RIVER_DASH_HEAL)
		&"green":
			dash_t = DASH_TIME
			hp = minf(max_hp, hp + GREEN_DASH_HEAL)
		&"thunder":
			dash_t = DASH_TIME
			_shock(THUNDER_DASH_R, THUNDER_DASH_DMG * (1.0 + 0.25 * warriors), 1.5, 0.0)
			fear += 0.2 * fear_mult
			events.append({type = &"rally", at = pos, r = THUNDER_DASH_R})
		&"ocean":
			dash_t = EARTH_SLAM_GUARD
			dash_dir = Vector2.ZERO
			for e in enemies.query_circle(pos, OCEAN_PULL_R):
				var np := enemies.pos[e].lerp(pos, 0.7)
				if enemies.kind[e] != EnemySim.Kind.BOSS and island.is_land(np):
					enemies.pos[e] = np
				if enemies.pos[e].distance_squared_to(pos) <= OCEAN_DASH_R * OCEAN_DASH_R:
					_deal_enemy(e, OCEAN_DASH_DMG, enemies.pos[e], &"dash")
					enemies.root[e] = maxf(enemies.root[e], 0.6)
			for s in settlements:
				if s.pos.distance_to(pos) < OCEAN_DASH_R + 1.0:
					_deal_settlement(s, OCEAN_DASH_DMG, s.pos, &"dash")
			events.append({type = &"ocean_pull", at = pos, r = OCEAN_PULL_R})
			return true
		&"dream":
			var from := pos
			for k in 12:
				var p := from + facing * DREAM_BLINK * (k + 1) / 12.0
				if island.is_land(p):
					pos = p
			veil = DREAM_VEIL
			for e in enemies.query_circle(pos, DREAM_BLINK_R):
				_deal_enemy(e, DREAM_BLINK_DMG, enemies.pos[e], &"dash")
				enemies.dread[e] = DREAM_DREAD
			fear += 0.3 * fear_mult
			events.append({type = &"dream_blink", from = from, at = pos, r = DREAM_BLINK_R})
			return true
		_:
			dash_t = DASH_TIME
	dash_dir = facing
	events.append({type = &"dash", at = pos})
	return true


## Q·우클릭: 보유 중인 토템 1개를 현재 자리에 설치하고 충격파로 주변 적을 밀어낸다.
func place_totem() -> bool:
	if totem_charges <= 0 or paused() or result != &"" or totems.size() >= max_totems:
		return false
	totem_charges -= 1
	totems.append(pos)
	_shock(TOTEM_PLACE_R, TOTEM_PLACE_DMG, TOTEM_PLACE_PUSH, 0.5)
	events.append({type = &"totem", at = pos, shock = true})
	_recount_sacred()
	return true


func current_cycle() -> float:
	return maxf(CYCLE_MIN, CYCLE - CYCLE_DECAY * (t / 60.0)) * rule_cycle


func _move_spirit(move: Vector2) -> void:
	prev_pos = pos
	if hurt > 0.0:
		hurt -= TICK
	if move.length_squared() > 1.0:
		move = move.normalized()
	if move.length_squared() > 0.01:
		facing = move.normalized()
	var speed: float = spirit.speed * (1.0 + speed_bonus + innate_speed)
	if in_blight():
		speed *= 0.85
	if dash_charges < dash_max:
		dash_cd -= TICK
		if dash_cd <= 0.0:
			dash_charges += 1
			dash_cd = DASH_CD if dash_charges < dash_max else 0.0
	if dash_t > 0.0:
		dash_t -= TICK
		if dash_dir != Vector2.ZERO:
			move = dash_dir
			speed *= DASH_MULT
	var np := pos + move * speed * TICK
	if island.is_land(np):
		pos = np
	elif island.is_land(Vector2(np.x, pos.y)):
		pos = Vector2(np.x, pos.y)
	elif island.is_land(Vector2(pos.x, np.y)):
		pos = Vector2(pos.x, np.y)


func near_totem() -> bool:
	for tp in totems:
		if tp.distance_squared_to(pos) < TOTEM_R * TOTEM_R:
			return true
	return false


## 정령 고향 땅(햇살 강: 습지) 위인가
func on_home() -> bool:
	var home: int = spirit.get("home", -1)
	if home < 0:
		return false
	var r := island.region_at(pos)
	return r >= 0 and island.region_land[r] == home


func in_sacred() -> bool:
	var r := island.region_at(pos)
	return r >= 0 and sacred[r] == 1


func in_blight() -> bool:
	var r := island.region_at(pos)
	return r >= 0 and region_blight[r] > 0


func _take_contact() -> void:
	var holy := in_sacred()
	hp = minf(max_hp, hp + (REGEN + innate_regen + regen_relic + (SACRED_REGEN if holy else 0.0)) * TICK)
	if enemies.contact_dps <= 0.0 or dash_t > 0.0 or veil > 0.0:
		return
	var dps: float = minf(enemies.contact_dps, 22.0) * night_mult(NIGHT_DMG) * spirit.get("taken", 1.0) * innate_contact * (innate_guard if near_totem() else 1.0) * (1.25 if in_blight() else 1.0) * taken_relic
	if holy:
		dps *= spirit.get("sacred_guard", 1.0)
	dps *= 1.0 - EARTH_GUARD * stand / EARTH_STAND_MAX
	var hit := dps * TICK
	hp -= hit
	last_hurt_kind = &"contact"
	last_hurt_dmg = hit
	last_hurt_blight = in_blight()
	if hurt <= 0.0:
		hurt = 0.3
		events.append({type = &"hurt"})


## 시간이 갈수록 해안에서 쫓는 적이 늘어난다. 공포 1단계부터 줄어든다.
func _spawn_chasers() -> void:
	var minute := t / 60.0
	var rate := (1.5 + minute * 2.5 + minute * minute * 0.12) * (PRACTICE_RATE if practice else 1.0) * (CURSE_RATE if curse_t > 0.0 else 1.0) * rule_spawn * night_mult(NIGHT_RATE)
	_spawn_acc += rate * TICK
	while _spawn_acc >= 1.0:
		_spawn_acc -= 1.0
		if enemies.count >= max_enemies:
			continue
		var scale := (1.0 + minute * 0.15) * (PRACTICE_HP if practice else 1.0) * (CURSE_HP if curse_t > 0.0 else 1.0) * rule_hp * night_mult(NIGHT_HP)
		var k := _chaser_kind(minute)
		var at := _ring_point()
		enemies.spawn(k, at, scale)
		if k == EnemySim.Kind.RUNNER:
			for j in 3:
				if enemies.count < max_enemies:
					enemies.spawn(k, at + Vector2.from_angle(TAU * j / 3.0) * 0.9, scale)


## 쫓는 적 종류: 시간이 갈수록 섞인다(날쌘 무리 1분 30초, 궁수 3분, 폭탄병 4분, 방패병 6분부터)
func _chaser_kind(minute: float) -> EnemySim.Kind:
	var roll := rng.randf()
	var mix: Array = [
		[EnemySim.Kind.BRUTE, clampf((minute - 2.0) * 0.025, 0.0, 0.15)],
		[EnemySim.Kind.RUNNER, 0.05 if minute >= 1.5 else 0.0],
		[EnemySim.Kind.ARCHER, clampf((minute - 3.0) * 0.02, 0.0, 0.08)],
		[EnemySim.Kind.BOMBER, clampf((minute - 4.0) * 0.02, 0.0, 0.07)],
		[EnemySim.Kind.SHIELD, clampf((minute - 6.0) * 0.015, 0.0, 0.08)],
	]
	for m in mix:
		if roll < m[1]:
			return m[0]
		roll -= m[1]
	return EnemySim.Kind.SOLDIER


## 끝없는 밤이 이어진 분마다 더해지는 배율
func night_mult(per_minute: float) -> float:
	return pow(1.0 + per_minute, (t - endless_from) / 60.0) if endless else 1.0


func go_endless() -> void:
	if endless or not result in [&"fear", &"survive"]:
		return
	endless = true
	endless_won = result
	endless_from = t
	_night_boss = t + NIGHT_BOSS_EVERY
	result = &""
	enemies.scatter = 4.0
	events.append({type = &"endless"})


func won() -> bool:
	return endless or result in [&"fear", &"survive"]


func _spawn_boss() -> void:
	if endless:
		if t >= _night_boss - 5.0 and _boss_warned == boss_n:
			_boss_warned += 1
			events.append({type = &"boss_warn", name = BOSS_NAMES[boss_n % BOSS_NAMES.size()], skills = BOSS_SKILL_TEXT[boss_n % BOSS_NAMES.size()]})
		if t < _night_boss:
			return
		_night_boss += NIGHT_BOSS_EVERY
		var night_scale := (1.0 + boss_n * 0.9) * night_mult(NIGHT_HP)
		var nb := enemies.spawn(EnemySim.Kind.BOSS, _ring_point(), night_scale)
		enemies.aux[nb] = boss_n % BOSS_NAMES.size()
		boss_max = EnemySim.KINDS[EnemySim.Kind.BOSS].hp * night_scale
		events.append({type = &"boss", n = boss_n % BOSS_NAMES.size(), name = BOSS_NAMES[boss_n % BOSS_NAMES.size()]})
		boss_n += 1
		return
	var limit := 1 if practice else BOSS_TIMES.size()
	if _boss_warned == boss_n and boss_n < limit and t >= BOSS_TIMES[boss_n] - 5.0:
		_boss_warned += 1
		events.append({type = &"boss_warn", name = BOSS_NAMES[boss_n], skills = BOSS_SKILL_TEXT[boss_n]})
	if boss_n >= (1 if practice else BOSS_TIMES.size()) or t < BOSS_TIMES[boss_n]:
		return
	var scale := (1.0 + boss_n * 0.9) * (0.6 if practice else 1.0)
	var b := enemies.spawn(EnemySim.Kind.BOSS, _ring_point(), scale)
	enemies.aux[b] = boss_n
	boss_max = EnemySim.KINDS[EnemySim.Kind.BOSS].hp * scale
	events.append({type = &"boss", n = boss_n, name = BOSS_NAMES[boss_n]})
	boss_n += 1


func _spawn_elite() -> void:
	if t < next_elite:
		return
	next_elite += elite_every
	var alive := 0
	for i in enemies.count:
		if enemies.kind[i] == EnemySim.Kind.ELITE:
			alive += 1
	if alive >= ELITE_MAX:
		return
	var scale := (1.0 + t / 240.0) * (0.7 if practice else 1.0)
	var at := _ring_point()
	enemies.spawn(EnemySim.Kind.ELITE, at, scale)
	elite_max = EnemySim.KINDS[EnemySim.Kind.ELITE].hp * scale
	events.append({type = &"elite", at = at})


func _tick_crisis() -> void:
	if crisis_t > 0.0:
		crisis_t -= TICK
		if crisis_t <= 0.0 and crisis_idx >= 0:
			var w: Dictionary = CRISIS_WAVES[crisis_idx]
			fear += float(w.fear) * fear_mult
			for k in int(w.orbs):
				_drop(pos + Vector2.from_angle(TAU * k / float(w.orbs)) * 2.0, int(w.xp))
			events.append({type = &"crisis_clear", name = w.name, fear = w.fear})
			crisis_idx = -1
	if practice or crisis_n >= CRISIS_WAVES.size():
		return
	var next_w: Dictionary = CRISIS_WAVES[crisis_n]
	if t < float(next_w.time):
		return
	crisis_idx = crisis_n
	crisis_n += 1
	crisis_t = float(next_w.dur)
	var scale := (1.0 + (t / 60.0) * 0.15) * rule_hp * night_mult(NIGHT_HP)
	var count := int(next_w.count)
	for k in count:
		if enemies.count >= max_enemies:
			break
		var ang := TAU * float(k) / float(count)
		var at := pos + Vector2.from_angle(ang) * 14.0
		if not island.is_land(at):
			at = _ring_point()
		enemies.spawn(int(next_w.kind), at, scale)
	events.append({type = &"crisis_start", name = next_w.name, dur = next_w.dur})


func _boss_skills() -> void:
	if boss_max <= 0.0:
		return
	for i in enemies.count:
		if enemies.kind[i] != EnemySim.Kind.BOSS:
			continue
		if (enemies.aux[i] & 0x80) == 0 and enemies.hp[i] > 0.0 and enemies.hp[i] <= boss_max * 0.5:
			enemies.aux[i] |= 0x80
			_boss_phase2(i, enemies.aux[i] & 0x0F)
	_boss_cd -= TICK
	if _boss_cd > 0.0:
		return
	_boss_cd = BOSS_SKILL_CD
	for i in enemies.count:
		if enemies.kind[i] != EnemySim.Kind.BOSS:
			continue
		var list: Array = BOSS_SKILLS[mini(enemies.aux[i] & 0x0F, BOSS_SKILLS.size() - 1)]
		_boss_cast(i, list[_boss_skill_n % list.size()])
		_boss_skill_n += 1


func _boss_phase2(i: int, bkind: int) -> void:
	var p2: Dictionary = BOSS_PHASE2[mini(bkind, BOSS_PHASE2.size() - 1)]
	var bp := enemies.pos[i]
	events.append({type = &"boss_phase2", at = bp, kind = bkind, name = BOSS_NAMES[mini(bkind, BOSS_NAMES.size() - 1)], text = p2.text})
	match p2.kind:
		&"explorers":
			for k in int(p2.n):
				if enemies.count >= max_enemies:
					break
				var r := rng.randi() % Island.REGIONS
				var cells: Array = island.region_cells[r]
				var c: Vector2i = cells[rng.randi() % cells.size()]
				var e := enemies.spawn(EnemySim.Kind.EXPLORER, _coast_point(10.0), 1.0 + t / 600.0)
				enemies.goal[e] = Island.center_of(c)
		&"promote":
			var best_s := {}
			var best_d := INF
			for s in settlements:
				if s.stage < 2:
					var d := (s.pos as Vector2).distance_squared_to(bp)
					if d < best_d:
						best_d = d
						best_s = s
			if not best_s.is_empty():
				best_s.stage += 1
				best_s.hp = STAGE_HP[best_s.stage]
				events.append({type = &"grow", id = best_s.id})
			for k in int(p2.n):
				var p := bp + Vector2.from_angle(TAU * k / float(p2.n)) * 3.0
				if enemies.count < max_enemies and island.is_land(p):
					enemies.spawn(EnemySim.Kind.SHIELD, p, 1.0 + t / 600.0)
		&"barrage":
			for k in int(p2.n):
				var off := Vector2.from_angle(TAU * k / float(p2.n)) * 3.8
				hazards.append({at = pos + off, r = SLAM_R * 0.9, left = SLAM_DELAY + 0.15 * k, kind = &"slam"})
			events.append({type = &"slam_warn", at = pos})


func _boss_cast(i: int, skill: StringName) -> void:
	var bp := enemies.pos[i]
	match skill:
		&"slam":
			for k in 3:
				var off := Vector2.ZERO if k == 0 else Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(2.5, 5.0)
				hazards.append({at = pos + off, r = SLAM_R, left = SLAM_DELAY + 0.25 * k})
			events.append({type = &"slam_warn", at = pos})
		&"charge":
			# 정령을 지나 4m 더 가는 줄에 예고 원을 깔고, 터질 때 보스가 줄 끝으로 뛰어든다
			var dir := (pos - bp).normalized()
			var length := bp.distance_to(pos) + 4.0
			var end := bp
			var d := 2.0
			while d <= length:
				var p := bp + dir * d
				if not island.is_land(p):
					break
				hazards.append({at = p, r = 1.6, left = CHARGE_DELAY, full = CHARGE_DELAY, kind = &"charge"})
				end = p
				d += 2.0
			if end != bp:
				hazards[-1].leap = end
				hazards[-1].from = bp
				enemies.root[i] = CHARGE_DELAY
			events.append({type = &"slam_warn", at = pos})
		&"ring":
			# 정령 둘레 불의 고리: 가운데에 머물거나 대시로 빠져나간다
			for k in 10:
				var p := pos + Vector2.from_angle(TAU * k / 10.0) * 4.2
				hazards.append({at = p, r = 1.7, left = RING_DELAY, full = RING_DELAY, kind = &"ring"})
			events.append({type = &"slam_warn", at = pos})
		&"summon", &"runners", &"guards":
			var kinds: Array = {
				&"summon": [EnemySim.Kind.SOLDIER, 6],
				&"runners": [EnemySim.Kind.RUNNER, 8],
				&"guards": [EnemySim.Kind.ARCHER, 3],
			}[skill]
			for k in kinds[1]:
				var p := bp + Vector2.from_angle(TAU * k / kinds[1]) * 2.5
				if enemies.count < max_enemies and island.is_land(p):
					enemies.spawn(kinds[0], p, 1.0 + t / 600.0)
			if skill == &"guards":
				for k in 2:
					var p := bp + Vector2.from_angle(TAU * k / 2.0 + 0.8) * 3.5
					if enemies.count < max_enemies and island.is_land(p):
						enemies.spawn(EnemySim.Kind.SHIELD, p, 1.0 + t / 600.0)
			events.append({type = &"summon", at = bp})


## 궁수는 멀리서 화살비, 폭탄병은 가까이 와서 터진다.
func _invader_skills() -> void:
	for i in enemies.count:
		var k := enemies.kind[i]
		if k == EnemySim.Kind.ARCHER:
			if enemies.root[i] > 0.0:
				continue
			enemies.cd[i] -= TICK
			if enemies.cd[i] <= 0.0 and enemies.pos[i].distance_squared_to(pos) < 196.0:
				enemies.cd[i] = ARCHER_CD + rng.randf()
				if hazards.size() < HAZARD_MAX:
					var lead := (pos - prev_pos) / TICK * 0.4
					hazards.append({at = pos + lead, r = ARROW_R, left = ARROW_DELAY, full = ARROW_DELAY, kind = &"arrow", dmg = ARROW_DMG})
					events.append({type = &"arrow", from = enemies.pos[i], to = pos + lead, t = ARROW_DELAY})
		elif k == EnemySim.Kind.BOMBER and enemies.hp[i] > 0.0:
			if enemies.pos[i].distance_squared_to(pos) < BOMB_TRIGGER * BOMB_TRIGGER:
				hazards.append({at = enemies.pos[i], r = BOMB_R, left = BOMB_DELAY, full = BOMB_DELAY, kind = &"bomb", dmg = BOMB_DMG, foes = 30.0})
				enemies.hp[i] = 0.0


func _tick_hazards() -> void:
	var i := 0
	while i < hazards.size():
		var h := hazards[i]
		h.left -= TICK
		if h.left > 0.0:
			i += 1
			continue
		if dash_t <= 0.0 and veil <= 0.0 and pos.distance_to(h.at) < h.r:
			var hit: float = h.get("dmg", SLAM_DMG) * spirit.get("taken", 1.0) * taken_relic
			hp -= hit
			last_hurt_kind = h.get("kind", &"slam")
			last_hurt_dmg = hit
			last_hurt_blight = in_blight()
			hurt = 0.3
			events.append({type = &"hurt"})
		if h.has("foes"):
			for e in enemies.query_circle(h.at, h.r):
				if enemies.kind[e] != EnemySim.Kind.BOSS:
					enemies.damage(e, h.foes)
		if h.has("leap"):
			var b := -1
			for e in enemies.count:
				if enemies.kind[e] == EnemySim.Kind.BOSS and (b < 0 or enemies.pos[e].distance_squared_to(h.from) < enemies.pos[b].distance_squared_to(h.from)):
					b = e
			if b >= 0:
				enemies.pos[b] = h.leap
			events.append({type = &"charge", at = h.leap})
		match h.get("kind", &"slam"):
			&"bomb":
				events.append({type = &"bomb", at = h.at, r = h.r})
			&"arrow":
				pass
			_:
				events.append({type = &"slam", at = h.at, r = h.r})
		hazards.remove_at(i)


func _open_chests() -> void:
	var i := 0
	while i < chests.size():
		var c := chests[i]
		if auto_chest:
			var to_sp: Vector2 = pos - c.pos
			var dist := to_sp.length()
			var pull := 26.0 * TICK
			if dist > CHEST_R:
				c.pos = pos if dist <= pull else c.pos + (to_sp / dist) * pull
		if c.pos.distance_squared_to(pos) > CHEST_R * CHEST_R:
			i += 1
			continue
		chests.remove_at(i)
		chests_opened += 1
		var relic := chests_opened % 2 == 1 and not _free_relics().is_empty()
		if relic:
			_offer_relic()
		else:
			hp = max_hp
			for k in 6:
				_drop(c.pos + Vector2.from_angle(TAU * k / 6.0) * 1.2, 8)
		events.append({type = &"chest_open", id = c.id, at = c.pos, relic = relic})


# ── 섬의 사건 ────────────────────────────────────────────

func _tick_sites() -> void:
	if t >= next_site:
		next_site = t + rng.randf_range(SITE_GAP.x, SITE_GAP.y) * site_gap
		var kinds := SITE_KINDS.duplicate()
		if escort or villages.is_empty():
			kinds.erase(&"rescue")
		_spawn_site(kinds[rng.randi() % kinds.size()])
	if curse_t > 0.0:
		curse_t -= TICK
		if curse_t <= 0.0:
			_offer_relic()
			for k in 8:
				_drop(pos + Vector2.from_angle(TAU * k / 8.0) * 1.5, 12)
			events.append({type = &"curse_end", at = pos})
	if escort:
		for v in villages:
			if v.pos.distance_squared_to(pos) <= VILLAGE_R * VILLAGE_R:
				escort = false
				v.people = v.max
				hp = minf(hp + max_hp * RESCUE_HEAL, max_hp)
				fear += RESCUE_FEAR * fear_mult
				for k in 4:
					_drop(v.pos + Vector2.from_angle(TAU * k / 4.0) * 1.5, 8)
				events.append({type = &"rescue", at = v.pos})
				break
	var i := 0
	while i < sites.size():
		var s := sites[i]
		s.life -= TICK
		var near: bool = s.pos.distance_squared_to(pos) <= SITE_R * SITE_R
		var done := near
		if s.kind == &"altar":
			s.hold = s.hold + TICK if near else maxf(s.hold - TICK, 0.0)
			done = s.hold >= ALTAR_HOLD
		if done:
			_use_site(s)
		if done or s.life <= 0.0:
			sites.remove_at(i)
			events.append({type = &"site_end", id = s.id, at = s.pos, kind = s.kind, used = done})
			continue
		i += 1


func _spawn_site(kind: StringName) -> void:
	for attempt in 12:
		var p := pos + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(10.0, 16.0)
		if island.is_land(p) and _inland(p, 2.0):
			sites.append({id = _site_id, kind = kind, pos = p, life = SITE_LIFE, hold = 0.0})
			events.append({type = &"site", id = _site_id, kind = kind, at = p})
			_site_id += 1
			return


func _use_site(s: Dictionary) -> void:
	sites_done += 1
	match s.kind:
		&"altar":
			hp = maxf(hp - max_hp * ALTAR_COST, 1.0)
			if _free_relics().is_empty():
				for k in 6:
					_drop(s.pos + Vector2.from_angle(TAU * k / 6.0) * 1.2, 10)
			else:
				_offer_relic()
		&"curse":
			curse_t = CURSE_TIME
		&"rescue":
			escort = true
	events.append({type = &"site_use", kind = s.kind, at = s.pos})


## 살아 있는 보스 체력 합(없으면 0)
func boss_hp() -> float:
	var sum := 0.0
	for i in enemies.count:
		if enemies.kind[i] == EnemySim.Kind.BOSS:
			sum += enemies.hp[i]
	return sum


## 화면 바로 밖 둘레의 땅(없으면 해안)
func _ring_point() -> Vector2:
	for attempt in 8:
		var p := pos + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(20.0, 25.0)
		if island.is_land(p):
			return p
	return _coast_point(16.0)


func _coast_point(min_dist: float) -> Vector2:
	var coast := island.coast_cells_cached()
	for attempt in 12:
		var p := Island.center_of(coast[rng.randi() % coast.size()])
		if p.distance_to(pos) >= min_dist:
			return p + Vector2(rng.randf_range(-0.8, 0.8), rng.randf_range(-0.8, 0.8))
	return Island.center_of(coast[rng.randi() % coast.size()])


# ── 침략(기획서 2.2) ─────────────────────────────────────

func _refill_deck() -> void:
	_deck = [0, 1, 2, 3, 0, 1, 2, 3]
	for i in range(_deck.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var tmp := _deck[i]
		_deck[i] = _deck[j]
		_deck[j] = tmp


func _invade() -> void:
	cycles += 1
	cycle_span = current_cycle()
	next_cycle = t + cycle_span
	if card_ravage >= 0:
		if skip_ravage > 0:
			skip_ravage -= 1
			events.append({type = &"build_halt", land = card_ravage})
		else:
			_ravage(card_ravage)
	if card_build >= 0:
		if skip_build > 0:
			skip_build -= 1
			events.append({type = &"build_halt", land = card_build})
		else:
			_build(card_build)
	if card_explore >= 0:
		if skip_explore > 0:
			skip_explore -= 1
			events.append({type = &"build_halt", land = card_explore})
		else:
			_explore(card_explore)
	card_ravage = card_build
	card_build = card_explore
	if _deck.is_empty():
		_refill_deck()
	card_explore = _deck.pop_back()
	events.append({type = &"cards"})


## 탐험: 그 땅 종류 지역으로 탐험가가 해안에서 출발한다. 닿으면 천막.
func _explore(land: int) -> void:
	var targets: Array[Vector2] = []
	for r in Island.REGIONS:
		if island.region_land[r] == land:
			for i in 2:
				var cells: Array = island.region_cells[r]
				var c: Vector2i = cells[rng.randi() % cells.size()]
				targets.append(Island.center_of(c))
	var n := mini(3 + cycles / 2, 10)
	for i in n:
		var g := targets[i % targets.size()] + Vector2(rng.randf_range(-3, 3), rng.randf_range(-3, 3))
		if not island.is_land(g):
			g = targets[i % targets.size()]
		var e := enemies.spawn(EnemySim.Kind.EXPLORER, _coast_point(10.0), 1.0 + t / 600.0)
		enemies.goal[e] = g
	events.append({type = &"explore", land = land, n = n})


## 건설: 그 땅 종류 지역마다 정착지 둘까지 한 단계 자란다.
func _build(land: int) -> void:
	for r in Island.REGIONS:
		if island.region_land[r] != land:
			continue
		var here: Array[Dictionary] = []
		for s in settlements:
			if s.region == r and s.stage < 2:
				here.append(s)
		here.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.stage < b.stage)
		for s in here.slice(0, 2):
			if sprout_near(s.pos, GREEN_BLOCK_R):
				events.append({type = &"blocked", at = s.pos})
				continue
			s.stage += 1
			s.hp = STAGE_HP[s.stage]
			events.append({type = &"grow", id = s.id})
	events.append({type = &"build", land = land})


## 약탈: 그 땅 종류의 정착지가 땅을 해친다. 지역마다 피해 2 이상이면 오염 1, 5 이상이면 하나 더.
func _ravage(land: int) -> void:
	var harm := ravage_harm(land)
	for r in Island.REGIONS:
		if harm[r] >= 2:
			_add_blight(r, 0)
		if harm[r] >= 5:
			_add_blight(r, 0)
	for v in villages:
		if v.people > 0 and harm[v.region] >= 2:
			v.people -= 1
			events.append({type = &"dahan_hurt", id = v.id, at = v.pos, left = v.people})
	events.append({type = &"ravage", land = land})


func ravage_harm(land: int) -> PackedInt32Array:
	var harm := PackedInt32Array()
	harm.resize(Island.REGIONS)
	if land < 0:
		return harm
	for s in settlements:
		if island.region_land[s.region] == land:
			harm[s.region] += s.stage + 1
	return harm


## 다음 약탈에 섬사람이 다칠 마을 id
func threatened_villages() -> Array[int]:
	var harm := ravage_harm(card_ravage)
	var out: Array[int] = []
	for v in villages:
		if v.people > 0 and harm[v.region] >= 2:
			out.append(v.id)
	return out


## 이미 오염된 지역에 또 오염이 오면 이웃 지역 하나로 번진다(연쇄).
func _add_blight(r: int, depth: int, from := -1) -> void:
	var cascade := region_blight[r] > 0
	region_blight[r] += 1
	island_hp -= 1
	last_blight_region = r
	last_blight_from = from
	events.append({type = &"blight", region = r, from = from})
	if cascade and depth < BLIGHT_CASCADE_MAX:
		var adj := island.region_adj[r]
		if not adj.is_empty():
			_add_blight(adj[rng.randi() % adj.size()], depth + 1, r)


func _found(at: Vector2) -> void:
	for s in settlements:
		if s.pos.distance_to(at) < SETTLE_GAP:
			return
	for tp in totems:
		if tp.distance_to(at) < TOTEM_R:
			return
	for v in villages:
		if v.pos.distance_to(at) < VILLAGE_R + 1.0:
			return
	var r := island.region_at(at)
	if r < 0 or sacred[r] == 1:
		return
	var s := {id = _next_id, pos = at, stage = 0, hp = STAGE_HP[0], region = r, spawn = 8.0, hit = 0.0}
	_next_id += 1
	settlements.append(s)
	events.append({type = &"settle", id = s.id})


## 마을과 도시는 쫓는 적을 내보낸다.
func _settlement_spawns() -> void:
	for s in settlements:
		if s.hit > 0.0:
			s.hit -= TICK
		if s.stage == 0:
			continue
		s.spawn -= TICK
		if s.spawn <= 0.0:
			s.spawn = 9.0 if s.stage == 1 else 5.0
			if enemies.count < max_enemies:
				var k := EnemySim.Kind.BRUTE if s.stage == 2 and rng.randf() < 0.3 else EnemySim.Kind.SOLDIER
				enemies.spawn(k, s.pos + Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)), 1.0 + t / 400.0)


func _damage_settlement(s: Dictionary, amount: float) -> float:
	var siege := Powers.MOD_SIEGE * mod(&"siege") + siege_relic
	if star_stand_siege > 0.0 and stand >= EARTH_STAND_MAX * 0.9:
		siege += star_stand_siege
	var eff := amount * (1.0 + siege)
	var actual := clampf(eff, 0.0, maxf(float(s.hp), 0.0))
	s.hp -= eff
	s.hit = 0.15
	return actual


# ── 권능 ────────────────────────────────────────────────

func _add_power(id: StringName) -> void:
	powers.append({id = id, lv = 1, cd = 0.5})
	seen[id] = true
	_recount_elements()


func mod(id: StringName) -> int:
	return mod_lv.get(id, 0)


## 튕김 수정자 + 유물
func bounces() -> int:
	return mod(&"bounce") + relic_bounce


func power_level(id: StringName) -> int:
	for p in powers:
		if p.id == id:
			return p.lv
	return 0


func _recount_elements() -> void:
	for e in elements.size():
		elements[e] = bonus_el[e]
	for p in powers:
		for e: int in Powers.DEFS[p.id].el:
			elements[e] += 1
	var tier := 0
	var tiers: Array = spirit.innate
	for i in tiers.size():
		var ok := true
		var need: Dictionary = tiers[i].need
		for e: int in need:
			if elements[e] < need[e]:
				ok = false
		if ok:
			tier = i + 1
		else:
			break
	if tier > innate_tier:
		for i in range(innate_tier, tier):
			var add: float = tiers[i].get("fx", {}).get("hp", 0.0)
			max_hp += add
			hp += add
		events.append({type = &"innate", tier = tier})
	innate_tier = tier
	innate_speed = 0.0
	innate_regen = 0.0
	innate_contact = 1.0
	innate_guard = 1.0
	innate_cast = {}
	for i in tier:
		var fx: Dictionary = tiers[i].get("fx", {})
		innate_speed += fx.get("speed", 0.0)
		innate_regen += fx.get("regen", 0.0)
		innate_contact *= fx.get("contact", 1.0)
		innate_guard *= fx.get("guard", 1.0)
		if fx.has("cast"):
			innate_cast = fx.cast


func _power_dmg(base: float, at: Vector2) -> float:
	var m := 1.0 + dmg_bonus
	if rush_t > 0.0:
		m *= 1.0 + rush_dmg
	if low_dmg > 0.0 and hp < max_hp * 0.5:
		m *= 1.0 + low_dmg
	if in_blight():
		m *= 0.8
	for tp in totems:
		if tp.distance_squared_to(at) < TOTEM_R * TOTEM_R:
			m *= 1.25
			break
	if coastal:
		m *= OCEAN_BOOST
	elif star_inland_tide:
		m *= 1.0 + (OCEAN_BOOST - 1.0) * 0.5
	if star_forest_surge > 0.0 and not sprouts.is_empty():
		m *= 1.0 + star_forest_surge * float(sprouts.size())
	return base * m


const HOME_BOOST := 1.0 / 0.7


func _record_dmg(src: StringName, amount: float) -> void:
	if amount <= 0.0:
		return
	total_dmg += amount
	var key := src if src != &"" else &"other"
	dmg_by[key] = float(dmg_by.get(key, 0.0)) + amount


func _roll_dmg(base: float, at: Vector2) -> float:
	var d := _power_dmg(base, at)
	if crit_chance > 0.0 and rng.randf() < crit_chance:
		crit_hits += 1
		d *= crit_mult
	return d


func _deal_enemy(e: int, base: float, at: Vector2, src: StringName = &"") -> float:
	var d := _roll_dmg(base, at)
	var before := enemies.dealt
	enemies.damage(e, d)
	var actual := enemies.dealt - before
	_record_dmg(src, actual)
	return actual


func _deal_settlement(s: Dictionary, base: float, at: Vector2, src: StringName = &"") -> float:
	var d := _roll_dmg(base, at)
	var actual := _damage_settlement(s, d)
	_record_dmg(src, actual)
	return actual


func _run_powers() -> void:
	var rate := HOME_BOOST if on_home() else 1.0
	rate /= 1.0 - (run_cd if pos.distance_squared_to(prev_pos) > 0.0004 else still_cd)
	for p in powers:
		p.cd -= TICK * rate
		if p.cd > 0.0:
			continue
		var id: StringName = p.id
		var d: Dictionary = Powers.DEFS[id]
		var focus: int = p.get("focus", 0)
		p.cd = Powers.level_value(id, &"cd", p.lv) * spirit.cd_mult * cd_relic * pow(Powers.MOD_HASTE, mod(&"haste")) * pow(Powers.FOCUS_CD, focus)
		p.cd_full = p.cd
		var dmg := Powers.level_value(id, &"dmg", p.lv) * (1.0 + Powers.FOCUS_DMG * focus + float(p.get("bonus", 0.0)))
		var r := Powers.level_value(id, &"r", p.lv) * (1.0 + Powers.MOD_SWELL * mod(&"swell") + area_bonus)
		var n := int(Powers.level_value(id, &"n", p.lv))
		if d.shape in [&"bolt", &"strike", &"orbit", &"zone", &"beam", &"nova"]:
			n += mod(&"volley")
		if d.shape == &"strike":
			n += relic_strikes
		elif d.shape == &"orbit":
			n += relic_orbs
		elif d.shape == &"chain":
			n += bounces()
		var casts := 1
		var echo_lv := mod(&"echo")
		if echo_lv > 0 and d.shape not in [&"aura", &"orbit"] and rng.randf() < echo_lv * Powers.MOD_ECHO:
			casts = 2
		for _c in casts:
			_cast_power(p, id, d, dmg, r, n)


func _cast_power(p: Dictionary, id: StringName, d: Dictionary, dmg: float, r: float, n: int) -> void:
	match d.shape:
		&"chain":
			var hit := PackedInt32Array()
			for f in 1 + mod(&"volley") + relic_forks:
				_chain(dmg, r * reach_mult, n, hit, f == 0, id)
		&"burst":
			_burst(dmg, r, 6.0, Powers.EL_COLORS[d.el[0]], id)
			_sparks(pos, dmg, id)
		&"heal":
			hp = minf(max_hp, hp + dmg)
			_burst(dmg * 0.6, r, 3.0, Powers.EL_COLORS[d.el[0]], id)
			events.append({type = &"heal", amount = dmg})
			_sparks(pos, dmg * 0.6, id)
		&"strike":
			_strike(id, dmg, r, n, d.range * reach_mult)
		&"bolt":
			_bolts(dmg, n, d.pierce + mod(&"pierce") + relic_pierce, d.speed, d.get("aimed", false), d.get("spread", -1.0), Powers.look(id), bounces(), d.get("flight", &""), d.get("push", 0.0), d.get("pop", 0.0), id)
		&"nova":
			_bolts(dmg, n, d.pierce + mod(&"pierce") + relic_pierce, d.speed, false, TAU / maxf(n, 1), Powers.look(id), bounces() + int(d.get("bounce", 0)), d.get("flight", &""), d.get("push", 0.0), d.get("pop", 0.0), id)
		&"beam":
			_beam(id, dmg, r, n, d.range * reach_mult, d.get("push", 0.0), d.get("fear", 0.0))
		&"zone":
			var taken := PackedInt32Array()
			for z in n:
				var at := _zone(id, dmg, r, d.life, d.range * reach_mult, d.get("root", 0.0), taken)
				_sparks(at, dmg, id)
		&"aura":
			if _hit_area(pos, r, dmg * p.cd, id) > 0:
				_sparks(pos, dmg * p.cd, id)
		&"orbit":
			for at in _orbit_at(d, n):
				if _hit_area(at, r, dmg * p.cd, id) > 0:
					_sparks(at, dmg * p.cd, id)
		&"pulse":
			_pulse(dmg, r, d.root, id)
			_sparks(pos, dmg, id)


## 사거리 안 가장 가까운 정착지(없으면 빈 사전). 권능이 저절로 정착지도 노린다.
func _settlement_near(from: Vector2, reach: float) -> Dictionary:
	var best: Dictionary = {}
	var best_d := reach * reach
	for s in settlements:
		var d2: float = s.pos.distance_squared_to(from)
		if d2 < best_d:
			best_d = d2
			best = s
	return best


## hit은 같은 발동의 다른 갈래와 공유해 갈래마다 다른 적을 친다.
func _chain(dmg: float, r: float, jumps: int, hit := PackedInt32Array(), settle := true, id := &"") -> void:
	var from := pos
	var points := PackedVector2Array([pos])
	var near := _settlement_near(pos, r) if settle else {}
	if not near.is_empty():
		from = near.pos
		points.append(from)
		_deal_settlement(near, dmg, from, id)
		jumps -= 1
	for i in jumps + 1:
		var e := enemies.nearest(from, r if points.size() == 1 else 5.0, hit)
		if e < 0:
			break
		hit.append(e)
		from = enemies.pos[e]
		points.append(from)
		_deal_enemy(e, dmg, from, id)
	if points.size() > 1:
		events.append({type = &"chain", points = points, id = id})
	if star_totem_arc:
		for tp in totems:
			var te := enemies.nearest(tp, TOTEM_R + 2.0, hit)
			if te >= 0:
				hit.append(te)
				_deal_enemy(te, dmg, enemies.pos[te], id)
				events.append({type = &"chain", points = PackedVector2Array([tp, enemies.pos[te]]), id = id})
				break


func _burst(dmg: float, r: float, push: float, color: Color, id: StringName = &"") -> void:
	for e in enemies.query_circle(pos, r):
		_deal_enemy(e, dmg, enemies.pos[e], id)
		var off := enemies.pos[e] - pos
		var np := enemies.pos[e] + off.normalized() * push * 0.25
		if island.is_land(np):
			enemies.pos[e] = np
	for s in settlements:
		if s.pos.distance_to(pos) < r + 1.0:
			_deal_settlement(s, dmg, s.pos, id)
	events.append({type = &"burst", at = pos, r = r, color = color, id = id})


func _strike(id: StringName, dmg: float, r: float, n: int, reach: float) -> void:
	var targets := PackedVector2Array()
	var near := _settlement_near(pos, reach)
	if not near.is_empty():
		targets.append(near.pos)
		if Powers.DEFS[id].get("settle", false):
			fear += 0.5 * fear_mult
	var skip := PackedInt32Array()
	while targets.size() < n:
		var e := enemies.nearest(pos, reach, skip)
		if e < 0:
			break
		skip.append(e)
		targets.append(enemies.pos[e])
	for at in targets:
		_hit_area(at, r, dmg, id)
		events.append({type = &"strike", at = at, r = r, id = id})
		if bounces() > 0:
			_strike_bounce(at, dmg * Powers.STRIKE_BOUNCE_DMG, bounces(), skip, id)


## 관통 광선(beam): 가장 가까운 적/정착지 방향으로 일직선 상의 모든 적과 정착지를 관통 타격
func _beam(id: StringName, dmg: float, r: float, n: int, reach: float, push := 0.0, fear_gain := 0.0) -> void:
	var base := facing
	var near := _settlement_near(pos, reach)
	var e0 := enemies.nearest(pos, reach)
	if e0 >= 0:
		base = (enemies.pos[e0] - pos).normalized()
	elif not near.is_empty():
		var to_s: Vector2 = near.pos
		base = (to_s - pos).normalized()
	if base.length_squared() < 0.0001:
		base = Vector2.RIGHT
	var color := Powers.EL_COLORS[Powers.DEFS[id].el[0]]
	for k in n:
		var ang := 0.0
		if k > 0:
			var step := (k + 1) / 2
			ang = float(step) * 0.28 * (1.0 if k % 2 == 1 else -1.0)
		var dir := base.rotated(ang)
		var end := pos + dir * reach
		var hits := 0
		for e in enemies.query_circle(pos + dir * (reach * 0.5), reach * 0.55 + r):
			var rel := enemies.pos[e] - pos
			var proj := rel.dot(dir)
			if proj < 0.0 or proj > reach:
				continue
			var perp := (rel - dir * proj).length()
			if perp <= r + 0.45:
				_deal_enemy(e, dmg, enemies.pos[e], id)
				hits += 1
				if push > 0.0:
					var np := enemies.pos[e] + dir * push * 0.25
					if island.is_land(np):
						enemies.pos[e] = np
		for s in settlements:
			if s.hp <= 0.0:
				continue
			var rel: Vector2 = s.pos - pos
			var proj := rel.dot(dir)
			if proj < 0.0 or proj > reach:
				continue
			if (rel - dir * proj).length() <= r + 1.1:
				_deal_settlement(s, dmg, s.pos, id)
				hits += 1
		if fear_gain > 0.0 and hits > 0:
			fear += fear_gain * fear_mult
		events.append({type = &"chain", points = PackedVector2Array([pos, end]), id = id})
		events.append({type = &"burst", at = end, r = r * 1.15, color = color, id = id})


## 범위 권능 튕김: 맞힌 자리에서 번개가 튕김 수만큼 옮겨 간다. 갈래 내기만큼 갈래가 는다.
func _sparks(from: Vector2, dmg: float, id: StringName) -> void:
	var jumps := bounces()
	if jumps <= 0:
		return
	var hit := PackedInt32Array()
	for f in 1 + mod(&"volley"):
		_strike_bounce(from, dmg * Powers.STRIKE_BOUNCE_DMG, jumps, hit, id)


## 낙하 튕김: 떨어진 자리에서 가까운 적에게 번개가 jumps번 옮겨 간다
func _strike_bounce(from: Vector2, dmg: float, jumps: int, hit: PackedInt32Array, id: StringName) -> void:
	var points := PackedVector2Array([from])
	for j in jumps:
		var e := enemies.nearest(from, Powers.STRIKE_BOUNCE_R, hit)
		if e < 0:
			break
		hit.append(e)
		_deal_enemy(e, dmg, enemies.pos[e], id)
		from = enemies.pos[e]
		points.append(from)
	if points.size() > 1:
		events.append({type = &"chain", points = points, id = id})


func _bolts(dmg: float, n: int, pierce: int, speed: float, aimed: bool, spread := -1.0, look := 0, bounce := 0, flight_name: StringName = &"", push := 0.0, pop := 0.0, src: StringName = &"") -> void:
	var base := facing
	if aimed:
		var near := _settlement_near(pos, 10.0)
		var e := enemies.nearest(pos, 12.0)
		if not near.is_empty():
			var to: Vector2 = near.pos
			base = (to - pos).normalized()
		elif e >= 0:
			base = (enemies.pos[e] - pos).normalized()
	var flight := 1 if flight_name == &"spiral" else (2 if flight_name == &"boomerang" else (3 if flight_name == &"homing" else 0))
	var life := 1.45 if flight in [1, 2] else 1.1
	for i in n:
		var a := (i - (n - 1) * 0.5) * (spread if spread >= 0.0 else (0.18 if aimed else TAU / maxf(n, 1)))
		var dir := base.rotated(a)
		proj_pos.append(pos)
		proj_vel.append(dir * speed)
		proj_dmg.append(dmg)
		proj_life.append(life)
		proj_pierce.append(pierce)
		proj_bounce.append(bounce)
		proj_last.append(-1)
		proj_look.append(look)
		proj_flight.append(flight)
		proj_push.append(push)
		proj_pop.append(pop)
		proj_src.append(src)


## 회전 권능 구슬 자리. 시각화도 같은 값을 쓴다.
func _orbit_at(d: Dictionary, n: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	var dist: float = d.dist * (1.0 + Powers.MOD_SWELL * mod(&"swell") + area_bonus)
	for k in n:
		out.append(pos + Vector2.from_angle(t * d.spin + TAU * k / n) * dist)
	return out


func orbit_points() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for p in powers:
		var d: Dictionary = Powers.DEFS[p.id]
		if d.shape != &"orbit":
			continue
		var n := int(Powers.level_value(p.id, &"n", p.lv)) + mod(&"volley") + relic_orbs
		var r := Powers.level_value(p.id, &"r", p.lv) * (1.0 + Powers.MOD_SWELL * mod(&"swell") + area_bonus)
		for at in _orbit_at(d, n):
			out.append({at = at, r = r, el = d.el[0], evo = d.get("evo", false)})
	return out


## taken: 같은 발동의 다른 장판이 고른 적. 장판마다 다른 적 자리에 깔린다.
func _zone(id: StringName, dps: float, r: float, life: float, reach: float, root_s := 0.0, taken := PackedInt32Array()) -> Vector2:
	var near := _settlement_near(pos, reach) if taken.is_empty() else {}
	var e := enemies.nearest(pos, reach, taken) if near.is_empty() else -1
	var at := enemies.pos[e] if e >= 0 else pos + facing.rotated(taken.size() * 0.9) * 3.0
	if not near.is_empty():
		at = near.pos
	taken.append(e if e >= 0 else -1 - taken.size())
	zones.append({pos = at, r = r, dps = dps, life = life, root = root_s, src = id})
	events.append({type = &"zone", at = at, r = r, life = life, id = id})
	return at


func _pulse(dmg: float, r: float, root_s: float, id: StringName = &"") -> void:
	for e in enemies.query_circle(pos, r):
		_deal_enemy(e, dmg, enemies.pos[e], id)
		enemies.root[e] = root_s
	fear += 0.3 * fear_mult
	events.append({type = &"burst", at = pos, r = r, color = Powers.EL_COLORS[Powers.El.MOON], id = id})


## 정령마다 다른 조작: 벼락걸음 전하, 햇살 강 물길, 버티는 대지 버티기, 일렁그림자 묶기
func _run_style() -> void:
	if veil > 0.0:
		veil -= TICK
		if veil <= 0.0 and star_veil_nova:
			for e in enemies.query_circle(pos, 6.0):
				enemies.root[e] = maxf(enemies.root[e], 1.5)
				_deal_enemy(e, 18.0, enemies.pos[e], &"dash")
			fear += 0.6 * fear_mult
			events.append({type = &"burst", at = pos, r = 6.0, color = Powers.EL_COLORS[Powers.El.MOON]})
	if rush_t > 0.0:
		rush_t -= TICK
	var moving := pos.distance_squared_to(prev_pos) > 0.0004
	match spirit_id:
		&"bolt":
			charge = minf(charge + pos.distance_to(prev_pos) * BOLT_CHARGE_PER_M, 100.0)
			if dash_t > 0.0:
				_hit_area(pos, BOLT_DASH_R, BOLT_DASH_DMG, &"dash")
			if charge >= 100.0:
				charge = 0.0
				_chain(BOLT_NOVA_DMG, BOLT_NOVA_R * reach_mult, BOLT_NOVA_N)
				if star_charge_dash:
					dash_charges = mini(dash_max, dash_charges + 1)
				events.append({type = &"overcharge", at = pos})
		&"river":
			_trail_acc += TICK
			if moving and (_trail_acc >= RIVER_DROP or dash_t > 0.0):
				_trail_acc = 0.0
				trail.append({at = pos, life = RIVER_LIFE})
				if trail.size() > RIVER_MAX:
					trail.pop_front()
			if not moving:
				hp = minf(max_hp, hp + RIVER_STILL_REGEN * TICK)
			var on_trail := false
			var pulse := tick_n % 15 == 0
			var trail_mult := 1.6 if star_trail_heal > 0.0 else 1.0
			var i := 0
			while i < trail.size():
				var w := trail[i]
				w.life -= TICK
				if w.life <= 0.0:
					trail.remove_at(i)
					continue
				if star_trail_heal > 0.0 and not on_trail and pos.distance_squared_to(w.at) <= RIVER_R * RIVER_R:
					on_trail = true
				if pulse:
					for e in enemies.query_circle(w.at, RIVER_R):
						_deal_enemy(e, RIVER_DPS * 0.5 * trail_mult, w.at, &"dash")
						enemies.root[e] = maxf(enemies.root[e], 0.25)
				i += 1
			if on_trail:
				hp = minf(max_hp, hp + star_trail_heal * TICK)
			_river_cleanse_cd -= TICK
			if _river_cleanse_cd <= 0.0 and trail.size() >= RIVER_MAX - 5 and in_blight():
				var r := island.region_at(pos)
				region_blight[r] -= 1
				_river_cleanse_cd = RIVER_CLEANSE_CD
				events.append({type = &"cleanse", region = r})
		&"earth":
			if moving:
				stand = maxf(stand - TICK * 3.0, 0.0)
				_quake_acc = 0.0
			else:
				stand = minf(stand + TICK, EARTH_STAND_MAX)
				_quake_acc += TICK
				if _quake_acc >= EARTH_QUAKE_EVERY:
					_quake_acc = 0.0
					var k := stand / EARTH_STAND_MAX
					_shock(2.5 + 2.0 * k, 15.0 + 25.0 * k, 1.5, 0.0)
					events.append({type = &"quake", at = pos, r = 2.5 + 2.0 * k})
		&"shade":
			if dash_t > 0.0:
				for e in enemies.query_circle(pos, SHADE_DASH_R):
					enemies.root[e] = maxf(enemies.root[e], SHADE_ROOT)
			if enemies.rooted_kills > 0:
				fear += SHADE_ROOT_FEAR * enemies.rooted_kills * fear_mult
				enemies.rooted_kills = 0
		&"green":
			_run_sprouts()
		&"thunder":
			_run_warriors()
		&"ocean":
			if tick_n % 6 == 0:
				coastal = near_sea(pos, OCEAN_COAST)
			_bite_acc += TICK
			var bite_every := 0.5 if star_coast_surge else 1.0
			if _bite_acc >= bite_every:
				_bite_acc = 0.0
				var shown := 0
				for e in enemies.query_circle(pos, OCEAN_BITE_R):
					if near_sea(enemies.pos[e], 1.6):
						_deal_enemy(e, OCEAN_BITE_DMG, enemies.pos[e], &"dash")
						if shown < 6:
							shown += 1
							events.append({type = &"ocean_bite", at = enemies.pos[e]})
		&"dream":
			fear += enemies.dealt * DREAM_FEAR_PER_DMG * fear_mult
			_dread_acc += TICK
			if _dread_acc >= DREAM_PULSE_EVERY:
				_dread_acc = 0.0
				for e in enemies.query_circle(pos, DREAM_PULSE_R * reach_mult):
					enemies.dread[e] = DREAM_DREAD
					if star_dread_burst > 0.0:
						_deal_enemy(e, star_dread_burst, enemies.pos[e], &"dash")
				events.append({type = &"dread_pulse", at = pos, r = DREAM_PULSE_R * reach_mult})
	enemies.dealt = 0.0


## 퍼지는 푸른 숲: 싹을 심고, 싹 둘레 적을 묶고 다치게 한다
func _run_sprouts() -> void:
	_sprout_acc += TICK
	if _sprout_acc >= GREEN_SPROUT_EVERY or (dash_t > 0.0 and _sprout_acc >= 0.08):
		_sprout_acc = 0.0
		_sprout_id += 1
		sprouts.append({id = _sprout_id, at = pos, life = GREEN_SPROUT_LIFE})
		if sprouts.size() > GREEN_SPROUT_MAX:
			var old: Dictionary = sprouts.pop_front()
			if star_sprout_boom:
				_hit_area(old.at, 3.5, 24.0, &"dash")
				events.append({type = &"burst", at = old.at, r = 3.5, color = Powers.EL_COLORS[Powers.El.PLANT]})
		events.append({type = &"sprout", at = pos})
	var pulse := tick_n % 15 == 0
	var i := 0
	while i < sprouts.size():
		var s := sprouts[i]
		s.life -= TICK
		if s.life <= 0.0:
			if star_sprout_boom:
				_hit_area(s.at, 3.5, 24.0, &"dash")
				events.append({type = &"burst", at = s.at, r = 3.5, color = Powers.EL_COLORS[Powers.El.PLANT]})
			sprouts.remove_at(i)
			continue
		if pulse:
			for e in enemies.query_circle(s.at, GREEN_SPROUT_R):
				_deal_enemy(e, GREEN_SPROUT_DMG, s.at, &"dash")
				enemies.root[e] = maxf(enemies.root[e], 0.5)
		i += 1


func sprout_near(p: Vector2, r: float) -> bool:
	for s in sprouts:
		if s.at.distance_squared_to(p) < r * r:
			return true
	return false


## 천둥의 대변자: 섬사람 전사가 정령 둘레를 돌며 가까운 적을 친다
func warrior_pos(i: int) -> Vector2:
	return pos + Vector2.from_angle(t * 1.1 + TAU * i / maxf(warriors, 1)) * THUNDER_RING


func _run_warriors() -> void:
	if warriors < THUNDER_WARRIORS:
		for v in villages:
			if v.people > 0 and pos.distance_squared_to(v.pos) < VILLAGE_R * VILLAGE_R:
				warriors = THUNDER_WARRIORS
				events.append({type = &"warriors_back", at = pos})
				break
	if warriors > 0 and enemies.contact_dps > 0.0 and dash_t <= 0.0 and rng.randf() < THUNDER_FALL * TICK:
		warriors -= 1
		events.append({type = &"warrior_down", at = warrior_pos(warriors)})
	_warrior_acc += TICK
	if _warrior_acc < THUNDER_HIT_EVERY:
		return
	_warrior_acc = 0.0
	for i in warriors:
		var wp := warrior_pos(i)
		var e := enemies.nearest(wp, THUNDER_REACH)
		if e >= 0:
			_deal_enemy(e, THUNDER_HIT_DMG * (1.8 if star_war_rally else 1.0), enemies.pos[e], &"dash")
			if star_war_rally:
				fear += 0.05 * fear_mult
			events.append({type = &"warrior_hit", from = wp, at = enemies.pos[e]})


## 둘레 8방향 중 하나라도 d 안에 바다가 있나
func near_sea(p: Vector2, d: float) -> bool:
	for k in 8:
		if not island.is_land(p + Vector2.from_angle(TAU * k / 8.0) * d):
			return true
	return false


## 정령 조작 게이지(0~1, 화면용)
func style_gauge() -> float:
	match spirit_id:
		&"bolt":
			return charge / 100.0
		&"river":
			return float(trail.size()) / RIVER_MAX
		&"earth":
			return stand / EARTH_STAND_MAX
		&"shade":
			return veil / SHADE_VEIL
		&"green":
			return float(sprouts.size()) / GREEN_SPROUT_MAX
		&"thunder":
			return float(warriors) / THUNDER_WARRIORS
		&"ocean":
			return 1.0 if coastal else 0.0
		&"dream":
			return _dread_acc / DREAM_PULSE_EVERY
	return 0.0


func _shock(r: float, dmg: float, push: float, root_s: float) -> void:
	for e in enemies.query_circle(pos, r):
		_deal_enemy(e, dmg, enemies.pos[e], &"dash")
		var np := enemies.pos[e] + (enemies.pos[e] - pos).normalized() * push
		if island.is_land(np):
			enemies.pos[e] = np
		if root_s > 0.0:
			enemies.root[e] = maxf(enemies.root[e], root_s)
	for s in settlements:
		if s.pos.distance_to(pos) < r + 1.0:
			_deal_settlement(s, dmg, s.pos, &"dash")


## 맞힌 적·정착지 수를 돌려준다
func _hit_area(at: Vector2, r: float, dmg: float, src: StringName = &"") -> int:
	var hits := enemies.query_circle(at, r)
	var n := hits.size()
	for e in hits:
		_deal_enemy(e, dmg, at, src)
	for s in settlements:
		if s.pos.distance_to(at) < r + 1.0 and s.hp > 0.0:
			_deal_settlement(s, dmg, at, src)
			n += 1
	return n


func _tick_zones(dt: float) -> void:
	var i := 0
	while i < zones.size():
		var z := zones[i]
		z.life -= dt
		if z.life <= 0.0:
			zones.remove_at(i)
			continue
		_hit_area(z.pos, z.r, z.dps * dt, z.get("src", &""))
		if z.root > 0.0:
			for e in enemies.query_circle(z.pos, z.r):
				enemies.root[e] = maxf(enemies.root[e], z.root)
		i += 1


func _move_projectiles() -> void:
	var i := 0
	while i < proj_pos.size():
		proj_life[i] -= TICK
		var fl := proj_flight[i] if i < proj_flight.size() else 0
		if fl == 1:
			# 나선 회오리 (잎보라·폭풍우): 각속도가 점차 줄어 바깥으로 넓게 퍼지는 나선 궤도
			var turn := TICK * (2.4 * clampf(proj_life[i] / 1.45, 0.2, 1.0))
			proj_vel[i] = proj_vel[i].rotated(turn)
		elif fl == 2:
			# 부메랑 (달 조각·창 던지기): 날아갔다 정령 쪽으로 되돌아오며 다시 벤다
			var spd := maxf(proj_vel[i].length(), 14.0)
			if proj_life[i] < 0.85:
				var back := (pos - proj_pos[i]).normalized()
				var prev_dot := proj_vel[i].dot(back)
				proj_vel[i] = proj_vel[i].lerp(back * spd * 1.15, TICK * 5.2)
				if prev_dot <= 0.0 and proj_vel[i].dot(back) > 0.0:
					proj_last[i] = -1
				if proj_life[i] < 0.65 and proj_pos[i].distance_squared_to(pos) < 1.2:
					proj_life[i] = 0.0
		elif fl == 3:
			# 유도 추적 (물살 탄·그림자 칼날·꿈 화살): 속도를 유지한 채 가까운 적 쪽으로 회전
			var target := enemies.nearest(proj_pos[i], 9.0, PackedInt32Array([proj_last[i]]) if proj_last[i] >= 0 else PackedInt32Array())
			if target >= 0:
				var diff := enemies.pos[target] - proj_pos[i]
				if diff.length_squared() > 0.0001 and proj_vel[i].length_squared() > 0.0001:
					var max_turn := TICK * (6.5 + 14.0 / maxf(diff.length(), 0.9))
					var turn := clampf(proj_vel[i].angle_to(diff), -max_turn, max_turn)
					proj_vel[i] = proj_vel[i].rotated(turn)
		var p := proj_pos[i] + proj_vel[i] * TICK
		proj_pos[i] = p
		var e := enemies.nearest(p, 0.9)
		var popped := false
		var src: StringName = proj_src[i] if i < proj_src.size() else &""
		if e >= 0 and e != proj_last[i]:
			_deal_enemy(e, proj_dmg[i], p, src)
			proj_last[i] = e
			var push_v := proj_push[i] if i < proj_push.size() else 0.0
			if push_v > 0.0 and proj_vel[i].length_squared() > 0.01:
				var np := enemies.pos[e] + proj_vel[i].normalized() * push_v * 0.22
				if island.is_land(np):
					enemies.pos[e] = np
			var pop_r := proj_pop[i] if i < proj_pop.size() else 0.0
			if pop_r > 0.0:
				popped = true
				_hit_area(p, pop_r, proj_dmg[i] * 0.45, src)
				events.append({type = &"burst", at = p, r = pop_r, color = Powers.EL_COLORS[proj_look[i] % Powers.LOOK_EVO]})
			var to := enemies.nearest(p, Powers.BOLT_BOUNCE_R, PackedInt32Array([e])) if proj_bounce[i] > 0 else -1
			if to >= 0:
				proj_bounce[i] -= 1
				proj_vel[i] = (enemies.pos[to] - p).normalized() * proj_vel[i].length()
				proj_life[i] = maxf(proj_life[i], 0.6)
			else:
				proj_pierce[i] -= 1
		for s in settlements:
			if s.hp > 0.0 and s.pos.distance_squared_to(p) < 1.4:
				_deal_settlement(s, proj_dmg[i], p, src)
				var s_pop := proj_pop[i] if i < proj_pop.size() else 0.0
				if s_pop > 0.0 and not popped:
					_hit_area(p, s_pop, proj_dmg[i] * 0.45, src)
					events.append({type = &"burst", at = p, r = s_pop, color = Powers.EL_COLORS[proj_look[i] % Powers.LOOK_EVO]})
				proj_pierce[i] = 0
				break
		if proj_life[i] <= 0.0 or proj_pierce[i] <= 0:
			var last := proj_pos.size() - 1
			proj_pos[i] = proj_pos[last]
			proj_vel[i] = proj_vel[last]
			proj_dmg[i] = proj_dmg[last]
			proj_life[i] = proj_life[last]
			proj_pierce[i] = proj_pierce[last]
			proj_bounce[i] = proj_bounce[last]
			proj_last[i] = proj_last[last]
			proj_look[i] = proj_look[last]
			proj_flight[i] = proj_flight[last]
			proj_push[i] = proj_push[last]
			proj_pop[i] = proj_pop[last]
			proj_src[i] = proj_src[last]
			proj_pos.resize(last)
			proj_vel.resize(last)
			proj_dmg.resize(last)
			proj_life.resize(last)
			proj_pierce.resize(last)
			proj_bounce.resize(last)
			proj_last.resize(last)
			proj_look.resize(last)
			proj_flight.resize(last)
			proj_push.resize(last)
			proj_pop.resize(last)
			proj_src.resize(last)
		else:
			i += 1


## 내재 권능 2단계부터: 존재 토템 둘레에 낙뢰
const CAST_COLORS := {
	&"wave": Color("#4FB3E8"), &"quake": Color("#D9A85B"), &"shadow": Color("#9C86E8"),
	&"bloom": Color("#5DBB4A"), &"rally": Color("#E8C547"), &"tide": Color("#2BB3A3"), &"dread": Color("#E07BB8"),
}


## 내재 권능의 토템 시전(정령마다 kind가 다름)
func _run_innate() -> void:
	_cleanse_cd -= TICK
	if innate_cast.is_empty():
		return
	var c := innate_cast
	_innate_cd -= TICK
	if _innate_cd > 0.0:
		return
	_innate_cd = c.cd
	var kind: StringName = c.kind
	for tp in totems:
		if kind == &"lightning":
			var skip := PackedInt32Array()
			for i in c.get("n", 3):
				var e := enemies.nearest(tp, TOTEM_R + 1.5, skip)
				if e < 0:
					break
				skip.append(e)
				var at := enemies.pos[e]
				_hit_area(at, c.r, c.dmg, &"innate")
				events.append({type = &"lightning", at = at})
		else:
			var targets := enemies.query_circle(tp, c.r)
			for e in targets:
				_deal_enemy(e, c.dmg, tp, &"innate")
				if c.has("root"):
					enemies.root[e] = c.root
			if kind == &"shadow" or kind == &"dread" or kind == &"rally":
				fear += 0.3 * fear_mult
			events.append({type = &"burst", at = tp, r = c.r, color = CAST_COLORS[kind]})
		if c.has("settle"):
			for s in settlements:
				if s.pos.distance_to(tp) < TOTEM_R + 3.5:
					var actual := _damage_settlement(s, c.settle)
					_record_dmg(&"innate", actual)
					fear += 0.5 * fear_mult
					events.append({type = &"lightning" if kind == &"lightning" else &"strike", at = s.pos, r = 2.0, id = kind})
		if c.get("cleanse", false) and _cleanse_cd <= 0.0:
			var r := island.region_at(tp)
			if r >= 0 and region_blight[r] > 0:
				region_blight[r] -= 1
				_cleanse_cd = 20.0
				events.append({type = &"cleanse", region = r})


# ── 죽음·구슬·레벨업 ────────────────────────────────────

func _sweep() -> void:
	var dead := enemies.sweep_dead()
	if not dead.is_empty():
		events.append({type = &"deaths", list = dead})
	for d in dead:
		if int(d.z) == EnemySim.Kind.BOSS:
			fear += 6.0 * fear_mult
			boss_kills += 1
			_offer_relic()
			_drop_shards(Vector2(d.x, d.y), SHARD_BOSS)
			events.append({type = &"boss_down", at = Vector2(d.x, d.y)})
		elif int(d.z) == EnemySim.Kind.ELITE:
			elite_kills += 1
			_drop_shards(Vector2(d.x, d.y), SHARD_ELITE)
			fear += 1.0 * fear_mult
			chests.append({id = _chest_id, pos = Vector2(d.x, d.y)})
			events.append({type = &"chest", id = _chest_id, at = Vector2(d.x, d.y)})
			_chest_id += 1
		kills += 1
		fear += 0.005 * fear_mult
		if int(d.z) != EnemySim.Kind.BOSS and int(d.z) != EnemySim.Kind.ELITE and rng.randf() < SHARD_CHANCE * shard_mult:
			_drop_shards(Vector2(d.x, d.y), 1)
		if leech > 0.0:
			hp = minf(max_hp, hp + leech)
		if pop_chance > 0.0 and rng.randf() < pop_chance:
			var at := Vector2(d.x, d.y)
			_hit_area(at, Powers.POP_R, Powers.POP_DMG, &"pop")
			events.append({type = &"burst", at = at, r = Powers.POP_R, color = Powers.EL_COLORS[Powers.El.FIRE]})
		_drop(Vector2(d.x, d.y), EnemySim.KINDS[int(d.z)].xp)
	var i := 0
	while i < settlements.size():
		var s := settlements[i]
		if s.hp <= 0.0:
			razed += 1
			fear += STAGE_FEAR[s.stage] * fear_mult
			if s.stage >= 1:
				_drop_land_shards(s.pos, island.region_land[s.region], 2)
			if s.stage == 2:
				_offer_relic()
			for k in 3:
				_drop(s.pos + Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)), STAGE_XP[s.stage] / 3 + 1)
			events.append({type = &"raze", id = s.id, at = s.pos, stage = s.stage})
			settlements.remove_at(i)
		else:
			i += 1
	_check_fear()


func _drop(at: Vector2, value: int) -> void:
	if orb_pos.size() >= ORB_CAP:
		var best := 0
		var best_d := INF
		for i in orb_pos.size():
			var d := orb_pos[i].distance_squared_to(at)
			if d < best_d:
				best_d = d
				best = i
		orb_val[best] += value
		return
	orb_pos.append(at)
	orb_val.append(value)


const SHARD_CHANCE := 0.006
const SHARD_ELITE := 2
const SHARD_BOSS := 4
const SHARD_CAP := 40


func _drop_shards(at: Vector2, n: int) -> void:
	for k in n:
		if shard_pos.size() >= SHARD_CAP:
			return
		shard_pos.append(at + Vector2.from_angle(TAU * k / maxf(n, 1)) * (0.8 if n > 1 else 0.0))
		shard_el.append(_shard_el())


func _drop_land_shards(at: Vector2, land: int, n: int) -> void:
	var els: Array = Powers.LAND_ELEMENTS[clampi(land, 0, Powers.LAND_ELEMENTS.size() - 1)]
	for k in n:
		if shard_pos.size() >= SHARD_CAP:
			return
		shard_pos.append(at + Vector2.from_angle(TAU * k / maxf(n, 1)) * 0.9)
		shard_el.append(int(els[k % els.size()]))


## 잡몹 결정: 50%는 부족한 원소(또는 정령 원소), 50%는 전체 원소 중 랜덤.
## 원하는 원소를 확정으로 모으려면 해당 땅의 마을·도시를 공략해야 한다.
func _shard_el() -> int:
	if rng.randf() < 0.5:
		return rng.randi() % Powers.El.size()
	var gap := innate_gap()
	var pick: Array = gap.missing.keys() if not gap.is_empty() and not gap.missing.is_empty() else Array(spirit.els)
	return int(pick[rng.randi() % pick.size()])


func _move_shards() -> void:
	var m2 := maxf(magnet * magnet, 9.0)
	var i := 0
	while i < shard_pos.size():
		var off := pos - shard_pos[i]
		var d2 := off.length_squared()
		if d2 < 0.8:
			_take_shard(shard_el[i])
			var last := shard_pos.size() - 1
			shard_pos[i] = shard_pos[last]
			shard_el[i] = shard_el[last]
			shard_pos.resize(last)
			shard_el.resize(last)
			continue
		if d2 < m2:
			shard_pos[i] += off.normalized() * minf(14.0 * TICK, sqrt(d2))
		i += 1


func _take_shard(el: int) -> void:
	shards_got += 1
	var boon: bool = innate_tier >= (spirit.innate as Array).size()
	if boon:
		_apply_fx(Powers.SHARD_FX[el])
	else:
		bonus_el[el] += 1
		_recount_elements()
	events.append({type = &"shard", el = el, boon = boon})


static func orb_tier(value: int) -> int:
	var tier := 0
	for i in ORB_TIERS.size():
		if value >= ORB_TIERS[i]:
			tier = i
	return tier


func _move_orbs() -> void:
	if vacuum > 0.0:
		vacuum -= TICK
	var m2 := 1.0e6 if vacuum > 0.0 else magnet * magnet
	var i := 0
	while i < orb_pos.size():
		var off := pos - orb_pos[i]
		var d2 := off.length_squared()
		if d2 < 0.6:
			_gain(orb_val[i])
			var last := orb_pos.size() - 1
			orb_pos[i] = orb_pos[last]
			orb_val[i] = orb_val[last]
			orb_pos.resize(last)
			orb_val.resize(last)
			continue
		if d2 < m2:
			orb_pos[i] += off.normalized() * minf((40.0 if vacuum > 0.0 else 16.0) * TICK, sqrt(d2))
		i += 1


func _gain(value: int) -> void:
	var gained := value * xp_mult + _xp_carry
	var whole := int(gained)
	_xp_carry = gained - whole
	xp += whole
	while xp >= xp_next:
		xp -= xp_next
		level += 1
		xp_next = 5 + level * 5 + level * level / 4
		pending_levelups += 1
		if Powers.STAR_LEVELS.has(level) and Powers.STARS.has(spirit_id):
			star_offers += 1
	if pending_levelups > 0 and choices.is_empty():
		_roll_choices()
		events.append({type = &"levelup"})


# ── 섬사람·성지 ──────────────────────────────────────────

## 해안에서 떨어진 안쪽 지역마다 마을 하나, 3~4곳. 판 흐름을 바꾸지 않도록 따로 뽑는다.
func _place_villages(seed_value: int) -> void:
	var vr := RandomNumberGenerator.new()
	vr.seed = seed_value * 7 + 1
	var order: Array[int] = []
	for r in Island.REGIONS:
		order.insert(vr.randi() % (order.size() + 1), r)
	var want := 3 + vr.randi() % 2
	for r in order:
		if villages.size() >= want:
			break
		var cells: Array = island.region_cells[r]
		for k in 16:
			var c: Vector2i = cells[vr.randi() % cells.size()]
			var p := Island.center_of(c)
			if p.distance_to(pos) > 9.0 and _inland(p, 4.0) and _clear_of_villages(p, 12.0):
				var n := 2 + vr.randi() % 3
				villages.append({id = villages.size(), pos = p, region = r, people = n, max = n, cd = 1.0 + villages.size() * 0.4, grow = 40.0})
				break


func _inland(p: Vector2, d: float) -> bool:
	for off in [Vector2(d, 0), Vector2(-d, 0), Vector2(0, d), Vector2(0, -d)]:
		if not island.is_land(p + off):
			return false
	return true


func _clear_of_villages(p: Vector2, d: float) -> bool:
	for v in villages:
		if v.pos.distance_to(p) < d:
			return false
	return true


func alive() -> int:
	var n := 0
	for v in villages:
		n += v.people
	return n


## 마을마다 1.5초에 한 번 둘레 침략자와 정착지를 친다. 성지 안 마을은 40초마다 섬사람이 는다.
func _villagers_fight() -> void:
	for v in villages:
		if v.people <= 0:
			continue
		if sacred[v.region] == 1 and v.people < v.max:
			v.grow -= TICK
			if v.grow <= 0.0:
				v.grow = 40.0
				v.people += 1
				events.append({type = &"dahan_grow", id = v.id, at = v.pos})
		v.cd -= TICK
		if v.cd > 0.0:
			continue
		v.cd = 1.5
		var vp: Vector2 = v.pos
		var dmg: float = 5.0 * v.people * (1.0 + t / 600.0)
		var targets := PackedVector2Array()
		for e in enemies.query_circle(vp, VILLAGE_R):
			enemies.damage(e, dmg)
			if targets.size() < 4:
				targets.append(enemies.pos[e])
		for s in settlements:
			if s.pos.distance_to(vp) < VILLAGE_R + 2.0:
				_damage_settlement(s, dmg * 0.5)
				targets.append(s.pos)
		if not targets.is_empty():
			events.append({type = &"dahan", at = vp, targets = targets})


## 한 지역에 토템 2개면 성지. sacred_land 정령(햇살 강)은 그 땅에서 토템 1개로 성지.
func _recount_sacred() -> void:
	var n := PackedInt32Array()
	n.resize(Island.REGIONS)
	for tp in totems:
		var r := island.region_at(tp)
		if r >= 0:
			n[r] += 1
	var one: int = spirit.get("sacred_land", -1)
	for r in Island.REGIONS:
		var ok := n[r] >= 2 or (n[r] >= 1 and island.region_land[r] == one)
		if ok and sacred[r] == 0:
			events.append({type = &"sacred", region = r})
		sacred[r] = 1 if ok else 0


## 레벨업 카드 3장(기획서 2.4): 새 권능 · 권능 강화 · 존재 놓기 · 깨달음 · 회복
## 합성 재료로 쓰여 결과 권능이 된 권능은 다시 나오지 않는다
func _spent(id: StringName) -> bool:
	for fu: Dictionary in Powers.FUSIONS:
		if (fu.a == id or fu.b == id) and power_level(fu.to) > 0:
			return true
	return false


func _roll_choices() -> void:
	choices.clear()
	var free := _free_relics()
	if relic_offers > 0 and free.is_empty():
		relic_offers = 0
	if relic_offers > 0:
		for k in mini(3, free.size()):
			var j := rng.randi() % free.size()
			choices.append({type = &"relic", id = free[j], offer = true})
			free.remove_at(j)
		return
	if star_offers > 0:
		var tiers: Array = Powers.STARS.get(spirit_id, [])
		if stars.size() < tiers.size():
			for s: Dictionary in tiers[stars.size()]:
				choices.append({type = &"star", id = s.id})
			return
		star_offers = 0
	var pool: Array[Dictionary] = []
	if powers.size() < Powers.SLOTS:
		for id: StringName in Powers.DEFS:
			var d: Dictionary = Powers.DEFS[id]
			if power_level(id) == 0 and not d.get("evo", false) and (d.spirit == &"" or d.spirit == spirit_id) and not locked.has(id) and not _spent(id) and not banished.has(ban_key({type = &"power", id = id})):
				pool.append({type = &"power", id = id, weight = 6 if d.spirit == spirit_id else 1})
	for p in powers:
		if p.lv < Powers.MAX_LEVEL:
			pool.append({type = &"upgrade", id = p.id, weight = 3})
	for fu: Dictionary in Powers.FUSIONS:
		var la := power_level(fu.a)
		var lb := power_level(fu.b)
		if (la >= Powers.MAX_LEVEL and lb >= Powers.FUSION_SUB_LEVEL) or (lb >= Powers.MAX_LEVEL and la >= Powers.FUSION_SUB_LEVEL):
			pool.append({type = &"fuse", id = fu.to, from = fu.a, with = fu.b, weight = 10})
	if totems.size() + totem_charges < max_totems:
		pool.append({type = &"totem", weight = 2})
	var shapes := {}
	for p in powers:
		shapes[Powers.DEFS[p.id].shape] = true
	for id: StringName in Powers.MODS:
		var m: Dictionary = Powers.MODS[id]
		var fits: bool = not m.has("shapes") or (m.shapes as Array).any(func(s: StringName) -> bool: return shapes.has(s))
		if mod(id) < m.max and fits:
			pool.append({type = &"mod", id = id, weight = 2})
	var focusable := powers.filter(func(p: Dictionary) -> bool: return p.get("focus", 0) < Powers.FOCUS_MAX and not banished.has(ban_key({type = &"focus", id = p.id})))
	if not focusable.is_empty():
		pool.append({type = &"focus", id = focusable[rng.randi() % focusable.size()].id, weight = 2})
	pool.append({type = &"vigor", weight = 1})
	pool.append({type = &"magnet", weight = 1})
	var growth := pool.any(func(c: Dictionary) -> bool: return c.type in [&"power", &"upgrade", &"fuse"])
	pool.append({type = &"hone", weight = 1 if growth else 4})
	if not free.is_empty():
		pool.append({type = &"relic", id = free[rng.randi() % free.size()], weight = 1 if growth else 5})
	if level >= 3:
		var free_pacts: Array[StringName] = []
		for pid: StringName in Powers.PACTS:
			if not pacts.has(pid) and not banished.has(ban_key({type = &"pact", id = pid})):
				free_pacts.append(pid)
		if not free_pacts.is_empty():
			pool.append({type = &"pact", id = free_pacts[rng.randi() % free_pacts.size()], weight = 1})
	pool = pool.filter(func(c: Dictionary) -> bool: return not banished.has(ban_key(c)))
	choices.clear()
	while choices.size() < 3 and not pool.is_empty():
		var total := 0
		for c in pool:
			total += c.weight
		var roll := rng.randi() % total
		for i in pool.size():
			roll -= pool[i].weight
			if roll < 0:
				var picked := pool[i]
				picked.rarity = _roll_rarity(picked)
				choices.append(picked)
				pool.remove_at(i)
				break


func _roll_rarity(c: Dictionary) -> int:
	match c.type:
		&"fuse":
			return 3
		&"star", &"relic", &"pact":
			return 2
		&"rule":
			return 0
	var roll := _card_rng.randf()
	if roll < 0.03:
		return 3
	if roll < 0.13:
		return 2
	if roll < 0.35:
		return 1
	return 0


func _take_pact(id: StringName) -> void:
	pacts.append(id)
	var fx: Dictionary = Powers.PACTS[id].fx
	if fx.has("dmg"):
		dmg_bonus += fx.dmg
	if fx.has("hp_mult"):
		max_hp = maxf(20.0, roundf(max_hp * fx.hp_mult))
		hp = minf(hp, max_hp)
	if fx.has("hp"):
		max_hp += fx.hp
		hp = minf(max_hp, hp + fx.hp)
	if fx.has("cd"):
		cd_relic *= fx.cd
	if fx.has("speed"):
		speed_bonus += fx.speed
	if fx.has("taken"):
		taken_relic *= fx.taken
	if fx.has("xp"):
		xp_mult += fx.xp
	if fx.has("crit"):
		crit_chance = minf(0.95, crit_chance + fx.crit)
	if fx.has("enemy_hp"):
		rule_hp *= fx.enemy_hp
	if fx.has("area"):
		area_bonus += fx.area


func choose(i: int) -> void:
	if i < 0 or i >= choices.size():
		return
	var c := choices[i]
	var rar := int(c.get("rarity", 0))
	var rmult: float = Powers.RARITY_MULT[clampi(rar, 0, Powers.RARITY_MULT.size() - 1)]
	match c.type:
		&"power":
			_add_power(c.id)
			if rar > 0 and not powers.is_empty():
				powers[powers.size() - 1].bonus = 0.08 * rar
		&"upgrade":
			for p in powers:
				if p.id == c.id:
					p.lv += 1
					if rar > 0:
						p.bonus = float(p.get("bonus", 0.0)) + 0.08 * rar
		&"totem":
			totem_charges += 1
			events.append({type = &"totem_charge", count = totem_charges})
		&"fuse":
			for p in powers:
				if p.id == c.from:
					p.id = c.id
					p.lv = 1
					p.cd = 0.3
			for j in range(powers.size() - 1, -1, -1):
				if powers[j].id == c.with:
					powers.remove_at(j)
			fused += 1
			seen[c.id] = true
			_recount_elements()
			events.append({type = &"fuse", id = c.id})
		&"element":
			bonus_el[c.el] += 1 + (1 if rar >= 3 else 0)
			_recount_elements()
		&"vigor":
			var gain := roundf(20.0 * rmult)
			max_hp += gain
			hp = max_hp
		&"magnet":
			magnet += 1.5 * rmult
		&"hone":
			dmg_bonus += HONE * rmult
		&"mod":
			mod_lv[c.id] = mod(c.id) + 1
			if c.id == &"dread":
				fear_mult += Powers.MOD_DREAD * rmult
			elif c.id == &"far":
				reach_mult += Powers.MOD_FAR * rmult
			elif c.id == &"crit":
				crit_chance = minf(0.95, crit_chance + Powers.MOD_CRIT_CHANCE * rmult)
				crit_mult += Powers.MOD_CRIT_DMG * rmult
			elif rar > 0:
				dmg_bonus += 0.03 * rar
		&"focus":
			for p in powers:
				if p.id == c.id:
					p.focus = p.get("focus", 0) + 1
		&"pact":
			_take_pact(c.id)
		&"rule":
			_take_rule(c.id)
		&"star":
			stars.append(c.id)
			star_offers -= 1
			_apply_fx(Powers.star(c.id).fx)
			events.append({type = &"star", id = c.id})
		&"relic":
			_take_relic(c.id)
			if c.get("offer", false):
				relic_offers -= 1
	pending_levelups -= 1
	choices.clear()
	if pending_levelups > 0:
		_roll_choices()
		events.append({type = &"levelup"})


## 자동 선택용 우선순위 점수: 합성 > 별자리 > 유물(조합 우선) > 강화 > 새 권능 > 원소(내재 부족 우선)
func best_choice() -> int:
	if choices.is_empty():
		return -1
	var gap := innate_gap()
	var best_i := 0
	var best_s := -1.0
	for i in choices.size():
		var c := choices[i]
		var s := 10.0
		match c.type:
			&"fuse":
				s = 100.0
			&"star":
				s = 90.0
			&"relic":
				s = 80.0
				for sy_id in Powers.synergies_with(c.id):
					var sy: Dictionary = Powers.SYNERGIES[sy_id]
					if relics.has(sy.a) or relics.has(sy.b):
						s += 15.0
						break
			&"upgrade":
				s = 65.0
				for p in powers:
					if p.id == c.id:
						s += p.lv * 5.0
						break
			&"power":
				s = 55.0
				if not gap.is_empty():
					for el: int in Powers.DEFS[c.id].el:
						if gap.need.has(el):
							s += 8.0
			&"totem":
				s = 50.0
			&"element":
				s = 45.0 + (15.0 if not gap.is_empty() and gap.need.has(c.el) else 0.0)
			&"focus":
				s = 42.0
			&"mod":
				s = 46.0 if c.id in [&"crit", &"echo"] else 40.0
			&"pact":
				s = 48.0 if hp >= max_hp * 0.65 else 22.0
			&"hone":
				s = 35.0
			&"vigor":
				s = 55.0 if hp < max_hp * 0.5 else 30.0
			&"magnet":
				s = 25.0
		s += float(c.get("rarity", 0)) * 4.0
		if s > best_s:
			best_s = s
			best_i = i
	return best_i


## 자동 선택 토스트용 카드 이름
func choice_name(c: Dictionary) -> String:
	match c.type:
		&"power", &"upgrade", &"fuse", &"focus":
			return Powers.DEFS[c.id].name
		&"relic":
			return Powers.RELICS[c.id].name
		&"star":
			return Powers.star(c.id).name
		&"rule":
			return Powers.RULES[c.id].name
		&"mod":
			return Powers.MODS[c.id].name
		&"pact":
			return Powers.PACTS[c.id].name
		&"element":
			return "%s 깨달음" % Powers.EL_NAMES[c.el]
		&"totem":
			return "존재 놓기"
		&"vigor":
			return "정령의 숨"
		&"magnet":
			return "끌어당김"
		&"hone":
			return "단련"
	return ""


## 통계 창용: 현재 정령의 최종 능력치 요약
func stat_rows() -> Array[Dictionary]:
	var cd_pct := int(roundf((1.0 - spirit.cd_mult * cd_relic * pow(Powers.MOD_HASTE, mod(&"haste"))) * 100.0))
	var dmg_pct := int(roundf((_power_dmg(1.0, pos) - 1.0) * 100.0))
	var area_pct := int(roundf((Powers.MOD_SWELL * mod(&"swell") + area_bonus) * 100.0))
	var reach_pct := int(roundf((reach_mult - 1.0) * 100.0))
	var siege_pct := int(roundf((Powers.MOD_SIEGE * mod(&"siege") + siege_relic) * 100.0))
	var taken_pct := int(roundf((1.0 - taken_relic * innate_guard) * 100.0))
	var regen_s := REGEN + innate_regen + regen_relic
	var spd: float = float(spirit.speed) * (1.0 + speed_bonus + innate_speed)
	var avg_dps := total_dmg / maxf(t, 1.0)
	return [
		{group = "공격", label = "피해 배수", value = "%+d%%" % dmg_pct},
		{group = "공격", label = "치명타 확률", value = "%d%% (×%.2f)" % [int(roundf(crit_chance * 100.0)), crit_mult]},
		{group = "공격", label = "재사용 가속", value = "%+d%%" % cd_pct},
		{group = "공격", label = "권능 범위", value = "+%d%%" % area_pct},
		{group = "공격", label = "권능 사거리", value = "+%d%%" % reach_pct},
		{group = "공격", label = "개수 / 관통 / 튕김", value = "+%d / +%d / +%d" % [mod(&"volley"), mod(&"pierce") + relic_pierce, bounces()]},
		{group = "공격", label = "메아리 연쇄", value = "%d%%" % int(roundf(mod(&"echo") * Powers.MOD_ECHO * 100.0))},
		{group = "공격", label = "정착지 추가 피해", value = "+%d%%" % siege_pct},
		{group = "생존·기동", label = "체력", value = "%d / %d" % [int(ceilf(hp)), int(roundf(max_hp))]},
		{group = "생존·기동", label = "초당 회복", value = "+%.1f/s" % regen_s},
		{group = "생존·기동", label = "피해 감소", value = "%+d%%" % taken_pct},
		{group = "생존·기동", label = "처치 흡혈", value = "+%.1f" % leech},
		{group = "생존·기동", label = "이동 속도", value = "%.1f" % spd},
		{group = "생존·기동", label = "끌어당김 범위", value = "%.1fm" % magnet},
		{group = "성장·전투", label = "경험치 배수", value = "×%.2f" % xp_mult},
		{group = "성장·전투", label = "공포 배수", value = "×%.2f" % fear_mult},
		{group = "성장·전투", label = "누적 피해 / 평균 DPS", value = "%d / %.0f" % [int(roundf(total_dmg)), avg_dps]},
		{group = "성장·전투", label = "치명타 적중", value = "%d회" % crit_hits},
		{group = "성장·전투", label = "처치 (엘리트/보스)", value = "%d (%d/%d)" % [kills, elite_kills, boss_kills]},
		{group = "성장·전투", label = "정착지 파괴", value = "%d곳" % razed},
	]


## 통계 창용: 스킬별 누적 피해량·DPS·비중 내림차순 목록
func damage_rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var elapsed := maxf(t, 1.0)
	var denom := maxf(total_dmg, 1.0)
	for key: StringName in dmg_by:
		var dmg: float = dmg_by[key]
		if dmg <= 0.0:
			continue
		var label := String(key)
		var color := Color("#A8E6F0")
		if Powers.DEFS.has(key):
			var d: Dictionary = Powers.DEFS[key]
			label = d.name
			color = Powers.EL_COLORS[d.el[0]]
		elif key == &"dash":
			label = "대시 충격"
			color = Color("#F2C94C")
		elif key == &"pop":
			label = "처치 폭발"
			color = Color("#E0563B")
		elif key == &"innate":
			label = "내재 권능"
			color = Powers.SPIRITS[spirit_id].color
		elif key == &"other":
			label = "기타 피해"
			color = Color("#D6DEC8")
		rows.append({
			id = key,
			name = label,
			dmg = dmg,
			dps = dmg / elapsed,
			pct = dmg / denom * 100.0,
			color = color,
		})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.dmg > b.dmg)
	return rows


## 대기 중인 선택지 1개를 자동으로 고른다(섬 규칙은 제외). 고른 카드 이름을 돌려준다.
func auto_choose_one() -> String:
	if result != &"" or pending_levelups <= 0 or choices.is_empty() or is_rule_offer():
		return ""
	var idx := best_choice()
	if idx < 0:
		return ""
	var label := choice_name(choices[idx])
	choose(idx)
	return label


## 카드를 안 고르고 넘긴다. 다음 레벨 경험치의 절반을 돌려받는다(섬 규칙은 못 넘김).
func skip() -> bool:
	if not can_skip():
		return false
	var back := skip_xp()
	if choices[0].get("offer", false):
		relic_offers -= 1
	pending_levelups -= 1
	choices.clear()
	xp += back
	_gain(0)
	return true


func can_skip() -> bool:
	return not choices.is_empty() and not choices[0].type in [&"rule", &"star"]


func skip_xp() -> int:
	return xp_next / 2


## 판 시작에 섬 규칙 카드 3장을 내놓는다
func offer_rules() -> void:
	var ids: Array = Powers.RULES.keys()
	choices.clear()
	for k in 3:
		var j := rng.randi() % ids.size()
		choices.append({type = &"rule", id = ids[j], offer = true})
		ids.remove_at(j)
	pending_levelups += 1
	events.append({type = &"levelup"})


func _take_rule(id: StringName) -> void:
	rule = id
	var fx: Dictionary = Powers.RULES[id].fx
	_apply_fx(fx)
	rule_spawn *= fx.get("spawn", 1.0)
	rule_hp *= fx.get("ehp", 1.0)
	rule_cycle *= fx.get("cycle", 1.0)
	shard_mult *= fx.get("shards", 1.0)
	site_gap *= fx.get("sites", 1.0)
	if fx.has("elite"):
		elite_every = fx.elite
		next_elite = minf(next_elite, t + elite_every)
	if fx.has("cycle"):
		next_cycle = t + (next_cycle - t) * fx.cycle
	if fx.has("sites"):
		next_site = t + (next_site - t) * fx.sites
	for k in int(fx.get("offer", 0)):
		_offer_relic()


## 레벨업·유물 카드를 새로 뽑는다(섬 규칙에는 못 씀)
func reroll() -> bool:
	if rerolls <= 0 or not can_skip():
		return false
	rerolls -= 1
	_roll_choices()
	return true


## 카드 하나를 이번 판에서 빼고 새로 뽑는다(정령의 숨·섬 규칙은 못 뺌)
func banish(i: int) -> bool:
	if banishes <= 0 or i < 0 or i >= choices.size() or not can_banish(choices[i]):
		return false
	banishes -= 1
	banished[ban_key(choices[i])] = true
	_roll_choices()
	return true


func can_banish(c: Dictionary) -> bool:
	return not c.type in [&"rule", &"vigor", &"star"]


## 뺀 카드를 가리는 열쇠. 유물은 레벨업 카드든 유물 선택이든 같다.
static func ban_key(c: Dictionary) -> String:
	return "%s:%s" % [c.type, c.get("id", "")]


func _free_relics() -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in Powers.RELICS:
		if not relics.has(id) and not locked.has(id) and not banished.has("relic:%s" % id):
			out.append(id)
	return out


func _offer_relic() -> void:
	if _free_relics().is_empty():
		return
	relic_offers += 1
	pending_levelups += 1
	if choices.is_empty():
		_roll_choices()
		events.append({type = &"levelup"})


func _take_relic(id: StringName) -> void:
	relics.append(id)
	seen[id] = true
	_apply_fx(Powers.RELICS[id].fx)
	events.append({type = &"relic", id = id})
	for k in Powers.synergies_with(id):
		var s: Dictionary = Powers.SYNERGIES[k]
		if not synergies.has(k) and relics.has(s.a) and relics.has(s.b):
			synergies.append(k)
			_apply_fx(s.fx)
			events.append({type = &"synergy", id = k})


## 유물·영구 강화 효과
func _apply_fx(fx: Dictionary) -> void:
	dmg_bonus += fx.get("dmg", 0.0)
	cd_relic *= fx.get("cd", 1.0)
	speed_bonus += fx.get("speed", 0.0)
	regen_relic += fx.get("regen", 0.0)
	taken_relic *= fx.get("taken", 1.0)
	relic_forks += int(fx.get("forks", 0))
	relic_strikes += int(fx.get("strikes", 0))
	relic_pierce += int(fx.get("pierce", 0))
	relic_orbs += int(fx.get("orbs", 0))
	relic_bounce += int(fx.get("bounce", 0))
	rush_dmg += fx.get("rush", 0.0)
	low_dmg += fx.get("low", 0.0)
	still_cd += fx.get("still", 0.0)
	run_cd += fx.get("run", 0.0)
	pop_chance += fx.get("pop", 0.0)
	leech += fx.get("leech", 0.0)
	siege_relic += fx.get("siege", 0.0)
	fear_mult += fx.get("fear", 0.0)
	reach_mult += fx.get("reach", 0.0)
	xp_mult += fx.get("xp", 0.0)
	magnet += fx.get("magnet", 0.0)
	var more_hp: float = fx.get("hp", 0.0)
	max_hp = maxf(max_hp + more_hp, 20.0)
	hp = clampf(hp + more_hp, 1.0, max_hp)
	island_hp += int(fx.get("island", 0))
	max_totems += int(fx.get("totems", 0))
	for v in villages:
		v.people += int(fx.get("people", 0))
	if fx.has("place"):
		totems.append(pos)
		events.append({type = &"totem", at = pos})
		_recount_sacred()
	if fx.has("els"):
		for e: int in spirit.els:
			bonus_el[e] += int(fx.els)
		_recount_elements()
	area_bonus += fx.get("area", 0.0)
	if fx.has("dash"):
		dash_max += int(fx.dash)
		dash_charges = mini(dash_max, dash_charges + int(fx.dash))
	if fx.has("charge_dash"):
		star_charge_dash = true
	if fx.has("totem_arc"):
		star_totem_arc = true
	star_trail_heal += fx.get("trail_heal", 0.0)
	star_stand_siege += fx.get("stand_siege", 0.0)
	star_slam_heal += fx.get("slam_heal", 0.0)
	if fx.has("veil_nova"):
		star_veil_nova = true
		enemies.crit_rooted += 0.2
	if fx.has("sprout_boom"):
		star_sprout_boom = true
	star_forest_surge += fx.get("forest_surge", 0.0)
	if fx.has("war_rally"):
		star_war_rally = true
	if fx.has("coast_surge"):
		star_coast_surge = true
	if fx.has("inland_tide"):
		star_inland_tide = true
	star_dread_burst += fx.get("dread_burst", 0.0)


## 다음 내재 권능 단계까지 모자란 원소. add: 카드로 얻을 원소들. 다 열렸으면 빈 사전.
func innate_gap(add: Array = []) -> Dictionary:
	var tiers: Array = spirit.innate
	if innate_tier >= tiers.size():
		return {}
	var tier: Dictionary = tiers[innate_tier]
	var need: Dictionary = tier.need
	var missing := {}
	for e: int in need:
		var have: int = elements[e] + add.count(e)
		if have < need[e]:
			missing[e] = need[e] - have
	return {tier = innate_tier + 1, missing = missing, need = need, text = tier.text}


# ── 점수 ──────────────────────────────────────────────

## 끝 화면 점수 줄: [이름, 개수, 점수]
func score_parts() -> Array[Array]:
	var parts: Array[Array] = [
		["버틴 시간(초)", int(t), int(t)],
		["침략자 처치", kills, kills],
		["정착지 부숨", razed, razed * 40],
		["보스 쓰러뜨림", boss_kills, boss_kills * 500],
		["엘리트 처치", elite_kills, elite_kills * 150],
		["공포 단계", fear_stage, fear_stage * 300],
		["살린 섬사람", alive(), alive() * 60],
		["합성", fused, fused * 300],
		["유물", relics.size(), relics.size() * 100],
		["남은 섬 체력", maxi(island_hp, 0), maxi(island_hp, 0) * 50],
	]
	if endless:
		var night := int(t - endless_from)
		parts.append(["끝없는 밤(초)", night, night * 3])
	if won():
		parts.append(["승리", 1, 2000])
	return parts


func score() -> int:
	var sum := 0
	for p in score_parts():
		sum += p[2]
	return sum


# ── 공포·승패 ──────────────────────────────────────────

func _check_fear() -> void:
	while fear >= FEAR_PER_CARD * (fear_cards + 1) and fear_cards < 9:
		fear_cards += 1
		if fear_cards % 3 != 0:
			_play_fear_card()
	while fear >= FEAR_PER_STAGE * (fear_stage + 1) and fear_stage < 3:
		fear_stage += 1
		match fear_stage:
			1:
				enemies.remove_kind(EnemySim.Kind.EXPLORER)
				_offer_relic()
			2:
				hp = max_hp
				_offer_relic()
				var i := 0
				while i < settlements.size():
					if settlements[i].stage == 0:
						events.append({type = &"raze", id = settlements[i].id, at = settlements[i].pos, stage = 0})
						settlements.remove_at(i)
					else:
						i += 1
		events.append({type = &"fear", stage = fear_stage})


func _play_fear_card(id: StringName = &"") -> void:
	if id == &"":
		if _fear_deck.is_empty():
			for k: StringName in FEAR_CARDS:
				_fear_deck.append(k)
			for i in range(_fear_deck.size() - 1, 0, -1):
				var j := _card_rng.randi() % (i + 1)
				var tmp := _fear_deck[i]
				_fear_deck[i] = _fear_deck[j]
				_fear_deck[j] = tmp
		id = _fear_deck.pop_back()
	match id:
		&"flee":
			enemies.scatter = 4.0
		&"freeze":
			for i in enemies.count:
				if enemies.kind[i] == EnemySim.Kind.EXPLORER:
					enemies.root[i] = 8.0
		&"halt":
			skip_build += 1
		&"rout":
			for i in enemies.count:
				if enemies.kind[i] != EnemySim.Kind.BOSS and enemies.hp[i] < 20.0:
					enemies.damage(i, enemies.hp[i] + 1.0)
		&"abandon":
			var best := -1
			for i in settlements.size():
				if settlements[i].stage == 0 and (best < 0 or pos.distance_to(settlements[i].pos) < pos.distance_to(settlements[best].pos)):
					best = i
			if best >= 0:
				var s := settlements[best]
				razed += 1
				events.append({type = &"raze", id = s.id, at = s.pos, stage = 0})
				settlements.remove_at(best)
			else:
				enemies.scatter = 4.0
		&"shriek":
			for e in enemies.query_circle(pos, 8.0):
				enemies.root[e] = maxf(enemies.root[e], 3.0)
		&"shrink":
			var best := -1
			for i in settlements.size():
				if settlements[i].stage >= 1 and (best < 0 or pos.distance_to(settlements[i].pos) < pos.distance_to(settlements[best].pos)):
					best = i
			if best >= 0:
				settlements[best].stage -= 1
				settlements[best].hp = minf(settlements[best].hp, STAGE_HP[settlements[best].stage])
			else:
				enemies.scatter = 4.0
		&"harvest":
			vacuum = 2.5
		&"omen":
			skip_ravage += 1
		&"rally":
			for v in villages:
				v.people += 1
				v.max = maxi(v.max, v.people)
		&"calm":
			hp = max_hp
		&"spoils":
			if _free_relics().is_empty():
				hp = max_hp
			else:
				_offer_relic()
		&"stampede":
			for e in enemies.query_circle(pos, 10.0):
				enemies.damage(e, 25.0)
		&"disarm":
			if enemies.remove_kind(EnemySim.Kind.ARCHER) + enemies.remove_kind(EnemySim.Kind.BOMBER) == 0:
				enemies.scatter = 4.0
		&"hush":
			skip_explore += 1
		&"renew":
			var worst := -1
			for r in region_blight.size():
				if region_blight[r] > 0 and (worst < 0 or region_blight[r] > region_blight[worst]):
					worst = r
			if worst >= 0:
				region_blight[worst] -= 1
				events.append({type = &"cleanse", region = worst})
			else:
				hp = max_hp
		&"collapse":
			var best := -1
			for i in settlements.size():
				if settlements[i].stage == 2 and (best < 0 or pos.distance_to(settlements[i].pos) < pos.distance_to(settlements[best].pos)):
					best = i
			if best >= 0:
				settlements[best].hp *= 0.5
			else:
				for s in settlements:
					s.hp *= 0.75
		&"ward":
			veil = maxf(veil, 4.0)
		&"panic":
			for s in settlements:
				s.hp *= 0.75
		&"insight":
			for k in 6:
				_drop(pos + Vector2.from_angle(TAU * k / 6.0) * 2.0, 10)
	cards_played += 1
	var card: Dictionary = FEAR_CARDS[id]
	events.append({type = &"fear_card", id = id, name = card.name, text = card.text})


const FEAR_TEXT: Array[String] = [
	"",
	"공포 1단계: 탐험가가 모두 달아나고 유물 하나를 고릅니다",
	"공포 2단계: 천막이 모두 버려지고 체력이 가득 차며 유물 하나를 고릅니다",
	"공포 3단계: 침략자들이 섬을 떠납니다",
]


## 위기 단계: 0=안전, 1=경고, 2=치명
func hp_danger() -> int:
	var r := hp / maxf(max_hp, 1.0)
	if r <= HP_CRIT_RATIO:
		return 2
	return 1 if r <= HP_WARN_RATIO else 0


func island_danger() -> int:
	if island_hp <= ISLAND_CRIT_HP:
		return 2
	return 1 if island_hp <= ISLAND_WARN_HP else 0


func _check_end() -> void:
	if fear_stage >= 3 and not endless:
		result = &"fear"
	elif hp <= 0.0:
		result = &"death"
	elif island_hp <= 0:
		result = &"blight"
	elif t >= run_seconds and not endless:
		result = &"survive"
	if result != &"":
		events.append({type = &"end", result = result})


## 종료 화면용: 왜 끝났는지 한눈에 알 수 있는 요약(제목·원인 배지·상세 사유·종료 시점 지표)
func end_summary() -> Dictionary:
	var blighted := 0
	for b in region_blight:
		if b > 0:
			blighted += 1
	var title := "승리" if won() else "패배"
	var badge := ""
	var reason := ""
	match result:
		&"fear":
			badge = "공포 3단계 달성"
			reason = "정착지 %d곳을 파괴해 공포 3단계에 도달 · 침략자들이 섬을 떠났습니다" % razed
		&"survive":
			badge = "생존 완료"
			reason = "목표 시간 %d분을 버텨 섬을 지켜냈습니다" % int(run_seconds / 60.0)
		&"death":
			badge = "정령 체력 소진"
			var src: String = HURT_NAMES.get(last_hurt_kind, "침략자 공격")
			var extra := " (오염 지대 피해 +25%)" if last_hurt_blight and last_hurt_kind == &"contact" else ""
			if last_hurt_kind == &"contact":
				reason = "마지막 피해: %s%s · 정령 체력이 0이 되었습니다" % [src, extra]
			elif last_hurt_dmg > 0.0:
				reason = "마지막 피해: %s (-%d) · 정령 체력이 0이 되었습니다" % [src, int(roundf(last_hurt_dmg))]
			else:
				reason = "정령 체력이 0이 되어 빛이 꺼졌습니다"
		&"blight":
			badge = "섬 오염 붕괴"
			var land_name := ""
			if last_blight_region >= 0 and last_blight_region < island.region_land.size():
				land_name = Island.LAND_NAMES[island.region_land[last_blight_region]]
			if land_name != "":
				var chain := " 연쇄 오염" if last_blight_from >= 0 else " 약탈 오염"
				reason = "%s%s으로 섬 체력이 0이 되었습니다 (오염 지역 %d곳)" % [land_name, chain, blighted]
			else:
				reason = "약탈 오염이 쌓여 섬 체력이 0이 되었습니다 (오염 지역 %d곳)" % blighted
		_:
			badge = "진행 중"
			reason = ""
	if endless:
		var night := maxi(0, int(t - endless_from))
		title = "끝없는 밤"
		badge = "%s (+%d분 %d초)" % [badge, night / 60, night % 60]
	var metrics := "정령 체력 %d/%d  ·  섬 체력 %d/%d  ·  오염 %d곳  ·  공포 %d단계  ·  처치 %d  ·  정착지 파괴 %d" % [
		maxi(0, int(ceilf(hp))), int(roundf(max_hp)),
		maxi(0, island_hp), maxi(ISLAND_HP, island_hp),
		blighted, fear_stage, kills, razed,
	]
	return {title = title, badge = badge, reason = reason, metrics = metrics}


func _nearest_land(p: Vector2) -> Vector2:
	var best := Vector2.ZERO
	var best_d := INF
	for c in island.land_cells():
		var q := Island.center_of(c)
		if q.distance_squared_to(p) < best_d:
			best_d = q.distance_squared_to(p)
			best = q
	return best
