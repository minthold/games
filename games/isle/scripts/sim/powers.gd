class_name Powers
extends RefCounted
## 권능·원소·정령 자료(기획서 3·4장). 이름과 문구는 원작을 옮기지 않고 새로 지었다.

enum El { SUN, MOON, FIRE, AIR, WATER, EARTH, PLANT, ANIMAL }
const EL_NAMES: Array[String] = ["해", "달", "불", "바람", "물", "땅", "풀", "짐승"]
const EL_COLORS: Array[Color] = [
	Color("#F2C94C"), Color("#B9B4E6"), Color("#E0563B"), Color("#A8E6F0"),
	Color("#3D8FD1"), Color("#9C7A4E"), Color("#7CC461"), Color("#C9824A"),
]
const MAX_LEVEL := 5
const FUSION_SUB_LEVEL := 3
## 땅 종류(산·습지·밀림·모래땅)별 대응 원소: 마을·도시 파괴 시 확정 원소 결정 드롭
const LAND_ELEMENTS: Array = [
	[El.FIRE, El.EARTH],
	[El.WATER, El.MOON],
	[El.PLANT, El.ANIMAL],
	[El.SUN, El.AIR],
]
const LOOK_EVO := 16
## 낙하 권능이 튕길 때 피해 비율과 거리
const STRIKE_BOUNCE_DMG := 0.5
const STRIKE_BOUNCE_R := 6.0
const BOLT_BOUNCE_R := 7.0
## 유물: 대시 뒤 피해가 오르는 시간, 처치 폭발 반경·피해
const RUSH_TIME := 3.0
## 원소 결정: 내재 권능을 다 깨운 뒤 주워 담으면 원소마다 오르는 기본 능력(El 순서)
const SHARD_FX: Array[Dictionary] = [
	{cd = 0.985}, {fear = 0.04}, {dmg = 0.03}, {speed = 0.02},
	{regen = 0.25}, {taken = 0.98}, {hp = 6.0}, {magnet = 0.3},
]
const SHARD_TEXT: Array[String] = [
	"권능 재사용 -1.5%", "얻는 공포 +4%", "피해 +3%", "이동 속도 +2%",
	"초당 회복 +0.25", "받는 피해 -2%", "최대 체력 +6", "끌어당김 +0.3",
]
const POP_R := 2.6
const POP_DMG := 22.0
const SLOTS := 6

## shape: chain(적 사이를 튐) · burst(정령 둘레 터짐) · strike(한 곳 내리침) · bolt(날아가는 탄)
##        zone(땅에 남는 장판) · aura(늘 붙은 둘레 피해) · pulse(공포 물결: 묶기 + 공포)
## cd 초, dmg 한 번 피해(aura·zone은 초당), r 반경, n 개수(레벨마다 +n_lv)
const DEFS := {
	&"bolt_chain": {
		name = "갈래 번개", spirit = &"bolt", shape = &"chain", el = [El.FIRE, El.AIR],
		cd = 1.1, dmg = 14.0, r = 9.0, n = 3, n_lv = 1,
		desc = "가까운 적에게 번개를 떨구고 %d번 튑니다",
	},
	&"gale": {
		name = "돌개바람", spirit = &"bolt", shape = &"burst", el = [El.AIR, El.WATER],
		cd = 2.6, dmg = 11.0, r = 3.6, n = 0, n_lv = 0, r_lv = 0.5,
		desc = "몸 둘레로 바람이 터져 적을 밀어냅니다",
	},
	&"roof_breaker": {
		name = "지붕 날리기", spirit = &"bolt", shape = &"strike", el = [El.FIRE, El.AIR],
		cd = 3.5, dmg = 50.0, r = 2.6, n = 1, n_lv = 0, range = 16.0, settle = true,
		desc = "가장 가까운 정착지(없으면 적)에 벼락을 내리칩니다. 정착지를 맞히면 공포",
	},
	&"storm_herald": {
		name = "폭풍 전령", spirit = &"bolt", shape = &"bolt", el = [El.AIR],
		cd = 1.5, dmg = 12.0, r = 0.6, n = 2, n_lv = 1, pierce = 3, speed = 24.0, pop = 1.6,
		desc = "초고속 바람 화살 %d발이 적을 꿰뚫으며 번개 파동을 일으킵니다",
	},
	&"sun_flare": {
		name = "햇살 창", spirit = &"", shape = &"strike", el = [El.SUN, El.FIRE],
		cd = 2.0, dmg = 24.0, r = 1.4, n = 2, n_lv = 1, range = 10.0,
		desc = "근처 적 %d곳에 햇살을 내리꽂습니다",
	},
	&"tide_shot": {
		name = "물살 탄", spirit = &"", shape = &"bolt", el = [El.WATER],
		cd = 0.75, dmg = 9.0, r = 0.5, n = 1, n_lv = 1, pierce = 1, speed = 15.0, aimed = true, flight = &"homing",
		desc = "적에게 휘어져 꽂히는 유도 물살 %d발을 쏩니다",
	},
	&"thorns": {
		name = "가시덤불", spirit = &"", shape = &"zone", el = [El.PLANT, El.EARTH],
		cd = 4.5, dmg = 12.0, r = 2.6, n = 1, n_lv = 0, r_lv = 0.3, life = 4.0, range = 8.0,
		desc = "적이 몰린 곳에 가시덤불을 키웁니다(초당 피해)",
	},
	&"quake": {
		name = "땅울림", spirit = &"", shape = &"aura", el = [El.EARTH, El.ANIMAL],
		cd = 0.5, dmg = 8.0, r = 2.4, n = 0, n_lv = 0, r_lv = 0.35,
		desc = "발밑이 울려 둘레 적이 계속 다칩니다",
	},
	&"moon_dread": {
		name = "달그림자", spirit = &"", shape = &"pulse", el = [El.MOON],
		cd = 6.0, dmg = 5.0, r = 6.0, n = 0, n_lv = 0, r_lv = 0.6, root = 1.6,
		desc = "그림자 물결이 적을 얼어붙게 하고 공포를 줍니다",
	},
	# ── 햇살 강 ──
	&"river_surge": {
		name = "갑작스러운 범람", spirit = &"river", shape = &"bolt", el = [El.SUN, El.WATER],
		cd = 1.4, dmg = 13.0, r = 0.9, n = 3, n_lv = 1, pierce = 99, speed = 11.0, spread = 0.3, aimed = true, push = 4.5,
		desc = "거센 물결 %d줄기가 적을 꿰뚫고 뒤로 밀어냅니다",
	},
	&"river_boon": {
		name = "강의 축복", spirit = &"river", shape = &"heal", el = [El.SUN, El.WATER, El.PLANT],
		cd = 5.0, dmg = 12.0, r = 3.2, n = 0, n_lv = 0, r_lv = 0.3,
		desc = "체력을 회복하고 둘레 적을 씻어 냅니다",
	},
	&"wash_away": {
		name = "씻겨 내려감", spirit = &"river", shape = &"strike", el = [El.WATER, El.MOON],
		cd = 3.2, dmg = 40.0, r = 2.4, n = 1, n_lv = 0, range = 15.0, settle = true,
		desc = "가장 가까운 정착지(없으면 적)를 물기둥으로 씻어 냅니다. 정착지를 맞히면 공포",
	},
	&"river_bend": {
		name = "굽이치는 물길", spirit = &"river", shape = &"zone", el = [El.WATER, El.EARTH],
		cd = 4.0, dmg = 10.0, r = 3.0, n = 1, n_lv = 0, r_lv = 0.3, life = 5.0, range = 7.0,
		desc = "적이 몰린 곳에 소용돌이를 남깁니다(초당 피해)",
	},
	# ── 버티는 대지 ──
	&"stone_fist": {
		name = "바위 주먹", spirit = &"earth", shape = &"strike", el = [El.EARTH, El.SUN],
		cd = 1.6, dmg = 34.0, r = 2.0, n = 1, n_lv = 1, range = 6.0,
		desc = "가까운 적 %d곳을 바위로 내리찍습니다",
	},
	&"mountain_wall": {
		name = "산의 벽", spirit = &"earth", shape = &"burst", el = [El.EARTH, El.SUN],
		cd = 3.0, dmg = 16.0, r = 4.0, n = 0, n_lv = 0, r_lv = 0.4,
		desc = "땅이 솟아 둘레 적을 밀쳐 냅니다",
	},
	&"root_hold": {
		name = "뿌리 붙잡기", spirit = &"earth", shape = &"pulse", el = [El.EARTH, El.PLANT],
		cd = 5.0, dmg = 8.0, r = 5.0, n = 0, n_lv = 0, r_lv = 0.5, root = 2.4,
		desc = "뿌리가 솟아 둘레 적을 붙잡고 공포를 줍니다",
	},
	&"deep_tremor": {
		name = "깊은 떨림", spirit = &"earth", shape = &"aura", el = [El.EARTH, El.FIRE],
		cd = 0.5, dmg = 10.0, r = 2.8, n = 0, n_lv = 0, r_lv = 0.4,
		desc = "땅속 불이 끓어 둘레 적이 계속 다칩니다",
	},
	# ── 일렁그림자 ──
	&"shade_blade": {
		name = "그림자 칼날", spirit = &"shade", shape = &"bolt", el = [El.MOON, El.FIRE],
		cd = 0.9, dmg = 11.0, r = 0.5, n = 1, n_lv = 1, pierce = 2, speed = 20.0, aimed = true, flight = &"homing",
		desc = "적을 추적해 베는 초승달 그림자 칼날 %d개를 던집니다",
	},
	&"shade_hunt": {
		name = "그늘 사냥", spirit = &"shade", shape = &"chain", el = [El.MOON, El.AIR],
		cd = 1.6, dmg = 12.0, r = 10.0, n = 4, n_lv = 1,
		desc = "그림자가 적 사이를 %d번 건너뛰며 벱니다",
	},
	&"dread_vision": {
		name = "끔찍한 환영", spirit = &"shade", shape = &"pulse", el = [El.MOON, El.AIR],
		cd = 5.5, dmg = 6.0, r = 6.5, n = 0, n_lv = 0, r_lv = 0.6, root = 2.0,
		desc = "환영이 퍼져 적을 얼어붙게 하고 공포를 줍니다",
	},
	&"shade_veil": {
		name = "어둠 장막", spirit = &"shade", shape = &"zone", el = [El.MOON, El.FIRE],
		cd = 4.0, dmg = 14.0, r = 2.8, n = 1, n_lv = 0, r_lv = 0.3, life = 4.0, range = 9.0,
		desc = "적이 몰린 곳에 타오르는 어둠을 드리웁니다(초당 피해)",
	},
	# ── 공용 권능 ──
	&"tangle_vines": {
		name = "얽히는 덩굴", spirit = &"green", shape = &"zone", el = [El.PLANT, El.WATER],
		cd = 4.0, dmg = 11.0, r = 3.0, n = 1, n_lv = 0, r_lv = 0.3, life = 5.0, range = 7.0,
		desc = "적이 몰린 곳에 덩굴이 엉켜 자랍니다(초당 피해)",
	},
	&"root_snare": {
		name = "뿌리 올가미", spirit = &"green", shape = &"pulse", el = [El.PLANT, El.EARTH],
		cd = 5.0, dmg = 8.0, r = 5.0, n = 0, n_lv = 0, r_lv = 0.5, root = 2.2,
		desc = "땅속 뿌리가 솟아 둘레 적을 붙잡고 공포를 줍니다",
	},
	&"thorn_seeds": {
		name = "가시 씨앗", spirit = &"green", shape = &"orbit", el = [El.PLANT, El.SUN],
		cd = 0.2, dmg = 14.0, r = 0.9, n = 2, n_lv = 1, dist = 3.0, spin = 2.6,
		desc = "가시 씨앗 %d개가 몸 둘레를 돌며 적을 찌릅니다",
	},
	&"lush_growth": {
		name = "싱그러운 생장", spirit = &"green", shape = &"heal", el = [El.PLANT, El.SUN, El.WATER],
		cd = 5.0, dmg = 12.0, r = 3.4, n = 0, n_lv = 0, r_lv = 0.3,
		desc = "새잎이 돋아 체력을 채우고 둘레 적을 다치게 합니다",
	},
	&"thunder_call": {
		name = "천둥 소리", spirit = &"thunder", shape = &"chain", el = [El.AIR, El.SUN],
		cd = 1.2, dmg = 13.0, r = 9.0, n = 3, n_lv = 1,
		desc = "천둥소리가 적 사이를 %d번 울려 퍼집니다",
	},
	&"war_march": {
		name = "진군", spirit = &"thunder", shape = &"strike", el = [El.SUN, El.FIRE],
		cd = 3.8, dmg = 48.0, r = 2.6, n = 1, n_lv = 0, range = 16.0, settle = true,
		desc = "섬사람들이 가장 가까운 정착지(없으면 적)로 쳐들어갑니다. 정착지를 맞히면 공포",
	},
	&"war_cry": {
		name = "함성", spirit = &"thunder", shape = &"burst", el = [El.AIR, El.FIRE],
		cd = 2.8, dmg = 12.0, r = 3.6, n = 0, n_lv = 0, r_lv = 0.5,
		desc = "함성이 터져 둘레 적을 밀어냅니다",
	},
	&"spear_throw": {
		name = "창 던지기", spirit = &"thunder", shape = &"bolt", el = [El.AIR],
		cd = 1.4, dmg = 13.0, r = 0.6, n = 2, n_lv = 1, pierce = 4, speed = 18.0, flight = &"boomerang",
		desc = "섬사람 창 %d자루가 날아갔다 부메랑처럼 되돌아옵니다",
	},
	&"hungry_grip": {
		name = "굶주린 손", spirit = &"ocean", shape = &"orbit", el = [El.WATER, El.MOON],
		cd = 0.2, dmg = 15.0, r = 1.0, n = 2, n_lv = 1, dist = 3.0, spin = -2.6,
		desc = "바닷물 손 %d개가 몸 둘레를 돌며 적을 움켜쥡니다",
	},
	&"drag_under": {
		name = "물밑으로", spirit = &"ocean", shape = &"strike", el = [El.WATER, El.EARTH],
		cd = 2.6, dmg = 34.0, r = 1.8, n = 2, n_lv = 1, range = 10.0,
		desc = "근처 적 %d곳을 물밑으로 끌어내립니다",
	},
	&"high_tide": {
		name = "밀물", spirit = &"ocean", shape = &"zone", el = [El.WATER, El.MOON],
		cd = 4.2, dmg = 12.0, r = 3.0, n = 1, n_lv = 0, r_lv = 0.3, life = 5.0, range = 8.0,
		desc = "적이 몰린 곳에 밀물이 차오릅니다(초당 피해)",
	},
	&"sea_spray": {
		name = "물보라", spirit = &"ocean", shape = &"bolt", el = [El.WATER],
		cd = 1.3, dmg = 12.0, r = 0.7, n = 3, n_lv = 1, pierce = 1, speed = 16.0, pop = 2.0,
		desc = "맞은 자리에서 물보라 %d줄기가 파도로 터집니다",
	},
	&"nightmare_whisper": {
		name = "악몽 속삭임", spirit = &"dream", shape = &"pulse", el = [El.MOON, El.AIR],
		cd = 5.0, dmg = 6.0, r = 6.0, n = 0, n_lv = 0, r_lv = 0.6, root = 1.6,
		desc = "악몽이 속삭여 둘레 적을 얼어붙게 하고 공포를 줍니다",
	},
	&"dream_arrow": {
		name = "꿈 화살", spirit = &"dream", shape = &"bolt", el = [El.MOON],
		cd = 1.2, dmg = 14.0, r = 0.6, n = 2, n_lv = 1, pierce = 3, speed = 20.0, aimed = true, flight = &"homing",
		desc = "적을 쫓아 꿰뚫는 유도 꿈 화살 %d발을 쏩니다",
	},
	&"restless_night": {
		name = "뒤척이는 밤", spirit = &"dream", shape = &"chain", el = [El.MOON, El.AIR],
		cd = 1.3, dmg = 12.0, r = 9.0, n = 3, n_lv = 1,
		desc = "뒤척이는 꿈이 적 사이를 %d번 옮겨 다닙니다",
	},
	&"dream_haze": {
		name = "몽롱한 안개", spirit = &"dream", shape = &"aura", el = [El.MOON, El.WATER],
		cd = 0.5, dmg = 8.0, r = 2.6, n = 0, n_lv = 0, r_lv = 0.4,
		desc = "몽롱한 안개가 몸을 감싸 둘레 적이 계속 다칩니다",
	},
	&"ember_ring": {
		name = "불씨 고리", spirit = &"", shape = &"aura", el = [El.FIRE],
		cd = 0.5, dmg = 10.0, r = 2.0, n = 0, n_lv = 0, r_lv = 0.3,
		desc = "몸 둘레에 불씨가 돌며 닿는 적을 태웁니다",
	},
	&"hail": {
		name = "우박", spirit = &"", shape = &"strike", el = [El.WATER, El.AIR],
		cd = 2.4, dmg = 18.0, r = 1.2, n = 3, n_lv = 1, range = 11.0,
		desc = "근처 적 %d곳에 우박이 쏟아집니다",
	},
	&"wildfire": {
		name = "들불", spirit = &"", shape = &"zone", el = [El.FIRE, El.PLANT],
		cd = 5.0, dmg = 14.0, r = 2.2, n = 1, n_lv = 0, r_lv = 0.25, life = 3.5, range = 9.0,
		desc = "적이 몰린 곳에 들불을 놓습니다(초당 피해)",
	},
	&"beast_charge": {
		name = "짐승 떼", spirit = &"", shape = &"bolt", el = [El.ANIMAL],
		cd = 1.6, dmg = 16.0, r = 0.8, n = 2, n_lv = 1, pierce = 4, speed = 13.0, aimed = true,
		desc = "짐승 %d마리가 가까운 적에게 달려들어 꿰뚫고 지나갑니다",
	},
	&"vine_lash": {
		name = "덩굴 채찍", spirit = &"", shape = &"chain", el = [El.PLANT],
		cd = 1.4, dmg = 12.0, r = 7.0, n = 2, n_lv = 1,
		desc = "덩굴이 가까운 적을 후려치고 %d번 옮겨 갑니다",
	},
	&"sun_bloom": {
		name = "햇볕 꽃", spirit = &"", shape = &"heal", el = [El.SUN, El.PLANT],
		cd = 8.0, dmg = 10.0, r = 3.0, n = 0, n_lv = 0,
		desc = "꽃이 피어 체력을 채우고 둘레 적을 밀어냅니다",
	},
	&"moon_shards": {
		name = "달 조각", spirit = &"", shape = &"bolt", el = [El.MOON, El.AIR],
		cd = 1.2, dmg = 10.0, r = 0.5, n = 3, n_lv = 1, pierce = 5, speed = 16.0, flight = &"boomerang",
		desc = "달 조각 %d개가 사방으로 날아갔다 부메랑처럼 되돌아옵니다",
	},
	&"stone_rain": {
		name = "돌비", spirit = &"", shape = &"strike", el = [El.EARTH],
		cd = 3.0, dmg = 36.0, r = 2.0, n = 2, n_lv = 1, range = 12.0,
		desc = "근처 %d곳에 바위가 떨어집니다",
	},
	&"whirlpool": {
		name = "소용돌이", spirit = &"", shape = &"burst", el = [El.WATER],
		cd = 3.0, dmg = 14.0, r = 3.2, n = 0, n_lv = 0, r_lv = 0.4,
		desc = "몸 둘레로 물이 휘돌아 적을 밀어냅니다",
	},
	&"howl": {
		name = "울부짖음", spirit = &"", shape = &"pulse", el = [El.ANIMAL, El.MOON],
		cd = 7.0, dmg = 6.0, r = 5.0, n = 0, n_lv = 0, r_lv = 0.5, root = 1.2,
		desc = "짐승의 울음이 적을 얼어붙게 하고 공포를 줍니다",
	},
	&"firefly_ring": {
		name = "반딧불 고리", spirit = &"", shape = &"orbit", el = [El.FIRE, El.ANIMAL],
		cd = 0.2, dmg = 16.0, r = 0.9, n = 2, n_lv = 1, dist = 2.6, spin = 3.2,
		desc = "반딧불 %d마리가 몸 둘레를 돌며 닿는 적을 태웁니다",
	},
	&"moon_halo": {
		name = "달무리", spirit = &"", shape = &"orbit", el = [El.MOON, El.WATER],
		cd = 0.2, dmg = 12.0, r = 1.1, n = 3, n_lv = 1, dist = 3.6, spin = -2.0,
		desc = "달빛 구슬 %d개가 넓게 돌며 적을 벱니다",
	},
	&"leaf_storm": {
		name = "잎보라", spirit = &"", shape = &"bolt", el = [El.PLANT, El.AIR],
		cd = 1.8, dmg = 9.0, r = 0.5, n = 6, n_lv = 2, pierce = 2, speed = 13.0, flight = &"spiral",
		desc = "잎사귀 %d장이 나선 회오리를 그리며 사방으로 휘몰아칩니다",
	},
	&"sand_spear": {
		name = "모래 창", spirit = &"", shape = &"bolt", el = [El.EARTH, El.SUN],
		cd = 1.3, dmg = 22.0, r = 0.5, n = 1, n_lv = 1, pierce = 6, speed = 26.0, aimed = true, pop = 1.8,
		desc = "가장 가까운 적에게 바위 파편을 터뜨리며 꿰뚫는 모래 창 %d개를 던집니다",
	},
	&"stampede": {
		name = "짐승 몰이", spirit = &"", shape = &"bolt", el = [El.ANIMAL, El.EARTH],
		cd = 2.4, dmg = 20.0, r = 1.0, n = 3, n_lv = 1, pierce = 8, speed = 10.0, spread = 0.35, aimed = true, push = 5.5,
		desc = "짐승 %d마리가 부채꼴로 달려 나가 적을 짓밟고 밀어냅니다",
	},
	&"spark_chain": {
		name = "불똥 사슬", spirit = &"", shape = &"chain", el = [El.FIRE],
		cd = 1.0, dmg = 9.0, r = 8.0, n = 4, n_lv = 1,
		desc = "불똥이 적 사이를 %d번 튀어 다닙니다",
	},
	&"owl_hunt": {
		name = "올빼미 사냥", spirit = &"", shape = &"chain", el = [El.ANIMAL, El.MOON],
		cd = 2.2, dmg = 26.0, r = 12.0, n = 2, n_lv = 1,
		desc = "올빼미가 멀리 있는 적을 낚아채고 %d번 더 덮칩니다",
	},
	&"tide_crash": {
		name = "해일", spirit = &"", shape = &"burst", el = [El.WATER, El.MOON],
		cd = 5.0, dmg = 30.0, r = 4.6, n = 0, n_lv = 0, r_lv = 0.5,
		desc = "큰 물결이 몸 둘레를 덮쳐 적을 멀리 밀어냅니다",
	},
	&"sunburst": {
		name = "햇무리", spirit = &"", shape = &"burst", el = [El.SUN],
		cd = 2.2, dmg = 12.0, r = 3.0, n = 0, n_lv = 0, r_lv = 0.35,
		desc = "몸 둘레로 햇빛이 번쩍 터집니다",
	},
	&"meteor": {
		name = "별똥", spirit = &"", shape = &"strike", el = [El.FIRE, El.SUN],
		cd = 5.5, dmg = 90.0, r = 3.0, n = 1, n_lv = 0, r_lv = 0.3, range = 13.0,
		desc = "적이 가장 가까운 곳에 커다란 별똥이 떨어집니다",
	},
	&"sky_pillar": {
		name = "번개 기둥", spirit = &"", shape = &"strike", el = [El.AIR],
		cd = 2.8, dmg = 30.0, r = 1.6, n = 1, n_lv = 1, range = 18.0, settle = true,
		desc = "멀리 있는 정착지(없으면 적) %d곳에 번개 기둥을 세웁니다. 정착지를 맞히면 공포",
	},
	&"swamp": {
		name = "늪", spirit = &"", shape = &"zone", el = [El.WATER, El.PLANT],
		cd = 5.0, dmg = 8.0, r = 3.0, n = 1, n_lv = 0, r_lv = 0.3, life = 5.0, range = 8.0, root = 0.3,
		desc = "적이 몰린 곳을 늪으로 만들어 발을 묶습니다(초당 피해)",
	},
	&"ash_cloud": {
		name = "잿구름", spirit = &"", shape = &"zone", el = [El.FIRE, El.AIR],
		cd = 3.5, dmg = 16.0, r = 2.0, n = 1, n_lv = 0, r_lv = 0.25, life = 3.0, range = 12.0,
		desc = "멀리 적이 몰린 곳에 뜨거운 잿구름을 띄웁니다(초당 피해)",
	},
	&"bramble_coat": {
		name = "가시 갑옷", spirit = &"", shape = &"aura", el = [El.PLANT, El.EARTH],
		cd = 0.5, dmg = 14.0, r = 1.5, n = 0, n_lv = 0, r_lv = 0.2,
		desc = "몸에 가시가 돋아 바짝 붙은 적이 크게 다칩니다",
	},
	&"moon_frost": {
		name = "달서리", spirit = &"", shape = &"pulse", el = [El.MOON, El.WATER],
		cd = 4.5, dmg = 10.0, r = 4.0, n = 0, n_lv = 0, r_lv = 0.4, root = 1.0,
		desc = "서리 물결이 자주 퍼져 적을 잠깐 얼리고 공포를 줍니다",
	},
	# ── 합성(FUSIONS로만 나옴) ──
	&"sun_wheel": {
		name = "태양 바퀴", spirit = &"", shape = &"orbit", el = [El.FIRE, El.SUN, El.ANIMAL], evo = true, fused = true,
		cd = 0.2, dmg = 40.0, r = 1.4, n = 4, n_lv = 1, dist = 3.2, spin = 3.6,
		desc = "불 바퀴 %d개가 몸 둘레를 돌며 모두 태웁니다",
	},
	&"eclipse": {
		name = "일식", spirit = &"", shape = &"orbit", el = [El.MOON, El.MOON, El.AIR], evo = true, fused = true,
		cd = 0.2, dmg = 30.0, r = 1.4, n = 6, n_lv = 1, dist = 4.6, spin = -2.4,
		desc = "검은 달 %d개가 넓게 돌며 적을 지웁니다",
	},
	&"tempest": {
		name = "폭풍우", spirit = &"", shape = &"bolt", el = [El.WATER, El.AIR, El.PLANT], evo = true, fused = true,
		cd = 0.9, dmg = 20.0, r = 0.6, n = 12, n_lv = 2, pierce = 3, speed = 15.0, flight = &"spiral",
		desc = "우박과 잎사귀 %d개가 거대한 나선 회오리로 몰아칩니다",
	},
	&"dawn": {
		name = "새벽", spirit = &"", shape = &"heal", el = [El.SUN, El.SUN, El.PLANT], evo = true, fused = true,
		cd = 4.0, dmg = 18.0, r = 5.5, n = 0, n_lv = 0, r_lv = 0.4,
		desc = "새벽빛이 터져 체력을 채우고 넓게 적을 밀어냅니다",
	},
	&"starfall": {
		name = "별비", spirit = &"", shape = &"strike", el = [El.FIRE, El.SUN, El.AIR], evo = true, fused = true,
		cd = 2.4, dmg = 120.0, r = 3.0, n = 4, n_lv = 1, range = 16.0, settle = true,
		desc = "정착지와 적 %d곳에 별이 쏟아집니다. 정착지를 맞히면 공포",
	},
	&"mire": {
		name = "수렁", spirit = &"", shape = &"zone", el = [El.WATER, El.FIRE, El.PLANT], evo = true, fused = true,
		cd = 2.0, dmg = 28.0, r = 3.8, n = 1, n_lv = 0, r_lv = 0.3, life = 6.0, range = 12.0, root = 0.3,
		desc = "적이 몰린 곳마다 끓는 수렁이 생겨 발을 묶습니다(초당 피해)",
	},
	&"wild_web": {
		name = "불꽃 그물", spirit = &"", shape = &"chain", el = [El.FIRE, El.ANIMAL, El.MOON], evo = true, fused = true,
		cd = 0.6, dmg = 30.0, r = 12.0, n = 8, n_lv = 1,
		desc = "불꽃이 적 사이를 %d번 옮겨 붙습니다",
	},
	&"wild_rush": {
		name = "대이동", spirit = &"", shape = &"bolt", el = [El.ANIMAL, El.EARTH, El.SUN], evo = true, fused = true,
		cd = 1.2, dmg = 46.0, r = 1.1, n = 5, n_lv = 1, pierce = 99, speed = 14.0, spread = 0.3, aimed = true, push = 6.5,
		desc = "짐승 %d마리가 섬을 가로질러 적을 짓밟고 밀어냅니다",
	},
	&"thorn_tide": {
		name = "가시 물결", spirit = &"", shape = &"aura", el = [El.PLANT, El.WATER, El.MOON], evo = true, fused = true,
		cd = 0.5, dmg = 34.0, r = 3.4, n = 0, n_lv = 0, r_lv = 0.35,
		desc = "가시 돋친 물결이 몸 둘레를 휘감아 적이 크게 다칩니다",
	},
	# ── 정령 권능 합성 결과(FUSIONS로만 나옴) ──
	&"maelstrom": {
		name = "큰 소용돌이", spirit = &"", shape = &"bolt", el = [El.WATER, El.WATER, El.AIR], evo = true,
		cd = 0.5, dmg = 22.0, r = 0.8, n = 3, n_lv = 1, pierce = 99, speed = 17.0, aimed = true,
		desc = "적을 모두 꿰뚫는 물살 %d발을 쉬지 않고 쏩니다",
	},
	&"burning_wood": {
		name = "불타는 숲", spirit = &"", shape = &"zone", el = [El.PLANT, El.FIRE, El.EARTH], evo = true,
		cd = 2.2, dmg = 30.0, r = 3.6, n = 1, n_lv = 0, r_lv = 0.3, life = 5.0, range = 10.0,
		desc = "적이 몰린 곳마다 불타는 숲이 번집니다(초당 피해)",
	},
	&"rift": {
		name = "땅 가르기", spirit = &"", shape = &"aura", el = [El.EARTH, El.EARTH, El.ANIMAL], evo = true,
		cd = 0.5, dmg = 24.0, r = 3.6, n = 0, n_lv = 0, r_lv = 0.4,
		desc = "발밑 땅이 갈라져 둘레 적이 크게 다칩니다",
	},
	&"night_terror": {
		name = "밤의 공포", spirit = &"", shape = &"pulse", el = [El.MOON, El.MOON, El.ANIMAL], evo = true,
		cd = 4.0, dmg = 14.0, r = 9.0, n = 0, n_lv = 0, r_lv = 0.6, root = 2.4,
		desc = "밤의 물결이 넓게 퍼져 적을 오래 얼리고 공포를 줍니다",
	},
	&"jungle_hunt": {
		name = "밀림의 사냥", spirit = &"", shape = &"chain", el = [El.PLANT, El.ANIMAL, El.ANIMAL], evo = true,
		cd = 0.8, dmg = 32.0, r = 10.0, n = 6, n_lv = 1,
		desc = "덩굴과 짐승이 적 사이를 %d번 옮겨 다니며 사냥합니다",
	},
	&"sky_wrath": {
		name = "하늘의 노여움", spirit = &"bolt", shape = &"chain", el = [El.FIRE, El.AIR, El.AIR], evo = true,
		cd = 0.8, dmg = 40.0, r = 12.0, n = 8, n_lv = 1,
		desc = "번개가 적 사이를 %d번 튀며 몰아칩니다",
	},
	&"great_flood": {
		name = "대홍수", spirit = &"river", shape = &"bolt", el = [El.SUN, El.WATER, El.WATER], evo = true,
		cd = 1.1, dmg = 40.0, r = 1.2, n = 7, n_lv = 1, pierce = 99, speed = 12.0, spread = 0.25, aimed = true,
		desc = "물결 %d줄기가 섬을 휩쓸어 적을 모두 꿰뚫습니다",
	},
	&"landslide": {
		name = "산사태", spirit = &"earth", shape = &"strike", el = [El.EARTH, El.EARTH, El.SUN], evo = true,
		cd = 1.4, dmg = 110.0, r = 3.2, n = 3, n_lv = 1, range = 8.0,
		desc = "근처 %d곳에 산이 무너져 내립니다",
	},
	&"nightmare_blade": {
		name = "악몽 칼날", spirit = &"shade", shape = &"bolt", el = [El.MOON, El.MOON, El.FIRE], evo = true,
		cd = 0.6, dmg = 30.0, r = 0.6, n = 4, n_lv = 1, pierce = 5, speed = 22.0, aimed = true,
		desc = "적을 꿰뚫는 악몽 칼날 %d개를 던집니다",
	},
	&"overgrowth": {
		name = "우거진 밀림", spirit = &"green", shape = &"zone", el = [El.PLANT, El.PLANT, El.EARTH], evo = true,
		cd = 2.5, dmg = 26.0, r = 4.0, n = 1, n_lv = 0, r_lv = 0.3, life = 6.0, range = 9.0,
		desc = "적이 몰린 곳이 넓은 밀림으로 뒤덮입니다(초당 피해)",
	},
	&"island_fury": {
		name = "섬의 분노", spirit = &"thunder", shape = &"chain", el = [El.AIR, El.AIR, El.SUN], evo = true,
		cd = 0.8, dmg = 38.0, r = 12.0, n = 8, n_lv = 1,
		desc = "섬 전체가 분노해 천둥이 적 사이를 %d번 튑니다",
	},
	&"abyss_maw": {
		name = "심연의 아가리", spirit = &"ocean", shape = &"orbit", el = [El.WATER, El.WATER, El.MOON], evo = true,
		cd = 0.2, dmg = 36.0, r = 1.5, n = 4, n_lv = 1, dist = 3.8, spin = -3.2,
		desc = "심연의 아가리 %d개가 몸 둘레를 돌며 적을 삼킵니다",
	},
	&"endless_dream": {
		name = "끝없는 악몽", spirit = &"dream", shape = &"pulse", el = [El.MOON, El.MOON, El.AIR], evo = true,
		cd = 3.0, dmg = 20.0, r = 8.0, n = 0, n_lv = 0, r_lv = 0.6, root = 2.4,
		desc = "끝나지 않는 악몽이 넓게 퍼져 적을 얼리고 공포를 줍니다",
	},
	&"firestorm": {
		name = "불폭풍", spirit = &"", shape = &"strike", el = [El.SUN, El.FIRE, El.AIR], evo = true,
		cd = 1.6, dmg = 70.0, r = 2.4, n = 5, n_lv = 1, range = 12.0,
		desc = "근처 %d곳에 불기둥이 휘몰아칩니다",
	},
	# ── 로그라이트 다양화: 관통 광선(beam) · 360° 방사 탄막(nova) ──
	&"solar_beam": {
		name = "태양 광선", spirit = &"", shape = &"beam", el = [El.SUN, El.FIRE],
		cd = 2.4, dmg = 26.0, r = 1.15, n = 1, n_lv = 0, r_lv = 0.15, range = 14.0,
		desc = "가장 가까운 적 방향으로 태양 광선 %d줄기를 쏘아 일직선을 관통합니다",
	},
	&"abyss_lance": {
		name = "심해 파동창", spirit = &"", shape = &"beam", el = [El.WATER, El.MOON],
		cd = 2.7, dmg = 22.0, r = 1.25, n = 1, n_lv = 0, r_lv = 0.15, range = 13.5, push = 4.0, fear = 0.25,
		desc = "심해 파동창 %d줄기가 일직선의 적을 꿰뚫고 밀쳐내며 공포를 줍니다",
	},
	&"thorn_nova": {
		name = "가시 폭발", spirit = &"", shape = &"nova", el = [El.PLANT, El.ANIMAL],
		cd = 2.2, dmg = 11.0, r = 0.55, n = 8, n_lv = 2, pierce = 2, speed = 17.5,
		desc = "사방 360도로 가시 %d발을 흩뿌려 포위망을 뚫습니다",
	},
	&"frost_nova": {
		name = "서리 파편", spirit = &"", shape = &"nova", el = [El.WATER, El.AIR],
		cd = 2.5, dmg = 10.0, r = 0.55, n = 6, n_lv = 2, pierce = 1, speed = 15.5, bounce = 1, pop = 1.3,
		desc = "사방으로 튕기며 터지는 서리 파편 %d발을 날립니다",
	},
}

## 카드 희귀도(일반 · 희귀 · 영웅 · 전설) — 하데스/브로타토식 등급 배율
const RARITY_NAMES: Array[String] = ["일반", "희귀", "영웅", "전설"]
const RARITY_MULT: Array[float] = [1.0, 1.35, 1.75, 2.25]
const RARITY_COLORS: Array[Color] = [
	Color("#D6DEC8"), Color("#4EA8DE"), Color("#B983FF"), Color("#F2C94C"),
]

## 정령의 계약(하이리스크·하이리턴 트레이드오프 카드)
const PACTS := {
	&"glass_pact": {
		name = "유리 대포 계약", icon = El.FIRE,
		text = "모든 피해 +35%, 최대 체력 -20%",
		fx = {dmg = 0.35, hp_mult = 0.8},
	},
	&"haste_pact": {
		name = "광풍의 계약", icon = El.AIR,
		text = "권능 재사용 -22%, 이동 속도 +15%, 받는 피해 +15%",
		fx = {cd = 0.78, speed = 0.15, taken = 1.15},
	},
	&"greed_pact": {
		name = "탐욕의 계약", icon = El.SUN,
		text = "경험치 +35%, 치명타 확률 +10%, 적 체력 +15%",
		fx = {xp = 0.35, crit = 0.10, enemy_hp = 1.15},
	},
	&"titan_pact": {
		name = "거인의 계약", icon = El.EARTH,
		text = "최대 체력 +45, 권능 범위 +25%, 이동 속도 -10%",
		fx = {hp = 45.0, area = 0.25, speed = -0.10},
	},
}

## 유물(기획서 2.4 보강): 보스·도시를 부수면 3개 가운데 하나. icon: 원소(int) 또는 Icon 종류
## fx: dmg(피해 +비율) cd(재사용 배수) speed regen taken(받는 피해 배수) fear reach xp magnet hp
##     island(섬 체력 +) totems(최대 토템 +) place(지금 자리에 토템) people(마을마다 섬사람 +) els(정령 원소마다 +)
## 수정자 카드: 권능 전체의 모양을 바꾼다. shapes가 있으면 그 모양 권능을 가졌을 때만 나온다.
const MODS := {
	&"haste": {name = "서두름", icon = &"cd", max = 5, rows = [[&"cd", "-8%", "모든 권능 재사용 시간 -8%", "전체 재사용"]]},
	&"volley": {name = "갈래 내기", icon = &"count", max = 3, shapes = [&"bolt", &"strike", &"orbit", &"chain", &"zone", &"beam", &"nova"], rows = [[&"count", "+1", "발사·낙하·회전·장판·광선·방사 개수 +1", "발사체"], [&"count", "+1", "연쇄 갈래 +1", "갈래"], [&"area", "+1", "튀는 번개 갈래 +1", "번개 갈래"]]},
	&"bounce": {name = "더 튕기기", icon = &"pierce", max = 3, rows = [[&"count", "+1", "연쇄 권능 튕김 +1", "튕김"], [&"pierce", "+1", "발사체가 맞힌 뒤 다음 적으로 꺾임. 다 쓰면 관통", "발사체 튕김"], [&"area", "+1", "낙하·범위 권능: 맞힌 자리에서 번개가 튐", "번개 튕김"]]},
	&"swell": {name = "넓게 퍼짐", icon = &"area", max = 4, rows = [[&"area", "+15%", "모든 권능 범위 +15%"]]},
	&"far": {name = "멀리 닿음", icon = &"range", max = 3, rows = [[&"range", "+15%", "모든 권능 사거리 +15%"]]},
	&"pierce": {name = "꿰뚫기", icon = &"pierce", max = 3, shapes = [&"bolt", &"nova"], rows = [[&"pierce", "+1", "발사체가 적 하나를 더 뚫음"]]},
	&"siege": {name = "정착지 허물기", icon = &"build", max = 3, rows = [[&"build", "+30%", "정착지에 주는 피해 +30%", "정착지 피해"]]},
	&"dread": {name = "두려움 퍼뜨리기", icon = &"fear", max = 3, rows = [[&"fear", "+20%", "얻는 공포 +20%"]]},
	&"crit": {name = "예리한 눈", icon = &"dmg", max = 4, rows = [[&"dmg", "+8%", "치명타 확률 +8%"], [&"dmg", "+25%", "치명타 피해 +25%"]]},
	&"echo": {name = "메아리", icon = &"cd", max = 3, shapes = [&"bolt", &"strike", &"chain", &"zone", &"burst", &"pulse", &"heal", &"beam", &"nova"], rows = [[&"count", "+15%", "권능 시전 시 +15% 확률로 1번 더 발동"]]},
}
const MOD_HASTE := 0.92
const MOD_SWELL := 0.15
const MOD_FAR := 0.15
const MOD_SIEGE := 0.3
const MOD_DREAD := 0.2
const MOD_CRIT_CHANCE := 0.08
const MOD_CRIT_DMG := 0.25
const MOD_ECHO := 0.15
const FOCUS_MAX := 2
const FOCUS_CD := 0.8
const FOCUS_DMG := 0.15

const RELICS := {
	&"ember_heart": {name = "불씨 심장", icon = El.FIRE, text = "모든 권능 피해 +20%", fx = {dmg = 0.2}},
	&"tide_pearl": {name = "물결 진주", icon = El.WATER, text = "권능 재사용 -12%", fx = {cd = 0.88}},
	&"swift_feather": {name = "바람 깃털", icon = El.AIR, text = "이동 속도 +12%", fx = {speed = 0.12}},
	&"old_root": {name = "오래된 뿌리", icon = El.PLANT, text = "초당 체력 회복 +1.5", fx = {regen = 1.5}},
	&"stone_skin": {name = "돌 껍질", icon = El.EARTH, text = "받는 피해 -20%", fx = {taken = 0.8}},
	&"moon_mirror": {name = "달 거울", icon = El.MOON, text = "얻는 공포 +30%", fx = {fear = 0.3}},
	&"long_vine": {name = "긴 덩굴", icon = El.PLANT, text = "권능 사거리 +20%", fx = {reach = 0.2}},
	&"star_seed": {name = "별 씨앗", icon = El.SUN, text = "얻는 경험치 +25%", fx = {xp = 0.25}},
	&"lodestone": {name = "자석 돌", icon = &"orb", text = "빛 구슬을 훨씬 멀리서 당깁니다", fx = {magnet = 3.0}},
	&"spirit_drum": {name = "정령 북", icon = &"heart", text = "최대 체력 +40", fx = {hp = 40.0}},
	&"guardian_mask": {name = "지킴이 탈", icon = &"villager", text = "마을마다 섬사람 +1, 섬 체력 +5", fx = {people = 1, island = 5}},
	&"twin_totem": {name = "쌍둥이 토템", icon = &"totem", text = "지금 자리에 토템, 최대 토템 +2", fx = {totems = 2, place = 1}},
	&"prism": {name = "무지개 조각", icon = &"relic", text = "정령의 원소마다 +1 (내재 권능에 보탬)", fx = {els = 1}},
	# ── 권능 모양을 바꾸는 유물 ──
	&"fork_horn": {name = "갈래 뿔", icon = El.AIR, text = "연쇄 권능 갈래 +1", fx = {forks = 1}},
	&"echo_stone": {name = "메아리 돌", icon = El.EARTH, text = "낙하 권능 개수 +1", fx = {strikes = 1}},
	&"sharp_quill": {name = "뾰족 깃", icon = El.AIR, text = "발사체 관통 +2", fx = {pierce = 2}},
	&"spiral_shell": {name = "소용돌이 조개", icon = El.WATER, text = "회전 권능 개수 +1", fx = {orbs = 1}},
	&"skip_stone": {name = "물수제비 돌", icon = El.WATER, text = "튕김 +1 (연쇄·낙하)", fx = {bounce = 1}},
	# ── 조건이 붙는 유물 ──
	&"gale_claw": {name = "질풍 발톱", icon = El.ANIMAL, text = "대시 뒤 3초 동안 피해 +40%", fx = {rush = 0.4}},
	&"blood_oath": {name = "피의 맹세", icon = El.FIRE, text = "체력이 절반 아래면 피해 +40%", fx = {low = 0.4}},
	&"still_moss": {name = "고요 이끼", icon = El.PLANT, text = "멈춰 있으면 권능 재사용 30% 빠름", fx = {still = 0.3}},
	&"wind_shoes": {name = "바람 신발", icon = El.AIR, text = "움직이는 동안 권능 재사용 12% 빠름", fx = {run = 0.12}},
	&"ember_ash": {name = "불씨 재", icon = El.FIRE, text = "적을 잡으면 10% 확률로 그 자리가 터짐", fx = {pop = 0.1}},
	&"leech_vine": {name = "피 빠는 덩굴", icon = El.PLANT, text = "적을 잡을 때마다 체력 0.4 회복", fx = {leech = 0.4}},
	&"siege_ram": {name = "성벽 부수개", icon = &"build", text = "정착지에 주는 피해 +60%", fx = {siege = 0.6}},
	# ── 대가가 있는 유물 ──
	&"glass_fang": {name = "유리 송곳니", icon = El.ANIMAL, text = "피해 +45%, 최대 체력 -30", fx = {dmg = 0.45, hp = -30.0}},
	&"greed_bag": {name = "욕심 자루", icon = &"orb", text = "경험치 +45%, 받는 피해 +20%", fx = {xp = 0.45, taken = 1.2}},
	&"sand_clock": {name = "모래시계", icon = El.SUN, text = "권능 재사용 -20%, 이동 속도 -10%", fx = {cd = 0.8, speed = -0.1}},
}

## 판 시작 섬 규칙: 하나를 골라 판 내내 적용
const RULES := {
	&"plenty": {name = "풍요의 섬", icon = &"orb", fx = {spawn = 1.3, xp = 0.3}, rows = [[&"count", "+30%", "적 수"], [&"orb", "+30%", "얻는 경험치"]]},
	&"iron": {name = "강철 침략자", icon = &"guard", fx = {ehp = 1.4, offer = 1}, rows = [[&"heart", "+40%", "적 체력"], [&"relic", "+1", "지금 유물 하나"]]},
	&"tide": {name = "빠른 조류", icon = &"explore", fx = {cycle = 0.75, fear = 0.3}, rows = [[&"build", "-25%", "침략 주기"], [&"fear", "+30%", "얻는 공포"]]},
	&"glass": {name = "얇은 껍질", icon = &"dmg", fx = {taken = 1.3, dmg = 0.25}, rows = [[&"guard", "+30%", "받는 피해"], [&"dmg", "+25%", "모든 권능 피해"]]},
	&"crystal": {name = "결정 바람", icon = &"relic", fx = {shards = 3.0, xp = -0.2}, rows = [[&"relic", "x3", "원소 결정"], [&"orb", "-20%", "얻는 경험치"]]},
	&"hunt": {name = "사냥의 밤", icon = &"crown", fx = {elite = 30.0, ehp = 1.15}, rows = [[&"crown", "30초", "엘리트 주기"], [&"heart", "+15%", "적 체력"]]},
	&"omen": {name = "사건의 섬", icon = &"chest", fx = {sites = 0.5, taken = 1.15}, rows = [[&"chest", "x2", "섬의 사건"], [&"guard", "+15%", "받는 피해"]]},
	&"calm": {name = "고요한 바다", icon = &"island", fx = {spawn = 0.8, xp = -0.15}, rows = [[&"count", "-20%", "적 수"], [&"orb", "-15%", "얻는 경험치"]]},
}


## 유물 조합: a와 b를 둘 다 가지면 fx가 한 번 더 붙는다
const SYNERGIES := {
	&"storm_net": {name = "번개 그물", a = &"fork_horn", b = &"skip_stone", text = "연쇄 갈래 +1, 튕김 +1", fx = {forks = 1, bounce = 1}},
	&"ash_storm": {name = "잿불 폭풍", a = &"ember_ash", b = &"ember_heart", text = "처치 폭발 확률 +15%", fx = {pop = 0.15}},
	&"living_wood": {name = "살아 있는 숲", a = &"leech_vine", b = &"old_root", text = "초당 회복 +1.5, 처치 회복 +0.4", fx = {regen = 1.5, leech = 0.4}},
	&"tailwind": {name = "뒷바람", a = &"gale_claw", b = &"swift_feather", text = "대시 뒤 피해 +30%, 이동 속도 +10%", fx = {rush = 0.3, speed = 0.1}},
	&"frenzy": {name = "광기", a = &"blood_oath", b = &"glass_fang", text = "체력이 절반 아래면 피해 +40% 더", fx = {low = 0.4}},
	&"bedrock": {name = "바위산", a = &"still_moss", b = &"stone_skin", text = "멈춰 있으면 재사용 20% 더 빠름, 받는 피해 -15%", fx = {still = 0.2, taken = 0.85}},
	&"flowing_time": {name = "흐르는 시간", a = &"wind_shoes", b = &"sand_clock", text = "이동 속도 +15%, 움직일 때 재사용 10% 더 빠름", fx = {speed = 0.15, run = 0.1}},
	&"echo_totem": {name = "메아리 토템", a = &"echo_stone", b = &"twin_totem", text = "낙하 권능 개수 +1", fx = {strikes = 1}},
	&"long_spear": {name = "긴 창", a = &"sharp_quill", b = &"long_vine", text = "관통 +2, 사거리 +15%", fx = {pierce = 2, reach = 0.15}},
	&"golden_hand": {name = "황금 손", a = &"greed_bag", b = &"star_seed", text = "경험치 +30%, 끌어당김 +2", fx = {xp = 0.3, magnet = 2.0}},
	&"dread_siege": {name = "공포의 공성", a = &"siege_ram", b = &"moon_mirror", text = "정착지 피해 +40%, 공포 +30%", fx = {siege = 0.4, fear = 0.3}},
	&"tide_spiral": {name = "물소용돌이", a = &"spiral_shell", b = &"tide_pearl", text = "회전 권능 개수 +1, 재사용 -8%", fx = {orbs = 1, cd = 0.92}},
}


## 유물이 들어가는 조합들
static func synergies_with(id: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	for k: StringName in SYNERGIES:
		if SYNERGIES[k].a == id or SYNERGIES[k].b == id:
			out.append(k)
	return out


## 유물 툴팁: 이름, 효과, 조합(짝 이름과 효과). owned가 주어지면 켜진 조합에 표시
static func relic_tip(id: StringName, owned: Array[StringName] = []) -> String:
	var r: Dictionary = RELICS[id]
	var lines: Array[String] = [r.name, r.text]
	for k in synergies_with(id):
		var s: Dictionary = SYNERGIES[k]
		var mate: StringName = s.b if s.a == id else s.a
		lines.append("조합 %s%s: %s 짝" % [s.name, " (켜짐)" if owned.has(mate) else "", RELICS[mate].name])
		lines.append("  %s" % s.text)
	return "\n".join(lines)


## 합성: a와 b가 둘 다 최대 레벨이면 레벨업 카드에 나온다. a 자리를 to가 차지하고 b 자리는 빈다.
const FUSIONS: Array[Dictionary] = [
	{a = &"bolt_chain", b = &"storm_herald", to = &"sky_wrath"},
	{a = &"river_surge", b = &"river_bend", to = &"great_flood"},
	{a = &"stone_fist", b = &"mountain_wall", to = &"landslide"},
	{a = &"shade_blade", b = &"shade_hunt", to = &"nightmare_blade"},
	{a = &"tangle_vines", b = &"root_snare", to = &"overgrowth"},
	{a = &"thunder_call", b = &"spear_throw", to = &"island_fury"},
	{a = &"hungry_grip", b = &"high_tide", to = &"abyss_maw"},
	{a = &"nightmare_whisper", b = &"dream_haze", to = &"endless_dream"},
	{a = &"sun_flare", b = &"gale", to = &"firestorm"},
	{a = &"tide_shot", b = &"whirlpool", to = &"maelstrom"},
	{a = &"thorns", b = &"wildfire", to = &"burning_wood"},
	{a = &"quake", b = &"stone_rain", to = &"rift"},
	{a = &"moon_dread", b = &"howl", to = &"night_terror"},
	{a = &"vine_lash", b = &"beast_charge", to = &"jungle_hunt"},
	{a = &"ember_ring", b = &"firefly_ring", to = &"sun_wheel"},
	{a = &"moon_halo", b = &"moon_shards", to = &"eclipse"},
	{a = &"hail", b = &"leaf_storm", to = &"tempest"},
	{a = &"sun_bloom", b = &"sunburst", to = &"dawn"},
	{a = &"meteor", b = &"sky_pillar", to = &"starfall"},
	{a = &"swamp", b = &"ash_cloud", to = &"mire"},
	{a = &"spark_chain", b = &"owl_hunt", to = &"wild_web"},
	{a = &"sand_spear", b = &"stampede", to = &"wild_rush"},
	{a = &"bramble_coat", b = &"tide_crash", to = &"thorn_tide"},
]

## 정령(기획서 4장). fx: 내재 권능 단계가 열리면 붙는 효과
##   speed(이동 +비율) · regen(초당 회복) · contact(받는 피해 배수) · hp(최대 체력 +)
##   guard(토템 근처 받는 피해 배수) · cast(토템마다 주기적으로: cd·kind·n·dmg·r·root·settle·cleanse)
## home: 그 땅(Island.LAND_NAMES) 위에서 권능 재사용 30% 빠름. taken: 받는 피해 배수
const SPIRITS := {
	&"bolt": {
		name = "벼락걸음", title = "빠르게 내리치는 번개", color = Color("#5FD3E0"),
		start = &"bolt_chain", speed = 6.4, hp = 120.0, cd_mult = 0.85, els = [El.FIRE, El.AIR],
		difficulty = 1, dash_max = 2, play_icon = El.AIR,
		dash_name = "번개 걸음 ×2", dash_text = "Space: 번개처럼 돌진. 2번까지 모아 두고, 지나간 길의 적에게 피해",
		play_name = "전하", play_text = "달린 거리만큼 전하가 차고, 가득 차면 둘레 적에게 연쇄 번개가 터집니다",
		rule = "번개처럼 빠름: 모든 권능 재사용 시간 15% 짧음",
		perks = [[&"cd", "-15%"]],
		innate_name = "천둥 파괴",
		innate = [
			{need = {El.AIR: 2}, text = "이동 속도 +15%", fx = {speed = 0.15}},
			{need = {El.FIRE: 2, El.AIR: 3}, text = "6초마다 존재 토템마다 근처 적 3곳에 낙뢰",
				fx = {cast = {cd = 6.0, kind = &"lightning", n = 3, dmg = 32.0, r = 1.6}}},
			{need = {El.FIRE: 3, El.AIR: 4}, text = "낙뢰가 4초마다, 근처 정착지도 부숨(공포)",
				fx = {cast = {cd = 4.0, kind = &"lightning", n = 3, dmg = 32.0, r = 1.6, settle = 70.0}}},
		],
	},
	&"river": {
		name = "햇살 강", title = "섬을 적시고 되살리는 강", color = Color("#3D7FE0"),
		start = &"river_surge", speed = 5.8, hp = 110.0, cd_mult = 1.0, els = [El.SUN, El.WATER],
		home = 1, sacred_land = 1, difficulty = 1, play_icon = El.WATER,
		dash_name = "물보라 돌진", dash_text = "Space: 돌진하며 물길을 촘촘히 남기고 체력 10 회복",
		play_name = "물길", play_text = "지나간 자리에 5초 동안 물길이 남아 적을 느리게 하고 피해를 줍니다. 멈춰 있으면 체력이 빨리 찹니다",
		rule = "강의 땅: 습지 위에서 권능 재사용 30% 빠름, 습지는 토템 하나로 성지",
		perks = [[&"cd", "습지 -30%"], [&"sacred", "습지 토템 1개"]],
		innate_name = "비옥한 범람",
		innate = [
			{need = {El.SUN: 1, El.WATER: 2}, text = "정령 체력 초당 2 회복", fx = {regen = 2.0}},
			{need = {El.SUN: 2, El.WATER: 3}, text = "5초마다 존재 토템마다 물결이 터짐",
				fx = {cast = {cd = 5.0, kind = &"wave", dmg = 22.0, r = 4.0}}},
			{need = {El.SUN: 3, El.WATER: 4, El.PLANT: 1}, text = "물결이 정착지도 부수고 토템 지역 오염을 씻음",
				fx = {cast = {cd = 5.0, kind = &"wave", dmg = 30.0, r = 4.5, settle = 60.0, cleanse = true}}},
		],
	},
	&"earth": {
		name = "버티는 대지", title = "꿈쩍 않는 산", color = Color("#D9A85B"),
		start = &"stone_fist", speed = 5.0, hp = 170.0, cd_mult = 1.0, taken = 0.7, sacred_guard = 0.5, els = [El.EARTH, El.SUN],
		difficulty = 1, play_icon = El.EARTH,
		dash_name = "내려찍기", dash_text = "Space: 제자리에서 땅을 내리쳐 둘레 적을 밀어내고 묶습니다",
		play_name = "버티기", play_text = "가만히 서 있을수록 단단해지고(받는 피해 최대 -40%), 2초마다 땅울림이 점점 커집니다",
		rule = "단단한 몸: 받는 피해 30% 줄어듦(성지에선 절반 더), 대신 느림",
		perks = [[&"guard", "-30%"], [&"heart", "튼튼"], [&"speed", "느림"]],
		innate_name = "꺾이지 않는 산",
		innate = [
			{need = {El.EARTH: 2}, text = "최대 체력 +40", fx = {hp = 40.0}},
			{need = {El.EARTH: 3, El.SUN: 1}, text = "존재 토템 근처에서 받는 피해 절반", fx = {guard = 0.5}},
			{need = {El.EARTH: 4, El.SUN: 2}, text = "8초마다 토템마다 땅울림, 근처 정착지도 부숨",
				fx = {cast = {cd = 8.0, kind = &"quake", dmg = 45.0, r = 5.0, settle = 60.0}}},
		],
	},
	&"shade": {
		name = "일렁그림자", title = "어디에나 드리우는 그림자", color = Color("#9C86E8"),
		start = &"shade_blade", speed = 6.0, hp = 95.0, cd_mult = 1.0, fear_mult = 1.6, reach = 1.5,
		els = [El.MOON, El.FIRE], difficulty = 2, play_icon = El.MOON,
		dash_name = "그림자 걸음", dash_text = "Space: 길게 미끄러지며 지나간 적을 묶고, 1.5초 동안 투명해져 피해를 받지 않습니다",
		play_name = "그림자 사냥", play_text = "묶인 적에게 주는 피해 2.5배. 묶인 적을 쓰러뜨리면 공포가 오릅니다",
		rule = "어디든 드리움: 권능 사거리 50% 늘고, 얻는 공포 60% 많음. 대신 약한 몸",
		perks = [[&"range", "+50%"], [&"fear", "+60%"], [&"heart", "약함"]],
		innate_name = "어둠에 가려",
		innate = [
			{need = {El.MOON: 2}, text = "받는 피해 25% 줄어듦", fx = {contact = 0.75}},
			{need = {El.MOON: 3, El.FIRE: 1}, text = "7초마다 토템마다 그림자 물결(묶고 공포)",
				fx = {cast = {cd = 7.0, kind = &"shadow", dmg = 14.0, r = 5.0, root = 1.5}}},
			{need = {El.MOON: 4, El.FIRE: 2, El.AIR: 1}, text = "그림자 물결이 5초마다, 정착지도 부숨",
				fx = {cast = {cd = 5.0, kind = &"shadow", dmg = 22.0, r = 5.5, root = 2.0, settle = 60.0}}},
		],
	},
	&"green": {
		name = "퍼지는 푸른 숲", title = "섬을 뒤덮는 덩굴", color = Color("#5DBB4A"),
		start = &"tangle_vines", speed = 5.6, hp = 130.0, cd_mult = 1.0, els = [El.PLANT, El.SUN],
		home = 2, difficulty = 1, play_icon = El.PLANT,
		dash_name = "가시덤불 도약", dash_text = "Space: 앞으로 뛰며 지나간 길에 싹을 심고 체력 6 회복",
		play_name = "싹 틔우기", play_text = "2.5초마다 발밑에 싹이 돋아 20초 동안 남습니다. 싹은 둘레 적을 묶고 다치게 하며, 싹 근처 정착지는 자라지 못합니다",
		rule = "밀림의 정령: 밀림 위에서 권능 재사용 30% 빠름, 싹이 정착지가 자라는 것을 막음",
		perks = [[&"cd", "밀림 -30%"], [&"build", "싹이 막음"]],
		innate_name = "넘치는 생장",
		innate = [
			{need = {El.PLANT: 2}, text = "초당 체력 회복 +1.5", fx = {regen = 1.5}},
			{need = {El.PLANT: 3, El.SUN: 1}, text = "6초마다 토템마다 덩굴이 터져 적을 묶음",
				fx = {cast = {cd = 6.0, kind = &"bloom", dmg = 18.0, r = 4.5, root = 1.5}}},
			{need = {El.PLANT: 4, El.SUN: 2, El.WATER: 1}, text = "덩굴이 4초마다, 정착지도 부숨",
				fx = {cast = {cd = 4.0, kind = &"bloom", dmg = 26.0, r = 5.0, root = 2.0, settle = 55.0}}},
		],
	},
	&"thunder": {
		name = "천둥의 대변자", title = "섬사람과 함께 싸우는 목소리", color = Color("#E8C547"),
		start = &"thunder_call", speed = 6.0, hp = 115.0, cd_mult = 1.0, els = [El.AIR, El.SUN],
		difficulty = 2, play_icon = &"villager", fx = {people = 1},
		dash_name = "함성 돌진", dash_text = "Space: 전사들과 함께 돌진하며 둘레 적을 치고 공포를 줍니다",
		play_name = "섬사람 전사", play_text = "섬사람 전사 3명이 따라다니며 가까운 적을 칩니다. 피해를 받으면 전사가 쓰러질 수 있고, 섬사람 마을에 들르면 다시 채워집니다",
		rule = "섬사람의 벗: 마을마다 섬사람 +1, 전사 3명이 따라다님",
		perks = [[&"villager", "+1"], [&"dmg", "전사 3명"]],
		innate_name = "전쟁의 부름",
		innate = [
			{need = {El.AIR: 2}, text = "이동 속도 +10%", fx = {speed = 0.1}},
			{need = {El.AIR: 3, El.SUN: 1}, text = "7초마다 토템마다 함성(적을 묶고 공포)",
				fx = {cast = {cd = 7.0, kind = &"rally", dmg = 20.0, r = 5.0, root = 0.8}}},
			{need = {El.AIR: 4, El.SUN: 2, El.FIRE: 1}, text = "함성이 5초마다, 정착지도 부숨",
				fx = {cast = {cd = 5.0, kind = &"rally", dmg = 30.0, r = 5.5, root = 1.0, settle = 65.0}}},
		],
	},
	&"ocean": {
		name = "바다의 굶주린 손아귀", title = "해안을 삼키는 바다", color = Color("#2BB3A3"),
		start = &"hungry_grip", speed = 5.6, hp = 125.0, cd_mult = 1.0, els = [El.WATER, El.MOON],
		difficulty = 2, play_icon = El.WATER,
		dash_name = "파도 끌기", dash_text = "Space: 둘레 6m 적을 끌어모은 뒤 파도로 덮칩니다",
		play_name = "굶주린 해안", play_text = "해안 가까이에 있으면 권능 피해 +40%. 1초마다 근처 해안에 선 적을 바다가 물어뜯습니다",
		rule = "바다의 힘: 해안에서 강하고, 내륙에서는 평범함",
		perks = [[&"dmg", "해안 +40%"], [&"range", "해안 물기"]],
		innate_name = "바다의 아가리",
		innate = [
			{need = {El.WATER: 2}, text = "받는 피해 15% 줄어듦", fx = {contact = 0.85}},
			{need = {El.WATER: 3, El.MOON: 1}, text = "6초마다 토템마다 소용돌이",
				fx = {cast = {cd = 6.0, kind = &"tide", dmg = 24.0, r = 4.5}}},
			{need = {El.WATER: 4, El.MOON: 2, El.EARTH: 1}, text = "소용돌이가 4초마다, 정착지도 부숨",
				fx = {cast = {cd = 4.0, kind = &"tide", dmg = 32.0, r = 5.0, settle = 60.0}}},
		],
	},
	&"dream": {
		name = "꿈과 악몽을 부르는 자", title = "잠든 섬을 걷는 꿈", color = Color("#E07BB8"),
		start = &"dream_arrow", speed = 5.8, hp = 100.0, cd_mult = 1.0, fear_mult = 1.3, els = [El.MOON, El.AIR],
		difficulty = 3, play_icon = El.MOON,
		dash_name = "꿈 걷기", dash_text = "Space: 바라보는 쪽으로 6m 순간이동하고, 그 자리 적이 겁먹고 도망칩니다",
		play_name = "악몽", play_text = "주는 피해 일부가 공포로 바뀝니다. 4초마다 둘레 적이 겁먹고 2초 동안 도망칩니다",
		rule = "꿈의 몸: 얻는 공포 30% 많음, 대신 약한 몸",
		perks = [[&"fear", "+30%"], [&"heart", "약함"]],
		innate_name = "깨지 않는 잠",
		innate = [
			{need = {El.MOON: 2}, text = "받는 피해 20% 줄어듦", fx = {contact = 0.8}},
			{need = {El.MOON: 3, El.AIR: 1}, text = "7초마다 토템마다 악몽(묶고 공포)",
				fx = {cast = {cd = 7.0, kind = &"dread", dmg = 12.0, r = 5.5, root = 1.5}}},
			{need = {El.MOON: 4, El.AIR: 2, El.WATER: 1}, text = "악몽이 4초마다, 정착지도 부숨",
				fx = {cast = {cd = 4.0, kind = &"dread", dmg = 20.0, r = 6.0, root = 2.0, settle = 55.0}}},
		],
	},
}
const SPIRIT_ORDER: Array[StringName] = [&"bolt", &"river", &"earth", &"shade", &"green", &"thunder", &"ocean", &"dream"]


static func level_value(id: StringName, key: StringName, lv: int) -> float:
	var d: Dictionary = DEFS[id]
	match key:
		&"dmg":
			return d.dmg * (1.0 + 0.3 * (lv - 1))
		&"cd":
			return d.cd * (1.0 - 0.07 * (lv - 1))
		&"n":
			return d.n + d.n_lv * (lv - 1)
		&"r":
			return d.r + d.get("r_lv", 0.0) * (lv - 1)
	return 0.0


## 권능 수치를 [아이콘, 글] 줄로. from_lv를 주면 바뀌는 값은 「전→후」.
static func stats(id: StringName, lv: int, from_lv := 0) -> Array:
	var d: Dictionary = DEFS[id]
	var out: Array = []
	if d.shape == &"heal":
		out.append([&"regen", _pair("+%d", id, &"dmg", lv, from_lv), "체력 회복"])
	else:
		out.append([&"dmg", _pair("%d/초" if d.shape in [&"zone", &"aura", &"orbit"] else "%d", id, &"dmg", lv, from_lv)])
	if d.shape not in [&"aura", &"orbit"]:
		out.append([&"cd", _pair("%.1f초", id, &"cd", lv, from_lv)])
	if d.n > 0 or d.n_lv > 0:
		var chain: bool = d.shape == &"chain"
		out.append([&"count", _pair("×%d", id, &"n", lv, from_lv), "튕김 횟수" if chain else "개수", "튕김" if chain else "개수"])
	if d.shape in [&"burst", &"aura", &"pulse", &"zone", &"heal", &"strike"]:
		out.append([&"area", _pair("%.1f", id, &"r", lv, from_lv)])
	if d.shape == &"orbit":
		out.append([&"area", "%.1f" % d.dist, "도는 반경"])
	if d.has("range"):
		out.append([&"range", "%d" % int(d.range)])
	elif d.shape == &"chain":
		out.append([&"range", "%d" % int(d.r)])
	if d.get("pierce", 1) > 1:
		out.append([&"pierce", "모두" if d.pierce >= 99 else "%d" % d.pierce])
	if d.has("root"):
		out.append([&"root", "%.1f초" % d.root])
	if d.get("settle", false):
		out.append([&"build", "우선", "정착지를 먼저 노리고, 맞히면 공포"])
	return out


static func _pair(fmt: String, id: StringName, key: StringName, lv: int, from_lv: int) -> String:
	var now := fmt % level_value(id, key, lv)
	if from_lv <= 0:
		return now
	var before := fmt % level_value(id, key, from_lv)
	return now if before == now else "%s→%s" % [before, now]


## 유물·내재 권능 효과(fx)를 [아이콘, 글] 줄로
static func fx_stats(fx: Dictionary) -> Array:
	var out: Array = []
	if fx.has("dmg"):
		out.append([&"dmg", "+%d%%" % roundi(fx.dmg * 100.0), "모든 권능 피해"])
	if fx.has("cd"):
		out.append([&"cd", "-%d%%" % roundi((1.0 - fx.cd) * 100.0), "권능 재사용 시간"])
	if fx.has("speed"):
		out.append([&"speed", "%+d%%" % roundi(fx.speed * 100.0)])
	if fx.has("regen"):
		out.append([&"regen", "+%.1f/초" % fx.regen, "초당 체력 회복"])
	if fx.has("taken"):
		out.append([&"guard", "%+d%%" % roundi((fx.taken - 1.0) * 100.0)])
	if fx.has("fear"):
		out.append([&"fear", "+%d%%" % roundi(fx.fear * 100.0), "얻는 공포"])
	if fx.has("reach"):
		out.append([&"range", "+%d%%" % roundi(fx.reach * 100.0), "권능 사거리"])
	if fx.has("xp"):
		out.append([&"orb", "+%d%%" % roundi(fx.xp * 100.0), "얻는 경험치"])
	if fx.has("magnet"):
		out.append([&"magnet", "+%d" % int(fx.magnet), "빛 구슬 끌어당김"])
	if fx.has("hp"):
		out.append([&"heart", "%+d" % int(fx.hp), "최대 체력"])
	if fx.has("island"):
		out.append([&"island", "+%d" % int(fx.island)])
	if fx.has("people"):
		out.append([&"villager", "+%d" % int(fx.people), "마을마다 섬사람"])
	if fx.has("totems"):
		out.append([&"totem", "+%d" % int(fx.totems), "최대 토템 (지금 자리에도 하나)" if fx.has("place") else "최대 토템"])
	if fx.has("forks"):
		out.append([&"count", "+%d" % int(fx.forks), "연쇄 권능 갈래", "갈래"])
	if fx.has("strikes"):
		out.append([&"count", "+%d" % int(fx.strikes), "낙하 권능 개수", "낙하"])
	if fx.has("pierce"):
		out.append([&"pierce", "+%d" % int(fx.pierce), "발사체 관통"])
	if fx.has("orbs"):
		out.append([&"count", "+%d" % int(fx.orbs), "회전 권능 개수", "회전"])
	if fx.has("bounce"):
		out.append([&"count", "+%d" % int(fx.bounce), "연쇄·낙하 튕김", "튕김"])
	if fx.has("rush"):
		out.append([&"dmg", "+%d%%" % roundi(fx.rush * 100.0), "대시 뒤 3초 피해", "대시 뒤"])
	if fx.has("low"):
		out.append([&"dmg", "+%d%%" % roundi(fx.low * 100.0), "체력 절반 아래일 때 피해", "위기"])
	if fx.has("still"):
		out.append([&"cd", "-%d%%" % roundi(fx.still * 100.0), "멈춰 있을 때 재사용", "멈춤"])
	if fx.has("run"):
		out.append([&"cd", "-%d%%" % roundi(fx.run * 100.0), "움직일 때 재사용", "이동 중"])
	if fx.has("pop"):
		out.append([&"area", "%d%%" % roundi(fx.pop * 100.0), "처치한 자리 폭발 확률", "폭발"])
	if fx.has("leech"):
		out.append([&"regen", "+%.1f" % fx.leech, "처치마다 체력 회복", "처치 회복"])
	if fx.has("siege"):
		out.append([&"build", "+%d%%" % roundi(fx.siege * 100.0), "정착지 피해"])
	if fx.has("els"):
		out.append([&"relic", "원소 +%d" % int(fx.els), "정령의 원소마다 +1 (내재 권능에 보탬)"])
	if fx.has("area"):
		out.append([&"area", "+%d%%" % roundi(fx.area * 100.0), "모든 권능 범위"])
	if fx.has("dash"):
		out.append([&"speed", "+%d" % int(fx.dash), "최대 대시 충전"])
	if fx.has("charge_dash"):
		out.append([&"speed", "충전", "과충전 발동 시 대시 +1 즉시 충전"])
	if fx.has("totem_arc"):
		out.append([&"count", "+1", "토템 근처 연쇄 추가 벼락"])
	if fx.has("trail_heal"):
		out.append([&"regen", "+%.1f/초" % fx.trail_heal, "물길 위 초당 회복 · 물길 피해 +60%"])
	if fx.has("stand_siege"):
		out.append([&"build", "+%d%%" % roundi(fx.stand_siege * 100.0), "버티기 시 정착지 피해 · 땅울림 넓어짐"])
	if fx.has("slam_heal"):
		out.append([&"regen", "+%d" % int(fx.slam_heal), "내려찍기(Space) 시 체력 회복"])
	if fx.has("veil_nova"):
		out.append([&"fear", "파동", "투명(대시) 종료 시 공포 파동 + 묶인 적 피해 +20%"])
	if fx.has("sprout_boom"):
		out.append([&"area", "폭발", "싹이 사라질 때 반경 3.5m 폭발"])
	if fx.has("forest_surge"):
		out.append([&"dmg", "+%d%%/싹" % roundi(fx.forest_surge * 100.0), "남아 있는 싹마다 피해 증가"])
	if fx.has("war_rally"):
		out.append([&"dmg", "+80%", "전사 피해 +80% · 공격마다 공포"])
	if fx.has("coast_surge"):
		out.append([&"dmg", "×2", "해안 물기 2배 빈도"])
	if fx.has("inland_tide"):
		out.append([&"dmg", "+20%", "내륙에서도 해안 보너스 절반 상시 적용"])
	if fx.has("dread_burst"):
		out.append([&"dmg", "+%d" % int(fx.dread_burst), "악몽 펄스에 광역 피해 추가"])
	return out


## 내재 권능 단계 설명(툴팁)
static func innate_tip(spirit_id: StringName) -> String:
	var sp: Dictionary = SPIRITS[spirit_id]
	var lines: Array[String] = ["내재 권능 %s · 원소가 모이면 깨어납니다" % sp.innate_name]
	var tiers: Array = sp.innate
	for i in tiers.size():
		var parts: Array[String] = []
		var need: Dictionary = tiers[i].need
		for e: int in need:
			parts.append("%s %d" % [EL_NAMES[e], need[e]])
		lines.append("%d단계 (%s): %s" % [i + 1, ", ".join(parts), tiers[i].text])
	return "\n".join(lines)


static func describe(id: StringName, lv: int) -> String:
	var d: Dictionary = DEFS[id]
	var text: String = d.desc
	return text % int(level_value(id, &"n", lv)) if text.contains("%d") else text


## id가 재료인 합성: [{kind, to, a, b}]
static func recipes_with(id: StringName) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for f: Dictionary in FUSIONS:
		if f.a == id or f.b == id:
			out.append({kind = "합성", to = f.to, a = f.a, b = f.b, both_max = false, sub_lv = FUSION_SUB_LEVEL})
	return out


## 그림용 번호: 첫 원소, 합성 권능이면 LOOK_EVO를 더한다
static func look(id: StringName) -> int:
	var d: Dictionary = DEFS.get(id, {})
	if d.is_empty():
		return 0
	return int(d.el[0]) + (LOOK_EVO if d.get("evo", false) else 0)


## 정령 별자리: 판 안에서 STAR_LEVELS에 닿을 때마다 그 단의 둘 중 하나를 고른다.
## fx는 유물과 같은 키(Sim._apply_fx)를 쓴다.
const STAR_LEVELS: Array[int] = [5, 12, 20]
const STARS := {
	&"bolt": [
		[{id = &"bolt_1a", name = "갈래 번개", icon = &"count", fx = {forks = 1}},
		 {id = &"bolt_1b", name = "번개 발", icon = &"speed", fx = {speed = 0.1, run = 0.1}}],
		[{id = &"bolt_2a", name = "벼락 비", icon = &"count", fx = {strikes = 1}},
		 {id = &"bolt_2b", name = "정전기", icon = &"pierce", fx = {bounce = 1}}],
		[{id = &"bolt_3a", name = "폭풍의 눈", icon = &"speed", fx = {charge_dash = 1, dmg = 0.15}},
		 {id = &"bolt_3b", name = "번쩍임", icon = &"count", fx = {totem_arc = 1, forks = 1, cd = 0.9}}],
	],
	&"river": [
		[{id = &"river_1a", name = "맑은 샘", icon = &"regen", fx = {regen = 1.0}},
		 {id = &"river_1b", name = "넓은 물길", icon = &"range", fx = {reach = 0.2}}],
		[{id = &"river_2a", name = "물수제비", icon = &"pierce", fx = {bounce = 1}},
		 {id = &"river_2b", name = "갈래 물길", icon = &"count", fx = {forks = 1}}],
		[{id = &"river_3a", name = "큰물", icon = &"regen", fx = {trail_heal = 3.0}},
		 {id = &"river_3b", name = "흐르는 때", icon = &"cd", fx = {cd = 0.82, speed = 0.12}}],
	],
	&"earth": [
		[{id = &"earth_1a", name = "바위 살갗", icon = &"guard", fx = {taken = 0.85}},
		 {id = &"earth_1b", name = "깊은 뿌리", icon = &"heart", fx = {hp = 40.0}}],
		[{id = &"earth_2a", name = "돌비", icon = &"count", fx = {strikes = 1}},
		 {id = &"earth_2b", name = "산의 무게", icon = &"dmg", fx = {low = 0.4}}],
		[{id = &"earth_3a", name = "땅울림", icon = &"build", fx = {stand_siege = 0.8, area = 0.2}},
		 {id = &"earth_3b", name = "섬의 심장", icon = &"island", fx = {slam_heal = 12.0, island = 4}}],
	],
	&"shade": [
		[{id = &"shade_1a", name = "깊은 밤", icon = &"fear", fx = {fear = 0.25}},
		 {id = &"shade_1b", name = "그림자 걸음", icon = &"speed", fx = {rush = 0.4}}],
		[{id = &"shade_2a", name = "꿰뚫는 어둠", icon = &"pierce", fx = {pierce = 2}},
		 {id = &"shade_2b", name = "달 조각", icon = &"orb", fx = {orbs = 1}}],
		[{id = &"shade_3a", name = "악몽", icon = &"fear", fx = {veil_nova = 1}},
		 {id = &"shade_3b", name = "긴 그림자", icon = &"cd", fx = {cd = 0.85, fear = 0.35}}],
	],
	&"green": [
		[{id = &"green_1a", name = "우거짐", icon = &"regen", fx = {regen = 1.0}},
		 {id = &"green_1b", name = "가시 껍질", icon = &"guard", fx = {taken = 0.88, hp = 20.0}}],
		[{id = &"green_2a", name = "덩굴 갈래", icon = &"count", fx = {forks = 1}},
		 {id = &"green_2b", name = "도는 씨앗", icon = &"orb", fx = {orbs = 1}}],
		[{id = &"green_3a", name = "숲의 분노", icon = &"area", fx = {sprout_boom = 1, area = 0.2}},
		 {id = &"green_3b", name = "자라는 때", icon = &"dmg", fx = {forest_surge = 0.04, cd = 0.88}}],
	],
	&"thunder": [
		[{id = &"thunder_1a", name = "모이는 사람들", icon = &"villager", fx = {people = 2}},
		 {id = &"thunder_1b", name = "전사의 함성", icon = &"speed", fx = {rush = 0.4}}],
		[{id = &"thunder_2a", name = "창 비", icon = &"count", fx = {strikes = 1}},
		 {id = &"thunder_2b", name = "마을 토템", icon = &"totem", fx = {totems = 1}}],
		[{id = &"thunder_3a", name = "하늘의 목소리", icon = &"dmg", fx = {war_rally = 1}},
		 {id = &"thunder_3b", name = "북소리", icon = &"villager", fx = {people = 2, cd = 0.85}}],
	],
	&"ocean": [
		[{id = &"ocean_1a", name = "깊은 바다", icon = &"range", fx = {reach = 0.2}},
		 {id = &"ocean_1b", name = "밀물", icon = &"magnet", fx = {magnet = 2.0}}],
		[{id = &"ocean_2a", name = "소용돌이", icon = &"orb", fx = {orbs = 1}},
		 {id = &"ocean_2b", name = "파도 튕김", icon = &"pierce", fx = {bounce = 1}}],
		[{id = &"ocean_3a", name = "굶주림", icon = &"dmg", fx = {coast_surge = 1, dmg = 0.2}},
		 {id = &"ocean_3b", name = "조류", icon = &"cd", fx = {inland_tide = 1, cd = 0.88}}],
	],
	&"dream": [
		[{id = &"dream_1a", name = "악몽의 씨앗", icon = &"fear", fx = {fear = 0.25}},
		 {id = &"dream_1b", name = "꿈의 장막", icon = &"guard", fx = {taken = 0.85}}],
		[{id = &"dream_2a", name = "꿈 조각", icon = &"pierce", fx = {pierce = 2}},
		 {id = &"dream_2b", name = "잠의 고리", icon = &"orb", fx = {orbs = 1}}],
		[{id = &"dream_3a", name = "끝없는 꿈", icon = &"dmg", fx = {dread_burst = 30.0, reach = 0.25}},
		 {id = &"dream_3b", name = "느린 밤", icon = &"speed", fx = {dash = 1, fear = 0.35}}],
	],
}


static func star(id: StringName) -> Dictionary:
	for tiers: Array in STARS.values():
		for pair: Array in tiers:
			for s: Dictionary in pair:
				if s.id == id:
					return s
	return {}
