class_name Autopilot
extends RefCounted
## 봇의 발. 적·탄·내려찍기를 피하고, 병이 닿는 거리를 지키고, 안전하면 정수를 줍는다.
## 밸런스 봇(tools/bot.gd)과 화면의 자동 플레이(F9)가 함께 쓴다.

static func input(sim: Sim) -> Dictionary:
	var p: Vector2 = sim.player.pos
	var v := Vector2.ZERO
	var danger := false
	var close := 9999.0
	for e in sim.enemies:
		if e.hp <= 0.0:
			continue
		var gap: Vector2 = p - e.pos
		var d: float = max(gap.length() - e.r, 1.0)
		close = min(close, d)
		var keep: float = 420.0 if e.boss else 300.0
		if d < keep:
			v += gap.normalized() * (keep - d) / keep * (5.0 if e.boss else 3.0)
		if e.kind == "boar" and e.st != "" and d < 520.0:
			# 돌진 길에서 옆으로 비킨다.
			var side: Vector2 = e.dir.orthogonal()
			v += side * (1.0 if side.dot(gap) >= 0.0 else -1.0) * 4.0
			danger = danger or (e.st == "charge" and d < 200.0)
	for h in sim.hazards:
		var gap: Vector2 = p - h.pos
		if gap.length() < h.r + 60.0:
			v += (gap.normalized() if gap.length() > 1.0 else Vector2.RIGHT) * 8.0
			danger = danger or (h.t < 0.45 and gap.length() < h.r + 10.0)
	for s in sim.shots:
		var gap: Vector2 = p - s.pos
		var along: float = gap.dot(s.vel.normalized())
		var off: float = absf(gap.dot(s.vel.normalized().orthogonal()))
		if along > 0.0 and along < 260.0 and off < 60.0:
			var side: Vector2 = s.vel.normalized().orthogonal()
			v += side * (1.0 if side.dot(gap) >= 0.0 else -1.0) * 3.0
			danger = danger or along < 70.0
	var center: Vector2 = Sim.ARENA / 2.0 - p
	v += center / 800.0 * (3.0 if absf(center.x) > 620.0 or absf(center.y) > 290.0 else 0.6)
	if v.length() < 1.5:
		var goal = null
		if close > 560.0 and not sim.enemies.is_empty():
			goal = sim.enemies[0].pos
		elif not sim.orbs.is_empty():
			goal = sim.orbs[0].pos
		if goal != null:
			v += (goal - p).normalized() * 1.5
	var mv := v.limit_length(1.0)
	return {"move": mv, "dash": (danger or close < 40.0) and mv != Vector2.ZERO}
