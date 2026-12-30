class_name BottleParser
extends RefCounted
## 칸 줄(조각 id 배열, 빈 칸은 "") → 던지기 계획. 순수 함수.
##
## 계획 = {
##   payloads: [{ing, power, mods: [이름...]}],   왼쪽부터 같은 자리에서 차례로 터진다
##   trigger: null | {kind, plan},       마개가 묶은 오른쪽 전부
##   dead: [칸 번호...],                  아무 일도 하지 않는 조각
##   mana: 한 번 던지는 데 드는 마나(아무 일도 안 하는 조각은 0),
## }

static func parse(slots: Array) -> Dictionary:
	return _parse(slots, 0)

static func _parse(slots: Array, start: int) -> Dictionary:
	var payloads: Array = []
	var dead: Array = []
	var pending: Array = []
	var trigger = null
	var mana := 0
	var sub_mana := 0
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
					mods.append(Pieces.base(slots[m]))
					mana += Pieces.mana(slots[m])
				mana += Pieces.mana(id)
				pending = []
				payloads.append({"ing": Pieces.base(id), "power": Pieces.power(id), "mods": mods})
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
						trigger = {"kind": Pieces.base(id), "plan": sub}
						sub_mana = sub.mana + Pieces.mana(id)
						mana += sub_mana
					break
		i += 1
	dead.append_array(pending)
	dead.sort()
	# 첫 칸 조각이 쓰이고 있으면 그 마나(호리병이 깎아 준다).
	var first := 0
	if start == 0 and not slots.is_empty() and slots[0] != "" and not dead.has(0):
		first = max(0, Pieces.mana(slots[0]))
	return {"payloads": payloads, "trigger": trigger, "dead": dead, "mana": max(mana, 1), "sub_mana": sub_mana, "first_mana": first}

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
