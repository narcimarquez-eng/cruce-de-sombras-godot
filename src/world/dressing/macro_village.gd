class_name MacroVillage
extends Node3D
## Escala MACRO: casas medievales horneadas desde `pueblo-casas.js` con materiales PBR 1K
## de Poly Haven, bosque real `@dgreenheck/ez-tree` instanciado en GPU (`roble_real`,
## `pino_acantilado`, `arce_rojo`) y cinturón perimetral para cerrar el horizonte.

@export var terrain_path: NodePath

const CASA_A := preload("res://assets/models/architecture/casa_pueblo_a.glb")
const CASA_B := preload("res://assets/models/architecture/casa_pueblo_b.glb")
const CASA_C := preload("res://assets/models/architecture/casa_pueblo_c.glb")
const MURO_PATIO := preload("res://assets/models/architecture/muro_patio.glb")
const FUENTE := preload("res://assets/models/architecture/fuente.glb")
const TRONCO_CAIDO := preload("res://assets/models/foliage/tronco.glb")

const EZ_OAK_0 := preload("res://assets/models/foliage/ez_oak_0.glb")
const EZ_OAK_1 := preload("res://assets/models/foliage/ez_oak_1.glb")
const EZ_PINE_0 := preload("res://assets/models/foliage/ez_pine_0.glb")
const EZ_MAPLE_0 := preload("res://assets/models/foliage/ez_maple_0.glb")

var building_footprints: Array[Rect2] = []
var oak_count: int = 0
var pine_count: int = 0
var maple_count: int = 0

var _terrain: TerrainController = null


func _ready() -> void:
	if not terrain_path.is_empty():
		_terrain = get_node_or_null(terrain_path) as TerrainController
	if _terrain == null:
		push_error("MacroVillage: terrain_path no asignado.")
		return

	_place_village_architecture()
	_place_forest_and_perimeter()


func _place_village_architecture() -> void:
	var village_root := Node3D.new()
	village_root.name = "VillageBuildings"
	add_child(village_root)

	var house_mats := MaterialLibrary.get_house_material_map()

	# Casas de pueblo-casas.js encuadrando la plazoleta oeste sin invadir la calzada
	_place_pueblo_house(
		village_root, "CasaPuebloA", CASA_A, house_mats,
		Vector2(-32.0, -11.5), deg_to_rad(18.0), Vector2(9.2, 8.4), Vector3(8.8, 8.2, 7.8), 0.30
	)
	_place_pueblo_house(
		village_root, "CasaPuebloB", CASA_B, house_mats,
		Vector2(-41.5, 2.5), deg_to_rad(88.0), Vector2(8.6, 8.2), Vector3(8.0, 9.2, 7.6), 0.30
	)
	_place_pueblo_house(
		village_root, "CasaPuebloC", CASA_C, house_mats,
		Vector2(-28.0, 14.5), deg_to_rad(175.0), Vector2(8.8, 7.8), Vector3(8.2, 9.2, 7.4), 0.30
	)

	# Fuente central de la plazoleta
	var fountain := _instantiate_anchored("FuentePlaza", FUENTE, Vector2(-27.0, 1.5), deg_to_rad(12.0), 1.0, 0.22, Vector2(4.2, 4.2))
	village_root.add_child(fountain)
	_add_simple_box_collision(fountain, Vector3(3.4, 3.0, 3.4), Vector3(0.0, 1.5, 0.0))
	building_footprints.append(Rect2(Vector2(-27.0, 1.5) - Vector2(2.3, 2.3), Vector2(4.6, 4.6)))

	# Muro de patio flanqueando el acceso a la aldea
	var wall_node := _instantiate_anchored("MuroAccesoAldea", MURO_PATIO, Vector2(-17.8, -10.8), deg_to_rad(-16.0), 0.85, 0.45, Vector2(7.0, 2.0))
	village_root.add_child(wall_node)
	_add_simple_box_collision(wall_node, Vector3(9.0, 2.0, 0.8), Vector3(0.0, 1.0, 0.0))


func _place_pueblo_house(
	parent: Node3D,
	node_name: String,
	scene: PackedScene,
	mat_map: Dictionary,
	pos_xz: Vector2,
	yaw_rad: float,
	footprint_size: Vector2,
	collision_size: Vector3,
	sink_m: float
) -> void:
	var inst := _instantiate_anchored(node_name, scene, pos_xz, yaw_rad, 1.0, sink_m, footprint_size)
	_apply_house_pbr_materials(inst, mat_map)
	parent.add_child(inst)
	_add_simple_box_collision(inst, collision_size, Vector3(0.0, collision_size.y * 0.5, 0.0))
	building_footprints.append(Rect2(pos_xz - footprint_size * 0.5, footprint_size))


func _apply_house_pbr_materials(node: Node, mat_map: Dictionary) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		var matched: Material = null
		# Buscar por nombre de nodo (slot exportado por bake_houses.mjs)
		for key in mat_map.keys():
			if mi.name == key or mi.name.begins_with(key):
				matched = mat_map[key]
				break
		if matched == null and mi.mesh != null and mi.mesh.get_surface_count() > 0:
			var sm := mi.mesh.surface_get_material(0)
			if sm != null:
				for key in mat_map.keys():
					if sm.resource_name == key or sm.resource_name.begins_with(key):
						matched = mat_map[key]
						break
		if matched != null:
			mi.material_override = matched
	for c in node.get_children():
		_apply_house_pbr_materials(c, mat_map)


func _instantiate_anchored(
	node_name: String,
	scene: PackedScene,
	pos_xz: Vector2,
	yaw_rad: float,
	uniform_scale: float,
	sink_m: float,
	footprint: Vector2
) -> Node3D:
	var hx := footprint.x * 0.45
	var hz := footprint.y * 0.45
	var min_y := minf(
		minf(_terrain.get_height_at(pos_xz.x - hx, pos_xz.y - hz), _terrain.get_height_at(pos_xz.x + hx, pos_xz.y - hz)),
		minf(_terrain.get_height_at(pos_xz.x - hx, pos_xz.y + hz), _terrain.get_height_at(pos_xz.x + hx, pos_xz.y + hz))
	)
	min_y = minf(min_y, _terrain.get_height_at(pos_xz.x, pos_xz.y))

	var inst := scene.instantiate() as Node3D
	inst.name = node_name
	inst.position = Vector3(pos_xz.x, min_y - sink_m, pos_xz.y)
	inst.rotation.y = yaw_rad
	inst.scale = Vector3.ONE * uniform_scale
	return inst


func _add_simple_box_collision(parent: Node3D, size: Vector3, center_offset: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = "StaticCollision"
	body.collision_layer = 2
	body.collision_mask = 0
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	col.shape = box
	col.position = center_offset
	body.add_child(col)
	parent.add_child(body)


func _place_forest_and_perimeter() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 202612

	var oak0_t: Array[Transform3D] = []
	var oak1_t: Array[Transform3D] = []
	var pine_t: Array[Transform3D] = []
	var maple_t: Array[Transform3D] = []
	var placed_xz: Array[Vector2] = []

	var collision_root := Node3D.new()
	collision_root.name = "TreeCollisions"
	add_child(collision_root)

	# 1. Robles monumentales EZ-Tree (bosque este + colinas perimetrales)
	var attempts := 0
	while (oak0_t.size() + oak1_t.size()) < 22 and attempts < 1000:
		attempts += 1
		var is_perimeter := (oak0_t.size() + oak1_t.size()) >= 14
		var x: float
		var z: float
		if not is_perimeter:
			x = rng.randf_range(16.0, 64.0)
			z = rng.randf_range(-42.0, 42.0)
		else:
			var ang := rng.randf_range(0.0, TAU)
			var rad := rng.randf_range(44.0, 68.0)
			x = cos(ang) * rad
			z = sin(ang) * rad

		if not _can_place_tree(x, z, 8.2, placed_xz):
			continue

		var y := _terrain.get_height_at(x, z)
		var sc := rng.randf_range(0.76, 1.12)
		var xform := _tree_transform(rng, x, y - 0.18, z, sc)
		if (oak0_t.size() + oak1_t.size()) % 2 == 0:
			oak0_t.append(xform)
		else:
			oak1_t.append(xform)
		placed_xz.append(Vector2(x, z))
		_add_trunk_collision(collision_root, Vector3(x, y, z), 0.44 * sc, 5.5 * sc)

	# 2. Pinos de acantilado EZ-Tree (bosque este y laderas de fondo)
	attempts = 0
	while pine_t.size() < 24 and attempts < 1000:
		attempts += 1
		var x: float
		var z: float
		if pine_t.size() < 13:
			x = rng.randf_range(20.0, 70.0)
			z = rng.randf_range(-56.0, 56.0)
		else:
			var ang := rng.randf_range(0.0, TAU)
			var rad := rng.randf_range(46.0, 72.0)
			x = cos(ang) * rad
			z = sin(ang) * rad

		if not _can_place_tree(x, z, 6.8, placed_xz):
			continue

		var y := _terrain.get_height_at(x, z)
		var sc := rng.randf_range(0.78, 1.18)
		pine_t.append(_tree_transform(rng, x, y - 0.18, z, sc))
		placed_xz.append(Vector2(x, z))
		_add_trunk_collision(collision_root, Vector3(x, y, z), 0.36 * sc, 6.0 * sc)

	# 3. Arces rojos otoñales EZ-Tree (acentos cálidos medievales junto al linde y cruce lejano)
	attempts = 0
	while maple_t.size() < 8 and attempts < 700:
		attempts += 1
		var ang := rng.randf_range(-PI, PI)
		var rad := rng.randf_range(18.0, 56.0)
		var x := cos(ang) * rad
		var z := sin(ang) * rad
		if not _can_place_tree(x, z, 7.6, placed_xz):
			continue
		var y := _terrain.get_height_at(x, z)
		var sc := rng.randf_range(0.72, 1.05)
		maple_t.append(_tree_transform(rng, x, y - 0.16, z, sc))
		placed_xz.append(Vector2(x, z))
		_add_trunk_collision(collision_root, Vector3(x, y, z), 0.38 * sc, 5.0 * sc)

	oak_count = oak0_t.size() + oak1_t.size()
	pine_count = pine_t.size()
	maple_count = maple_t.size()

	_spawn_ez_tree_archetype("Oak0", EZ_OAK_0, MaterialLibrary.get_oak_bark_material(), MaterialLibrary.get_oak_leaves_material(), oak0_t)
	_spawn_ez_tree_archetype("Oak1", EZ_OAK_1, MaterialLibrary.get_oak_bark_material(), MaterialLibrary.get_oak_leaves_material(), oak1_t)
	_spawn_ez_tree_archetype("Pine0", EZ_PINE_0, MaterialLibrary.get_pine_bark_material(), MaterialLibrary.get_pine_leaves_material(), pine_t)
	_spawn_ez_tree_archetype("Maple0", EZ_MAPLE_0, MaterialLibrary.get_oak_bark_material(), MaterialLibrary.get_maple_leaves_material(), maple_t)

	# Tronco caído narrativo en el borde del camino este
	var log_pos := Vector2(22.0, 5.5)
	var log_inst := TRONCO_CAIDO.instantiate() as Node3D
	log_inst.name = "FallenForestLog"
	log_inst.position = Vector3(log_pos.x, _terrain.get_height_at(log_pos.x, log_pos.y) - 0.16, log_pos.y)
	log_inst.rotation = Vector3(0.04, deg_to_rad(32.0), 0.08)
	log_inst.scale = Vector3.ONE * 1.15
	add_child(log_inst)
	_add_simple_box_collision(log_inst, Vector3(3.4, 0.75, 0.85), Vector3(0.0, 0.38, 0.0))


func _tree_transform(rng: RandomNumberGenerator, x: float, y: float, z: float, sc: float) -> Transform3D:
	var basis := Basis.from_euler(Vector3(
		rng.randf_range(-0.045, 0.045),
		rng.randf_range(0.0, TAU),
		rng.randf_range(-0.045, 0.045)
	)).scaled(Vector3.ONE * sc)
	return Transform3D(basis, Vector3(x, y, z))


func _spawn_ez_tree_archetype(
	prefix: String,
	scene: PackedScene,
	bark_mat: Material,
	leaves_mat: Material,
	transforms: Array[Transform3D]
) -> void:
	if transforms.is_empty():
		return
	var meshes := _extract_trunk_and_leaves(scene)
	if meshes["trunk"] != null:
		_spawn_multimesh(prefix + "Trunks", meshes["trunk"], bark_mat, transforms, GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
	if meshes["leaves"] != null:
		_spawn_multimesh(prefix + "Leaves", meshes["leaves"], leaves_mat, transforms, GeometryInstance3D.SHADOW_CASTING_SETTING_ON)


func _extract_trunk_and_leaves(scene: PackedScene) -> Dictionary:
	var out := {"trunk": null, "leaves": null}
	var root := scene.instantiate()
	_collect_named_meshes(root, out)
	root.queue_free()
	return out


func _collect_named_meshes(node: Node, out: Dictionary) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.name == "Trunk" and mi.mesh != null:
			out["trunk"] = mi.mesh
		elif mi.name == "Leaves" and mi.mesh != null:
			out["leaves"] = mi.mesh
	for c in node.get_children():
		_collect_named_meshes(c, out)


func _can_place_tree(x: float, z: float, min_sep: float, existing: Array[Vector2]) -> bool:
	if Vector2(x, z).length() < 12.5:
		return false
	if Vector2((x + 28.0) / 1.15, (z - 2.0) / 0.95).length() < 18.0:
		return false
	for fp in building_footprints:
		if fp.grow(4.2).has_point(Vector2(x, z)):
			return false
	var n := _terrain.get_normal_at(x, z)
	if n.y < 0.78:
		return false
	var w := SurfaceRegistry.sample_weights(x, z)
	if (w["dirt"] + w["cobble"]) > 0.10:
		return false
	var p := Vector2(x, z)
	for other in existing:
		if p.distance_squared_to(other) < min_sep * min_sep:
			return false
	return true


func _add_trunk_collision(parent: Node3D, base_pos: Vector3, radius: float, height: float) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	var col := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = radius
	cyl.height = height
	col.shape = cyl
	col.position = base_pos + Vector3(0.0, height * 0.5, 0.0)
	body.add_child(col)
	parent.add_child(body)


func _spawn_multimesh(
	node_name: String,
	mesh: Mesh,
	mat_override: Material,
	transforms: Array[Transform3D],
	shadow_mode: int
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
	mmi.material_override = mat_override
	mmi.cast_shadow = shadow_mode
	add_child(mmi)
	return mmi
