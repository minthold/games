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
var _sites := {}
var _escort: Node3D
var _sprouts := {}
var _warriors: Array[Node3D] = []
var _totem_mesh: ArrayMesh
var _orbs: MultiMesh
var _trail: MultiMesh
var _orbits: MultiMesh
var _settle_mat: StandardMaterial3D
var _glow_mats := {}
var _blight_dirty := false
var _time := 0.0
var fx: SpriteFx
var vfx3d: Vfx3D
var _zones: Array[Dictionary] = []
## 날아가는 궁수 화살: {from, to, t, age}
var _arrows: Array[Dictionary] = []
var _villages := {}
const KIND_COLORS: Array[Color] = [Color("#C8443A"), Color("#8A6A44"), Color("#7A3B5E"), Color("#E0B04A"), Color("#F2C94C"), Color("#D9763A"), Color("#9AA3AD"), Color("#3E6B3A"), Color("#FF9A3A")]
const GOLD := Color("#F2C94C")
## 합성 권능의 덧빛: 같은 원소라도 한눈에 달라 보이게 금빛 테와 큰 마법진을 더한다
const EVO_GLOW := Color("#FFE9A8")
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
	fx = SpriteFx.new()
	fx.camera = world.camera
	add_child(fx)
	vfx3d = Vfx3D.new()
	add_child(vfx3d)
	_build_spirit()
	var orb_mat := StandardMaterial3D.new()
	orb_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	orb_mat.vertex_color_use_as_albedo = true
	_orbs = _multimesh(Meshes.ball(0.18, 4), orb_mat, true)
	_orbits = _multimesh(Meshes.ball(0.5, 6), orb_mat, true)
	_trail = _multimesh(Meshes.cyl(Sim.RIVER_R, Sim.RIVER_R, 0.05, 12), _glow(Color("#3D9FE0"), 0.9, 0.3))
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

## 정령마다 오리지널 3D 정령 모델(Blender 제작, idle·walk 애니메이션 내장) + 원소색 테두리 빛
const SPIRIT_LOOKS := {
	&"bolt": {model = "spirits/char_bolt.glb", scale = 0.72},
	&"river": {model = "spirits/char_river.glb", scale = 0.72},
	&"earth": {model = "spirits/char_earth.glb", scale = 0.76},
	&"shade": {model = "spirits/char_shade.glb", scale = 0.72},
	&"green": {model = "spirits/char_green.glb", scale = 0.72},
	&"thunder": {model = "spirits/char_thunder.glb", scale = 0.74},
	&"ocean": {model = "spirits/char_ocean.glb", scale = 0.74},
	&"dream": {model = "spirits/char_dream.glb", scale = 0.72},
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
	if look.has("crest"):
		var crest := Models.spawn(look.crest)
		_spirit_core.add_child(crest)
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
	var chest := Models.spawn("custom/chest_gold.glb")
	chest.position.y = 0.25
	node.add_child(chest)
	var tw := node.create_tween().set_loops()
	tw.tween_property(node, "position:y", 0.35, 0.6).set_trans(Tween.TRANS_SINE)
	tw.tween_property(node, "position:y", 0.0, 0.6).set_trans(Tween.TRANS_SINE)


const SITE_COLORS := {&"altar": Color("#F2C94C"), &"curse": Color("#B05CFF"), &"rescue": Color("#7FD38A")}


func _add_site(id: int, kind: StringName, at: Vector2) -> void:
	var node := Node3D.new()
	node.position = Vector3(at.x, 0, at.y)
	node.scale = Vector3.ONE * 1.4
	add_child(node)
	_sites[id] = node
	match kind:
		&"altar":
			node.add_child(Models.spawn("custom/altar.glb"))
		&"curse":
			var chest := Models.spawn("custom/chest_curse.glb")
			chest.position.y = 0.2
			node.add_child(chest)
		&"rescue":
			node.add_child(_islander(1))


func _islander(i: int) -> Node3D:
	var m := Models.spawn("mini/%s.glb" % ISLANDERS[i % ISLANDERS.size()])
	m.scale = Vector3.ONE * 1.6
	var ap := m.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap:
		ap.play(&"idle")
	return m


func _draw_sites() -> void:
	for s: Dictionary in sim.sites:
		var c: Color = SITE_COLORS[s.kind]
		var p := Vector3(s.pos.x, 0.08, s.pos.y)
		fx.glow(&"rune", p, Color(c, 0.55), Sim.SITE_R * 2.4, SpriteFx.Face.GROUND, Vector3.ZERO, _time)
		fx.glow(&"flare", Vector3(s.pos.x, 3.2 + sin(_time * 3.0) * 0.2, s.pos.y), c.lightened(0.3), 2.2, SpriteFx.Face.CAMERA, Vector3.ZERO, _time * 2.0)
		fx.glow(&"light", Vector3(s.pos.x, 0.2, s.pos.y), Color(c, 0.5), 2.0, SpriteFx.Face.STREAK, Vector3(s.pos.x, 7.0, s.pos.y))
	if sim.curse_t > 0.0:
		fx.glow(&"soft", Vector3(sim.pos.x, 0.06, sim.pos.y), Color("#B05CFF", 0.35 + 0.15 * sin(_time * 6.0)), 6.0, SpriteFx.Face.GROUND)
	if sim.escort:
		if _escort == null:
			_escort = _islander(1)
			_escort.position = _spirit.position
			add_child(_escort)
			var ap := _escort.find_child("AnimationPlayer", true, false) as AnimationPlayer
			if ap:
				ap.play(&"walk")
		var target := _spirit.position - Vector3(sim.facing.x, 0, sim.facing.y) * 1.6
		_escort.position = _escort.position.lerp(target, 0.12)
		if _escort.position.distance_squared_to(target) > 0.01:
			_escort.look_at(Vector3(target.x, 0, target.z) + (target - _escort.position), Vector3.UP, true)
	elif _escort != null:
		_escort.queue_free()
		_escort = null


func _add_totem(at: Vector2) -> void:
	var node := Node3D.new()
	node.position = Vector3(at.x, 0, at.y)
	add_child(node)
	node.add_child(Models.spawn("custom/totem.glb"))
	var gem := Models.spawn("custom/totem_gem.glb")
	gem.position.y = 2.38
	node.add_child(gem)
	var tw := gem.create_tween().set_loops()
	tw.tween_property(gem, "position:y", 2.68, 1.2).set_trans(Tween.TRANS_SINE)
	tw.tween_property(gem, "position:y", 2.38, 1.2).set_trans(Tween.TRANS_SINE)
	var spin := gem.create_tween().set_loops()
	spin.tween_property(gem, "rotation:y", TAU, 4.0)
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
	_draw_shards()
	_draw_sites()
	_draw_trail()
	_draw_spirit_extras()
	_draw_orbits()
	_draw_auras(delta)
	_draw_zones(delta)
	_draw_arrows(delta)
	_spirit.scale = Vector3.ONE * (1.0 + 0.2 * sim.stand / Sim.EARTH_STAND_MAX)
	fx.update(delta)
	vfx3d.step(delta)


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


## 새 정령 조작: 싹(푸른 숲), 섬사람 전사(천둥), 해안 빛(바다), 악몽 고리(꿈)
func _draw_spirit_extras() -> void:
	var live := {}
	for s: Dictionary in sim.sprouts:
		live[s.id] = true
		var node: Node3D = _sprouts.get(s.id)
		if node == null:
			node = Models.spawn("nature/Bush_Common.gltf")
			node.position = Vector3(s.at.x, 0, s.at.y)
			node.scale = Vector3.ONE * 0.2
			add_child(node)
			_sprouts[s.id] = node
		var k: float = clampf(s.life / 1.5, 0.0, 1.0) * clampf((Sim.GREEN_SPROUT_LIFE - s.life) * 3.0, 0.2, 1.0)
		node.scale = Vector3.ONE * 0.8 * k
		fx.glow(&"rune", Vector3(s.at.x, 0.07, s.at.y), Color(sim.spirit.color, 0.45 * k), Sim.GREEN_SPROUT_R * 2.2, SpriteFx.Face.GROUND, Vector3.ZERO, _time * 0.6 + s.id)
	for id: int in _sprouts.keys():
		if not live.has(id):
			_puff((_sprouts[id] as Node3D).position, Color("#9BD46A"), 1.2)
			_sprouts[id].queue_free()
			_sprouts.erase(id)
	while _warriors.size() < sim.warriors:
		var w := _islander(_warriors.size())
		w.scale = Vector3.ONE * 1.3
		w.position = _spirit.position
		var ap := w.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if ap and ap.has_animation(&"walk"):
			ap.play(&"walk")
		add_child(w)
		_warriors.append(w)
	while _warriors.size() > sim.warriors:
		_warriors.pop_back().queue_free()
	for i in _warriors.size():
		var wp := sim.warrior_pos(i)
		var target := Vector3(wp.x, 0, wp.y)
		var w := _warriors[i]
		var step := target - w.position
		w.position = w.position.lerp(target, 0.2)
		if step.length_squared() > 0.0004:
			w.look_at(w.position - step, Vector3.UP)
		fx.glow(&"soft", Vector3(wp.x, 0.06, wp.y), Color(sim.spirit.color, 0.3), 1.2, SpriteFx.Face.GROUND)
	if sim.coastal:
		var p := Vector3(sim.pos.x, 0.08, sim.pos.y)
		fx.glow(&"ring", p, Color(sim.spirit.color, 0.55), 3.4, SpriteFx.Face.GROUND, Vector3.ZERO, _time * 1.5)


func _draw_orbits() -> void:
	var list := sim.orbit_points()
	if _orbits.instance_count < list.size():
		_orbits.instance_count = list.size() + 8
	for i in list.size():
		var o: Dictionary = list[i]
		_orbits.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * o.r), Vector3(o.at.x, 0.9, o.at.y)))
		_orbits.set_instance_color(i, Powers.EL_COLORS[o.el].lightened(0.3))
		var c: Color = Powers.EL_COLORS[o.el]
		fx.glow(&"flare", Vector3(o.at.x, 0.9, o.at.y), c.lightened(0.2), o.r * 3.2, SpriteFx.Face.CAMERA, Vector3.ZERO, _time * 3.0 + i)
		if o.evo:
			var at3 := Vector3(o.at.x, 0.9, o.at.y)
			var side := (at3 - Vector3(sim.pos.x, 0.9, sim.pos.y)).cross(Vector3.UP).normalized()
			fx.glow(&"trail", at3 + side * o.r * 4.0, Color(EVO_GLOW, 0.7), o.r * 2.0, SpriteFx.Face.STREAK, at3)
			fx.glow(&"star", at3, EVO_GLOW, o.r * 4.0, SpriteFx.Face.CAMERA, Vector3.ZERO, -_time * 4.0 + i)
		fx.glow(&"soft", Vector3(o.at.x, 0.08, o.at.y), Color(c, 0.35), o.r * 3.0, SpriteFx.Face.GROUND)
	_orbits.visible_instance_count = list.size()


## 원소 결정: 원소색으로 빛나며 위아래로 떠 있는 별
func _draw_shards() -> void:
	for i in sim.shard_pos.size():
		var o := sim.shard_pos[i]
		var c: Color = Powers.EL_COLORS[sim.shard_el[i]]
		var p := Vector3(o.x, 0.9 + sin(_time * 3.0 + i) * 0.15, o.y)
		fx.glow(&"flare", p, c.lightened(0.2), 1.6, SpriteFx.Face.CAMERA, Vector3.ZERO, _time * 2.0 + i)
		fx.glow(&"glint", p, Color(1, 1, 1, 0.9), 0.7, SpriteFx.Face.CAMERA, Vector3.ZERO, -_time * 3.0)
		fx.glow(&"soft", Vector3(o.x, 0.08, o.y), Color(c, 0.4), 1.4, SpriteFx.Face.GROUND)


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
	vfx3d.draw_projs(sim.proj_pos, sim.proj_vel, sim.proj_look)
	for i in sim.proj_pos.size():
		var p := Vector3(sim.proj_pos[i].x, 0.78, sim.proj_pos[i].y)
		var v := sim.proj_vel[i]
		var look := sim.proj_look[i] if i < sim.proj_look.size() else 0
		var evo := look >= Powers.LOOK_EVO
		var c: Color = Powers.EL_COLORS[look % Powers.LOOK_EVO].lightened(0.35)
		var dir := Vector3(v.x, 0, v.y).normalized()
		if evo:
			fx.glow(&"trail", p - dir * 3.2, Color(EVO_GLOW, 0.85), 1.6, SpriteFx.Face.STREAK, p)
			fx.glow(&"trail", p - dir * 2.1, Color(c, 0.9), 1.0, SpriteFx.Face.STREAK, p)
			fx.glow(&"star", p, EVO_GLOW, 2.0, SpriteFx.Face.CAMERA, Vector3.ZERO, _time * 8.0 + i)
		else:
			fx.glow(&"trail", p - dir * 1.8, Color(c, 0.78), 0.75, SpriteFx.Face.STREAK, p)
			fx.glow(&"soft", Vector3(p.x, 0.1, p.z), Color(c, 0.35), 1.4, SpriteFx.Face.GROUND)


# ── 효과 ────────────────────────────────────────────────

func _on_event(e: Dictionary) -> void:
	match e.type:
		&"chain":
			var cid: StringName = e.get("id", &"")
			_bolt_line(e.points, _power_color(cid) if cid != &"" else SPARK, _is_evo(cid))
		&"burst":
			var bid: StringName = e.get("id", &"")
			vfx3d.burst(e.at, e.r, bid, e.color, _is_evo(bid))
			_ring(e.at, e.r, e.color)
		&"strike":
			var color := _power_color(e.id)
			var evo := _is_evo(e.id)
			var d: Dictionary = Powers.DEFS.get(e.id, {})
			vfx3d.strike(e.at, e.r, e.id, color, evo)
			if color == SPARK or (not d.is_empty() and d.el[0] == Powers.El.AIR):
				_sky_bolt(e.at, color)
			else:
				_sky_fall(e.at, e.r, color)
			_ring(e.at, e.r, color)
			if evo:
				_evo_mark(e.at, e.r, color)
		&"lightning":
			vfx3d.strike(e.at, 1.8, &"roof_breaker", Color("#D9F7FF"))
			_sky_bolt(e.at, Color("#D9F7FF"))
			_ring(e.at, 1.6, Color("#D9F7FF"))
		&"arrow":
			var from3 := Vector3(e.from.x, 1.3, e.from.y)
			fx.spawn(&"glint", from3, Color("#FFF2B0"), 1.8, 0.35, SpriteFx.Face.CAMERA, 1.6)
			fx.spawn(&"ring", Vector3(e.from.x, 0.15, e.from.y), Color("#F2E3A0"), 1.2, 0.3, SpriteFx.Face.GROUND, 2.0)
			_arrows.append({from = e.from, to = e.to, t = e.t, age = 0.0})
		&"zone":
			var zc := _power_color(e.id)
			var ze := _is_evo(e.id)
			vfx3d.add_zone(e.at, e.r, e.life, e.id, zc, ze)
			_thorns(e.at, e.r, e.life, zc, ze)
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
				var at := Vector3(d.x, 0.7, d.y)
				fx.burst(at, KIND_COLORS[k], 3 if k < 2 else 8, 0.22 if k < 2 else 0.4)
				fx.spawn(&"flare", at, KIND_COLORS[k].lightened(0.3), 1.6 if k < 2 else 3.0, 0.22, SpriteFx.Face.CAMERA, 1.5)
		&"chest":
			_add_chest(e.id, e.at)
		&"site":
			_add_site(e.id, e.kind, e.at)
			_beam(e.at, SITE_COLORS[e.kind], 2.0, 1.2)
		&"site_end":
			var sn: Node3D = _sites.get(e.id)
			if sn:
				sn.queue_free()
				_sites.erase(e.id)
			if e.used:
				fx.burst(Vector3(e.at.x, 1.0, e.at.y), SITE_COLORS[e.kind], 24, 0.3, 5.0, 0.8)
				_ring(e.at, 4.0, SITE_COLORS[e.kind])
		&"rescue", &"curse_end":
			fx.burst(Vector3(e.at.x, 1.0, e.at.y), GOLD, 30, 0.3, 5.0, 0.8)
			_ring(e.at, 5.0, GOLD)
			_beam(e.at, GOLD, 3.0, 1.0)
		&"chest_open":
			var node: Node3D = _chests.get(e.id)
			if node:
				node.queue_free()
				_chests.erase(e.id)
			fx.burst(Vector3(e.at.x, 1.0, e.at.y), GOLD, 30, 0.3, 5.0, 0.8)
			_ring(e.at, 4.0, GOLD)
			_beam(e.at, GOLD, 3.0, 1.0)
			_flash(Vector3(e.at.x, 1.0, e.at.y), GOLD, 6.0, 0.5)
		&"slam":
			world.shake(0.35)
			vfx3d.burst(e.at, e.r, &"mountain_wall", Style.EMBER)
			_ring(e.at, e.r, Style.EMBER)
			_scorch(e.at, e.r * 0.7)
			_dirt(e.at, e.r, Color("#8A6A44"))
		&"summon":
			vfx3d.dome(e.at, 3.0, Style.EMBER, 0.45)
			_ring(e.at, 3.0, Style.EMBER)
		&"bomb":
			world.shake(0.2)
			vfx3d.dome(e.at, e.r, Color("#FF9A3A"), 0.42, 0.85)
			_ring(e.at, e.r, Color("#FF9A3A"))
			fx.spawn(&"fire", Vector3(e.at.x, 1.2, e.at.y), Color("#FF9A3A"), e.r * 2.2, 0.35, SpriteFx.Face.CAMERA, 1.4)
			_puff(Vector3(e.at.x, 0, e.at.y), Color("#3A3030"), e.r)
			_scorch(e.at, e.r * 0.8)
		&"charge":
			world.shake(0.5)
			fx.burst(Vector3(e.at.x, 1.0, e.at.y), Style.EMBER, 24, 0.4, 5.0, 0.5)
		&"boss":
			world.shake(0.8)
		&"boss_down":
			world.shake(1.0)
			vfx3d.dome(e.at, 8.5, Color("#F2C94C"), 0.8, 0.9)
			vfx3d.spawn("vfx/vfx_slash_ring.glb", Vector3(e.at.x, 0.2, e.at.y), Color("#FFE9A8"), 0.7,
				Vector3(1.5, 1.0, 1.5), Vector3(8.5, 2.0, 8.5), Vector3.ZERO, Vector3(0.0, 10.0, 0.0), false, 2.4)
			_ring(e.at, 8.0, Color("#E0B04A"))
			fx.burst(Vector3(e.at.x, 1.0, e.at.y), Color("#E0B04A"), 60, 0.5, 7.0, 0.9)
			_beam(e.at, Color("#F2C94C"), 6.0, 1.4)
			_flash(Vector3(e.at.x, 1.5, e.at.y), Color("#F2C94C"), 14.0, 0.7)
		&"overcharge":
			world.shake(0.3)
			vfx3d.burst(e.at, Sim.BOLT_NOVA_R, &"gale", Color("#9FEFF5"), true)
			_ring(e.at, Sim.BOLT_NOVA_R, Color("#9FEFF5"))
			for i in 6:
				var a := TAU * i / 6.0 + randf() * 0.5
				var tip: Vector2 = e.at + Vector2.from_angle(a) * Sim.BOLT_NOVA_R
				fx.streak(&"bolt", Vector3(e.at.x, 1.0, e.at.y), Vector3(tip.x, 0.5, tip.y), Color("#9FEFF5"), 1.6, 0.3)
			fx.burst(Vector3(e.at.x, 1.0, e.at.y), Color("#9FEFF5"), 30, 0.3, 6.0, 0.5)
		&"earth_slam":
			world.shake(0.4)
			vfx3d.burst(e.at, e.r, &"mountain_wall", Color("#D9A85B"))
			_ring(e.at, e.r, Color("#D9A85B"))
			_dirt(e.at, e.r, Color("#8A6A44"))
			_scorch(e.at, e.r * 0.6)
		&"quake":
			vfx3d.burst(e.at, e.r, &"mountain_wall", Color("#D9A85B"))
			_ring(e.at, e.r, Color("#D9A85B"))
		&"sprout":
			fx.burst(Vector3(e.at.x, 0.4, e.at.y), Color("#9BD46A"), 8, 0.2, 2.5, 0.5)
		&"blocked":
			vfx3d.dome(e.at, 3.0, Color("#9BD46A"), 0.4)
			_ring(e.at, 3.0, Color("#9BD46A"))
			_puff(Vector3(e.at.x, 0, e.at.y), Color("#9BD46A"), 3.0)
		&"rally":
			world.shake(0.25)
			vfx3d.burst(e.at, e.r, &"gale", Color("#E8C547"))
			_ring(e.at, e.r, Color("#E8C547"))
			fx.burst(Vector3(e.at.x, 1.0, e.at.y), Color("#E8C547"), 18, 0.3, 5.0, 0.5)
		&"warrior_hit":
			fx.streak(&"trail", Vector3(e.from.x, 0.9, e.from.y), Vector3(e.at.x, 0.7, e.at.y), Color("#F2E3A0"), 0.6, 0.15)
			fx.burst(Vector3(e.at.x, 0.7, e.at.y), Color("#F2E3A0"), 4, 0.15, 3.0, 0.3)
		&"warrior_down":
			_puff(Vector3(e.at.x, 0, e.at.y), Color("#E8DCC0"), 1.5)
		&"warriors_back":
			vfx3d.dome(e.at, 2.5, Color("#E8C547"), 0.4)
			_ring(e.at, 2.5, Color("#E8C547"))
		&"ocean_pull":
			world.shake(0.35)
			vfx3d.spawn("vfx/vfx_zone_whirlpool.glb", Vector3(e.at.x, 0.08, e.at.y), Color("#5CE6D6"), 0.65,
				Vector3(e.r * 1.2, 1.1, e.r * 1.2), Vector3(e.r * 0.25, 0.4, e.r * 0.25),
				Vector3.ZERO, Vector3(0.0, -14.0, 0.0), false, 2.2, 9.0)
			vfx3d.dome(e.at, e.r, Color("#2BB3A3"), 0.45, 0.5)
			_ring(e.at, e.r, Color("#2BB3A3"))
			fx.spawn(&"twirl", Vector3(e.at.x, 0.15, e.at.y), Color("#7FE0D4"), e.r * 1.6, 0.6, SpriteFx.Face.GROUND, 0.4, Vector3.ZERO, -8.0)
			fx.burst(Vector3(e.at.x, 0.6, e.at.y), Color("#7FE0D4"), 24, 0.3, 6.0, 0.6)
		&"ocean_bite":
			fx.burst(Vector3(e.at.x, 0.4, e.at.y), Color("#7FE0D4"), 6, 0.25, 4.0, 0.4)
			fx.spawn(&"ring", Vector3(e.at.x, 0.12, e.at.y), Color("#7FE0D4"), 1.2, 0.35, SpriteFx.Face.GROUND, 2.0)
		&"dream_blink":
			vfx3d.dome(e.from, 2.2, Color("#E07BB8"), 0.35, 0.8)
			vfx3d.burst(e.at, e.r, &"dread_wave", Color("#E07BB8"))
			_puff(Vector3(e.from.x, 0, e.from.y), Color("#E07BB8"), 2.0)
			fx.streak(&"trail", Vector3(e.from.x, 0.8, e.from.y), Vector3(e.at.x, 0.8, e.at.y), Color("#F2A8D8"), 1.2, 0.3)
			_ring(e.at, e.r, Color("#E07BB8"))
			fx.burst(Vector3(e.at.x, 0.8, e.at.y), Color("#F2A8D8"), 20, 0.3, 5.0, 0.5)
		&"dread_pulse":
			vfx3d.burst(e.at, e.r, &"dread_wave", Color("#E07BB8"))
			_ring(e.at, e.r, Color("#E07BB8"))
		&"dash":
			fx.burst(Vector3(e.at.x, 0.8, e.at.y), sim.spirit.color, 12, 0.2, 4.0, 0.35)
			fx.spawn(&"twirl", Vector3(e.at.x, 0.15, e.at.y), sim.spirit.color, 4.0, 0.4, SpriteFx.Face.GROUND, 1.6, Vector3.ZERO, 6.0)
		&"hurt":
			world.shake(0.25)
		&"heal":
			for i in 8:
				var q := Vector3(sim.pos.x + randf_range(-1, 1), 0.4, sim.pos.y + randf_range(-1, 1))
				fx.spawn(&"star", q, Color("#9BD46A"), 0.9, randf_range(0.6, 1.0), SpriteFx.Face.CAMERA, 0.4, Vector3(0, 2.4, 0))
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
		&"fuse":
			world.shake(0.5)
			vfx3d.dome(sim.pos, 7.5, Color("#F2C94C"), 0.65, 0.9)
			_ring(sim.pos, 7.0, Color("#F2C94C"))
			fx.burst(Vector3(sim.pos.x, 1.2, sim.pos.y), Color("#F2C94C"), 40, 0.35, 6.0, 0.9)
			_beam(sim.pos, Color("#F2C94C"), 5.0, 1.2)
		&"fear_card":
			_ring(sim.pos, 10.0, Color("#B9B4E6"))
		&"totem":
			_add_totem(e.at)
			_ring(e.at, Sim.TOTEM_R, Style.SPIRIT)
			_beam(e.at, Style.SPIRIT, 2.0, 0.8)
			if e.get("shock", false):
				world.shake(0.35)
				vfx3d.dome(e.at, Sim.TOTEM_PLACE_R, Style.SPIRIT, 0.45, 0.85)
		&"boss_phase2":
			world.shake(0.75)
			vfx3d.dome(e.at, 8.0, Style.EMBER, 0.7, 0.9)
			_ring(e.at, 9.0, Style.EMBER)
			fx.burst(Vector3(e.at.x, 1.5, e.at.y), Style.EMBER, 48, 0.4, 7.0, 1.0)
		&"crisis_start":
			world.shake(0.45)
			_ring(sim.pos, 11.0, Style.EMBER)
		&"crisis_clear":
			_ring(sim.pos, 8.0, Color("#F2C94C"))
			fx.burst(Vector3(sim.pos.x, 1.2, sim.pos.y), Color("#F2C94C"), 24, 0.3, 5.0, 0.8)
		&"blight":
			_blight_dirty = true
			var c: Vector2 = sim.island.region_center[e.region]
			_puff(Vector3(c.x, 0, c.y), IslandView.BLIGHT_COLOR, 8.0)
			if e.get("from", -1) >= 0:
				_blight_arc(sim.island.region_center[e.from], c)


## 몸 둘레 장판 권능: 발밑 마법진 + 3D 회전 오라 궤도
func _draw_auras(dt: float) -> void:
	var k := 0
	var list: Array[Dictionary] = []
	for p in sim.powers:
		var d: Dictionary = Powers.DEFS[p.id]
		if d.shape != &"aura":
			continue
		var r := Powers.level_value(p.id, &"r", p.lv) * (1.0 + Powers.MOD_SWELL * sim.mod(&"swell"))
		var c: Color = Powers.EL_COLORS[d.el[0]]
		var evo: bool = d.get("evo", false)
		list.append({r = r, color = c, evo = evo})
		var at := Vector3(sim.pos.x, 0.1 + k * 0.01, sim.pos.y)
		fx.glow(&"magic", at, Color(c, 0.48), r * 2.2, SpriteFx.Face.GROUND, Vector3.ZERO, _time * (0.5 + k * 0.2))
		fx.glow(&"soft", at, Color(c, 0.22), r * 2.1, SpriteFx.Face.GROUND)
		if evo:
			fx.glow(&"rune", at + Vector3(0, 0.01, 0), Color(EVO_GLOW, 0.5), r * 2.6, SpriteFx.Face.GROUND, Vector3.ZERO, -_time * 0.7)
		if randf() < 0.3:
			var a := randf() * TAU
			var q := at + Vector3(cos(a), 0, sin(a)) * r * sqrt(randf())
			fx.spawn(&"glint", q, c.lightened(0.3), 0.5, 0.7, SpriteFx.Face.CAMERA, 0.3, Vector3(0, 1.6, 0))
		k += 1
	vfx3d.update_auras(sim.pos, list, dt)


## 땅 장판(가시덤불·늪 등): 도는 마법진 위로 불티가 오른다
func _draw_zones(dt: float) -> void:
	var i := 0
	while i < _zones.size():
		var z: Dictionary = _zones[i]
		z.left -= dt
		if z.left <= 0.0:
			_zones.remove_at(i)
			continue
		var c: Color = z.color
		var fade := clampf(z.left / 0.4, 0.0, 1.0) * clampf((z.life - z.left) / 0.2, 0.0, 1.0)
		var at := Vector3(z.at.x, 0.12, z.at.y)
		fx.glow(&"magic", at, Color(c, 0.9 * fade), z.r * 2.4, SpriteFx.Face.GROUND, Vector3.ZERO, z.left * 0.8)
		fx.glow(&"rune", at, Color(c.lightened(0.2), 0.6 * fade), z.r * 1.5, SpriteFx.Face.GROUND, Vector3.ZERO, -z.left * 1.2)
		if z.evo:
			fx.glow(&"magic", at + Vector3(0, 0.01, 0), Color(EVO_GLOW, 0.7 * fade), z.r * 2.9, SpriteFx.Face.GROUND, Vector3.ZERO, -z.left * 0.5)
			if randf() < dt * 6.0:
				var a2 := randf() * TAU
				var q2: Vector3 = at + Vector3(cos(a2), 0, sin(a2)) * z.r
				fx.spawn(&"star", q2, EVO_GLOW, 1.2, 0.5, SpriteFx.Face.CAMERA, 1.2, Vector3(0, 3.0, 0))
		if randf() < dt * z.r * 3.0:
			var a := randf() * TAU
			var q: Vector3 = at + Vector3(cos(a), 0, sin(a)) * z.r * sqrt(randf())
			fx.spawn(&"flame", q, c, 0.9, 0.6, SpriteFx.Face.CAMERA, 0.4, Vector3(0, 2.2, 0))
		i += 1


## 궁수 화살: 활 쏜 자리에서 포물선으로 날아가 예고 원에 꽂힌다
func _draw_arrows(dt: float) -> void:
	var i := 0
	while i < _arrows.size():
		var a: Dictionary = _arrows[i]
		a.age += dt
		var k := clampf(a.age / a.t, 0.0, 1.0)
		var tail := clampf(k - 0.12, 0.0, 1.0)
		var head := _arrow_at(a, k)
		fx.glow(&"trail", _arrow_at(a, tail), Color("#FFF2B0", 0.9), 0.5, SpriteFx.Face.STREAK, head)
		fx.glow(&"glint", head, Color("#FFF8D8"), 0.9, SpriteFx.Face.CAMERA)
		if k >= 1.0:
			_dirt(a.to, 0.9, Color("#B89A6A"))
			fx.spawn(&"ring", Vector3(a.to.x, 0.15, a.to.y), Color("#F2E3A0"), 1.0, 0.3, SpriteFx.Face.GROUND, 2.2)
			_arrows.remove_at(i)
			continue
		i += 1


func _arrow_at(a: Dictionary, k: float) -> Vector3:
	var p: Vector2 = (a.from as Vector2).lerp(a.to, k)
	return Vector3(p.x, 1.3 * (1.0 - k) + sin(k * PI) * 7.0, p.y)


func _flash(at: Vector3, color: Color, size: float, life := 0.25) -> void:
	fx.spawn(&"flare", at, color, size, life, SpriteFx.Face.CAMERA, 1.6, Vector3.ZERO, randf_range(-2, 2))
	fx.spawn(&"star", at, Color(1, 1, 1, 0.8), size * 0.7, life * 0.8, SpriteFx.Face.CAMERA, 1.4)


func _scorch(at: Vector2, r: float) -> void:
	fx.spawn(&"scorch", Vector3(at.x, 0.07, at.y), Color(0.08, 0.06, 0.08, 0.55), r * 2.4, 2.5, SpriteFx.Face.GROUND, 1.05)


## 번개가 아닌 낙하 권능: 빛기둥이 내리꽂히고 원소색 불꽃이 핀다
func _sky_fall(at: Vector2, r: float, color: Color) -> void:
	var ground := Vector3(at.x, 0, at.y)
	fx.streak(&"trail", ground + Vector3(0, 14, 0), ground, Color(color.lightened(0.3), 0.9), 2.2, 0.25)
	fx.spawn(&"fire", ground + Vector3(0, r * 0.6, 0), color, r * 2.2, 0.35, SpriteFx.Face.CAMERA, 1.3)
	_flash(ground + Vector3(0, 0.6, 0), color.lightened(0.3), r * 2.0, 0.3)
	_scorch(at, r * 0.6)
	fx.burst(ground + Vector3(0, 0.4, 0), color, 6, 0.25, 5.0, 0.5)


func _beam(at: Vector2, color: Color, width: float, life := 0.6) -> void:
	fx.streak(&"light", Vector3(at.x, 0, at.y), Vector3(at.x, 16, at.y), Color(color, 0.8), width, life)


func _bolt_line(points: PackedVector2Array, color: Color, evo := false) -> void:
	for i in points.size() - 1:
		var a := Vector3(points[i].x, 1.2 if i == 0 else 0.8, points[i].y)
		var b := Vector3(points[i + 1].x, 0.8, points[i + 1].y)
		if evo:
			fx.streak(&"bolt", a, b, Color(EVO_GLOW, 0.9), 2.8, 0.3)
			fx.streak(&"bolt2", a, b, color, 1.6, 0.26)
			fx.streak(&"arc", a, b, Color(1, 1, 1, 0.95), 0.7, 0.2)
			_flash(b, EVO_GLOW, 3.6, 0.28)
			fx.spawn(&"ring", Vector3(b.x, 0.15, b.z), color, 1.4, 0.35, SpriteFx.Face.GROUND, 3.0)
		else:
			fx.streak(&"bolt", a, b, color, 1.4, 0.22)
			fx.streak(&"arc", a, b, Color(1, 1, 1, 0.9), 0.5, 0.15)
			_flash(b, color, 2.2, 0.2)


## 오염이 이웃 지역으로 번질 때: 두 지역 가운데를 잇는 보랏빛 활
func _blight_arc(a: Vector2, b: Vector2) -> void:
	var prev := Vector3(a.x, 0.5, a.y)
	for i in 10:
		var k := float(i + 1) / 10.0
		var p := a.lerp(b, k)
		var next := Vector3(p.x, 0.5 + sin(k * PI) * 6.0, p.y)
		fx.streak(&"trail", prev, next, IslandView.BLIGHT_COLOR.lightened(0.2), 1.6, 1.4)
		prev = next
	fx.burst(Vector3(b.x, 1.0, b.y), IslandView.BLIGHT_COLOR, 24, 0.4, 4.0, 1.0)


func _sky_bolt(at: Vector2, color: Color) -> void:
	var top := Vector3(at.x + randf_range(-1.5, 1.5), 16.0, at.y + randf_range(-1.5, 1.5))
	var ground := Vector3(at.x, 0, at.y)
	fx.streak(&"bolt", top, ground, color, 3.0, 0.28)
	fx.streak(&"bolt2", top, ground, Color(1, 1, 1, 0.9), 1.4, 0.2)
	_flash(ground + Vector3(0, 0.6, 0), color, 5.0, 0.3)
	_scorch(at, 1.4)
	fx.burst(ground + Vector3(0, 0.4, 0), color, 8, 0.25, 6.0, 0.5)


func _dirt(at: Vector2, r: float, color: Color) -> void:
	for i in 6:
		var a := TAU * i / 6.0 + randf() * 0.6
		var q := Vector3(at.x, 0.3, at.y) + Vector3(cos(a), 0, sin(a)) * r * 0.5
		fx.spawn(&"dirt", q, Color(color, 0.9), r * 0.6, 0.6, SpriteFx.Face.CAMERA, 1.3, Vector3(cos(a), 3.0, sin(a)) * 2.0, 1.0, Vector3.ZERO, 9.0)


## 땅을 따라 퍼지는 고리. 그림 속 고리 반지름이 한 변의 0.42쯤이라 2.4배로 맞춘다.
func _ring(at: Vector2, r: float, color: Color) -> void:
	var p := Vector3(at.x, 0.15, at.y)
	fx.spawn(&"ring", p, color, r * 0.8, 0.4, SpriteFx.Face.GROUND, 3.0)
	fx.spawn(&"soft", p, Color(color, 0.2), r * 2.0, 0.3, SpriteFx.Face.GROUND, 1.2)


func _is_evo(id: StringName) -> bool:
	return Powers.DEFS.get(id, {}).get("evo", false)


## 합성 권능 낙하: 금빛 빛기둥과 땅에 크게 도는 마법진
func _evo_mark(at: Vector2, r: float, color: Color) -> void:
	_beam(at, EVO_GLOW, r * 1.2, 0.45)
	var p := Vector3(at.x, 0.13, at.y)
	fx.spawn(&"magic", p, Color(EVO_GLOW, 0.85), r * 3.0, 0.7, SpriteFx.Face.GROUND, 1.0, Vector3.ZERO, 2.0)
	fx.spawn(&"rune", p, Color(color.lightened(0.3), 0.8), r * 2.0, 0.6, SpriteFx.Face.GROUND, 1.0, Vector3.ZERO, -3.0)
	fx.burst(p + Vector3(0, 0.4, 0), EVO_GLOW, 14, 0.3, 7.0, 0.6)


## 벼락걸음 권능은 번개 빛, 나머지는 첫 원소 빛
func _power_color(id: StringName) -> Color:
	var d: Dictionary = Powers.DEFS.get(id, {})
	if d.is_empty() or d.spirit == &"bolt":
		return SPARK
	return Powers.EL_COLORS[d.el[0]]


func _thorns(at: Vector2, r: float, life: float, color: Color, evo := false) -> void:
	_zones.append({at = at, r = r, life = life, left = life, color = color, evo = evo})
	_ring(at, r, color)


func _puff(at: Vector3, color: Color, size: float) -> void:
	var n := int(clampf(size * 2.0, 4, 16))
	for i in n:
		var a := randf() * TAU
		var q := at + Vector3(cos(a), 0.4, sin(a)) * size * 0.35 * sqrt(randf())
		fx.spawn(&"smoke", q, Color(color, 0.7), size * randf_range(0.5, 0.9), randf_range(0.9, 1.4),
				SpriteFx.Face.CAMERA, 1.8, Vector3(0, randf_range(0.6, 1.6), 0), randf_range(-0.6, 0.6))
