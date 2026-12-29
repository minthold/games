class_name Pieces
extends RefCounted
## 병에 꽂는 조각 데이터. 재료(ING)·손질(MOD)·마개(CAP).

const ING := 0
const MOD := 1
const CAP := 2

const DATA := {
	"fire": {"kind": ING, "name": "불씨풀", "desc": "터진 자리의 적이 3초간 탄다", "color": "#E8703A", "dmg": 12.0, "radius": 85.0},
	"frost": {"kind": ING, "name": "서리이끼", "desc": "느려짐. 두 번 맞으면 2초 얼어붙음", "color": "#7FC8E8", "dmg": 6.0, "radius": 95.0},
	"bolt": {"kind": ING, "name": "번개꽃", "desc": "가까운 적 3마리로 튄다. 언 적은 깨지며 피해 2배", "color": "#F2D94B", "dmg": 10.0, "radius": 60.0},
	"glue": {"kind": ING, "name": "끈끈이", "desc": "넓은 범위의 적을 한데 끌어모음", "color": "#9ADB4B", "dmg": 2.0, "radius": 190.0},
	"split": {"kind": MOD, "name": "셋으로", "desc": "오른쪽 재료가 세 갈래로 나감", "color": "#EBDFC2"},
	"big": {"kind": MOD, "name": "크게", "desc": "오른쪽 재료의 범위 2배, 피해 조금 줄어듦", "color": "#EBDFC2"},
	"strong": {"kind": MOD, "name": "진하게", "desc": "오른쪽 재료의 피해 2배, 다시 던지기 느려짐", "color": "#EBDFC2"},
	"bounce": {"kind": MOD, "name": "튕김", "desc": "오른쪽 재료가 가까운 적에게 튀어 한 번 더 터짐", "color": "#EBDFC2"},
	"on_burst": {"kind": CAP, "name": "터지면→", "desc": "왼쪽이 터진 자리에서 오른쪽 전부가 터짐", "color": "#A45CE0"},
	"on_kill": {"kind": CAP, "name": "죽으면→", "desc": "왼쪽으로 적이 죽은 자리마다 오른쪽 전부가 터짐", "color": "#A45CE0"},
}

static func kind(id: String) -> int:
	return DATA[id].kind
