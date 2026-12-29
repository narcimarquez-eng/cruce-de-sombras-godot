extends Node
## Coordinador global del Vertical Slice (estado de escena, calidad y telemetría).

signal debug_toggled(enabled: bool)
signal quality_preset_changed(preset_name: String)

var debug_overlay_enabled: bool = true
var active_terrain: Node = null


func _ready() -> void:
	# En Android empezamos en perfil Equilibrado; en escritorio en Alto.
	if OS.has_feature("mobile") or OS.has_feature("android"):
		RenderProfile.apply_preset(RenderProfile.Preset.BALANCED)
	else:
		RenderProfile.apply_preset(RenderProfile.Preset.HIGH)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_debug"):
		set_debug_overlay(not debug_overlay_enabled)


func set_debug_overlay(enabled: bool) -> void:
	debug_overlay_enabled = enabled
	debug_toggled.emit(debug_overlay_enabled)


func register_terrain(terrain_node: Node) -> void:
	active_terrain = terrain_node
