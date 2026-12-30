extends Node
## Gestor centralizado de materiales PBR, terreno, casas medievales, árboles EZ-Tree y flora WeedsJS.
## Garantiza una sola instancia compartida por material (mínimos cambios de estado en GPU móvil).

const TERRAIN_SHADER_PATH := "res://src/shaders/terrain_splat_pbr.gdshader"
const FOLIAGE_SHADER_PATH := "res://src/shaders/foliage_wind.gdshader"
const WEEDS_SHADER_PATH := "res://src/shaders/weeds_wind.gdshader"

const ALBEDO_ARRAY_PATH := "res://assets/textures/terrain/arrays/terrain_albedo_array.png"
const NORMAL_ARRAY_PATH := "res://assets/textures/terrain/arrays/terrain_normal_array.png"
const ARMH_ARRAY_PATH := "res://assets/textures/terrain/arrays/terrain_armh_array.png"
const SPLATMAP_PATH := "res://assets/textures/masks/terrain_splatmap.png"
const MACRO_NOISE_PATH := "res://assets/textures/masks/macro_noise.png"

const OAK_BARK_COLOR := "res://assets/textures/foliage/bark/oak_color_1k.jpg"
const OAK_BARK_NORMAL := "res://assets/textures/foliage/bark/oak_normal_1k.jpg"
const OAK_BARK_ROUGH := "res://assets/textures/foliage/bark/oak_roughness_1k.jpg"
const OAK_BARK_AO := "res://assets/textures/foliage/bark/oak_ao_1k.jpg"

const PINE_BARK_COLOR := "res://assets/textures/foliage/bark/pine_color_1k.jpg"
const PINE_BARK_NORMAL := "res://assets/textures/foliage/bark/pine_normal_1k.jpg"
const PINE_BARK_ROUGH := "res://assets/textures/foliage/bark/pine_roughness_1k.jpg"
const PINE_BARK_AO := "res://assets/textures/foliage/bark/pine_ao_1k.jpg"

const OAK_LEAVES_TEX := "res://assets/textures/foliage/leaves/oak_color.png"
const PINE_LEAVES_TEX := "res://assets/textures/foliage/leaves/pine_color.png"
const ASH_LEAVES_TEX := "res://assets/textures/foliage/leaves/ash_color.png"

const ROCK_DIFF := "res://assets/textures/terrain/rock_face/diff.jpg"
const ROCK_NOR := "res://assets/textures/terrain/rock_face/nor.jpg"
const ROCK_ARM := "res://assets/textures/terrain/rock_face/arm.jpg"

const ARCH_BASE := "res://assets/textures/architecture/"

var _terrain_material: ShaderMaterial = null
var _pbr_cache: Dictionary = {}
var _shader_cache: Dictionary = {}
var _house_mat_map: Dictionary = {}


func get_terrain_material(terrain_size_m: float = 160.0) -> ShaderMaterial:
	if _terrain_material != null:
		return _terrain_material

	var shader := load(TERRAIN_SHADER_PATH) as Shader
	var mat := ShaderMaterial.new()
	mat.shader = shader

	mat.set_shader_parameter("albedo_array", load(ALBEDO_ARRAY_PATH))
	mat.set_shader_parameter("normal_array", load(NORMAL_ARRAY_PATH))
	mat.set_shader_parameter("armh_array", load(ARMH_ARRAY_PATH))
	mat.set_shader_parameter("splatmap_tex", load(SPLATMAP_PATH))
	mat.set_shader_parameter("macro_noise_tex", load(MACRO_NOISE_PATH))

	mat.set_shader_parameter("terrain_size_m", terrain_size_m)
	mat.set_shader_parameter("layer_tile_meters", Vector4(4.0, 2.5, 2.0, 2.0))
	mat.set_shader_parameter("rock_tile_meters", 3.5)
	mat.set_shader_parameter("height_blend_sharpness", 0.075)
	mat.set_shader_parameter("splat_edge_warp_m", 2.6)
	mat.set_shader_parameter("macro_scale_m", 34.0)
	mat.set_shader_parameter("macro_albedo_strength", 0.24)
	mat.set_shader_parameter("macro_roughness_strength", 0.14)
	mat.set_shader_parameter("slope_rock_start", 0.64)
	mat.set_shader_parameter("slope_rock_end", 0.84)
	mat.set_shader_parameter("normal_strength", 1.25)
	mat.set_shader_parameter("ao_strength", 0.90)
	mat.set_shader_parameter("enable_stochastic_uv", true)

	_terrain_material = mat
	return _terrain_material


func set_stochastic_enabled(enabled: bool) -> void:
	if _terrain_material != null:
		_terrain_material.set_shader_parameter("enable_stochastic_uv", enabled)


func get_pbr_standard_material(
	cache_key: String,
	albedo_path: String,
	normal_path: String,
	arm_path: String,
	uv_scale: Vector3 = Vector3.ONE,
	albedo_tint: Color = Color.WHITE,
	use_vertex_colors: bool = false
) -> StandardMaterial3D:
	if _pbr_cache.has(cache_key):
		return _pbr_cache[cache_key]

	var mat := StandardMaterial3D.new()
	mat.albedo_color = albedo_tint
	mat.albedo_texture = load(albedo_path)
	mat.vertex_color_use_as_albedo = use_vertex_colors
	mat.normal_enabled = true
	mat.normal_texture = load(normal_path)

	var arm_tex: Texture2D = load(arm_path)
	mat.ao_enabled = true
	mat.ao_texture = arm_tex
	mat.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	mat.roughness_texture = arm_tex
	mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	mat.metallic = 1.0
	mat.metallic_texture = arm_tex
	mat.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	mat.uv1_scale = uv_scale
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	_pbr_cache[cache_key] = mat
	return mat


func get_house_material_map() -> Dictionary:
	if not _house_mat_map.is_empty():
		return _house_mat_map

	var c_muro := get_pbr_standard_material(
		"house_plaster", ARCH_BASE + "plastered_wall/diff.jpg",
		ARCH_BASE + "plastered_wall/nor.jpg", ARCH_BASE + "plastered_wall/arm.jpg",
		Vector3(0.85, 0.85, 0.85), Color(0.88, 0.84, 0.78), true
	)
	var c_piedra := get_pbr_standard_material(
		"house_stone", ARCH_BASE + "medieval_blocks_05/diff.jpg",
		ARCH_BASE + "medieval_blocks_05/nor.jpg", ARCH_BASE + "medieval_blocks_05/arm.jpg",
		Vector3(0.95, 0.95, 0.95), Color(0.86, 0.84, 0.80), true
	)
	var c_madera := get_pbr_standard_material(
		"house_wood", ARCH_BASE + "dark_wood/diff.jpg",
		ARCH_BASE + "dark_wood/nor.jpg", ARCH_BASE + "dark_wood/arm.jpg",
		Vector3(1.0, 1.0, 1.0), Color(0.92, 0.84, 0.74), true
	)
	var c_teja0 := get_pbr_standard_material(
		"house_slate_roof", ARCH_BASE + "roof_slates_02/diff.jpg",
		ARCH_BASE + "roof_slates_02/nor.jpg", ARCH_BASE + "roof_slates_02/arm.jpg",
		Vector3(1.15, 1.15, 1.15), Color(0.82, 0.84, 0.88), true
	)
	var c_teja1 := get_pbr_standard_material(
		"house_clay_roof", ARCH_BASE + "clay_roof_tiles_02/diff.jpg",
		ARCH_BASE + "clay_roof_tiles_02/nor.jpg", ARCH_BASE + "clay_roof_tiles_02/arm.jpg",
		Vector3(1.15, 1.15, 1.15), Color(0.85, 0.76, 0.68), true
	)
	var c_teja2 := get_pbr_standard_material(
		"house_aged_roof", ARCH_BASE + "clay_roof_tiles_02/diff.jpg",
		ARCH_BASE + "clay_roof_tiles_02/nor.jpg", ARCH_BASE + "clay_roof_tiles_02/arm.jpg",
		Vector3(1.25, 1.25, 1.25), Color(0.70, 0.64, 0.54), true
	)
	var hierro := get_pbr_standard_material(
		"house_iron", ARCH_BASE + "metal_plate/diff.jpg",
		ARCH_BASE + "metal_plate/nor.jpg", ARCH_BASE + "metal_plate/arm.jpg",
		Vector3(1.0, 1.0, 1.0), Color(0.35, 0.36, 0.38), false
	)

	var c_cristal := _build_leaded_window_material()

	var color_mat := StandardMaterial3D.new()
	color_mat.vertex_color_use_as_albedo = true
	color_mat.albedo_color = Color(0.82, 0.78, 0.74, 1.0)
	color_mat.roughness = 0.88
	color_mat.metallic = 0.0

	var c_hoja := StandardMaterial3D.new()
	c_hoja.vertex_color_use_as_albedo = true
	c_hoja.albedo_color = Color(0.34, 0.42, 0.22, 1.0)
	c_hoja.roughness = 0.90
	c_hoja.cull_mode = BaseMaterial3D.CULL_DISABLED

	_house_mat_map = {
		"cMuro": c_muro,
		"cPiedra": c_piedra,
		"piedra": c_piedra,
		"cMadera": c_madera,
		"cTeja0": c_teja0,
		"cTeja1": c_teja1,
		"cTeja2": c_teja2,
		"hierro": hierro,
		"cCristal": c_cristal,
		"color": color_mat,
		"cHoja": c_hoja,
	}
	return _house_mat_map


func get_oak_bark_material() -> StandardMaterial3D:
	const KEY := "oak_bark"
	if _pbr_cache.has(KEY):
		return _pbr_cache[KEY]

	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load(OAK_BARK_COLOR)
	mat.albedo_color = Color(0.76, 0.70, 0.64, 1.0)
	mat.normal_enabled = true
	mat.normal_texture = load(OAK_BARK_NORMAL)
	mat.normal_scale = 1.25
	mat.roughness_texture = load(OAK_BARK_ROUGH)
	mat.roughness = 1.0
	mat.ao_enabled = true
	mat.ao_texture = load(OAK_BARK_AO)
	mat.ao_light_affect = 0.75
	mat.metallic = 0.0
	mat.uv1_scale = Vector3(1.4, 5.2, 1.0)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_pbr_cache[KEY] = mat
	return mat


func get_pine_bark_material() -> StandardMaterial3D:
	const KEY := "pine_bark"
	if _pbr_cache.has(KEY):
		return _pbr_cache[KEY]

	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load(PINE_BARK_COLOR)
	mat.albedo_color = Color(0.72, 0.62, 0.54, 1.0)
	mat.normal_enabled = true
	mat.normal_texture = load(PINE_BARK_NORMAL)
	mat.normal_scale = 1.3
	mat.roughness_texture = load(PINE_BARK_ROUGH)
	mat.roughness = 1.0
	mat.ao_enabled = true
	mat.ao_texture = load(PINE_BARK_AO)
	mat.ao_light_affect = 0.75
	mat.metallic = 0.0
	mat.uv1_scale = Vector3(1.4, 6.5, 1.0)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_pbr_cache[KEY] = mat
	return mat


func _build_ez_leaves_mat(key: String, tex_path: String, tint: Color, scissor: float, wind_str: float) -> ShaderMaterial:
	if _shader_cache.has(key):
		return _shader_cache[key]
	var mat := ShaderMaterial.new()
	mat.shader = load(FOLIAGE_SHADER_PATH) as Shader
	mat.set_shader_parameter("albedo_tex", load(tex_path))
	mat.set_shader_parameter("alpha_scissor", scissor)
	mat.set_shader_parameter("tint_color", tint)
	mat.set_shader_parameter("wind_speed", 1.05)
	mat.set_shader_parameter("wind_strength", wind_str)
	_shader_cache[key] = mat
	return mat


func get_oak_leaves_material() -> ShaderMaterial:
	return _build_ez_leaves_mat("oak_leaves", OAK_LEAVES_TEX, Color(0.66, 0.70, 0.50), 0.44, 0.06)


func get_pine_leaves_material() -> ShaderMaterial:
	return _build_ez_leaves_mat("pine_leaves", PINE_LEAVES_TEX, Color(0.56, 0.62, 0.48), 0.42, 0.045)


func get_maple_leaves_material() -> ShaderMaterial:
	return _build_ez_leaves_mat("maple_leaves", ASH_LEAVES_TEX, Color(0.76, 0.42, 0.24), 0.44, 0.065)


func _build_weeds_mat(key: String, tint: Color, h_inv: float, wind_str: float, root_ao: float) -> ShaderMaterial:
	if _shader_cache.has(key):
		return _shader_cache[key]
	var mat := ShaderMaterial.new()
	mat.shader = load(WEEDS_SHADER_PATH) as Shader
	mat.set_shader_parameter("tint_color", tint)
	mat.set_shader_parameter("height_inv", h_inv)
	mat.set_shader_parameter("wind_speed", 1.45)
	mat.set_shader_parameter("wind_strength", wind_str)
	mat.set_shader_parameter("root_ao_darkness", root_ao)
	_shader_cache[key] = mat
	return mat


func get_weeds_grass_material() -> ShaderMaterial:
	return _build_weeds_mat("weeds_grass", Color(0.84, 0.85, 0.68), 1.65, 0.075, 0.42)


func get_weeds_fern_material() -> ShaderMaterial:
	return _build_weeds_mat("weeds_fern", Color(0.76, 0.80, 0.62), 1.25, 0.065, 0.38)


func get_pebble_material() -> StandardMaterial3D:
	return get_pbr_standard_material(
		"pebble_rock_dark", ROCK_DIFF, ROCK_NOR, ROCK_ARM,
		Vector3(0.7, 0.7, 0.7), Color(0.40, 0.38, 0.34), false
	)


func get_dark_wood_material() -> StandardMaterial3D:
	return get_pbr_standard_material(
		"dark_wood_oak", ARCH_BASE + "dark_wood/diff.jpg",
		ARCH_BASE + "dark_wood/nor.jpg", ARCH_BASE + "dark_wood/arm.jpg",
		Vector3(1.0, 1.5, 1.0), Color(0.56, 0.56, 0.52), false
	)


func get_wall_stone_material() -> StandardMaterial3D:
	const KEY := "wall_stone_triplanar"
	if _pbr_cache.has(KEY):
		return _pbr_cache[KEY]
	var mat := get_pbr_standard_material(
		KEY, ARCH_BASE + "medieval_blocks_05/diff.jpg",
		ARCH_BASE + "medieval_blocks_05/nor.jpg", ARCH_BASE + "medieval_blocks_05/arm.jpg",
		Vector3(0.45, 0.45, 0.45), Color(0.76, 0.74, 0.70), false
	)
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = false
	return mat


func _build_leaded_window_material() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.16, 0.14, 0.13, 1.0)
	mat.roughness = 0.22
	mat.metallic = 0.35
	mat.emission_enabled = true
	mat.emission = Color(0.95, 0.56, 0.22, 1.0)
	mat.emission_energy_multiplier = 0.42
	return mat
