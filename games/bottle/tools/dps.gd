extends SceneTree
## 고정된 적 무리에 병 하나를 20초 던져 초당 피해를 잰다(빌드끼리 비교용).
## godot --headless -s tools/dps.gd

const SECS := 20.0
const BUILDS := [
	["불", ["fire", "", "", ""], 20.0],
	["불 Ⅱ", ["fire+", "", "", ""], 20.0],
	["불 Ⅲ", ["fire++", "", "", ""], 20.0],
	["불, 회복 28", ["fire", "", "", ""], 28.0],
	["셋으로 불", ["split", "fire", "", ""], 20.0],
	["진하게 불", ["strong", "fire", "", ""], 20.0],
	["크게 불", ["big", "fire", "", ""], 20.0],
	["연달아 불", ["twice", "fire", "", ""], 20.0],
	["한 줄로 불", ["line", "fire", "", ""], 20.0],
	["묽게 불", ["quick", "fire", "", ""], 20.0],
	["셋으로Ⅱ 불Ⅱ", ["split+", "fire+", "", ""], 20.0],
	["불 불", ["fire", "fire", "", ""], 20.0],
	["불 터지면 번개", ["fire", "on_burst", "bolt", ""], 20.0],
	["셋으로 불 터지면 번개", ["split", "fire", "on_burst", "bolt"], 20.0],
	["번개", ["bolt", "", "", ""], 20.0],
	["서리", ["frost", "", "", ""], 20.0],
	["진하게 서리", ["strong", "frost", "", ""], 20.0],
	["6칸: 셋으로 진하게 불 터지면 연달아 번개", ["split", "strong", "fire", "on_burst", "twice", "bolt"], 20.0],
	["6칸, 회복 32", ["split", "strong", "fire", "on_burst", "twice", "bolt"], 32.0],
]

func _init() -> void:
	print("%-40s %5s %7s %9s %9s" % ["병", "마나", "던진 수", "뭉친 무리", "흩어진 무리"])
	for b in BUILDS:
		var out: Array = []
		var throws := 0
		var cost := 0
		for layout in ["tight", "wide"]:
			var sim := Sim.new(3)
			sim.bottles = [b[1].duplicate(), ["", "", "", ""]]
			sim.regen = [b[2], b[2]]
			sim._reparse()
			sim.state = "fight"
			sim.stage = Sim.STAGES.size() - 1
			sim.player.pos = Vector2(300, 400)
			var spots: Array = []
			for i in 8:
				var a: float = TAU * i / 8.0
				spots.append(Vector2(700, 400) + Vector2(cos(a), sin(a)) * (45.0 if layout == "tight" else 190.0))
			for s in spots:
				sim._spawn("shroom", s)
			for e in sim.enemies:
				e.spawn_t = 0.0
				e.hp = 1000000.0
				e.max_hp = 1000000.0
			throws = 0
			for t in int(SECS / Sim.TICK):
				sim.player.pos = Vector2(300, 400)
				sim.player.inv = 1.0
				for i in sim.enemies.size():
					sim.enemies[i].pos = spots[i]
					sim.enemies[i].pull_t = 0.0
				sim.step({})
				for f in sim.fx:
					if f.t == "throw":
						throws += 1
				sim.fx.clear()
			var dealt := 0.0
			for e in sim.enemies:
				dealt += e.max_hp - e.hp
			out.append(dealt / SECS)
			cost = sim.plans[0].mana
		print("%-40s %5d %7d %9.0f %9.0f" % [b[0], cost, throws, out[0], out[1]])
	quit()
