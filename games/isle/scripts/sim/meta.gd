class_name Meta
extends RefCounted
## 영구 성장(로그라이트): 판이 끝나면 「기억」을 받아 강화를 산다. 레벨마다 fx를 한 번씩 더한다.
## fx 키는 Sim._apply_fx와 같고, 더해 reroll(레벨업 다시 뽑기) · dash(대시 충전) · offer(시작 유물 선택)

## 섬의 나무: at은 나무 위 자리(가운데 뿌리가 0,0), req는 먼저 찍어야 하는 노드, excl은 둘 중 하나만 고르는 짝.
const UPGRADES := {
	&"seed": {name = "섬의 씨앗", icon = &"totem", max = 1, cost = 5, fx = {hp = 5.0}, text = "최대 체력 +5", at = Vector2i(0, 0)},
	&"might": {name = "힘", icon = &"dmg", max = 5, cost = 20, fx = {dmg = 0.05}, text = "모든 권능 피해 +5%", at = Vector2i(0, -1), req = &"seed"},
	&"swift": {name = "재빠름", icon = &"cd", max = 5, cost = 20, fx = {cd = 0.97}, text = "권능 재사용 시간 -3%", at = Vector2i(0, -2), req = &"might"},
	&"fork_rune": {name = "갈래 룬", icon = &"count", max = 1, cost = 150, fx = {forks = 1}, text = "연쇄 권능 갈래 +1", at = Vector2i(-1, -3), req = &"swift", excl = &"bounce_rune"},
	&"bounce_rune": {name = "물수제비 룬", icon = &"pierce", max = 1, cost = 150, fx = {bounce = 1}, text = "모든 권능 튕김 +1", at = Vector2i(1, -3), req = &"swift", excl = &"fork_rune"},
	&"vigor": {name = "튼튼한 몸", icon = &"heart", max = 5, cost = 15, fx = {hp = 10.0}, text = "최대 체력 +10", at = Vector2i(-1, 0), req = &"seed"},
	&"guard": {name = "껍질", icon = &"guard", max = 3, cost = 20, fx = {taken = 0.95}, text = "받는 피해 -5%", at = Vector2i(-2, 0), req = &"vigor"},
	&"regen": {name = "샘물", icon = &"regen", max = 3, cost = 15, fx = {regen = 0.3}, text = "초당 체력 회복 +0.3", at = Vector2i(-3, 0), req = &"guard"},
	&"charge": {name = "대시 충전", icon = &"speed", max = 1, cost = 120, fx = {dash = 1}, text = "대시를 1번 더 모아 둠", at = Vector2i(-4, -1), req = &"regen", excl = &"bark"},
	&"bark": {name = "두꺼운 나무껍질", icon = &"guard", max = 1, cost = 120, fx = {hp = 30.0, taken = 0.9}, text = "최대 체력 +30, 받는 피해 -10%", at = Vector2i(-4, 1), req = &"regen", excl = &"charge"},
	&"wisdom": {name = "깨달음", icon = &"orb", max = 5, cost = 15, fx = {xp = 0.08}, text = "얻는 경험치 +8%", at = Vector2i(1, 0), req = &"seed"},
	&"pull": {name = "끌어당김", icon = &"magnet", max = 3, cost = 10, fx = {magnet = 1.0}, text = "빛 구슬을 더 멀리서 당김", at = Vector2i(2, 0), req = &"wisdom"},
	&"stride": {name = "발걸음", icon = &"speed", max = 3, cost = 15, fx = {speed = 0.04}, text = "이동 속도 +4%", at = Vector2i(3, 0), req = &"pull"},
	&"reroll": {name = "다시 뽑기", icon = &"count", max = 5, cost = 20, fx = {reroll = 1}, text = "레벨업·유물 카드 다시 뽑기 +1번(R)", at = Vector2i(4, -1), req = &"stride"},
	&"banish": {name = "빼기", icon = &"blight", max = 5, cost = 20, fx = {banish = 1}, text = "카드 하나를 이번 판에서 빼기 +1번", at = Vector2i(4, 1), req = &"stride"},
	&"roots": {name = "섬의 뿌리", icon = &"island", max = 3, cost = 15, fx = {island = 3}, text = "섬 체력 +3", at = Vector2i(0, 1), req = &"seed"},
	&"heirloom": {name = "물려받은 유물", icon = &"relic", max = 1, cost = 100, fx = {offer = 1}, text = "판을 시작할 때 유물 하나를 고름", at = Vector2i(0, 2), req = &"roots"},
	&"dread_root": {name = "두려움의 뿌리", icon = &"fear", max = 3, cost = 30, fx = {fear = 0.15}, text = "얻는 공포 +15%", at = Vector2i(-1, 3), req = &"heirloom", excl = &"siege_root"},
	&"siege_root": {name = "허무는 뿌리", icon = &"build", max = 3, cost = 30, fx = {siege = 0.25}, text = "정착지에 주는 피해 +25%", at = Vector2i(1, 3), req = &"heirloom", excl = &"dread_root"},
}
const SCORE_PER := 250
const WIN_BONUS := 20


## 앞 노드를 찍었으면 찍을 수 있다
static func is_open(id: StringName, levels: Dictionary) -> bool:
	var req: StringName = UPGRADES[id].get("req", &"")
	return req == &"" or int(levels.get(req, 0)) > 0


## 이 노드에 쓴 기억 모두(짝 노드로 바꿀 때 돌려준다)
static func spent(id: StringName, lv: int) -> int:
	var n := 0
	for l in mini(lv, UPGRADES[id].max):
		n += cost(id, l)
	return n


## 다음 레벨 값(최대면 0)
static func cost(id: StringName, lv: int) -> int:
	var u: Dictionary = UPGRADES[id]
	return 0 if lv >= u.max else u.cost * (lv + 1)


## 레벨들을 합친 fx. cd·taken은 곱하고 나머지는 더한다.
static func fx_for(levels: Dictionary) -> Dictionary:
	var out := {}
	for id: StringName in levels:
		if not UPGRADES.has(id):
			continue
		var lv: int = mini(levels[id], UPGRADES[id].max)
		var fx: Dictionary = UPGRADES[id].fx
		for k: String in fx:
			if k in ["cd", "taken"]:
				out[k] = out.get(k, 1.0) * pow(fx[k], lv)
			else:
				out[k] = out.get(k, 0) + fx[k] * lv
	return out


## 한 판에서 받는 기억. 연습 섬은 절반.
static func earned(score: int, won: bool, practice: bool) -> int:
	var n := score / SCORE_PER + (WIN_BONUS if won else 0)
	return n / 2 if practice else n


## 해금: 처음엔 잠긴 권능·유물. 판마다 쌓이는 기록(Game.stat)이 need에 닿으면 열린다.
## legacy: 예전 기록. 1 이상이면 이미 연 것으로 친다.
const UNLOCKS := {
	&"owl_hunt": {stat = &"runs", need = 3, text = "3판 하기"},
	&"meteor": {stat = &"boss", need = 1, text = "보스 1번 쓰러뜨리기"},
	&"sunburst": {stat = &"elites", need = 10, text = "엘리트 모두 10마리 잡기"},
	&"tide_crash": {stat = &"best_time", need = 600, text = "한 판에 10분 버티기"},
	&"sky_pillar": {stat = &"wins", need = 1, text = "1번 이기기"},
	&"ash_cloud": {stat = &"fear_wins", need = 1, text = "공포 3단계로 1번 이기기"},
	&"twin_totem": {stat = &"fused", need = 3, text = "합성 모두 3번", legacy = &"evolved"},
	&"prism": {stat = &"fused", need = 1, text = "합성 1번"},
	&"spirit_drum": {stat = &"kills", need = 5000, text = "침략자 모두 5000 쓰러뜨리기"},
}
## best_time은 가장 긴 판(초), 나머지는 모두 더한 값
const STAT_MAX: Array[StringName] = [&"best_time"]


## 한 판이 기록에 더하는 값
static func run_stats(sim: Sim) -> Dictionary:
	var won := sim.won()
	return {
		runs = 1, wins = 1 if won else 0, fear_wins = 1 if &"fear" in [sim.result, sim.endless_won] else 0,
		boss = sim.boss_kills, elites = sim.elite_kills, kills = sim.kills,
		fused = sim.fused, best_time = int(sim.t),
	}


static func locked(stats: Dictionary) -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in UNLOCKS:
		var u: Dictionary = UNLOCKS[id]
		if int(stats.get(u.stat, 0)) < u.need and int(stats.get(u.get("legacy", &""), 0)) <= 0:
			out.append(id)
	return out
