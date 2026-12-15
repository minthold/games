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


## 존재 토템: 돌기둥 + 떠 있는 결정(결정은 따로 빛나므로 여기선 기둥만)
static func totem() -> ArrayMesh:
	return merge([
		{mesh = cyl(0.35, 0.5, 0.3, 6), at = Vector3(0, 0.15, 0), color = Color("#6E6A60")},
		{mesh = cyl(0.18, 0.28, 1.4, 6), at = Vector3(0, 1.0, 0), color = Color("#8A857A")},
		{mesh = cyl(0.3, 0.2, 0.2, 6), at = Vector3(0, 1.8, 0), color = Color("#6E6A60")},
	])
