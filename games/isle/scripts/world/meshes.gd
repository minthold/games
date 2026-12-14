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
	var coat: Color = [Color("#A33A2E"), Color("#C9A86A"), Color("#5B4A7A"), Color("#2B2B3A")][k]
	var hat: Color = [Color("#2B2B3A"), Color("#6B4F2A"), Color("#8C8C96"), Color("#C9A13B")][k]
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
	return merge(parts)
