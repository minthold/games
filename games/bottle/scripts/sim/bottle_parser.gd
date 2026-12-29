class_name BottleParser
extends RefCounted
## 칸 줄(조각 id 배열, 빈 칸은 "") → 던지기 계획. 순수 함수.
##
## 계획 = {
##   payloads: [{ing, mods: [id...]}],   왼쪽부터 같은 자리에서 차례로 터진다
##   trigger: null | {kind, plan},       마개가 묶은 오른쪽 전부
##   dead: [칸 번호...],                  아무 일도 하지 않는 조각
##   cooldown: 다시 던지기 시간 배수,
## }

static func parse(slots: Array) -> Dictionary:
	return _parse(slots, 0)

static func _parse(slots: Array, start: int) -> Dictionary:
	var payloads: Array = []
	var dead: Array = []
	var pending: Array = []
	var trigger = null
	var cooldown := 1.0
	var i := start
	while i < slots.size():
		var id: String = slots[i]
		if id == "":
			i += 1
			continue
		match Pieces.kind(id):
			Pieces.MOD:
				pending.append(i)
			Pieces.ING:
				var mods: Array = []
				for m in pending:
					mods.append(slots[m])
				pending = []
				payloads.append({"ing": id, "mods": mods})
				cooldown *= pow(1.5, mods.count("strong"))
			Pieces.CAP:
				dead.append_array(pending)
				pending = []
				if payloads.is_empty():
					dead.append(i)
				else:
					var sub := _parse(slots, i + 1)
					dead.append_array(sub.dead)
					if sub.payloads.is_empty():
						dead.append(i)
					else:
						trigger = {"kind": id, "plan": sub}
						cooldown *= sub.cooldown
					break
		i += 1
	dead.append_array(pending)
	dead.sort()
	return {"payloads": payloads, "trigger": trigger, "dead": dead, "cooldown": cooldown}

static func describe(plan: Dictionary) -> String:
	if plan.payloads.is_empty():
		return "빈 병"
	var parts: Array = []
	for p in plan.payloads:
		var words: Array = []
		for m in p.mods:
			words.append(Pieces.DATA[m].name)
		words.append(Pieces.DATA[p.ing].name)
		parts.append(" ".join(words))
	var text := ", 이어서 ".join(parts)
	if plan.trigger != null:
		text += "  %s  %s" % [Pieces.DATA[plan.trigger.kind].name, describe(plan.trigger.plan)]
	return text
