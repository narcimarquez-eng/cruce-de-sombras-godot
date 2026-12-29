class_name TreeArchetypeBuilder
extends RefCounted
## Genera un par de ArrayMesh optimizados para GPU Instancing (MultiMeshInstance3D):
## - trunk_mesh: tronco retorcido con raíces acampanadas y 4 ramas principales (~320 tris).
## - canopy_mesh: copa frondosa de tarjetas cruzadas con normales volumétricas (~112 tris).


static func build_medieval_oak(seed_val: int = 1337) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val

	var trunk_st := SurfaceTool.new()
	trunk_st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Tronco principal retorcido (~6.4 m hasta horquilla)
	var trunk_pts: Array[Vector3] = [
		Vector3(0.0, -0.35, 0.0),
		Vector3(0.04, 0.85, -0.03),
		Vector3(0.11, 2.35, 0.06),
		Vector3(-0.04, 3.85, 0.14),
		Vector3(-0.12, 5.25, 0.04),
		Vector3(-0.05, 6.45, -0.06),
	]
	var trunk_rads: Array[float] = [0.64, 0.43, 0.35, 0.29, 0.23, 0.16]
	_add_tube(trunk_st, trunk_pts, trunk_rads, 7, 1.8)

	# 4 ramas principales ascendentes + puntos de anclaje para copa
	var crown_centers: Array[Vector3] = [Vector3(-0.05, 6.8, -0.05)]
	for b in range(4):
		var ang := float(b) * (TAU * 0.25) + rng.randf_range(-0.28, 0.28)
		var dir := Vector3(cos(ang), 0.0, sin(ang))
		var start_h := rng.randf_range(3.6, 4.6)
		var reach := rng.randf_range(2.2, 3.2)
		var top_h := start_h + rng.randf_range(2.4, 3.5)

		var p0 := Vector3(-0.04, start_h, 0.08)
		var p1 := p0 + dir * (reach * 0.45) + Vector3(0.0, (top_h - start_h) * 0.55, 0.0)
		var p2 := p0 + dir * reach + Vector3(rng.randf_range(-0.25, 0.25), top_h - start_h, rng.randf_range(-0.25, 0.25))
		_add_tube(trunk_st, [p0, p1, p2], [0.20, 0.13, 0.07], 5, 1.4)
		crown_centers.append(p2)
		crown_centers.append(p1.lerp(p2, 0.6) + Vector3(0.0, 0.65, 0.0))

	trunk_st.generate_normals()
	trunk_st.generate_tangents()
	var trunk_mesh := trunk_st.commit()

	# Copa frondosa: 28 tarjetas cruzadas agrupadas en los extremos de rama
	var canopy_st := SurfaceTool.new()
	canopy_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var canopy_center := Vector3(0.0, 6.4, 0.0)

	var total_cards := 28
	for i in range(total_cards):
		var anchor: Vector3 = crown_centers[i % crown_centers.size()]
		var offset := Vector3(
			rng.randf_range(-1.15, 1.15),
			rng.randf_range(-0.65, 1.10),
			rng.randf_range(-1.15, 1.15)
		)
		var center := anchor + offset
		var card_w := rng.randf_range(2.3, 3.5)
		var card_h := rng.randf_range(2.1, 3.2)
		var yaw := rng.randf_range(0.0, TAU)
		var pitch := rng.randf_range(-0.52, 0.52)
		var roll := rng.randf_range(-0.42, 0.42)
		var basis := Basis.from_euler(Vector3(pitch, yaw, roll))
		_add_foliage_card(canopy_st, center, basis, card_w, card_h, canopy_center)

	var canopy_mesh := canopy_st.commit()
	return {
		"trunk": trunk_mesh,
		"canopy": canopy_mesh,
	}


static func _add_tube(
	st: SurfaceTool,
	pts: Array[Vector3],
	rads: Array[float],
	sides: int,
	uv_meters: float
) -> void:
	var rings: Array = []
	var dist_acc: float = 0.0
	var v_coords: Array[float] = []

	for i in range(pts.size()):
		if i > 0:
			dist_acc += pts[i].distance_to(pts[i - 1])
		v_coords.append(dist_acc / uv_meters)

		var tangent: Vector3
		if i == 0:
			tangent = (pts[1] - pts[0]).normalized()
		elif i == pts.size() - 1:
			tangent = (pts[i] - pts[i - 1]).normalized()
		else:
			tangent = (pts[i + 1] - pts[i - 1]).normalized()

		var ref := Vector3.RIGHT if absf(tangent.dot(Vector3.RIGHT)) < 0.8 else Vector3.FORWARD
		var binorm := tangent.cross(ref).normalized()
		var norm := binorm.cross(tangent).normalized()
		var r: float = rads[i]

		var ring: Array[Vector3] = []
		for s in range(sides + 1):
			var a := (float(s) / float(sides)) * TAU
			ring.append(pts[i] + (norm * cos(a) + binorm * sin(a)) * r)
		rings.append(ring)

	for i in range(pts.size() - 1):
		var r0: Array = rings[i]
		var r1: Array = rings[i + 1]
		var v0: float = v_coords[i]
		var v1: float = v_coords[i + 1]
		for s in range(sides):
			var u0 := float(s) / float(sides)
			var u1 := float(s + 1) / float(sides)

			var p00: Vector3 = r0[s]
			var p10: Vector3 = r0[s + 1]
			var p01: Vector3 = r1[s]
			var p11: Vector3 = r1[s + 1]

			st.set_uv(Vector2(u0, v0))
			st.add_vertex(p00)
			st.set_uv(Vector2(u1, v0))
			st.add_vertex(p10)
			st.set_uv(Vector2(u0, v1))
			st.add_vertex(p01)

			st.set_uv(Vector2(u1, v0))
			st.add_vertex(p10)
			st.set_uv(Vector2(u1, v1))
			st.add_vertex(p11)
			st.set_uv(Vector2(u0, v1))
			st.add_vertex(p01)


static func _add_foliage_card(
	st: SurfaceTool,
	center: Vector3,
	basis: Basis,
	w: float,
	h: float,
	volume_center: Vector3
) -> void:
	var hw := w * 0.5
	var hh := h * 0.5
	var p0 := center + basis * Vector3(-hw, -hh, 0.0)
	var p1 := center + basis * Vector3(hw, -hh, 0.0)
	var p2 := center + basis * Vector3(hw, hh, 0.0)
	var p3 := center + basis * Vector3(-hw, hh, 0.0)

	# Normales volumétricas apuntando radialmente hacia fuera de la copa
	var n0 := (p0 - volume_center).normalized()
	var n1 := (p1 - volume_center).normalized()
	var n2 := (p2 - volume_center).normalized()
	var n3 := (p3 - volume_center).normalized()

	st.set_normal(n0); st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(p0)
	st.set_normal(n1); st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(p1)
	st.set_normal(n2); st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(p2)

	st.set_normal(n0); st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(p0)
	st.set_normal(n2); st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(p2)
	st.set_normal(n3); st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(p3)
