class_name MacroVillage
extends Node3D
## Escala MACRO: arquitectura medieval de la aldea (plazoleta oeste), bosquete sombrío
## instanciado en GPU (robles PBR + pinos) y cinturón perimetral que enmarca el horizonte.

@export var terrain_path: NodePath

const CASA_ENTRAMADO := preload("res://assets/models/architecture/casa_entramado.glb")
const CASA_DOS_PLANTAS := preload("res://assets/models/architecture/casa_dos_plantas.glb")
const CASA_RUSTICA := preload("res://assets/models/architecture/casa_rustica.glb")
const MURO_PATIO := preload("res://assets/models/architecture/muro_patio.glb")
const FUENTE := preload("res://assets/models/architecture/fuente.glb")
const PINO_SCENE := preload("res://assets/models/foliage/pino.glb")
const TRONCO_CAIDO := preload("res://assets/models/foliage/tronco.glb")

var building_footprints: Array[Rect2] = []
var oak_count: int = 0
var pine_count: int = 0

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

	# Casas encuadrando la plazoleta oeste sin invadir la calzada empedrada
	_place_anchored_structure(
		village_root, "CasaEntramado", CASA_ENTRAMADO,
		Vector2(-32.0, -11.5), deg_to_rad(18.0), 1.0, Vector2(8.6, 9.2), Vector3(7.4, 9.0, 8.0), 0.28
	)
	_place_anchored_structure(
		village_root, "CasaDosPlantas", CASA_DOS_PLANTAS,
		Vector2(-41.5, 2.5), deg_to_rad(88.0), 1.0, Vector2(10.0, 9.5), Vector3(8.5, 8.2, 8.0), 0.30
	)
	_place_anchored_structure(
		village_root, "CasaRustica", CASA_RUSTICA,
		Vector2(-28.0, 14.5), deg_to_rad(175.0), 1.0, Vector2(9.2, 8.2), Vector3(8.0, 6.2, 7.0), 0.28
	)

	# Fuente central/borde norte de la plazoleta
	_place_anchored_structure(
		village_root, "FuentePlaza", FUENTE,
		Vector2(-27.0, 1.5), deg_to_rad(12.0), 1.0, Vector2(4.2, 4.2), Vector3(3.4, 3.0, 3.4), 0.22
	)

	# Muro de patio flanqueando el acceso a la aldea
	var wall_node := _instantiate_anchored("MuroAccesoAldea", MURO_PATIO, Vector2(-17.8, -10.8), deg_to_rad(-16.0), 0.85, 0.45, Vector2(7.0, 2.0))
	village_root.add_child(wall_node)
	_add_simple_box_collision(wall_node, Vector3(9.0, 2.0, 0.8), Vector3(0.0, 1.0, 0.0))


func _place_anchored_structure(
	parent: Node3D,
	node_name: String,
	scene: PackedScene,
	pos_xz: Vector2,
	yaw_rad: float,
	uniform_scale: float,
	footprint_size: Vector2,
	collision_size: Vector3,
	sink_m: float
) -> void:
	var inst := _instantiate_anchored(node_name, scene, pos_xz, yaw_rad, uniform_scale, sink_m, footprint_size)
	parent.add_child(inst)
	_add_simple_box_collision(inst, collision_size, Vector3(0.0, collision_size.y * 0.5, 0.0))

	building_footprints.append(Rect2(pos_xz - footprint_size * 0.5, footprint_size))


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

	var oak_transforms: Array[Transform3D] = []
	var pine_transforms: Array[Transform3D] = []
	var placed_xz: Array[Vector2] = []

	var collision_root := Node3D.new()
	collision_root.name = "TreeCollisions"
	add_child(collision_root)

	# 1. Robles medievales (bosque este + colinas perimetrales norte/sur)
	var oak_target := 32
	var attempts := 0
	while oak_transforms.size() < oak_target and attempts < 900:
		attempts += 1
		var is_perimeter := oak_transforms.size() >= 20
		var x: float
		var z: float
		if not is_perimeter:
			x = rng.randf_range(16.0, 66.0)
			z = rng.randf_range(-44.0, 44.0)
		else:
			var ang := rng.randf_range(0.0, TAU)
			var rad := rng.randf_range(44.0, 68.0)
			x = cos(ang) * rad
			z = sin(ang) * rad

		if not _can_place_tree(x, z, 6.2, placed_xz):
			continue

		var y := _terrain.get_height_at(x, z)
		var sc := rng.randf_range(0.82, 1.35)
		var basis := Basis.from_euler(Vector3(
			rng.randf_range(-0.07, 0.07),
			rng.randf_range(0.0, TAU),
			rng.randf_range(-0.07, 0.07)
		)).scaled(Vector3.ONE * sc)
		oak_transforms.append(Transform3D(basis, Vector3(x, y - 0.15, z)))
		placed_xz.append(Vector2(x, z))
		_add_trunk_collision(collision_root, Vector3(x, y, z), 0.42 * sc, 5.5 * sc)

	# 2. Pinos (bosque este y laderas de fondo para silueta vertical)
	var pine_target := 28
	attempts = 0
	while pine_transforms.size() < pine_target and attempts < 900:
		attempts += 1
		var ang := rng.randf_range(-PI, PI)
		var x: float
		var z: float
		if pine_transforms.size() < 16:
			x = rng.randf_range(20.0, 70.0)
			z = rng.randf_range(-56.0, 56.0)
		else:
			var rad := rng.randf_range(48.0, 72.0)
			x = cos(ang) * rad
			z = sin(ang) * rad

		if not _can_place_tree(x, z, 4.8, placed_xz):
			continue

		var y := _terrain.get_height_at(x, z)
		var sc := rng.randf_range(1.15, 2.05)
		var basis := Basis.from_euler(Vector3(
			rng.randf_range(-0.05, 0.05),
			rng.randf_range(0.0, TAU),
			rng.randf_range(-0.05, 0.05)
		)).scaled(Vector3.ONE * sc)
		pine_transforms.append(Transform3D(basis, Vector3(x, y - 0.12, z)))
		placed_xz.append(Vector2(x, z))
		_add_trunk_collision(collision_root, Vector3(x, y, z), 0.28 * sc, 5.0 * sc)

	# Instancing GPU de Robles (2 draw calls totales: tronco + copa)
	var oak_meshes := TreeArchetypeBuilder.build_medieval_oak(4217)
	oak_count = oak_transforms.size()
	_spawn_multimesh("OakTrunks", oak_meshes["trunk"], MaterialLibrary.get_oak_bark_material(), oak_transforms, GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
	_spawn_multimesh("OakCanopies", oak_meshes["canopy"], MaterialLibrary.get_oak_leaves_material(), oak_transforms, GeometryInstance3D.SHADOW_CASTING_SETTING_ON)

	# Instancing GPU de Pinos (1 draw call por superficie del .glb)
	pine_count = pine_transforms.size()
	var pine_mesh := _extract_first_mesh(PINO_SCENE)
	if pine_mesh != null:
		_spawn_multimesh("ForestPines", pine_mesh, null, pine_transforms, GeometryInstance3D.SHADOW_CASTING_SETTING_ON)

	# Tronco caído narrativo en el borde del camino este
	var log_pos := Vector2(22.0, 5.5)
	var log_inst := TRONCO_CAIDO.instantiate() as Node3D
	log_inst.name = "FallenForestLog"
	log_inst.position = Vector3(log_pos.x, _terrain.get_height_at(log_pos.x, log_pos.y) - 0.16, log_pos.y)
	log_inst.rotation = Vector3(0.04, deg_to_rad(32.0), 0.08)
	log_inst.scale = Vector3.ONE * 1.15
	add_child(log_inst)
	_add_simple_box_collision(log_inst, Vector3(3.4, 0.75, 0.85), Vector3(0.0, 0.38, 0.0))


func _can_place_tree(x: float, z: float, min_sep: float, existing: Array[Vector2]) -> bool:
	# Evitar cruce central y plazoleta de la aldea
	if Vector2(x, z).length() < 11.5:
		return false
	if Vector2((x + 28.0) / 1.15, (z - 2.0) / 0.95).length() < 17.5:
		return false

	for fp in building_footprints:
		if fp.grow(3.5).has_point(Vector2(x, z)):
			return false

	var n := _terrain.get_normal_at(x, z)
	if n.y < 0.78:
		return false

	var w := SurfaceRegistry.sample_weights(x, z)
	if (w["dirt"] + w["cobble"]) > 0.12:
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


func _extract_first_mesh(scene: PackedScene) -> Mesh:
	var root := scene.instantiate()
	var found: Mesh = _find_mesh_recursive(root)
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
