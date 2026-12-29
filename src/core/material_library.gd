extends Node
## Gestor centralizado de materiales PBR y del ShaderMaterial del terreno.
## Garantiza una sola instancia compartida por material (mínimos cambios de estado en GPU móvil).

const TERRAIN_SHADER_PATH := "res://src/shaders/terrain_splat_pbr.gdshader"
const FOLIAGE_SHADER_PATH := "res://src/shaders/foliage_wind.gdshader"
const ALBEDO_ARRAY_PATH := "res://assets/textures/terrain/arrays/terrain_albedo_array.png"
const NORMAL_ARRAY_PATH := "res://assets/textures/terrain/arrays/terrain_normal_array.png"
const ARMH_ARRAY_PATH := "res://assets/textures/terrain/arrays/terrain_armh_array.png"
const SPLATMAP_PATH := "res://assets/textures/masks/terrain_splatmap.png"
const MACRO_NOISE_PATH := "res://assets/textures/masks/macro_noise.png"

const OAK_BARK_COLOR := "res://assets/textures/foliage/bark/oak_color_1k.jpg"
const OAK_BARK_NORMAL := "res://assets/textures/foliage/bark/oak_normal_1k.jpg"
const OAK_BARK_ROUGH := "res://assets/textures/foliage/bark/oak_roughness_1k.jpg"
const OAK_BARK_AO := "res://assets/textures/foliage/bark/oak_ao_1k.jpg"
const OAK_LEAVES_TEX := "res://assets/textures/foliage/leaves/oak_color.png"
const BUSH_TEX := "res://assets/textures/foliage/leaves/bush_s01.png"

const ROCK_DIFF := "res://assets/textures/terrain/rock_face/diff.jpg"
const ROCK_NOR := "res://assets/textures/terrain/rock_face/nor.jpg"
const ROCK_ARM := "res://assets/textures/terrain/rock_face/arm.jpg"

const DARK_WOOD_DIFF := "res://assets/textures/architecture/dark_wood/diff.jpg"
const DARK_WOOD_NOR := "res://assets/textures/architecture/dark_wood/nor.jpg"
const DARK_WOOD_ARM := "res://assets/textures/architecture/dark_wood/arm.jpg"

var _terrain_material: ShaderMaterial = null
var _pbr_cache: Dictionary = {}
var _shader_cache: Dictionary = {}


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

	# Escalas físicas reales (1 unidad Godot = 1 metro):
	# Layer 0 Pradera (4.0m), Layer 1 Hojarasca (2.5m), Layer 2 Grava/Tierra (2.0m), Layer 3 Adoquín (2.0m)
	mat.set_shader_parameter("terrain_size_m", terrain_size_m)
	mat.set_shader_parameter("layer_tile_meters", Vector4(4.0, 2.5, 2.0, 2.0))
	mat.set_shader_parameter("rock_tile_meters", 3.5)
	mat.set_shader_parameter("height_blend_sharpness", 0.24)
	mat.set_shader_parameter("splat_edge_warp_m", 1.8)
	mat.set_shader_parameter("macro_scale_m", 34.0)
	mat.set_shader_parameter("macro_albedo_strength", 0.22)
	mat.set_shader_parameter("macro_roughness_strength", 0.14)
	mat.set_shader_parameter("slope_rock_start", 0.64)
	mat.set_shader_parameter("slope_rock_end", 0.84)
	mat.set_shader_parameter("normal_strength", 1.15)
	mat.set_shader_parameter("ao_strength", 0.85)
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
	uv_scale: Vector3 = Vector3.ONE
) -> StandardMaterial3D:
	if _pbr_cache.has(cache_key):
		return _pbr_cache[cache_key]

	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load(albedo_path)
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


func get_oak_bark_material() -> StandardMaterial3D:
	const KEY := "oak_bark"
	if _pbr_cache.has(KEY):
		return _pbr_cache[KEY]

	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load(OAK_BARK_COLOR)
	mat.albedo_color = Color(0.86, 0.80, 0.74, 1.0)
	mat.normal_enabled = true
	mat.normal_texture = load(OAK_BARK_NORMAL)
	mat.normal_scale = 1.2
	mat.roughness_texture = load(OAK_BARK_ROUGH)
	mat.roughness = 1.0
	mat.ao_enabled = true
	mat.ao_texture = load(OAK_BARK_AO)
	mat.ao_light_affect = 0.7
	mat.metallic = 0.0
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_pbr_cache[KEY] = mat
	return mat


func get_oak_leaves_material() -> ShaderMaterial:
	const KEY := "oak_leaves"
	if _shader_cache.has(KEY):
		return _shader_cache[KEY]

	var mat := ShaderMaterial.new()
	mat.shader = load(FOLIAGE_SHADER_PATH) as Shader
	mat.set_shader_parameter("use_albedo_tex", true)
	mat.set_shader_parameter("albedo_tex", load(OAK_LEAVES_TEX))
	mat.set_shader_parameter("alpha_scissor", 0.45)
	mat.set_shader_parameter("tint_color", Color(0.76, 0.78, 0.62, 1.0))
	mat.set_shader_parameter("backlight_color", Color(0.28, 0.29, 0.14, 1.0))
	mat.set_shader_parameter("roughness_value", 0.78)
	mat.set_shader_parameter("wind_speed", 1.15)
	mat.set_shader_parameter("wind_strength", 0.08)
	mat.set_shader_parameter("wind_gust_strength", 0.05)
	mat.set_shader_parameter("uv_sway_mode", 1.0)
	_shader_cache[KEY] = mat
	return mat


func get_shrub_material() -> ShaderMaterial:
	const KEY := "shrub_card"
	if _shader_cache.has(KEY):
		return _shader_cache[KEY]

	var mat := ShaderMaterial.new()
	mat.shader = load(FOLIAGE_SHADER_PATH) as Shader
	mat.set_shader_parameter("use_albedo_tex", true)
	mat.set_shader_parameter("albedo_tex", load(BUSH_TEX))
	mat.set_shader_parameter("alpha_scissor", 0.42)
	mat.set_shader_parameter("tint_color", Color(0.74, 0.72, 0.60, 1.0))
	mat.set_shader_parameter("backlight_color", Color(0.22, 0.25, 0.12, 1.0))
	mat.set_shader_parameter("roughness_value", 0.84)
	mat.set_shader_parameter("wind_speed", 1.45)
	mat.set_shader_parameter("wind_strength", 0.07)
	mat.set_shader_parameter("wind_gust_strength", 0.04)
	mat.set_shader_parameter("uv_sway_mode", 1.0)
	_shader_cache[KEY] = mat
	return mat


func get_grass_blade_material() -> ShaderMaterial:
	const KEY := "grass_blade"
	if _shader_cache.has(KEY):
		return _shader_cache[KEY]

	var mat := ShaderMaterial.new()
	mat.shader = load(FOLIAGE_SHADER_PATH) as Shader
	mat.set_shader_parameter("use_albedo_tex", false)
	mat.set_shader_parameter("tint_color", Color(0.95, 0.92, 0.85, 1.0))
	mat.set_shader_parameter("root_color", Color(0.11, 0.11, 0.055, 1.0))
	mat.set_shader_parameter("tip_color", Color(0.32, 0.31, 0.145, 1.0))
	mat.set_shader_parameter("backlight_color", Color(0.30, 0.29, 0.13, 1.0))
	mat.set_shader_parameter("roughness_value", 0.74)
	mat.set_shader_parameter("wind_speed", 1.65)
	mat.set_shader_parameter("wind_strength", 0.13)
	mat.set_shader_parameter("wind_gust_strength", 0.07)
	mat.set_shader_parameter("wind_world_scale", 0.28)
	mat.set_shader_parameter("uv_sway_mode", 0.0)
	_shader_cache[KEY] = mat
	return mat


func get_pebble_material() -> StandardMaterial3D:
	return get_pbr_standard_material("pebble_rock", ROCK_DIFF, ROCK_NOR, ROCK_ARM, Vector3(0.6, 0.6, 0.6))


func get_dark_wood_material() -> StandardMaterial3D:
	return get_pbr_standard_material("dark_wood", DARK_WOOD_DIFF, DARK_WOOD_NOR, DARK_WOOD_ARM, Vector3(1.0, 2.0, 1.0))
