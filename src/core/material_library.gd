extends Node
## Gestor centralizado de materiales PBR y del ShaderMaterial del terreno.
## Garantiza una sola instancia compartida por material (mínimos cambios de estado en GPU móvil).

const TERRAIN_SHADER_PATH := "res://src/shaders/terrain_splat_pbr.gdshader"
const ALBEDO_ARRAY_PATH := "res://assets/textures/terrain/arrays/terrain_albedo_array.png"
const NORMAL_ARRAY_PATH := "res://assets/textures/terrain/arrays/terrain_normal_array.png"
const ARMH_ARRAY_PATH := "res://assets/textures/terrain/arrays/terrain_armh_array.png"
const SPLATMAP_PATH := "res://assets/textures/masks/terrain_splatmap.png"
const MACRO_NOISE_PATH := "res://assets/textures/masks/macro_noise.png"

var _terrain_material: ShaderMaterial = null
var _pbr_cache: Dictionary = {}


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
