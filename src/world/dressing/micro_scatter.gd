class_name MicroScatter
extends Node3D
## Escala MICRO (GPU Instancing): 3 MultiMeshInstance3D (3 draw calls totales)
## guiados por el splatmap y la pendiente, con densidad adaptable al perfil Android.

@export var terrain_path: NodePath
@export var macro_village_path: NodePath

@export var max_grass_instances: int = 3200
@export var max_shrub_instances: int = 260
@export var max_pebble_instances: int = 550

var _terrain: TerrainController = null
var _macro_village: MacroVillage = null
var _grass_mmi: MultiMeshInstance3D = null
var _shrub_mmi: MultiMeshInstance3D = null
var _pebble_mmi: MultiMeshInstance3D = null


func _ready() -> void:
	if not terrain_path.is_empty():
		_terrain = get_node_or_null(terrain_path) as TerrainController
	if not macro_village_path.is_empty():
		_macro_village = get_node_or_null(macro_village_path) as MacroVillage
	if _terrain == null:
		push_error("MicroScatter: terrain_path no asignado.")
		return

	_build_grass_scatter()
	_build_shrub_scatter()
	_build_pebble_scatter()

	RenderProfile.preset_applied.connect(_on_preset_applied)
	_apply_density_for_preset(RenderProfile.current_preset)


func _on_preset_applied(preset: int, _label: String) -> void:
	_apply_density_for_preset(preset)


func _apply_density_for_preset(preset: int) -> void:
	var factor := 0.75
	match preset:
		RenderProfile.Preset.PERFORMANCE:
			factor = 0.45
		RenderProfile.Preset.BALANCED:
			factor = 0.75
		RenderProfile.Preset.HIGH:
			factor = 1.0

	if _grass_mmi != null:
		_grass_mmi.multimesh.visible_instance_count = int(_grass_mmi.multimesh.instance_count * factor)
	if _shrub_mmi != null:
		_shrub_mmi.multimesh.visible_instance_count = int(_shrub_mmi.multimesh.instance_count * factor)
	if _pebble_mmi != null:
		_pebble_mmi.multimesh.visible_instance_count = int(_pebble_mmi.multimesh.instance_count * factor)


func _inside_building(x: float, z: float, margin: float = 0.8) -> bool:
	if _macro_village == null:
		return false
	var p := Vector2(x, z)
	for fp in _macro_village.building_footprints:
		if fp.grow(margin).has_point(p):
			return true
	return false


func _build_grass_scatter() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 31001
	var transforms: Array[Transform3D] = []
	var attempts := 0
	var max_attempts := max_grass_instances * 6

	while transforms.size() < max_grass_instances and attempts < max_attempts:
		attempts += 1
		var x := rng.randf_range(-62.0, 62.0)
		var z := rng.randf_range(-56.0, 56.0)
		if _inside_building(x, z, 0.8):
			continue
		var w := SurfaceRegistry.sample_weights(x, z)
		if w["grass"] <= 0.35 or (w["dirt"] + w["cobble"]) >= 0.15:
			continue
		var n := _terrain.get_normal_at(x, z)
		if n.y <= 0.82:
			continue
		var y := _terrain.get_height_at(x, z)
		var sc_y := rng.randf_range(0.75, 1.45)
		var sc_xz := rng.randf_range(0.80, 1.35)
		var basis := Basis.from_euler(Vector3(0.0, rng.randf_range(0.0, TAU), 0.0)).scaled(Vector3(sc_xz, sc_y, sc_xz))
		transforms.append(Transform3D(basis, Vector3(x, y - 0.03, z)))

	_grass_mmi = _create_mmi("GrassMultiMesh", _build_grass_clump_mesh(), MaterialLibrary.get_grass_blade_material(), transforms, 48.0)


func _build_shrub_scatter() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 32002
	var transforms: Array[Transform3D] = []
	var attempts := 0
	var max_attempts := max_shrub_instances * 14

	while transforms.size() < max_shrub_instances and attempts < max_attempts:
		attempts += 1
		var x := rng.randf_range(-62.0, 64.0)
		var z := rng.randf_range(-54.0, 54.0)
		if _inside_building(x, z, 1.2):
			continue
		var w := SurfaceRegistry.sample_weights(x, z)
		if (w["dirt"] + w["cobble"]) > 0.10:
			continue
		# Concentrar en linde del bosque y zonas de pendiente/transición
		var n := _terrain.get_normal_at(x, z)
		if w["forest"] < 0.25 and n.y > 0.90:
			continue
		if n.y < 0.72:
			continue
		var y := _terrain.get_height_at(x, z)
		var sc := rng.randf_range(0.75, 1.55)
		var basis := Basis.from_euler(Vector3(0.0, rng.randf_range(0.0, TAU), 0.0)).scaled(Vector3.ONE * sc)
		transforms.append(Transform3D(basis, Vector3(x, y - 0.06, z)))

	_shrub_mmi = _create_mmi("ShrubMultiMesh", _build_shrub_card_mesh(), MaterialLibrary.get_shrub_material(), transforms, 65.0)


func _build_pebble_scatter() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 33003
	var transforms: Array[Transform3D] = []
	var attempts := 0
	var max_attempts := max_pebble_instances * 14

	while transforms.size() < max_pebble_instances and attempts < max_attempts:
		attempts += 1
		var x := rng.randf_range(-55.0, 55.0)
		var z := rng.randf_range(-46.0, 46.0)
		if _inside_building(x, z, 0.4):
			continue
		var w := SurfaceRegistry.sample_weights(x, z)
		var n := _terrain.get_normal_at(x, z)
		if w["dirt"] <= 0.18 and w["cobble"] <= 0.15 and n.y > 0.84:
			continue
		var y := _terrain.get_height_at(x, z)
		var sc := Vector3(rng.randf_range(0.08, 0.22), rng.randf_range(0.05, 0.12), rng.randf_range(0.08, 0.22))
		var basis := Basis.from_euler(Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(0.0, TAU), rng.randf_range(-0.3, 0.3))).scaled(sc)
		transforms.append(Transform3D(basis, Vector3(x, y - sc.y * 0.25, z)))

	var pebble_mesh := SphereMesh.new()
	pebble_mesh.radius = 0.5
	pebble_mesh.height = 1.0
	pebble_mesh.radial_segments = 6
	pebble_mesh.rings = 3
	_pebble_mmi = _create_mmi("PebbleMultiMesh", pebble_mesh, MaterialLibrary.get_pebble_material(), transforms, 36.0)


func _create_mmi(
	node_name: String,
	mesh: Mesh,
	material: Material,
	transforms: Array[Transform3D],
	vis_end: float
) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.instance_count = transforms.size()
	mm.mesh = mesh
	for i in range(transforms.size()):
		mm.set_instance_transform(i, transforms[i])

	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	mmi.material_override = material
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = vis_end
	mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	add_child(mmi)
	return mmi


func _build_grass_clump_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# 4 briznas curvas cruzadas (opacas, sin alpha-overdraw en móvil)
	var angles := [0.0, 0.78, 1.57, 2.35]
	var offsets := [Vector3(-0.08, 0.0, 0.02), Vector3(0.07, 0.0, -0.05), Vector3(0.02, 0.0, 0.09), Vector3(-0.05, 0.0, -0.08)]
	for i in range(4):
		var a: float = angles[i]
		var b := Basis.from_euler(Vector3(0.0, a, 0.0))
		var o: Vector3 = offsets[i]
		var h := 0.42 + float(i % 2) * 0.14
		var bend := 0.12 + float((i + 1) % 2) * 0.06
		var w0 := 0.065
		var w1 := 0.036

		var p0 := o + b * Vector3(-w0, 0.0, 0.0)
		var p1 := o + b * Vector3(w0, 0.0, 0.0)
		var p2 := o + b * Vector3(-w1, h * 0.52, bend * 0.35)
		var p3 := o + b * Vector3(w1, h * 0.52, bend * 0.35)
		var tip := o + b * Vector3(0.0, h, bend)

		st.set_color(Color(0.0, 0.0, 0.0)); st.set_normal(Vector3.UP); st.add_vertex(p0)
		st.set_color(Color(0.0, 0.0, 0.0)); st.set_normal(Vector3.UP); st.add_vertex(p1)
		st.set_color(Color(0.55, 0.0, 0.0)); st.set_normal(Vector3.UP); st.add_vertex(p2)

		st.set_color(Color(0.0, 0.0, 0.0)); st.set_normal(Vector3.UP); st.add_vertex(p1)
		st.set_color(Color(0.55, 0.0, 0.0)); st.set_normal(Vector3.UP); st.add_vertex(p3)
		st.set_color(Color(0.55, 0.0, 0.0)); st.set_normal(Vector3.UP); st.add_vertex(p2)

		st.set_color(Color(0.55, 0.0, 0.0)); st.set_normal(Vector3.UP); st.add_vertex(p2)
		st.set_color(Color(0.55, 0.0, 0.0)); st.set_normal(Vector3.UP); st.add_vertex(p3)
		st.set_color(Color(1.0, 0.0, 0.0)); st.set_normal(Vector3.UP); st.add_vertex(tip)

	return st.commit()


func _build_shrub_card_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# 3 tarjetas cruzadas en estrella (1.2m ancho x 1.05m alto)
	for i in range(3):
		var yaw := float(i) * (PI / 3.0)
		var b := Basis.from_euler(Vector3(0.0, yaw, 0.0))
		var hw := 0.62
		var hh := 1.05
		var p0 := b * Vector3(-hw, 0.0, 0.0)
		var p1 := b * Vector3(hw, 0.0, 0.0)
		var p2 := b * Vector3(hw, hh, 0.0)
		var p3 := b * Vector3(-hw, hh, 0.0)

		st.set_normal(Vector3.UP); st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(p0)
		st.set_normal(Vector3.UP); st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(p1)
		st.set_normal(Vector3.UP); st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(p2)

		st.set_normal(Vector3.UP); st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(p0)
		st.set_normal(Vector3.UP); st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(p2)
		st.set_normal(Vector3.UP); st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(p3)

	return st.commit()
