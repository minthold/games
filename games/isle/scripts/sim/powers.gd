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
		cd = 3.5, dmg = 50.0, r = 2.6, n = 1, n_lv = 0, range = 16.0,
		desc = "가장 가까운 정착지(없으면 적)에 벼락을 내리칩니다. 정착지를 맞히면 공포",
	},
	&"storm_herald": {
		name = "폭풍 전령", spirit = &"bolt", shape = &"bolt", el = [El.AIR],
		cd = 1.5, dmg = 12.0, r = 0.6, n = 2, n_lv = 1, pierce = 3, speed = 18.0,
		desc = "적을 꿰뚫는 바람 화살 %d발을 쏩니다",
	},
	&"sun_flare": {
		name = "햇살 창", spirit = &"", shape = &"strike", el = [El.SUN, El.FIRE],
		cd = 2.0, dmg = 24.0, r = 1.4, n = 2, n_lv = 1, range = 10.0,
		desc = "근처 적 %d곳에 햇살을 내리꽂습니다",
	},
	&"tide_shot": {
		name = "물살 탄", spirit = &"", shape = &"bolt", el = [El.WATER],
		cd = 0.75, dmg = 9.0, r = 0.5, n = 1, n_lv = 1, pierce = 1, speed = 15.0, aimed = true,
		desc = "가장 가까운 적에게 물살 %d발을 쏩니다",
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
}

## 정령(기획서 3장). 지금은 벼락걸음 하나.
const SPIRITS := {
	&"bolt": {
		name = "벼락걸음", start = &"bolt_chain", speed = 6.4, hp = 120.0,
		cd_mult = 0.85,
		rule = "번개처럼 빠름: 모든 권능 재사용 시간 15% 짧음",
		## 내재 권능 단계: 원소 조건 → 효과(기획서 3.1)
		innate_name = "천둥 파괴",
		innate = [
			{need = {El.AIR: 2}, text = "이동 속도 +15%"},
			{need = {El.FIRE: 2, El.AIR: 3}, text = "6초마다 존재 토템마다 근처 적 3곳에 낙뢰"},
			{need = {El.FIRE: 3, El.AIR: 4}, text = "낙뢰가 4초마다, 근처 정착지도 부숨(공포)"},
		],
	},
}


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


static func describe(id: StringName, lv: int) -> String:
	var d: Dictionary = DEFS[id]
	var text: String = d.desc
	return text % int(level_value(id, &"n", lv)) if text.contains("%d") else text
