class_name Art
extends RefCounted
## 그림 모음. tools/art_src/slice.py가 만든 조각 그림을 이름으로 꺼낸다.

const TEX := {
	"witch": preload("res://assets/art/witch.png"),
	"shroom": preload("res://assets/art/shroom.png"),
	"bat": preload("res://assets/art/bat.png"),
	"toad": preload("res://assets/art/toad.png"),
	"shaman": preload("res://assets/art/shaman.png"),
	"spore": preload("res://assets/art/spore.png"),
	"beetle": preload("res://assets/art/beetle.png"),
	"boar": preload("res://assets/art/boar.png"),
	"mender": preload("res://assets/art/mender.png"),
	"toadking": preload("res://assets/art/toadking.png"),
	"elder": preload("res://assets/art/elder.png"),
	"mother": preload("res://assets/art/mother.png"),
	"fire": preload("res://assets/art/fire.png"),
	"frost": preload("res://assets/art/frost.png"),
	"bolt": preload("res://assets/art/bolt.png"),
	"glue": preload("res://assets/art/goo.png"),
	"poison": preload("res://assets/art/poison.png"),
	"thorn": preload("res://assets/art/thorn.png"),
	"heart": preload("res://assets/art/heart.png"),
	"essence": preload("res://assets/art/essence.png"),
	"relic": preload("res://assets/art/relic.png"),
	"tag": preload("res://assets/art/tag.png"),
	"cork": preload("res://assets/art/cork.png"),
	"sack": preload("res://assets/art/sack.png"),
	"f_round": preload("res://assets/art/f_round.png"),
	"f_vial": preload("res://assets/art/f_vial.png"),
	"f_jug": preload("res://assets/art/f_jug.png"),
	"f_twin": preload("res://assets/art/f_twin.png"),
	"f_long": preload("res://assets/art/f_long.png"),
	"f_gourd": preload("res://assets/art/f_gourd.png"),
	"f_skull": preload("res://assets/art/f_skull.png"),
	"f_crystal": preload("res://assets/art/f_crystal.png"),
	"merchant": preload("res://assets/art/merchant.png"),
	"fountain": preload("res://assets/art/fountain.png"),
	"door": preload("res://assets/art/door.png"),
	"herb": preload("res://assets/art/herb.png"),
}
const BG := [
	preload("res://assets/art/bg_swamp.jpg"),
	preload("res://assets/art/bg_grave.jpg"),
	preload("res://assets/art/bg_castle.jpg"),
]
## 적 그림의 긴 변 = 반지름 × 이 값.
const SCALE := {"bat": 4.6, "shaman": 3.6, "mender": 3.6, "elder": 4.0, "shroom": 3.4, "toadking": 3.4, "mother": 3.2, "boar": 3.4, "beetle": 3.2}

## 발이 그림 가로의 어디에 있는지(0~1). 뒤집어도 발이 제자리에 있도록 이 점을 축으로 쓴다.
const PIVOT := {"witch": 0.54, "mender": 0.61, "shaman": 0.55, "boar": 0.46, "shroom": 0.48, "elder": 0.49}

static func tex(name: String) -> Texture2D:
	return TEX[name]

## 긴 변이 size가 되도록 맞춘 크기.
static func fit(name: String, size: float) -> Vector2:
	var s: Vector2 = TEX[name].get_size()
	return s * (size / max(s.x, s.y))
