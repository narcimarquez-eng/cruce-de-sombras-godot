class_name TerrainController
extends Node3D
## Orquesta el terreno del Vertical Slice: construye chunks, aplica el ShaderMaterial PBR
## compartido y enlaza el SurfaceRegistry para consultas semánticas.

@export var heightmap_texture: Texture2D = preload("res://assets/textures/masks/terrain_heightmap.png")
@export var splatmap_texture: Texture2D = preload("res://assets/textures/masks/terrain_splatmap.png")
@export var terrain_size_m: float = 160.0
@export var max_height_m: float = 20.0
@export var chunks_per_axis: int = 4
@export var cells_per_chunk: int = 40

var mesh_builder: TerrainMeshBuilder


func _ready() -> void:
	mesh_builder = TerrainMeshBuilder.new()
	mesh_builder.name = "Chunks"
	mesh_builder.heightmap_texture = heightmap_texture
	mesh_builder.terrain_size_m = terrain_size_m
	mesh_builder.max_height_m = max_height_m
	mesh_builder.chunks_per_axis = chunks_per_axis
	mesh_builder.cells_per_chunk = cells_per_chunk
	add_child(mesh_builder)

	var mat := MaterialLibrary.get_terrain_material(terrain_size_m)
	mesh_builder.build(mat)
	SurfaceRegistry.bind_splatmap(splatmap_texture, terrain_size_m)
	GameManager.register_terrain(self)


func get_height_at(world_x: float, world_z: float) -> float:
	if mesh_builder == null:
		return 0.0
	return mesh_builder.get_height_at(world_x, world_z)


func get_normal_at(world_x: float, world_z: float) -> Vector3:
	if mesh_builder == null:
		return Vector3.UP
	return mesh_builder.get_normal_at(world_x, world_z)
