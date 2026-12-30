class_name Content
extends RefCounted
## 병 모양·유물·적·우두머리·구역 데이터.

## 병 모양. slots = 처음 칸 수, mana = 마나 통, regen = 초당 회복, cd = 던지는 최소 간격.
const FLASKS := {
	"round": {"name": "둥근 병", "slots": 4, "mana": 100.0, "regen": 20.0, "cd": 0.6, "desc": "고르게 무난하다"},
	"vial": {"name": "약병", "slots": 3, "mana": 60.0, "regen": 32.0, "cd": 0.3, "desc": "작지만 아주 자주 던진다"},
	"jug": {"name": "항아리", "slots": 6, "mana": 170.0, "regen": 14.0, "cd": 1.0, "desc": "크고 느리다. 터지는 범위 +25%"},
	"twin": {"name": "쌍둥이 병", "slots": 4, "mana": 90.0, "regen": 18.0, "cd": 0.7, "desc": "다른 적에게 하나를 더 던진다"},
	"long": {"name": "목 긴 병", "slots": 5, "mana": 100.0, "regen": 18.0, "cd": 0.7, "desc": "멀리 던지고, 가장 먼 적부터 노린다"},
	"gourd": {"name": "호리병", "slots": 5, "mana": 110.0, "regen": 16.0, "cd": 0.8, "desc": "첫 칸 조각은 마나가 들지 않는다"},
	"skull": {"name": "해골 병", "slots": 4, "mana": 80.0, "regen": 12.0, "cd": 0.45, "desc": "이 병으로 적을 죽일 때마다 마나 +8"},
	"crystal": {"name": "수정 병", "slots": 5, "mana": 120.0, "regen": 18.0, "cd": 0.7, "desc": "마개 오른쪽은 마나가 절반만 든다"},
}
const FLASK_PRICE := 45
const EXTRA_SLOTS := 2

## 유물(버릇). 한 판 동안 계속 적용된다.
const RELICS := {
	"ember_heart": {"name": "불씨 심장", "desc": "타고 있는 적이 받는 피해 +40%"},
	"cold_hands": {"name": "찬 손", "desc": "얼어붙는 시간 +1.5초"},
	"conductor": {"name": "구리 반지", "desc": "번개가 2마리 더 튄다"},
	"sticky": {"name": "꿀단지", "desc": "끈끈이에 걸린 적이 3초간 받는 피해 +30%"},
	"rot": {"name": "썩은 뿌리", "desc": "독이 2배 빨리 퍼지고 쌓인다"},
	"thrift": {"name": "알뜰 국자", "desc": "모든 병의 마나 회복 +20%"},
	"big_pockets": {"name": "깊은 주머니", "desc": "모든 병의 마나 통 +40"},
	"quick_hands": {"name": "빠른 손", "desc": "던지는 간격 -25%"},
	"glass_cannon": {"name": "금 간 유리", "desc": "모든 피해 +35%, 최대 체력 -2"},
	"vampire": {"name": "박쥐 송곳니", "desc": "적 12마리를 죽일 때마다 체력 +1"},
	"magnet": {"name": "자석 빗자루", "desc": "정수를 멀리서 끌어오고 25% 더 얻는다"},
	"dash_bomb": {"name": "미끄러운 장화", "desc": "대시가 끝난 자리에서 왼손 병이 공짜로 터진다"},
	"chain_mana": {"name": "연쇄의 맛", "desc": "한 번 던져 3마리 넘게 죽이면 그 병 마나가 가득 찬다"},
	"elite_hunter": {"name": "사냥꾼 표식", "desc": "정예와 우두머리에게 피해 +50%"},
	"thorn_skin": {"name": "가시 망토", "desc": "내가 맞으면 주변 적이 크게 다치고 밀려난다"},
	"merchant": {"name": "단골 도장", "desc": "상인 값 20% 할인"},
	"overflow": {"name": "넘치는 잔", "desc": "마나가 가득 찬 채로 던진 병은 피해 +50%"},
	"encore": {"name": "앙코르", "desc": "병마다 다섯 번째 던질 때 공짜로 한 번 더 던진다"},
}
const RELIC_PRICE := 40

## 적. cost = 무리 예산에서 차지하는 값이자 떨어뜨리는 정수.
const KINDS := {
	"shroom": {"name": "버섯", "hp": 14.0, "speed": 125.0, "r": 18.0, "dmg": 1, "cost": 1.0, "group": 4},
	"bat": {"name": "박쥐", "hp": 8.0, "speed": 215.0, "r": 13.0, "dmg": 1, "cost": 1.0, "group": 5},
	"toad": {"name": "두꺼비", "hp": 80.0, "speed": 70.0, "r": 38.0, "dmg": 2, "cost": 4.0, "group": 1},
	"shaman": {"name": "주술사", "hp": 26.0, "speed": 80.0, "r": 22.0, "dmg": 1, "cost": 3.0, "group": 1},
	"spore": {"name": "포자 주머니", "hp": 34.0, "speed": 95.0, "r": 26.0, "dmg": 1, "cost": 3.0, "group": 2},
	"beetle": {"name": "철갑 딱정벌레", "hp": 55.0, "speed": 105.0, "r": 26.0, "dmg": 1, "cost": 4.0, "group": 2, "armor": 6.0},
	"boar": {"name": "멧돼지", "hp": 60.0, "speed": 90.0, "r": 28.0, "dmg": 2, "cost": 5.0, "group": 1},
	"mender": {"name": "약초꾼", "hp": 30.0, "speed": 85.0, "r": 20.0, "dmg": 1, "cost": 4.0, "group": 1},
}

## 우두머리. moves를 차례로 되풀이한다.
const BOSSES := {
	"toadking": {"name": "두꺼비 왕", "hp": 2000.0, "speed": 55.0, "r": 64.0, "dmg": 2, "gap": 2.6,
		"moves": ["slam", "summon", "slam", "ring"], "summon": "shroom", "summon_n": 4, "ring_n": 10},
	"elder": {"name": "묘지기 장로", "hp": 2200.0, "speed": 95.0, "r": 46.0, "dmg": 1, "gap": 2.2, "kite": true,
		"moves": ["fan", "ring", "summon", "fan", "triple"], "summon": "bat", "summon_n": 5, "ring_n": 14},
	"mother": {"name": "늪의 어미", "hp": 3800.0, "speed": 70.0, "r": 76.0, "dmg": 2, "gap": 2.0,
		"moves": ["triple", "ring", "summon", "slam", "fan", "ring"], "summon": "spore", "summon_n": 3, "ring_n": 18},
}

## 구역. kinds = 나오는 적과 가중치.
const ZONES := [
	{"name": "늪", "boss": "toadking", "kinds": {"shroom": 5, "bat": 2, "toad": 2, "shaman": 2}},
	{"name": "묘지", "boss": "elder", "kinds": {"shroom": 3, "bat": 3, "spore": 3, "beetle": 2, "shaman": 2, "mender": 1}},
	{"name": "성", "boss": "mother", "kinds": {"bat": 3, "toad": 2, "spore": 2, "beetle": 3, "boar": 3, "shaman": 2, "mender": 2}},
]

const DOORS := {
	"fight": "싸움",
	"elite": "정예",
	"shop": "상인",
	"rest": "샘",
	"boss": "우두머리",
}
const REWARDS := {
	"piece": "조각 고르기",
	"relic": "유물 고르기",
	"flask": "병 고르기",
	"gold": "정수 주머니",
	"": "",
}
