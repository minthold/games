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
	"glue": {"kind": ING, "mana": 10, "name": "끈끈이", "desc": "넓은 범위의 적을 한데 끌어모음", "color": "#9ADB4B", "dmg": 2.0, "radius": 190.0},
	"split": {"kind": MOD, "mana": 14, "name": "셋으로", "desc": "오른쪽 재료가 세 갈래로 나감", "color": "#EBDFC2"},
	"big": {"kind": MOD, "mana": 8, "name": "크게", "desc": "오른쪽 재료의 범위 2배, 피해 조금 줄어듦", "color": "#EBDFC2"},
	"strong": {"kind": MOD, "mana": 12, "name": "진하게", "desc": "오른쪽 재료의 피해 2배. 마나가 많이 듦", "color": "#EBDFC2"},
	"bounce": {"kind": MOD, "mana": 10, "name": "튕김", "desc": "오른쪽 재료가 가까운 적에게 튀어 한 번 더 터짐", "color": "#EBDFC2"},
	"homing": {"kind": MOD, "mana": 4, "name": "따라감", "desc": "오른쪽 재료가 가까운 적 자리로 휘어 떨어짐", "color": "#EBDFC2"},
	"twice": {"kind": MOD, "mana": 14, "name": "연달아", "desc": "오른쪽 재료가 같은 자리에서 한 번 더 터짐", "color": "#EBDFC2"},
	"long": {"kind": MOD, "mana": 4, "name": "오래", "desc": "오른쪽 재료의 불·서리·끌림 시간 2배", "color": "#EBDFC2"},
	"self": {"kind": MOD, "mana": 2, "name": "내 발밑", "desc": "오른쪽 재료가 내 자리에서 터짐. 나는 안 맞음", "color": "#EBDFC2"},
	"line": {"kind": MOD, "mana": 14, "name": "한 줄로", "desc": "오른쪽 재료가 던진 방향으로 세 번 이어 터짐", "color": "#EBDFC2"},
	"quick": {"kind": MOD, "mana": -6, "name": "묽게", "desc": "오른쪽 재료의 피해가 줄고 마나를 돌려받음", "color": "#EBDFC2"},
	"opener": {"kind": MOD, "mana": 6, "name": "첫맛", "desc": "오른쪽 재료가 멀쩡한 적에게 피해 2배", "color": "#EBDFC2"},
	"knock": {"kind": MOD, "mana": 4, "name": "밀치기", "desc": "오른쪽 재료가 적을 바깥으로 밀어냄", "color": "#EBDFC2"},
	"on_burst": {"kind": CAP, "mana": 8, "name": "터지면→", "desc": "왼쪽이 터진 자리에서 오른쪽 전부가 터짐", "color": "#A45CE0"},
	"on_kill": {"kind": CAP, "mana": 8, "name": "죽으면→", "desc": "왼쪽으로 적이 죽은 자리마다 오른쪽 전부가 터짐", "color": "#A45CE0"},
}

static func kind(id: String) -> int:
	return DATA[id].kind
