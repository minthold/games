class_name Pieces
extends RefCounted
## 병에 꽂는 조각 데이터. 재료(ING)·손질(MOD)·마개(CAP).

const ING := 0
const MOD := 1
const CAP := 2

const DATA := {
	"fire": {"kind": ING, "mana": 12, "name": "불씨풀", "desc": "터진 자리의 적이 3초간 탄다", "color": "#E8703A", "dmg": 12.0, "radius": 85.0},
	"frost": {"kind": ING, "mana": 10, "name": "서리이끼", "desc": "느려짐. 두 번 맞으면 2초 얼어붙음", "color": "#7FC8E8", "dmg": 6.0, "radius": 95.0},
	"bolt": {"kind": ING, "mana": 14, "name": "번개꽃", "desc": "가까운 적 3마리로 튄다. 언 적은 깨지며 피해 2배", "color": "#F2D94B", "dmg": 10.0, "radius": 60.0},
	"glue": {"kind": ING, "mana": 10, "name": "끈끈이", "desc": "넓은 범위의 적을 한데 끌어모음", "color": "#D9628F", "dmg": 2.0, "radius": 190.0},
	"poison": {"kind": ING, "mana": 10, "name": "독버섯", "desc": "4초간 독. 겹칠수록 세지고, 독으로 죽으면 옆으로 번짐", "color": "#8E6BBF", "dmg": 3.0, "radius": 100.0},
	"thorn": {"kind": ING, "mana": 14, "name": "가시덩굴", "desc": "좁은 자리에 아주 큰 피해. 갑옷을 뚫음", "color": "#C9A26B", "dmg": 34.0, "radius": 48.0},
	"split": {"kind": MOD, "mana": 6, "name": "셋으로", "desc": "오른쪽 재료가 세 갈래로 나감", "color": "#EBDFC2"},
	"big": {"kind": MOD, "mana": 4, "name": "크게", "desc": "오른쪽 재료의 범위 2배, 피해 조금 줄어듦", "color": "#EBDFC2"},
	"strong": {"kind": MOD, "mana": 6, "name": "진하게", "desc": "오른쪽 재료의 피해 2배. 마나가 많이 듦", "color": "#EBDFC2"},
	"bounce": {"kind": MOD, "mana": 5, "name": "튕김", "desc": "오른쪽 재료가 가까운 적에게 튀어 한 번 더 터짐", "color": "#EBDFC2"},
	"homing": {"kind": MOD, "mana": 2, "name": "따라감", "desc": "오른쪽 재료가 가까운 적 자리로 휘어 떨어짐", "color": "#EBDFC2"},
	"twice": {"kind": MOD, "mana": 6, "name": "연달아", "desc": "오른쪽 재료가 같은 자리에서 한 번 더 터짐", "color": "#EBDFC2"},
	"long": {"kind": MOD, "mana": 2, "name": "오래", "desc": "오른쪽 재료의 불·서리·끌림 시간 2배", "color": "#EBDFC2"},
	"self": {"kind": MOD, "mana": 1, "name": "내 발밑", "desc": "오른쪽 재료가 내 자리에서 터짐. 나는 안 맞음", "color": "#EBDFC2"},
	"line": {"kind": MOD, "mana": 6, "name": "한 줄로", "desc": "오른쪽 재료가 던진 방향으로 세 번 이어 터짐", "color": "#EBDFC2"},
	"quick": {"kind": MOD, "mana": -4, "name": "묽게", "desc": "오른쪽 재료의 피해가 줄고 마나를 돌려받음", "color": "#EBDFC2"},
	"opener": {"kind": MOD, "mana": 3, "name": "첫맛", "desc": "오른쪽 재료가 멀쩡한 적에게 피해 2배", "color": "#EBDFC2"},
	"knock": {"kind": MOD, "mana": 2, "name": "밀치기", "desc": "오른쪽 재료가 적을 바깥으로 밀어냄", "color": "#EBDFC2"},
	"on_burst": {"kind": CAP, "mana": 4, "name": "터지면→", "desc": "왼쪽이 터진 자리에서 오른쪽 전부가 터짐", "color": "#A45CE0"},
	"on_kill": {"kind": CAP, "mana": 4, "name": "죽으면→", "desc": "왼쪽으로 적이 죽은 자리마다 오른쪽 전부가 터짐", "color": "#A45CE0"},
	"delay": {"kind": CAP, "mana": 2, "name": "2초 뒤→", "desc": "왼쪽이 터진 자리에서 2초 뒤 오른쪽 전부가 1.8배로 터짐", "color": "#A45CE0"},
}

const MAX_LEVEL := 3
const PRICE := {ING: 18, MOD: 14, CAP: 22}

## 조각 id = 이름 + 단계만큼의 "+" ("fire", "fire+", "fire++").
static func base(id: String) -> String:
	return id.rstrip("+")

static func level(id: String) -> int:
	return id.length() - base(id).length() + 1

static func with_level(id: String, lvl: int) -> String:
	return base(id) + "+".repeat(lvl - 1)

static func info(id: String) -> Dictionary:
	return DATA[base(id)]

static func kind(id: String) -> int:
	return info(id).kind

static func label(id: String) -> String:
	return info(id).name + ["", " Ⅱ", " Ⅲ"][level(id) - 1]

## 재료는 단계가 오르면 세지고, 손질·마개는 단계가 오르면 마나가 덜 든다.
static func mana(id: String) -> int:
	var m: int = info(id).mana
	var lvl := level(id)
	if kind(id) == ING:
		return m
	if m < 0:
		return m * lvl
	return int(round(m * [1.0, 0.65, 0.4][lvl - 1]))

static func power(id: String) -> float:
	return [1.0, 1.6, 2.4][level(id) - 1]

static func level_text(id: String) -> String:
	if level(id) == 1:
		return ""
	if kind(id) == ING:
		return "피해 %.1f배" % power(id)
	return "마나 %d" % mana(id)

static func price(id: String) -> int:
	return PRICE[kind(id)]
