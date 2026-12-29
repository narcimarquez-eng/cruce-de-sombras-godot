extends CanvasLayer
## Overlay táctil de diagnóstico y vistas rápidas para validar Hito 1 en móvil/tablet Android.

@export var preview_camera_path: NodePath
@export var terrain_path: NodePath

var _preview_camera: SlicePreviewCamera = null
var _terrain: TerrainController = null
var _update_accum: float = 0.0

@onready var telemetry_panel: PanelContainer = $RootMargin/TopRow/TelemetryPanel
@onready var telemetry_label: Label = $RootMargin/TopRow/TelemetryPanel/TelemetryMargin/TelemetryLabel
@onready var quality_button: Button = $RootMargin/TopRow/RightControls/QualityButton
@onready var toggle_info_button: Button = $RootMargin/TopRow/RightControls/ToggleInfoButton


func _ready() -> void:
	if not preview_camera_path.is_empty():
		_preview_camera = get_node_or_null(preview_camera_path) as SlicePreviewCamera
	if not terrain_path.is_empty():
		_terrain = get_node_or_null(terrain_path) as TerrainController

	GameManager.debug_toggled.connect(_on_debug_toggled)
	RenderProfile.preset_applied.connect(_on_preset_applied)

	_connect_view_button("RootMargin/BottomBar/BtnCrossroads", "crossroads")
	_connect_view_button("RootMargin/BottomBar/BtnVillage", "village_road")
	_connect_view_button("RootMargin/BottomBar/BtnForest", "forest_edge")
	_connect_view_button("RootMargin/BottomBar/BtnDetail", "blend_detail")
	_connect_view_button("RootMargin/BottomBar/BtnOverview", "overview")

	quality_button.pressed.connect(func() -> void: RenderProfile.cycle_preset())
	toggle_info_button.pressed.connect(func() -> void: GameManager.set_debug_overlay(not GameManager.debug_overlay_enabled))

	_on_preset_applied(RenderProfile.current_preset, RenderProfile.get_preset_label())
	_on_debug_toggled(GameManager.debug_overlay_enabled)


func _connect_view_button(node_path: String, view_id: String) -> void:
	var btn := get_node_or_null(node_path) as Button
	if btn != null:
		btn.pressed.connect(func() -> void:
			if _preview_camera != null:
				_preview_camera.go_to_viewpoint(view_id, false)
		)


func _on_debug_toggled(enabled: bool) -> void:
	telemetry_panel.visible = enabled


func _on_preset_applied(_preset: int, label: String) -> void:
	quality_button.text = "Calidad: %s" % label


func _process(delta: float) -> void:
	if not telemetry_panel.visible:
		return
	_update_accum += delta
	if _update_accum < 0.2:
		return
	_update_accum = 0.0

	var fps := Engine.get_frames_per_second()
	var draw_calls := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var primitives := int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	var vram_mb := Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0

	var focus := Vector3.ZERO
	var ground_h := 0.0
	var surface_name := "—"
	if _preview_camera != null:
		focus = _preview_camera.get_focus_world_position()
	if _terrain != null:
		ground_h = _terrain.get_height_at(focus.x, focus.z)
		var normal := _terrain.get_normal_at(focus.x, focus.z)
		var surface_id := SurfaceRegistry.get_surface_at(focus.x, focus.z, normal.y)
		surface_name = SurfaceRegistry.get_surface_name(surface_id)

	telemetry_label.text = (
		"CRUCE DE SOMBRAS · Hito 2 (Vulkan Mobile)\n"
		+ "FPS: %d  |  Draw Calls: %d  |  Tris: %d  |  VRAM: %.1f MB\n"
		+ "Foco: (%.1f, %.1f) m  |  Cota: %.2f m  |  Suelo: %s\n"
		+ "Táctil: 1 dedo orbita · 2 dedos zoom/paneo"
	) % [fps, draw_calls, primitives, vram_mb, focus.x, focus.z, ground_h, surface_name]
