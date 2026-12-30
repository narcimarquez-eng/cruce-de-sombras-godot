extends Node
## Coordinador global del Vertical Slice (estado de escena, calidad, audio y ajustes persistentes).

signal debug_toggled(enabled: bool)
signal quality_preset_changed(preset_name: String)

const SETTINGS_PATH := "user://settings.cfg"

var debug_overlay_enabled: bool = true
var active_terrain: Node = null


func _ready() -> void:
	var default_preset := RenderProfile.Preset.BALANCED if (OS.has_feature("mobile") or OS.has_feature("android")) else RenderProfile.Preset.HIGH
	var cfg := ConfigFile.new()
	var err := cfg.load(SETTINGS_PATH)
	if err == OK:
		var saved_preset := int(cfg.get_value("graphics", "quality_preset", default_preset))
		var saved_muted := bool(cfg.get_value("audio", "muted", false))
		RenderProfile.apply_preset(saved_preset)
		AudioManager.set_muted(saved_muted)
	else:
		RenderProfile.apply_preset(default_preset)


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("graphics", "quality_preset", RenderProfile.current_preset)
	cfg.set_value("audio", "muted", AudioManager.is_muted())
	cfg.save(SETTINGS_PATH)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_debug"):
		set_debug_overlay(not debug_overlay_enabled)


func set_debug_overlay(enabled: bool) -> void:
	debug_overlay_enabled = enabled
	debug_toggled.emit(debug_overlay_enabled)


func register_terrain(terrain_node: Node) -> void:
	active_terrain = terrain_node
