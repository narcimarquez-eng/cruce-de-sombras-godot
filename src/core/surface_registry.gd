extends Node
## Registro semántico de superficies del terreno.
## Permite consultar en cualquier (x, z) qué capa domina (pasos, polvo, IA, vegetación instanciada).

enum SurfaceType {
	GRASS,
	FOREST_FLOOR,
	DIRT_ROAD,
	COBBLESTONE,
	ROCK_SLOPE,
}

const SURFACE_NAMES := {
	SurfaceType.GRASS: "Pradera",
	SurfaceType.FOREST_FLOOR: "Hojarasca / Bosque",
	SurfaceType.DIRT_ROAD: "Camino de Tierra y Grava",
	SurfaceType.COBBLESTONE: "Calzada Empedrada",
	SurfaceType.ROCK_SLOPE: "Roca de Talud",
}

var _splat_image: Image = null
var _terrain_size_m: float = 160.0


func bind_splatmap(splat_tex: Texture2D, terrain_size_m: float) -> void:
	_terrain_size_m = terrain_size_m
	if splat_tex != null:
		_splat_image = splat_tex.get_image()


func sample_weights(world_x: float, world_z: float) -> Dictionary:
	if _splat_image == null:
		return {"grass": 1.0, "forest": 0.0, "dirt": 0.0, "cobble": 0.0, "damp": 0.25}

	var u := clampf((world_x / _terrain_size_m) + 0.5, 0.0, 0.9999)
	var v := clampf((world_z / _terrain_size_m) + 0.5, 0.0, 0.9999)
	var px := int(u * float(_splat_image.get_width()))
	var py := int(v * float(_splat_image.get_height()))
	var c := _splat_image.get_pixel(px, py)
	var grass := maxf(0.0, 1.0 - (c.r + c.g + c.b))
	return {
		"grass": grass,
		"forest": c.r,
		"dirt": c.g,
		"cobble": c.b,
		"damp": c.a,
	}


func get_surface_at(world_x: float, world_z: float, world_normal_y: float = 1.0) -> int:
	if world_normal_y < 0.72:
		return SurfaceType.ROCK_SLOPE

	var w := sample_weights(world_x, world_z)
	var best_type := SurfaceType.GRASS
	var best_w: float = w["grass"]
	if w["forest"] > best_w:
		best_w = w["forest"]
		best_type = SurfaceType.FOREST_FLOOR
	if w["dirt"] > best_w:
		best_w = w["dirt"]
		best_type = SurfaceType.DIRT_ROAD
	if w["cobble"] > best_w:
		best_type = SurfaceType.COBBLESTONE
	return best_type


func get_surface_name(surface_type: int) -> String:
	return SURFACE_NAMES.get(surface_type, "Desconocido")
