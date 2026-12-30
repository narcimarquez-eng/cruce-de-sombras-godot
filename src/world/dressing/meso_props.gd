class_name MesoProps
extends Node3D
## Escala MESO: hito indicador del cruce, 5 faroles diegéticos, vallas siguiendo caminos,
## rocas musgosas ancladas en taludes, barriles, cajas, banco, leñera y tocones.

@export var terrain_path: NodePath

const LANTERN_SCENE := preload("res://src/world/lighting/lantern_light.tscn")
const FENCE_SCENE := preload("res://assets/models/props/valla.glb")
const BOULDER_SCENE := preload("res://assets/models/props/boulder_01.glb")
const ROCK_MOSS_SCENE := preload("res://assets/models/props/rock_moss_set_01.glb")
const BARREL_SCENE := preload("res://assets/models/props/wine_barrel_01.glb")
const CRATE_SCENE := preload("res://assets/models/props/wooden_crate_01.glb")
const BENCH_SCENE := preload("res://assets/models/props/painted_wooden_bench.glb")
const WOODPILE_SCENE := preload("res://assets/models/props/lenera.glb")
const STUMP_SCENE := preload("res://assets/models/props/tocon.glb")

var _terrain: TerrainController = null


func _ready() -> void:
	if not terrain_path.is_empty():
		_terrain = get_node_or_null(terrain_path) as TerrainController
	if _terrain == null:
		push_error("MesoProps: terrain_path no asignado.")
		return

	_place_crossroads_signpost()
	_place_lanterns()
	_place_fences()
	_place_village_props()
	_place_rocks_and_stumps()


func _place_crossroads_signpost() -> void:
	var sign_node := CrossroadsSignpost.new()
	sign_node.name = "CrossroadsSignpost"
	sign_node.position = Vector3(0.0, _terrain.get_height_at(0.0, 0.0) - 0.05, 0.0)
	add_child(sign_node)


func _place_lanterns() -> void:
	var lantern_root := Node3D.new()
	lantern_root.name = "Lanterns"
	add_child(lantern_root)

	# 4 faroles de poste + 1 colgante en CrossroadsSignpost = 5 faroles totales (seguro en móvil)
	var positions: Array[Vector2] = [
		Vector2(-12.5, -3.6),
		Vector2(-18.2, 4.8),
		Vector2(-29.5, -2.2),
		Vector2(11.5, 4.0),
	]
	for i in range(positions.size()):
		var p := positions[i]
		var inst := LANTERN_SCENE.instantiate() as Node3D
		inst.name = "VillageLantern_%d" % i
		inst.position = Vector3(p.x, _terrain.get_height_at(p.x, p.y) - 0.08, p.y)
		lantern_root.add_child(inst)


func _place_fences() -> void:
	var fence_root := Node3D.new()
	fence_root.name = "Fences"
	add_child(fence_root)

	var dark_wood := MaterialLibrary.get_dark_wood_material()

	# valla.glb tiene longitud ~8.74m a lo largo de Z; colocadas fuera de calzadas, plaza y rocas
	var fence_specs := [
		{"pos": Vector2(-12.2, -5.6), "yaw": deg_to_rad(94.0)},
		{"pos": Vector2(-13.2, 4.6), "yaw": deg_to_rad(84.0)},
		{"pos": Vector2(13.2, -5.6), "yaw": deg_to_rad(82.0)},
		{"pos": Vector2(-39.5, -7.8), "yaw": deg_to_rad(104.0)},
		{"pos": Vector2(-19.5, 13.0), "yaw": deg_to_rad(132.0)},
	]
	for i in range(fence_specs.size()):
		var spec: Dictionary = fence_specs[i]
		var p: Vector2 = spec["pos"]
		var inst := FENCE_SCENE.instantiate() as Node3D
		inst.name = "Fence_%d" % i
		inst.position = Vector3(p.x, _terrain.get_height_at(p.x, p.y) - 0.14, p.y)
		inst.rotation.y = float(spec["yaw"])
		_apply_material_recursive(inst, dark_wood)
		fence_root.add_child(inst)
		_add_box_collider(inst, Vector3(0.32, 1.15, 8.4), Vector3(0.0, 0.55, 0.0))


func _apply_material_recursive(node: Node, mat: Material) -> void:
	if node is MeshInstance3D:
		(node as MeshInstance3D).material_override = mat
	for c in node.get_children():
		_apply_material_recursive(c, mat)


func _place_village_props() -> void:
	var props_root := Node3D.new()
	props_root.name = "VillageProps"
	add_child(props_root)

	# Banco junto a la fuente de la plazoleta
	_spawn_prop(props_root, "PlazaBench", BENCH_SCENE, Vector2(-24.2, -1.6), deg_to_rad(-38.0), 1.0, 0.04, Vector3(1.6, 0.85, 0.65))

	# Barriles y cajas junto a las fachadas de las casas
	var barrels: Array[Vector2] = [
		Vector2(-28.4, -7.8), Vector2(-27.6, -7.3),
		Vector2(-36.8, 0.8), Vector2(-36.2, 1.5),
		Vector2(-24.5, 10.6),
	]
	for i in range(barrels.size()):
		var b: Vector2 = barrels[i]
		_spawn_prop(props_root, "WineBarrel_%d" % i, BARREL_SCENE, b, float(i) * 0.9, 1.0, 0.03, Vector3(0.68, 0.92, 0.68))

	var crates := [
		{"pos": Vector2(-35.2, -7.5), "yaw": 0.35},
		{"pos": Vector2(-36.5, 5.1), "yaw": -0.22},
		{"pos": Vector2(-23.6, 10.2), "yaw": 0.68},
	]
	for i in range(crates.size()):
		var c: Dictionary = crates[i]
		_spawn_prop(props_root, "WoodenCrate_%d" % i, CRATE_SCENE, c["pos"], float(c["yaw"]), 1.0, 0.03, Vector3(0.9, 0.78, 0.7))

	# Leñera pegada a casa_rustica
	_spawn_prop(props_root, "WoodpileRustica", WOODPILE_SCENE, Vector2(-31.8, 12.2), deg_to_rad(84.0), 1.0, 0.08, Vector3(1.0, 1.6, 2.5))


func _place_rocks_and_stumps() -> void:
	var rocks_root := Node3D.new()
	rocks_root.name = "RocksAndStumps"
	add_child(rocks_root)

	var rng := RandomNumberGenerator.new()
	rng.seed = 84921

	# 16 rocas musgosas y cantos anclados (hundidos 20%) en taludes y bordes del cruce/bosque
	var placed := 0
	var attempts := 0
	var rock_coords: Array[Vector2] = [
		Vector2(6.5, -5.2),
		Vector2(7.8, 6.4),
		Vector2(-6.6, 8.2),
		Vector2(15.2, -8.5),
		Vector2(19.5, 11.2),
	]

	for p in rock_coords:
		var use_boulder := (placed % 2 == 0)
		var sc := rng.randf_range(0.72, 1.30)
		_spawn_rock(rocks_root, "AnchorRock_%d" % placed, BOULDER_SCENE if use_boulder else ROCK_MOSS_SCENE, p, rng.randf_range(0.0, TAU), sc)
		placed += 1

	while placed < 16 and attempts < 600:
		attempts += 1
		var x := rng.randf_range(-58.0, 62.0)
		var z := rng.randf_range(-52.0, 52.0)
		if Vector2(x, z).length() < 9.5:
			continue
		if Vector2(x + 28.0, z - 2.0).length() < 16.5:
			continue
		var w := SurfaceRegistry.sample_weights(x, z)
		if (w["dirt"] + w["cobble"]) > 0.14:
			continue
		var n := _terrain.get_normal_at(x, z)
		# Priorizar taludes y linde del bosque
		if n.y > 0.90 and w["forest"] < 0.25:
			continue

		var use_boulder := rng.randf() < 0.55
		var sc := rng.randf_range(0.65, 1.65)
		_spawn_rock(rocks_root, "Rock_%d" % placed, BOULDER_SCENE if use_boulder else ROCK_MOSS_SCENE, Vector2(x, z), rng.randf_range(0.0, TAU), sc)
		placed += 1

	# 4 tocones en el borde del bosque (bien asentados con sink=0.22)
	var stumps: Array[Vector2] = [
		Vector2(14.5, 6.8),
		Vector2(18.0, -4.6),
		Vector2(24.5, -10.2),
		Vector2(27.0, 12.6),
	]
	for i in range(stumps.size()):
		var s := stumps[i]
		_spawn_prop(rocks_root, "Stump_%d" % i, STUMP_SCENE, s, rng.randf_range(0.0, TAU), rng.randf_range(0.95, 1.25), 0.22, Vector3(1.1, 0.9, 0.9))


func _spawn_rock(parent: Node3D, node_name: String, scene: PackedScene, pos_xz: Vector2, yaw: float, sc: float) -> void:
	var inst := scene.instantiate() as Node3D
	inst.name = node_name
	var y := _terrain.get_height_at(pos_xz.x, pos_xz.y)
	inst.position = Vector3(pos_xz.x, y - 0.35 * sc, pos_xz.y)
	inst.rotation = Vector3(0.0, yaw, 0.0)
	inst.scale = Vector3.ONE * sc
	parent.add_child(inst)
	_add_box_collider(inst, Vector3(1.4, 1.1, 1.3), Vector3(0.0, 0.55, 0.0))


func _spawn_prop(
	parent: Node3D,
	node_name: String,
	scene: PackedScene,
	pos_xz: Vector2,
	yaw: float,
	sc: float,
	sink: float,
	col_size: Vector3
) -> void:
	var inst := scene.instantiate() as Node3D
	inst.name = node_name
	inst.position = Vector3(pos_xz.x, _terrain.get_height_at(pos_xz.x, pos_xz.y) - sink, pos_xz.y)
	inst.rotation.y = yaw
	inst.scale = Vector3.ONE * sc
	parent.add_child(inst)
	_add_box_collider(inst, col_size, Vector3(0.0, col_size.y * 0.5, 0.0))


func _add_box_collider(parent: Node3D, size: Vector3, offset: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	col.shape = box
	col.position = offset
	body.add_child(col)
	parent.add_child(body)
