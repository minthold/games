class_name Meta
extends RefCounted
## 영구 성장(로그라이트): 판이 끝나면 「기억」을 받아 강화를 산다. 레벨마다 fx를 한 번씩 더한다.
## fx 키는 Sim._apply_fx와 같고, 더해 reroll(레벨업 다시 뽑기) · dash(대시 충전) · offer(시작 유물 선택)

const UPGRADES := {
	&"vigor": {name = "튼튼한 몸", icon = &"heart", max = 5, cost = 15, fx = {hp = 10.0}, text = "최대 체력 +10"},
	&"might": {name = "힘", icon = &"dmg", max = 5, cost = 20, fx = {dmg = 0.05}, text = "모든 권능 피해 +5%"},
	&"swift": {name = "재빠름", icon = &"cd", max = 5, cost = 20, fx = {cd = 0.97}, text = "권능 재사용 시간 -3%"},
	&"stride": {name = "발걸음", icon = &"speed", max = 3, cost = 15, fx = {speed = 0.04}, text = "이동 속도 +4%"},
	&"guard": {name = "껍질", icon = &"guard", max = 3, cost = 20, fx = {taken = 0.95}, text = "받는 피해 -5%"},
	&"regen": {name = "샘물", icon = &"regen", max = 3, cost = 15, fx = {regen = 0.3}, text = "초당 체력 회복 +0.3"},
	&"wisdom": {name = "깨달음", icon = &"orb", max = 5, cost = 15, fx = {xp = 0.08}, text = "얻는 경험치 +8%"},
	&"pull": {name = "끌어당김", icon = &"magnet", max = 3, cost = 10, fx = {magnet = 1.0}, text = "빛 구슬을 더 멀리서 당김"},
	&"roots": {name = "섬의 뿌리", icon = &"island", max = 3, cost = 15, fx = {island = 3}, text = "섬 체력 +3"},
	&"reroll": {name = "다시 뽑기", icon = &"count", max = 3, cost = 25, fx = {reroll = 1}, text = "레벨업 카드 다시 뽑기 +1번(R)"},
	&"charge": {name = "대시 충전", icon = &"pierce", max = 1, cost = 120, fx = {dash = 1}, text = "대시를 1번 더 모아 둠"},
	&"heirloom": {name = "물려받은 유물", icon = &"relic", max = 1, cost = 100, fx = {offer = 1}, text = "판을 시작할 때 유물 하나를 고름"},
}
const ORDER: Array[StringName] = [
	&"vigor", &"might", &"swift", &"stride", &"guard", &"regen",
	&"wisdom", &"pull", &"roots", &"reroll", &"charge", &"heirloom",
]
const SCORE_PER := 250
const WIN_BONUS := 20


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
