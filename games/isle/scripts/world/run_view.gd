class_name RunView
extends Node3D
## 한 판의 3D: 섬, 침략자, 정령, 토템, 정착지, 구슬, 탄, 효과. Sim을 읽고 events를 받아 그리기만 한다.

const SPARK := Color("#BFF6FF")

var sim: Sim
var world: IslandView
var enemies: EnemyView
var _spirit: Node3D
var _spirit_core: Node3D
var _spirit_mat: ShaderMaterial
var _spirit_anim: AnimationPlayer
var _spirit_yaw := 0.0
var _settlements := {}
var _chests := {}
var _totem_mesh: ArrayMesh
var _orbs: MultiMesh
var _trail: MultiMesh
var _orbits: MultiMesh
var _projs: MultiMesh
var _zone_nodes: Array[Node3D] = []
var _settle_mat: StandardMaterial3D
var _glow_mats := {}
var _blight_dirty := false
var _time := 0.0
var fx: FxPool
var _villages := {}
const KIND_COLORS: Array[Color] = [Color("#C8443A"), Color("#8A6A44"), Color("#7A3B5E"), Color("#E0B04A"), Color("#F2C94C"), Color("#D9763A"), Color("#9AA3AD"), Color("#3E6B3A"), Color("#FF9A3A")]
const GOLD := Color("#F2C94C")
## 구슬 단계별 색(HDR로 빛남)과 크기
const ORB_COLORS: Array[Color] = [Color(0.35, 1.3, 1.6), Color(0.45, 1.8, 0.45), Color(2.0, 1.5, 0.3), Color(1.9, 0.45, 1.6)]
const ORB_SCALE: Array[float] = [1.0, 1.5, 2.1, 2.8]


func _init(sim_in: Sim) -> void:
	sim = sim_in
	var spots := PackedVector2Array()
	for v in sim.villages:
		spots.append(v.pos)
	world = IslandView.new(sim.island, spots)
	add_child(world)
	enemies = EnemyView.new(sim.enemies)
	add_child(enemies)
	_settle_mat = StandardMaterial3D.new()
	_settle_mat.vertex_color_use_as_albedo = true
	_settle_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	_settle_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	_totem_mesh = Meshes.totem()
	fx = FxPool.new()
	add_child(fx)
	_build_spirit()
	var orb_mat := StandardMaterial3D.new()
	orb_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	orb_mat.vertex_color_use_as_albedo = true
	_orbs = _multimesh(Meshes.ball(0.18, 4), orb_mat, true)
	_orbits = _multimesh(Meshes.ball(0.5, 6), orb_mat, true)
	_trail = _multimesh(Meshes.cyl(Sim.RIVER_R, Sim.RIVER_R, 0.05, 12), _glow(Color("#3D9FE0"), 0.9, 0.3))
	var bolt := CapsuleMesh.new()
	bolt.radius = 0.12
	bolt.height = 0.9
	bolt.radial_segments = 6
	bolt.rings = 1
	_projs = _multimesh(bolt, _glow(SPARK, 3.0))
	for tp in sim.totems:
		_add_totem(tp)
	for v in sim.villages:
		_add_village(v)


## 섬사람 마을: 천막 쉼터와 모닥불(Kenney 생존 키트), 섬사람은 미니 캐릭터
const VILLAGE_PARTS := [
	["survival/structure-canvas.glb", Vector3(-1.6, 0, -1.4), 3.2, 0.5],
	["survival/structure-canvas.glb", Vector3(1.7, 0, -1.2), 3.2, -0.6],
	["survival/tent-canvas.glb", Vector3(0.0, 0, 1.9), 3.0, 3.0],
	["survival/campfire-pit.glb", Vector3(0, 0, 0), 3.0, 0.0],
]
const ISLANDERS := ["character-female-b", "character-male-e", "character-female-a", "character-zombie"]


func _add_village(v: Dictionary) -> void:
	var node := Node3D.new()
	node.position = Vector3(v.pos.x, 0, v.pos.y)
	node.rotation.y = float(v.id) * 1.7
	node.scale = Vector3.ONE * 1.5
	add_child(node)
	var plaza := MeshInstance3D.new()
	plaza.mesh = Meshes.cyl(2.8, 2.8, 0.04, 16)
	var ground := StandardMaterial3D.new()
	ground.albedo_color = Color("#9C8560")
	ground.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	ground.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	plaza.material_override = ground
	plaza.position.y = 0.03
	node.add_child(plaza)
	for part: Array in VILLAGE_PARTS:
		var hut := Models.spawn(part[0])
		hut.position = part[1]
		hut.rotation.y = part[3]
		hut.scale = Vector3.ONE * part[2]
		node.add_child(hut)
	var people: Array[Node3D] = []
	var n: int = v.max
	for i in n:
		var m := Models.spawn("mini/%s.glb" % ISLANDERS[i % ISLANDERS.size()])
		var a := TAU * i / float(n) + 0.4
		m.position = Vector3(cos(a) * 1.4, 0, sin(a) * 1.4)
		m.rotation.y = -a - PI / 2
		m.scale = Vector3.ONE * 1.1
		node.add_child(m)
		var ap := m.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if ap:
			ap.play(&"idle")
			ap.seek(float(i) * 0.37, true)
		people.append(m)
	_villages[v.id] = people


## 성지: 토템들 가운데에 빛기둥과 큰 고리
func _add_sacred(r: int) -> void:
	var c := Vector2.ZERO
	var n := 0
	for tp in sim.totems:
		if sim.island.region_at(tp) == r:
			c += tp
			n += 1
	if n == 0:
		return
	c /= n
	var node := Node3D.new()
	node.position = Vector3(c.x, 0, c.y)
	add_child(node)
	var beam := MeshInstance3D.new()
	beam.mesh = Meshes.cyl(0.35, 0.9, 12.0, 12)
	beam.material_override = _glow(Style.SPROUT, 1.5, 0.22)
	beam.position.y = 6.0
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(beam)
	var torus := TorusMesh.new()
	torus.inner_radius = 6.8
	torus.outer_radius = 7.0
	torus.rings = 72
	torus.ring_segments = 3
	var ring := MeshInstance3D.new()
	ring.mesh = torus
	ring.material_override = _glow(Style.SPROUT, 1.4, 0.6)
	ring.position.y = 0.08
	node.add_child(ring)
	_ring(c, 7.0, Style.SPROUT)


func _multimesh(mesh: Mesh, mat: Material, colors := false) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = colors
	mm.mesh = mesh
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mm


## 빛나는 단색 재질(공유)
func _glow(color: Color, energy := 2.0, alpha := 1.0) -> StandardMaterial3D:
	var key := "%s/%s/%s" % [color.to_html(), energy, alpha]
	if _glow_mats.has(key):
		return _glow_mats[key]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(color.r * energy * 0.6, color.g * energy * 0.6, color.b * energy * 0.6, alpha)
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_glow_mats[key] = m
	return m


# ── 정령 ────────────────────────────────────────────────

## 정령마다 동물 모델(Gobkit CC0): 걷기·쉬기 애니메이션, 원소색 테두리 빛
const SPIRIT_LOOKS := {
	&"bolt": {model = "animals/StellersSeaEagle.glb", scale = 0.62},
	&"river": {model = "animals/SeaOtter.glb", scale = 0.62},
	&"earth": {model = "animals/SunBear.glb", scale = 0.7},
	&"shade": {model = "animals/BlackWolf.glb", scale = 0.62},
}


func _build_spirit() -> void:
	_spirit = Node3D.new()
	add_child(_spirit)
	var tint: Color = sim.spirit.color
	var look: Dictionary = SPIRIT_LOOKS.get(sim.spirit_id, SPIRIT_LOOKS[&"bolt"])
	_spirit_core = Models.spawn(look.model)
	_spirit_core.scale = Vector3.ONE * look.scale
	_spirit.add_child(_spirit_core)
	_spirit_mat = ShaderMaterial.new()
	_spirit_mat.shader = preload("res://shaders/spirit_rim.gdshader")
	_spirit_mat.set_shader_parameter(&"rim_color", tint)
	for mi: MeshInstance3D in _spirit_core.find_children("*", "MeshInstance3D", true, false):
		mi.material_overlay = _spirit_mat
	_spirit_anim = _spirit_core.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if _spirit_anim:
		_spirit_anim.play(&"idle")
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.9
	torus.outer_radius = 1.0
	torus.rings = 32
	torus.ring_segments = 4
	ring.mesh = torus
	ring.material_override = _glow(tint, 1.5, 0.6)
	ring.position.y = 0.05
	_spirit.add_child(ring)
	var light := OmniLight3D.new()
	light.light_color = tint
	light.light_energy = 2.0
	light.omni_range = 7.0
	light.position.y = 1.6
	_spirit.add_child(light)
	var sparks := CPUParticles3D.new()
	sparks.amount = 40
	sparks.lifetime = 0.7
	sparks.mesh = Meshes.ball(0.05, 4)
	sparks.material_override = _glow(SPARK, 3.0)
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sparks.emission_sphere_radius = 0.45
	sparks.direction = Vector3.UP
	sparks.spread = 60.0
	sparks.initial_velocity_min = 0.4
	sparks.initial_velocity_max = 1.4
	sparks.gravity = Vector3(0, -0.6, 0)
	sparks.local_coords = false
	sparks.position.y = 1.2
	_spirit.add_child(sparks)


func _add_chest(id: int, at: Vector2) -> void:
	var node := Node3D.new()
	node.position = Vector3(at.x, 0, at.y)
	add_child(node)
	_chests[id] = node
	var box := MeshInstance3D.new()
	box.mesh = Meshes.cube(Vector3(1.0, 0.7, 0.7))
	box.material_override = _glow(GOLD, 1.4)
	box.position.y = 0.6
	node.add_child(box)
	var lid := MeshInstance3D.new()
	lid.mesh = Meshes.cube(Vector3(1.08, 0.18, 0.78))
	lid.material_override = _glow(Color("#7A4A1E"), 1.0)
	lid.position.y = 1.0
	node.add_child(lid)
	var tw := node.create_tween().set_loops()
	tw.tween_property(node, "position:y", 0.35, 0.6).set_trans(Tween.TRANS_SINE)
	tw.tween_property(node, "position:y", 0.0, 0.6).set_trans(Tween.TRANS_SINE)


func _add_totem(at: Vector2) -> void:
	var node := Node3D.new()
	node.position = Vector3(at.x, 0, at.y)
	add_child(node)
	var stone := MeshInstance3D.new()
	stone.mesh = _totem_mesh
	stone.material_override = _settle_mat
	node.add_child(stone)
	var gem := MeshInstance3D.new()
	gem.mesh = Meshes.ball(0.25, 4)
	gem.material_override = _glow(Style.SPIRIT, 2.5)
	gem.position.y = 2.3
	node.add_child(gem)
	var tw := gem.create_tween().set_loops()
	tw.tween_property(gem, "position:y", 2.6, 1.2).set_trans(Tween.TRANS_SINE)
	tw.tween_property(gem, "position:y", 2.3, 1.2).set_trans(Tween.TRANS_SINE)
	var area := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = Sim.TOTEM_R
	disc.bottom_radius = Sim.TOTEM_R
	disc.height = 0.02
	disc.radial_segments = 48
	disc.rings = 1
	area.mesh = disc
	area.material_override = _glow(Style.SPIRIT, 0.6, 0.12)
	area.position.y = 0.06
	area.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(area)
	var edge := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = Sim.TOTEM_R - 0.08
	torus.outer_radius = Sim.TOTEM_R
	torus.rings = 64
	torus.ring_segments = 3
	edge.mesh = torus
	edge.material_override = _glow(Style.SPIRIT, 1.2, 0.5)
	edge.position.y = 0.07
	node.add_child(edge)
	var light := OmniLight3D.new()
	light.light_color = Style.SPIRIT
	light.light_energy = 1.0
	light.omni_range = 5.0
	light.position.y = 2.4
	node.add_child(light)


# ── 매 프레임 ───────────────────────────────────────────

func draw(alpha: float, delta: float) -> void:
	_time += delta
	for e in sim.take_events():
		_on_event(e)
	if _blight_dirty:
		_blight_dirty = false
		world.recolor(sim.region_blight)
	enemies.draw(alpha, delta)
	var p := sim.prev_pos.lerp(sim.pos, alpha)
	var moved := Vector3(p.x, 0, p.y) - _spirit.position
	_spirit.position = Vector3(p.x, 0, p.y)
	_animate_spirit(moved, delta)
	world.follow(_spirit.position)
	var urgency := 1.0 - clampf((sim.next_cycle - sim.t) / Sim.CYCLE, 0.0, 1.0)
	world.show_targets(sim.card_ravage, sim.card_build, urgency, _time)
	_draw_settlements()
	_draw_villages()
	_draw_orbs()
	_draw_projs()
	_draw_trail()
	_draw_orbits()
	_spirit.scale = Vector3.ONE * (1.0 + 0.2 * sim.stand / Sim.EARTH_STAND_MAX)
	fx.update(delta)


func _animate_spirit(moved: Vector3, delta: float) -> void:
	var walking := moved.length() > 0.02
	if walking:
		_spirit_yaw = atan2(moved.x, moved.z)
	_spirit_core.rotation.y = lerp_angle(_spirit_core.rotation.y, _spirit_yaw, minf(1.0, delta * 14.0))
	if _spirit_anim:
		var want := &"walk" if walking else &"idle"
		if _spirit_anim.current_animation != want:
			_spirit_anim.play(want, 0.15)
		_spirit_anim.speed_scale = 1.6 if walking else 1.0
	var rim: Color = sim.spirit.color
	var power := 1.0
	if sim.hurt > 0.15:
		rim = Color(2.6, 0.6, 0.4)
		power = 2.5
	elif sim.veil > 0.0:
		rim = Color(0.6, 0.4, 1.4)
		power = 2.0
	_spirit_mat.set_shader_parameter(&"rim_color", rim)
	_spirit_mat.set_shader_parameter(&"strength", power)
	for mi: MeshInstance3D in _spirit_core.find_children("*", "MeshInstance3D", true, false):
		mi.transparency = 0.55 if sim.veil > 0.0 else 0.0


func _draw_settlements() -> void:
	for s in sim.settlements:
		var node: Node3D = _settlements.get(s.id)
		if node == null:
			node = _make_settlement(s)
		if node.get_meta(&"stage") != s.stage:
			_restage(node, s.stage)
		var k := 1.0 + (0.12 if s.hit > 0.0 else 0.0)
		node.scale = Vector3(k, 1.0 / k, k)


func _draw_villages() -> void:
	for v in sim.villages:
		var people: Array = _villages[v.id]
		for i in people.size():
			var m: Node3D = people[i]
			m.visible = i < v.people


## 정착지 단계별 모델(Kenney 생존·육각·성 키트): [모델, 자리, 크기, 돌림]
const SETTLE_PARTS := [
	[
		["survival/tent.glb", Vector3(0, 0, 0), 4.6, 0.3],
		["survival/campfire-pit.glb", Vector3(1.5, 0, 1.2), 4.0],
		["survival/barrel.glb", Vector3(-1.5, 0, 0.9), 3.6],
		["survival/box.glb", Vector3(-1.3, 0, -1.3), 3.6, 0.5],
		["survival/bedroll.glb", Vector3(1.4, 0, -1.0), 3.6, 1.2],
	],
	[
		["hex/unit-house.glb", Vector3(-1.7, 0, -1.1), 6.5, 0.2],
		["hex/unit-house.glb", Vector3(1.6, 0, -1.3), 6.5, -0.4],
		["hex/unit-house.glb", Vector3(-0.2, 0, 1.6), 6.5, 2.8],
		["hex/unit-mill.glb", Vector3(2.0, 0, 1.7), 6.0],
		["town/stall-red.glb", Vector3(-2.2, 0, 1.6), 1.4, 0.6],
		["survival/barrel.glb", Vector3(0.4, 0, -0.1), 3.0],
	],
	[
		["hex/unit-tower.glb", Vector3(0, 0, -0.4), 7.0],
		["hex/unit-mansion.glb", Vector3(-2.4, 0, -1.4), 6.5, 0.3],
		["hex/unit-mansion.glb", Vector3(2.4, 0, -1.2), 6.5, -0.3],
		["hex/unit-house.glb", Vector3(-2.0, 0, 2.0), 6.5, 2.6],
		["hex/unit-house.glb", Vector3(2.1, 0, 2.0), 6.5, 3.5],
		["hex/unit-wall-tower.glb", Vector3(-3.6, 0, -3.4), 6.0],
		["hex/unit-wall-tower.glb", Vector3(3.6, 0, -3.4), 6.0],
		["hex/unit-wall-tower.glb", Vector3(-3.6, 0, 3.4), 6.0],
		["hex/unit-wall-tower.glb", Vector3(3.6, 0, 3.4), 6.0],
		["castle/flag-banner-long.glb", Vector3(0.4, 5.6, -0.4), 1.2],
	],
]


func _make_settlement(s: Dictionary) -> Node3D:
	var node := Node3D.new()
	node.position = Vector3(s.pos.x, 0, s.pos.y)
	node.rotation.y = float(s.id * 37 % 360)
	var body := Node3D.new()
	body.name = &"Body"
	node.add_child(body)
	add_child(node)
	_settlements[s.id] = node
	_restage(node, s.stage)
	node.scale = Vector3(0.01, 0.01, 0.01)
	return node


func _restage(node: Node3D, stage: int) -> void:
	node.set_meta(&"stage", stage)
	var body := node.get_node(^"Body")
	for c in body.get_children():
		c.queue_free()
	for part: Array in SETTLE_PARTS[mini(stage, SETTLE_PARTS.size() - 1)]:
		var m := Models.spawn(part[0])
		m.position = part[1]
		m.rotation.y = part[3] if part.size() > 3 else 0.0
		m.scale = Vector3.ONE * part[2]
		body.add_child(m)
	if stage == 0:
		var fire := OmniLight3D.new()
		fire.light_color = Color("#FF9A4A")
		fire.light_energy = 1.5
		fire.omni_range = 4.0
		fire.position = Vector3(1.5, 0.8, 1.2)
		body.add_child(fire)
	_puff(node.position, Color("#E8DCC0"), 1.0 + stage)


func _draw_trail() -> void:
	var n := sim.trail.size()
	if _trail.instance_count < n:
		_trail.instance_count = Sim.RIVER_MAX + 4
	for i in n:
		var w: Dictionary = sim.trail[i]
		var k := clampf(w.life / 1.0, 0.3, 1.0)
		_trail.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(k, 1, k)), Vector3(w.at.x, 0.06, w.at.y)))
	_trail.visible_instance_count = n


func _draw_orbits() -> void:
	var list := sim.orbit_points()
	if _orbits.instance_count < list.size():
		_orbits.instance_count = list.size() + 8
	for i in list.size():
		var o: Dictionary = list[i]
		_orbits.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * o.r), Vector3(o.at.x, 0.9, o.at.y)))
		_orbits.set_instance_color(i, Powers.EL_COLORS[o.el].lightened(0.3))
	_orbits.visible_instance_count = list.size()


func _draw_orbs() -> void:
	var n := sim.orb_pos.size()
	if _orbs.instance_count < n:
		_orbs.instance_count = maxi(64, n * 2)
	for i in n:
		var o := sim.orb_pos[i]
		var y := 0.45 + sin(_time * 4.0 + i) * 0.1
		var tier := Sim.orb_tier(sim.orb_val[i])
		var sc: float = ORB_SCALE[tier]
		_orbs.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * sc), Vector3(o.x, y + sc * 0.1, o.y)))
		_orbs.set_instance_color(i, ORB_COLORS[tier])
	_orbs.visible_instance_count = n


func _draw_projs() -> void:
	var n := sim.proj_pos.size()
	if _projs.instance_count < n:
		_projs.instance_count = maxi(64, n * 2)
	for i in n:
		var p := sim.proj_pos[i]
		var v := sim.proj_vel[i].normalized()
		var b := Basis(Vector3.UP, Vector3(v.x, 0, v.y), Vector3(v.y, 0, -v.x))
		_projs.set_instance_transform(i, Transform3D(b, Vector3(p.x, 0.8, p.y)))
	_projs.visible_instance_count = n


# ── 효과 ────────────────────────────────────────────────

func _on_event(e: Dictionary) -> void:
	match e.type:
		&"chain":
			_bolt_line(e.points, SPARK)
		&"burst":
			_ring(e.at, e.r, e.color)
		&"strike":
			var color := _power_color(e.id)
			_sky_bolt(e.at, color)
			_ring(e.at, e.r, color)
		&"lightning":
			_sky_bolt(e.at, Color("#D9F7FF"))
			_ring(e.at, 1.6, Color("#D9F7FF"))
		&"zone":
			_thorns(e.at, e.r, e.life, _power_color(e.id))
		&"raze":
			var node: Node3D = _settlements.get(e.id)
			if node:
				_settlements.erase(e.id)
				var tw := node.create_tween()
				tw.tween_property(node, "scale", Vector3(1.3, 0.05, 1.3), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
				tw.tween_callback(node.queue_free)
			_puff(Vector3(e.at.x, 0, e.at.y), Color("#5A5048"), 3.0 + e.stage * 2)
		&"settle":
			pass
		&"deaths":
			for d: Vector3 in e.list:
				var k := int(d.z)
				fx.burst(Vector3(d.x, 0.6, d.y), KIND_COLORS[k], 4 if k < 2 else 10, 0.22 if k < 2 else 0.4)
				fx.burst(Vector3(d.x, 0.6, d.y), Color("#9FEFF5"), 1, 0.1, 4.0)
		&"chest":
			_add_chest(e.id, e.at)
		&"chest_open":
			var node: Node3D = _chests.get(e.id)
			if node:
				node.queue_free()
				_chests.erase(e.id)
			fx.burst(Vector3(e.at.x, 1.0, e.at.y), GOLD, 30, 0.3, 5.0, 0.8)
			_ring(e.at, 4.0, GOLD)
		&"slam":
			world.shake(0.35)
			_ring(e.at, e.r, Style.EMBER)
			fx.burst(Vector3(e.at.x, 0.5, e.at.y), Color("#8A6A44"), 14, 0.3, 4.0, 0.5)
		&"summon":
			_ring(e.at, 3.0, Style.EMBER)
		&"bomb":
			world.shake(0.2)
			_ring(e.at, e.r, Color("#FF9A3A"))
			fx.burst(Vector3(e.at.x, 0.6, e.at.y), Color("#FF9A3A"), 18, 0.3, 5.0, 0.4)
		&"charge":
			world.shake(0.5)
			fx.burst(Vector3(e.at.x, 1.0, e.at.y), Style.EMBER, 24, 0.4, 5.0, 0.5)
		&"boss":
			world.shake(0.8)
		&"boss_down":
			world.shake(1.0)
			_ring(e.at, 8.0, Color("#E0B04A"))
			fx.burst(Vector3(e.at.x, 1.0, e.at.y), Color("#E0B04A"), 60, 0.5, 7.0, 0.9)
		&"overcharge":
			world.shake(0.3)
			_ring(e.at, Sim.BOLT_NOVA_R, Color("#9FEFF5"))
			fx.burst(Vector3(e.at.x, 1.0, e.at.y), Color("#9FEFF5"), 30, 0.3, 6.0, 0.5)
		&"earth_slam":
			world.shake(0.4)
			_ring(e.at, e.r, Color("#D9A85B"))
			fx.burst(Vector3(e.at.x, 0.4, e.at.y), Color("#8A6A44"), 26, 0.35, 6.0, 0.5)
		&"quake":
			_ring(e.at, e.r, Color("#D9A85B"))
		&"dash":
			fx.burst(Vector3(e.at.x, 0.8, e.at.y), sim.spirit.color, 16, 0.2, 4.0, 0.35)
		&"hurt":
			world.shake(0.25)
		&"heal":
			fx.burst(Vector3(sim.pos.x, 1.0, sim.pos.y), Color("#9BD46A"), 12, 0.18, 2.5, 0.7)
		&"cleanse":
			_blight_dirty = true
			var cc: Vector2 = sim.island.region_center[e.region]
			_puff(Vector3(cc.x, 0, cc.y), Color("#9BD46A"), 8.0)
		&"dahan":
			_ring(e.at, Sim.VILLAGE_R, Style.SPROUT)
			for tp: Vector2 in e.targets:
				_bolt_line(PackedVector2Array([e.at, tp]), Color("#E8D9A0"))
		&"dahan_hurt":
			_puff(Vector3(e.at.x, 0, e.at.y), Color("#5A5048"), 2.0)
		&"dahan_grow":
			fx.burst(Vector3(e.at.x, 1.0, e.at.y), Color("#9BD46A"), 10, 0.18, 2.5, 0.7)
		&"sacred":
			_add_sacred(e.region)
		&"evolve", &"fuse":
			world.shake(0.5)
			_ring(sim.pos, 7.0, Color("#F2C94C"))
			fx.burst(Vector3(sim.pos.x, 1.2, sim.pos.y), Color("#F2C94C"), 40, 0.35, 6.0, 0.9)
		&"fear_card":
			_ring(sim.pos, 10.0, Color("#B9B4E6"))
		&"totem":
			_add_totem(e.at)
			_ring(e.at, Sim.TOTEM_R, Style.SPIRIT)
		&"blight":
			_blight_dirty = true
			var c: Vector2 = sim.island.region_center[e.region]
			_puff(Vector3(c.x, 0, c.y), IslandView.BLIGHT_COLOR, 8.0)
			if e.get("from", -1) >= 0:
				_blight_arc(sim.island.region_center[e.from], c)


func _segment(a: Vector3, b: Vector3, width: float, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	var len := a.distance_to(b)
	box.size = Vector3(width, width, len)
	mi.mesh = box
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var mid := (a + b) * 0.5
	var fwd := (b - a).normalized()
	var up := Vector3.UP if absf(fwd.y) < 0.95 else Vector3.RIGHT
	mi.transform = Transform3D(Basis.looking_at(fwd, up), mid)
	return mi


func _fade_free(node: Node3D, life: float) -> void:
	var tw := node.create_tween()
	tw.tween_property(node, "scale", Vector3(0.2, 0.2, 1.0), life)
	tw.tween_callback(node.queue_free)


func _bolt_line(points: PackedVector2Array, color: Color) -> void:
	var mat := _glow(color, 3.0)
	for i in points.size() - 1:
		var a := Vector3(points[i].x, 1.2 if i == 0 else 0.7, points[i].y)
		var b := Vector3(points[i + 1].x, 0.7, points[i + 1].y)
		var mid := (a + b) * 0.5 + Vector3(randf_range(-0.4, 0.4), randf_range(0, 0.6), randf_range(-0.4, 0.4))
		_fade_free(_segment(a, mid, 0.09, mat), 0.18)
		_fade_free(_segment(mid, b, 0.09, mat), 0.18)


## 오염이 이웃 지역으로 번질 때: 두 지역 가운데를 잇는 보랏빛 활
func _blight_arc(a: Vector2, b: Vector2) -> void:
	var mat := _glow(IslandView.BLIGHT_COLOR, 2.5)
	var prev := Vector3(a.x, 0.5, a.y)
	for i in 10:
		var k := float(i + 1) / 10.0
		var p := a.lerp(b, k)
		var next := Vector3(p.x, 0.5 + sin(k * PI) * 6.0, p.y)
		_fade_free(_segment(prev, next, 0.35, mat), 1.4)
		prev = next
	fx.burst(Vector3(b.x, 1.0, b.y), IslandView.BLIGHT_COLOR, 24, 0.4, 4.0, 1.0)


func _sky_bolt(at: Vector2, color: Color) -> void:
	var mat := _glow(color, 3.0)
	var top := Vector3(at.x + randf_range(-1, 1), 12.0, at.y + randf_range(-1, 1))
	var prev := top
	for i in 4:
		var k := float(i + 1) / 4.0
		var next := top.lerp(Vector3(at.x, 0, at.y), k)
		if i < 3:
			next += Vector3(randf_range(-0.6, 0.6), 0, randf_range(-0.6, 0.6))
		_fade_free(_segment(prev, next, 0.14, mat), 0.22)
		prev = next


func _ring(at: Vector2, r: float, color: Color) -> void:
	var mi := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.85
	torus.outer_radius = 1.0
	torus.rings = 32
	torus.ring_segments = 3
	mi.mesh = torus
	mi.material_override = _glow(color, 2.0, 0.7)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(at.x, 0.3, at.y)
	mi.scale = Vector3.ONE * r * 0.3
	add_child(mi)
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3(r, 1.0, r), 0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(mi, "scale", Vector3(r * 1.05, 0.01, r * 1.05), 0.12)
	tw.tween_callback(mi.queue_free)


## 벼락걸음 권능은 번개 빛, 나머지는 첫 원소 빛
func _power_color(id: StringName) -> Color:
	var d: Dictionary = Powers.DEFS.get(id, {})
	if d.is_empty() or d.spirit == &"bolt":
		return SPARK
	return Powers.EL_COLORS[d.el[0]]


func _thorns(at: Vector2, r: float, life: float, color: Color) -> void:
	var node := Node3D.new()
	node.position = Vector3(at.x, 0, at.y)
	add_child(node)
	var disc := CylinderMesh.new()
	disc.top_radius = r
	disc.bottom_radius = r
	disc.height = 0.04
	disc.radial_segments = 24
	disc.rings = 1
	var base := MeshInstance3D.new()
	base.mesh = disc
	base.material_override = _glow(color, 0.8, 0.35)
	base.position.y = 0.05
	node.add_child(base)
	var spike_mat := _glow(color.lightened(0.3), 1.4)
	for i in 10:
		var a := randf() * TAU
		var d := sqrt(randf()) * r * 0.9
		var spike := MeshInstance3D.new()
		spike.mesh = Meshes.cyl(0.0, 0.12, 0.7, 4)
		spike.material_override = spike_mat
		spike.position = Vector3(cos(a) * d, 0.35, sin(a) * d)
		spike.rotation = Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3))
		node.add_child(spike)
	node.scale = Vector3(1, 0.01, 1)
	var tw := node.create_tween()
	tw.tween_property(node, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(maxf(life - 0.5, 0.1))
	tw.tween_property(node, "scale", Vector3(1, 0.01, 1), 0.25)
	tw.tween_callback(node.queue_free)


func _puff(at: Vector3, color: Color, size: float) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = true
	p.amount = int(clampf(size * 4.0, 8, 40))
	p.lifetime = 0.9
	p.explosiveness = 0.9
	p.mesh = Meshes.ball(0.25, 4)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	p.material_override = mat
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = size * 0.25
	p.direction = Vector3.UP
	p.spread = 80.0
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 2.5 + size * 0.2
	p.gravity = Vector3(0, -1.5, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4
	p.position = at + Vector3(0, 0.5, 0)
	add_child(p)
	p.finished.connect(p.queue_free)
