class_name Meshes
extends RefCounted
## 코드로 만드는 로우폴리 모양(꼭짓점 색). 그림 팩이 들어오기 전과 팩에 없는 것.


## 여러 원본 메시를 위치·색과 함께 하나로 합친다. parts: [{mesh, at: Vector3, color, scale?: Vector3, rot?: Vector3}]
static func merge(parts: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for part: Dictionary in parts:
		var src: Mesh = part.mesh
		var xf := Transform3D(Basis.from_euler(part.get("rot", Vector3.ZERO)).scaled(part.get("scale", Vector3.ONE)), part.at)
		var arrays := src.surface_get_arrays(0)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var color: Color = part.color
		var order := idx if not idx.is_empty() else PackedInt32Array(range(verts.size()))
		for i in order:
			st.set_color(color)
			st.set_normal((xf.basis * normals[i]).normalized())
			st.add_vertex(xf * verts[i])
	return st.commit()


static func cyl(top: float, bottom: float, h: float, sides := 6) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = h
	m.radial_segments = sides
	m.rings = 1
	return m


static func ball(r: float, seg := 8) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = seg
	m.rings = seg / 2
	return m


static func cube(size: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = size
	return m


## 침략자 종류별 몸(발이 y=0, 앞이 -z). 종류마다 옷·모자 색이 다르다.
static func invader(k: EnemySim.Kind) -> ArrayMesh:
	var skin := Color("#E8C39E")
	var coat: Color = [Color("#A33A2E"), Color("#C9A86A"), Color("#5B4A7A"), Color("#2B2B3A"), Color("#C9A13B"), Color("#D9763A"), Color("#4A5A6A"), Color("#3E6B3A"), Color("#2A2A2A")][k]
	var hat: Color = [Color("#2B2B3A"), Color("#6B4F2A"), Color("#8C8C96"), Color("#C9A13B"), Color("#F2E3A0"), Color("#F2E3A0"), Color("#9AA3AD"), Color("#2E4A2A"), Color("#8A3A2A")][k]
	var parts := [
		{mesh = cyl(0.07, 0.08, 0.36), at = Vector3(-0.1, 0.18, 0), color = Color("#3A3A44")},
		{mesh = cyl(0.07, 0.08, 0.36), at = Vector3(0.1, 0.18, 0), color = Color("#3A3A44")},
		{mesh = cyl(0.17, 0.24, 0.5), at = Vector3(0, 0.6, 0), color = coat},
		{mesh = ball(0.15), at = Vector3(0, 1.0, 0), color = skin},
		{mesh = cyl(0.06, 0.06, 0.42), at = Vector3(0.26, 0.62, 0), color = coat, rot = Vector3(0, 0, 0.25)},
		{mesh = cyl(0.06, 0.06, 0.42), at = Vector3(-0.26, 0.62, 0), color = coat, rot = Vector3(0, 0, -0.25)},
	]
	match k:
		EnemySim.Kind.SOLDIER:
			parts.append({mesh = cyl(0.12, 0.16, 0.16), at = Vector3(0, 1.17, 0), color = hat})
			parts.append({mesh = cyl(0.015, 0.015, 0.9), at = Vector3(0.32, 0.75, -0.1), color = Color("#5A4632"), rot = Vector3(0.3, 0, 0)})
		EnemySim.Kind.EXPLORER:
			parts.append({mesh = cyl(0.26, 0.26, 0.03), at = Vector3(0, 1.1, 0), color = hat})
			parts.append({mesh = cyl(0.11, 0.13, 0.12), at = Vector3(0, 1.17, 0), color = hat})
			parts.append({mesh = cube(Vector3(0.3, 0.34, 0.16)), at = Vector3(0, 0.66, 0.2), color = Color("#7A5A34")})
		EnemySim.Kind.BRUTE:
			parts.append({mesh = ball(0.18), at = Vector3(0, 1.08, 0), color = hat, scale = Vector3(1, 0.7, 1)})
			parts.append({mesh = cube(Vector3(0.6, 0.12, 0.3)), at = Vector3(0, 0.86, 0), color = hat})
		EnemySim.Kind.BOSS:
			parts.append({mesh = cyl(0.22, 0.12, 0.2), at = Vector3(0, 1.2, 0), color = hat, scale = Vector3(1.6, 1, 1)})
			parts.append({mesh = cube(Vector3(0.62, 0.7, 0.06)), at = Vector3(0, 0.62, 0.22), color = Color("#7A1E1E")})
		EnemySim.Kind.ELITE:
			parts.append({mesh = ball(0.19), at = Vector3(0, 1.08, 0), color = hat, scale = Vector3(1, 0.8, 1)})
			parts.append({mesh = cube(Vector3(0.56, 0.6, 0.05)), at = Vector3(0, 0.6, 0.22), color = Color("#E8E0C0")})
			parts.append({mesh = ball(0.12), at = Vector3(0.24, 0.86, 0), color = hat})
			parts.append({mesh = ball(0.12), at = Vector3(-0.24, 0.86, 0), color = hat})
		EnemySim.Kind.RUNNER:
			parts.append({mesh = cyl(0.16, 0.16, 0.05), at = Vector3(0, 1.06, 0), color = hat})
			parts.append({mesh = cube(Vector3(0.06, 0.04, 0.3)), at = Vector3(0, 1.06, 0.22), color = hat})
		EnemySim.Kind.SHIELD:
			parts.append({mesh = ball(0.18), at = Vector3(0, 1.06, 0), color = hat, scale = Vector3(1, 0.8, 1)})
			parts.append({mesh = cube(Vector3(0.66, 0.86, 0.08)), at = Vector3(0, 0.6, -0.32), color = Color("#B8B8C4")})
			parts.append({mesh = cube(Vector3(0.14, 0.7, 0.1)), at = Vector3(0, 0.6, -0.37), color = Color("#A33A2E")})
		EnemySim.Kind.ARCHER:
			parts.append({mesh = ball(0.18), at = Vector3(0, 1.04, 0.03), color = hat, scale = Vector3(1, 1.1, 1.1)})
			parts.append({mesh = cyl(0.02, 0.02, 0.9), at = Vector3(0.3, 0.7, -0.2), color = Color("#6B4F2A"), rot = Vector3(0, 0, 0.1)})
			parts.append({mesh = cube(Vector3(0.14, 0.42, 0.14)), at = Vector3(-0.1, 0.72, 0.22), color = Color("#7A5A34"), rot = Vector3(0, 0, 0.3)})
		EnemySim.Kind.BOMBER:
			parts.append({mesh = cyl(0.12, 0.15, 0.14), at = Vector3(0, 1.15, 0), color = hat})
			parts.append({mesh = ball(0.26), at = Vector3(0, 0.72, 0.28), color = Color("#1E1E24")})
			parts.append({mesh = ball(0.07), at = Vector3(0, 1.02, 0.32), color = Color("#FF9A3A")})
	return merge(parts)


static func rock() -> ArrayMesh:
	return merge([
		{mesh = ball(0.6, 5), at = Vector3(0, 0.25, 0), color = Color("#7D776C"), scale = Vector3(1.2, 0.7, 1.0)},
		{mesh = ball(0.35, 5), at = Vector3(0.5, 0.15, 0.3), color = Color("#6A655B")},
	])


static func reeds() -> ArrayMesh:
	var parts := []
	for i in 5:
		var a := i * 1.3
		parts.append({mesh = cyl(0.01, 0.04, 0.9), at = Vector3(cos(a) * 0.25, 0.45, sin(a) * 0.25), color = Color("#6E9A5A"), rot = Vector3(cos(a) * 0.2, 0, sin(a) * 0.2)})
	parts.append({mesh = cyl(0.05, 0.05, 0.2), at = Vector3(0.1, 0.9, 0), color = Color("#7A5A3A")})
	return merge(parts)


static func tree() -> ArrayMesh:
	return merge([
		{mesh = cyl(0.1, 0.14, 0.8), at = Vector3(0, 0.4, 0), color = Color("#6B4A2E")},
		{mesh = cyl(0.0, 0.8, 1.2, 7), at = Vector3(0, 1.2, 0), color = Color("#2F6B35")},
		{mesh = cyl(0.0, 0.6, 1.0, 7), at = Vector3(0, 1.85, 0), color = Color("#3C8040")},
	])


static func cactus() -> ArrayMesh:
	return merge([
		{mesh = cyl(0.14, 0.16, 1.1), at = Vector3(0, 0.55, 0), color = Color("#5E8F4A")},
		{mesh = cyl(0.09, 0.09, 0.4), at = Vector3(0.22, 0.7, 0), color = Color("#5E8F4A"), rot = Vector3(0, 0, -0.9)},
		{mesh = cyl(0.09, 0.09, 0.5), at = Vector3(0.32, 0.95, 0), color = Color("#5E8F4A")},
	])


## 정착지 단계별 모양(천막, 마을, 도시). 바닥이 y=0.
static func settlement(stage: int) -> ArrayMesh:
	var canvas := Color("#E8DCC0")
	var wall := Color("#C9A97A")
	var roof := Color("#9C3B2E")
	var parts := []
	match stage:
		0:
			parts.append({mesh = cyl(0.0, 0.9, 1.1, 5), at = Vector3(0, 0.55, 0), color = canvas})
			parts.append({mesh = cyl(0.02, 0.02, 1.6), at = Vector3(0, 0.8, 0), color = Color("#5A4632")})
			parts.append({mesh = cube(Vector3(0.35, 0.2, 0.02)), at = Vector3(0.18, 1.45, 0), color = Style.EMBER})
		1:
			for a in [Vector3(-0.8, 0, -0.4), Vector3(0.7, 0, -0.6), Vector3(0.0, 0, 0.7)]:
				parts.append({mesh = cube(Vector3(0.9, 0.7, 0.8)), at = a + Vector3(0, 0.35, 0), color = wall})
				parts.append({mesh = cyl(0.0, 0.75, 0.6, 4), at = a + Vector3(0, 1.0, 0), color = roof, rot = Vector3(0, PI / 4, 0)})
		_:
			for a in [Vector3(-1.2, 0, -0.9), Vector3(1.1, 0, -1.0), Vector3(-1.0, 0, 1.0), Vector3(1.2, 0, 0.9), Vector3(0, 0, 1.5)]:
				parts.append({mesh = cube(Vector3(0.9, 1.0, 0.9)), at = a + Vector3(0, 0.5, 0), color = wall})
				parts.append({mesh = cyl(0.0, 0.75, 0.6, 4), at = a + Vector3(0, 1.3, 0), color = roof, rot = Vector3(0, PI / 4, 0)})
			parts.append({mesh = cyl(0.45, 0.55, 2.6, 8), at = Vector3(0, 1.3, -0.1), color = Color("#B8B0A0")})
			parts.append({mesh = cyl(0.0, 0.65, 0.9, 8), at = Vector3(0, 3.05, -0.1), color = roof})
	return merge(parts)


## 섬사람 마을: 풀지붕 둥근 집 셋과 모닥불
static func village() -> ArrayMesh:
	var parts := []
	for a in [Vector3(-1.1, 0, -0.6), Vector3(1.0, 0, -0.8), Vector3(0.1, 0, 1.0)]:
		parts.append({mesh = cyl(0.62, 0.7, 0.6, 8), at = a + Vector3(0, 0.3, 0), color = Color("#B89A6A")})
		parts.append({mesh = cyl(0.0, 0.9, 0.8, 8), at = a + Vector3(0, 1.0, 0), color = Color("#B8862E")})
	parts.append({mesh = cyl(0.3, 0.35, 0.12, 6), at = Vector3(0, 0.06, -0.1), color = Color("#6E6A60")})
	parts.append({mesh = cyl(0.0, 0.18, 0.4, 5), at = Vector3(0, 0.3, -0.1), color = Color("#F29E4C")})
	return merge(parts)


## 섬사람 한 명
static func person() -> ArrayMesh:
	return merge([
		{mesh = cyl(0.12, 0.18, 0.55, 6), at = Vector3(0, 0.28, 0), color = Color("#3F9A8C")},
		{mesh = ball(0.13, 6), at = Vector3(0, 0.7, 0), color = Color("#D9B48A")},
	])


## 존재 토템: 돌기둥 + 떠 있는 결정(결정은 따로 빛나므로 여기선 기둥만)
static func totem() -> ArrayMesh:
	return merge([
		{mesh = cyl(0.35, 0.5, 0.3, 6), at = Vector3(0, 0.15, 0), color = Color("#6E6A60")},
		{mesh = cyl(0.18, 0.28, 1.4, 6), at = Vector3(0, 1.0, 0), color = Color("#8A857A")},
		{mesh = cyl(0.3, 0.2, 0.2, 6), at = Vector3(0, 1.8, 0), color = Color("#6E6A60")},
	])
