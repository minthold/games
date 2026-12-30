class_name Meta
extends RefCounted
## 판과 판 사이에 남는 것: 최고 점수와 시작 병 해금. 능력치는 올리지 않는다.

const PATH := "user://bottle_meta.json"
## 시작 병 해금 조건.
const UNLOCKS := {
	"vial": "묘지에 닿기",
	"jug": "성에 닿기",
	"twin": "한 번 던져 8마리 이상 잡기",
	"skull": "숲을 끝까지 지나기",
}

var best := 0
var runs := 0
var wins := 0
var unlocked: Array = ["round"]
## 도감: 한 번이라도 손에 넣었거나 쓰러뜨린 것의 id.
var seen: Array = []

static func load_from(path: String = PATH) -> Meta:
	var m := Meta.new()
	if FileAccess.file_exists(path):
		var data = JSON.parse_string(FileAccess.get_file_as_string(path))
		if data is Dictionary:
			m.best = int(data.get("best", 0))
			m.runs = int(data.get("runs", 0))
			m.wins = int(data.get("wins", 0))
			for id in data.get("unlocked", []):
				if Content.FLASKS.has(id) and not m.unlocked.has(id):
					m.unlocked.append(id)
			for id in data.get("seen", []):
				m.seen.append(str(id))
	return m

func save(path: String = PATH) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"best": best, "runs": runs, "wins": wins, "unlocked": unlocked, "seen": seen}))

## 이 판에서 손에 넣었거나 쓰러뜨린 것의 도감 id.
static func found(sim: Sim) -> Array:
	var out: Array = sim.owned_pieces().map(func(id): return Pieces.base(id)) + sim.relics + sim.slain.keys()
	for b in 2:
		out.append("f_" + sim.hands[b].type)
	return out

## 끝난 판을 기록하고, 이번에 새로 열린 병 목록을 돌려준다.
func record(sim: Sim) -> Array:
	runs += 1
	wins += int(sim.state == "won")
	best = max(best, sim.score())
	for id in found(sim):
		if not seen.has(id):
			seen.append(id)
	var fresh: Array = []
	var earned := {
		"vial": sim.zone >= 1 or sim.state == "won",
		"jug": sim.zone >= 2 or sim.state == "won",
		"twin": sim.best_chain >= 8,
		"skull": sim.state == "won",
	}
	for id in earned:
		if earned[id] and not unlocked.has(id):
			unlocked.append(id)
			fresh.append(id)
	return fresh
