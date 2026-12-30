class_name MicroScatter
extends Node3D
## Escala MICRO (GPU Instancing con vegetación botánica real de WeedsJS):
## 5 MultiMeshInstance3D (5 draw calls totales) guiados por el splatmap y la pendiente,
## con densidad adaptable dinámicamente al perfil gráfico Android.

@export var terrain_path: NodePath
@export var macro_village_path: NodePath

@export var max_meadow_instances: int = 2400
@export var max_hay_instances: int = 900
@export var max_fern_a_instances: int = 180
@export var max_fern_b_instances: int = 180
@export var max_shrub_instances: int = 220
@export var max_pebble_instances: int = 380

const MEADOW_SCENE := preload("res://assets/models/foliage/weed_grass_meadow.glb")
const HAY_SCENE := preload("res://assets/models/foliage/weed_grass_hay.glb")
const FERN_A_SCENE := preload("res://assets/models/foliage/weed_fern_wood_a.glb")
const FERN_B_SCENE := preload("res://assets/models/foliage/weed_fern_wood_b.glb")
const SHRUB_SCENE := preload("res://assets/models/foliage/weed_shrub_yarrow.glb")

var _terrain: TerrainController = null
var _macro_village: MacroVillage = null
var _managed_mmis: Array[MultiMeshInstance3D] = []


func _ready() -> void:
	if not terrain_path.is_empty():
		_terrain = get_node_or_null(terrain_path) as TerrainController
	if not macro_village_path.is_empty():
		_macro_village = get_node_or_null(macro_village_path) as MacroVillage
	if _terrain == null:
		push_error("MicroScatter: terrain_path no asignado.")
		return

	_managed_mmis.clear()
	_build_meadow_scatter()
	_build_hay_scatter()
	_build_fern_scatter()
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

	for mmi in _managed_mmis:
		if mmi != null and mmi.multimesh != null:
			mmi.multimesh.visible_instance_count = int(mmi.multimesh.instance_count * factor)


func _inside_building(x: float, z: float, margin: float = 0.9) -> bool:
	if _macro_village == null:
		return false
	var p := Vector2(x, z)
	for fp in _macro_village.building_footprints:
		if fp.grow(margin).has_point(p):
			return true
	return false


func _build_meadow_scatter() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 31001
	var transforms: Array[Transform3D] = []
	var attempts := 0
	var max_attempts := max_meadow_instances * 7

	while transforms.size() < max_meadow_instances and attempts < max_attempts:
		attempts += 1
		var x := rng.randf_range(-58.0, 58.0)
		var z := rng.randf_range(-52.0, 52.0)
		if _inside_building(x, z, 0.9):
			continue
		var w := SurfaceRegistry.sample_weights(x, z)
		if w["grass"] <= 0.34 or (w["dirt"] + w["cobble"]) >= 0.14:
			continue
		var n := _terrain.get_normal_at(x, z)
		if n.y <= 0.80:
			continue
		var y := _terrain.get_height_at(x, z)
		var sc_xz := rng.randf_range(0.95, 1.55)
		var sc_y := rng.randf_range(0.85, 1.40)
		var basis := Basis.from_euler(Vector3(0.0, rng.randf_range(0.0, TAU), 0.0)).scaled(Vector3(sc_xz, sc_y, sc_xz))
		transforms.append(Transform3D(basis, Vector3(x, y - 0.04, z)))

	_create_mmi("GrassMeadowMultiMesh", _extract_mesh(MEADOW_SCENE), MaterialLibrary.get_weeds_grass_material(), transforms, 42.0)


func _build_hay_scatter() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 31505
	var transforms: Array[Transform3D] = []
	var attempts := 0
	var max_attempts := max_hay_instances * 12

	while transforms.size() < max_hay_instances and attempts < max_attempts:
		attempts += 1
		var x := rng.randf_range(-56.0, 58.0)
		var z := rng.randf_range(-50.0, 50.0)
		if _inside_building(x, z, 1.0):
			continue
		var w := SurfaceRegistry.sample_weights(x, z)
		# Concentrar en hombros/linderos de camino y claros secos
		if (w["dirt"] + w["cobble"]) > 0.18 or w["grass"] < 0.25:
			continue
		var n := _terrain.get_normal_at(x, z)
		if n.y <= 0.78:
			continue
		var y := _terrain.get_height_at(x, z)
		var sc := rng.randf_range(0.75, 1.20)
		var basis := Basis.from_euler(Vector3(0.0, rng.randf_range(0.0, TAU), 0.0)).scaled(Vector3(sc, sc, sc))
		transforms.append(Transform3D(basis, Vector3(x, y - 0.04, z)))

	_create_mmi("GrassHayMultiMesh", _extract_mesh(HAY_SCENE), MaterialLibrary.get_weeds_grass_material(), transforms, 38.0)


func _build_fern_scatter() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 32002
	var t_a: Array[Transform3D] = []
	var t_b: Array[Transform3D] = []
	var total := max_fern_a_instances + max_fern_b_instances
	var attempts := 0

	while (t_a.size() + t_b.size()) < total and attempts < total * 14:
		attempts += 1
		var x := rng.randf_range(-54.0, 64.0)
		var z := rng.randf_range(-50.0, 50.0)
		if _inside_building(x, z, 1.2):
			continue
		var w := SurfaceRegistry.sample_weights(x, z)
		if (w["dirt"] + w["cobble"]) > 0.10:
			continue
		var n := _terrain.get_normal_at(x, z)
		if w["forest"] < 0.22 and n.y > 0.89:
			continue
		if n.y < 0.72:
			continue
		var y := _terrain.get_height_at(x, z)
		var sc := rng.randf_range(0.82, 1.38)
		var basis := Basis.from_euler(Vector3(0.0, rng.randf_range(0.0, TAU), 0.0)).scaled(Vector3.ONE * sc)
		var xf := Transform3D(basis, Vector3(x, y - 0.05, z))
		if t_a.size() <= t_b.size():
			t_a.append(xf)
		else:
			t_b.append(xf)

	_create_mmi("FernAMultiMesh", _extract_mesh(FERN_A_SCENE), MaterialLibrary.get_weeds_fern_material(), t_a, 55.0)
	_create_mmi("FernBMultiMesh", _extract_mesh(FERN_B_SCENE), MaterialLibrary.get_weeds_fern_material(), t_b, 55.0)


func _build_shrub_scatter() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 32555
	var transforms: Array[Transform3D] = []
	var attempts := 0

	while transforms.size() < max_shrub_instances and attempts < max_shrub_instances * 14:
		attempts += 1
		var x := rng.randf_range(-56.0, 60.0)
		var z := rng.randf_range(-48.0, 48.0)
		if _inside_building(x, z, 1.2):
			continue
		var w := SurfaceRegistry.sample_weights(x, z)
		if (w["dirt"] + w["cobble"]) > 0.10:
			continue
		var n := _terrain.get_normal_at(x, z)
		if n.y < 0.76:
			continue
		var y := _terrain.get_height_at(x, z)
		var sc := rng.randf_range(0.95, 1.55)
		var basis := Basis.from_euler(Vector3(0.0, rng.randf_range(0.0, TAU), 0.0)).scaled(Vector3.ONE * sc)
		transforms.append(Transform3D(basis, Vector3(x, y - 0.04, z)))

	_create_mmi("ShrubMultiMesh", _extract_mesh(SHRUB_SCENE), MaterialLibrary.get_weeds_fern_material(), transforms, 50.0)


func _build_pebble_scatter() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 33003
	var transforms: Array[Transform3D] = []
	var attempts := 0

	while transforms.size() < max_pebble_instances and attempts < max_pebble_instances * 18:
		attempts += 1
		var x := rng.randf_range(-55.0, 55.0)
		var z := rng.randf_range(-46.0, 46.0)
		if _inside_building(x, z, 0.6):
			continue
		var w := SurfaceRegistry.sample_weights(x, z)
		var n := _terrain.get_normal_at(x, z)
		# Restringir estrictamente a arcenes de tierra o taludes (nunca sobre el adoquín!)
		if w["cobble"] >= 0.15:
			continue
		if w["dirt"] <= 0.22 and n.y >= 0.85:
			continue
		var y := _terrain.get_height_at(x, z)
		var sc := Vector3(rng.randf_range(0.07, 0.19), rng.randf_range(0.04, 0.10), rng.randf_range(0.07, 0.18))
		var basis := Basis.from_euler(Vector3(rng.randf_range(-0.35, 0.35), rng.randf_range(0.0, TAU), rng.randf_range(-0.35, 0.35))).scaled(sc)
		transforms.append(Transform3D(basis, Vector3(x, y - sc.y * 0.32, z)))

	var pebble_mesh := SphereMesh.new()
	pebble_mesh.radius = 0.48
	pebble_mesh.height = 0.85
	pebble_mesh.radial_segments = 6
	pebble_mesh.rings = 3
	_create_mmi("PebbleMultiMesh", pebble_mesh, MaterialLibrary.get_pebble_material(), transforms, 36.0)


func _create_mmi(
	node_name: String,
	mesh: Mesh,
	material: Material,
	transforms: Array[Transform3D],
	vis_end: float
) -> MultiMeshInstance3D:
	if mesh == null or transforms.is_empty():
		return null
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
	_managed_mmis.append(mmi)
	return mmi


func _extract_mesh(scene: PackedScene) -> Mesh:
	var root := scene.instantiate()
	var found := _find_mesh_recursive(root)
	root.queue_free()
	return found


func _find_mesh_recursive(node: Node) -> Mesh:
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		return (node as MeshInstance3D).mesh
	for c in node.get_children():
		var m := _find_mesh_recursive(c)
		if m != null:
			return m
	return null
