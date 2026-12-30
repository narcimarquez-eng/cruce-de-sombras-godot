extends Node
## Gestor de perfiles gráficos para Android (móvil/tablet Vulkan Mobile) y escritorio.

enum Preset {
	PERFORMANCE,
	BALANCED,
	HIGH,
}

signal preset_applied(preset: int, label: String)

var current_preset: int = Preset.BALANCED


func get_preset_label(preset: int = current_preset) -> String:
	match preset:
		Preset.PERFORMANCE:
			return "Rendimiento"
		Preset.BALANCED:
			return "Equilibrado"
		Preset.HIGH:
			return "Alto"
	return "Equilibrado"


func cycle_preset() -> void:
	var next_preset := (current_preset + 1) % 3
	apply_preset(next_preset)
	GameManager.save_settings()


func apply_preset(preset: int) -> void:
	current_preset = clampi(preset, Preset.PERFORMANCE, Preset.HIGH)
	var vp := get_viewport()
	if vp == null:
		return

	var shadow_dist := 52.0
	match current_preset:
		Preset.PERFORMANCE:
			vp.scaling_3d_scale = 0.78
			vp.msaa_3d = Viewport.MSAA_DISABLED
			RenderingServer.directional_shadow_atlas_set_size(1024, true)
			RenderingServer.directional_soft_shadow_filter_set_quality(
				RenderingServer.SHADOW_QUALITY_SOFT_LOW
			)
			shadow_dist = 36.0
		Preset.BALANCED:
			vp.scaling_3d_scale = 0.90 if OS.has_feature("mobile") else 1.0
			vp.msaa_3d = Viewport.MSAA_2X
			RenderingServer.directional_shadow_atlas_set_size(2048, true)
			RenderingServer.directional_soft_shadow_filter_set_quality(
				RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM
			)
			shadow_dist = 52.0
		Preset.HIGH:
			vp.scaling_3d_scale = 1.0
			vp.msaa_3d = Viewport.MSAA_4X if not OS.has_feature("mobile") else Viewport.MSAA_2X
			RenderingServer.directional_shadow_atlas_set_size(2048, true)
			RenderingServer.directional_soft_shadow_filter_set_quality(
				RenderingServer.SHADOW_QUALITY_SOFT_HIGH
			)
			shadow_dist = 60.0

	var root_scene := get_tree().current_scene
	if root_scene != null:
		var sun := root_scene.find_child("DirectionalLight3D", true, false) as DirectionalLight3D
		if sun != null:
			sun.directional_shadow_max_distance = shadow_dist

	MaterialLibrary.set_stochastic_enabled(current_preset != Preset.PERFORMANCE)
	var label := get_preset_label(current_preset)
	preset_applied.emit(current_preset, label)
	GameManager.quality_preset_changed.emit(label)
