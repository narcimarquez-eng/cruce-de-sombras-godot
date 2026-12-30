extends CanvasLayer
## HUD híbrido (Hito 3): modo Jugador 3ª persona (joystick táctil, correr y esquiva)
## y modo Inspección (vistas rápidas), con telemetría Vulkan Mobile en vivo.

@export var player_path: NodePath
@export var preview_camera_path: NodePath
@export var terrain_path: NodePath

var _player: PlayerController = null
var _preview_camera: SlicePreviewCamera = null
var _terrain: TerrainController = null
var _active_npc: Node3D = null
var _player_mode: bool = true
var _sprint_locked: bool = false
var _update_accum: float = 0.0

@onready var telemetry_panel: PanelContainer = $RootMargin/TopRow/TelemetryPanel
@onready var telemetry_label: Label = $RootMargin/TopRow/TelemetryPanel/TelemetryMargin/TelemetryLabel
@onready var mode_button: Button = $RootMargin/TopRow/RightControls/ModeButton
@onready var quality_button: Button = $RootMargin/TopRow/RightControls/QualityButton
@onready var toggle_info_button: Button = $RootMargin/TopRow/RightControls/ToggleInfoButton
@onready var bottom_views: HBoxContainer = $RootMargin/BottomBar
@onready var touch_controls: Control = $RootMargin/TouchControls
@onready var joystick: VirtualJoystick = $RootMargin/TouchControls/VirtualJoystick
@onready var interact_button: Button = $RootMargin/TouchControls/InteractButton
@onready var dodge_button: Button = $RootMargin/TouchControls/ActionButtons/DodgeButton
@onready var sprint_button: Button = $RootMargin/TouchControls/ActionButtons/SprintButton
@onready var dialogue_box: DialogueBox = $RootMargin/DialogueBox


func _ready() -> void:
	if not player_path.is_empty():
		_player = get_node_or_null(player_path) as PlayerController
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

	mode_button.pressed.connect(func() -> void:
		if dialogue_box != null and dialogue_box.is_open():
			dialogue_box.close_dialogue()
		_set_player_mode(not _player_mode)
	)
	quality_button.pressed.connect(func() -> void: RenderProfile.cycle_preset())
	toggle_info_button.pressed.connect(func() -> void: GameManager.set_debug_overlay(not GameManager.debug_overlay_enabled))

	if joystick != null:
		joystick.direction_changed.connect(func(vec: Vector2) -> void:
			if _player != null:
				_player.set_virtual_move(vec)
		)
	if interact_button != null:
		interact_button.pressed.connect(func() -> void:
			if _player != null:
				_player.request_interact()
		)
	if dodge_button != null:
		dodge_button.pressed.connect(func() -> void:
			if _player != null:
				_player.request_dodge()
		)
	if sprint_button != null:
		sprint_button.pressed.connect(func() -> void:
			_sprint_locked = not _sprint_locked
			sprint_button.text = "Correr: ON" if _sprint_locked else "Correr"
			if _player != null:
				_player.set_virtual_sprint(_sprint_locked)
		)

	if _player != null:
		_player.interactable_changed.connect(_on_interactable_changed)
		_player.interact_requested.connect(_on_interact_requested)

	if dialogue_box != null:
		dialogue_box.dialogue_finished.connect(_on_dialogue_finished)

	_on_preset_applied(RenderProfile.current_preset, RenderProfile.get_preset_label())
	_on_debug_toggled(GameManager.debug_overlay_enabled)
	_set_player_mode(true)


func _on_interactable_changed(target: Node3D) -> void:
	if interact_button == null:
		return
	if target != null and _player_mode and (dialogue_box == null or not dialogue_box.is_open()):
		var lbl := "Hablar"
		if target.has_method("get_interact_label"):
			lbl = str(target.call("get_interact_label"))
		interact_button.text = lbl
		interact_button.visible = true
	else:
		interact_button.visible = false


func _on_interact_requested(target: Node3D) -> void:
	if dialogue_box == null or target == null or not target.has_method("begin_dialogue"):
		return
	var data := target.call("begin_dialogue") as DialogueData
	if data == null:
		return
	_active_npc = target
	touch_controls.visible = false
	if interact_button != null:
		interact_button.visible = false
	if _player != null:
		_player.set_dialogue_locked(true, target.global_position)
	dialogue_box.open_dialogue(data)


func _on_dialogue_finished() -> void:
	if _active_npc != null and _active_npc.has_method("end_dialogue"):
		_active_npc.call("end_dialogue")
	_active_npc = null
	if _player != null:
		_player.set_dialogue_locked(false)
		_on_interactable_changed(_player.nearby_interactable)
	touch_controls.visible = _player_mode


func _set_player_mode(enabled: bool) -> void:
	_player_mode = enabled
	touch_controls.visible = enabled and (dialogue_box == null or not dialogue_box.is_open())
	bottom_views.visible = not enabled
	mode_button.text = "Cámara: Jugador" if enabled else "Cámara: Mapa"

	if _player != null:
		_player.set_active_mode(enabled)
		_on_interactable_changed(_player.nearby_interactable)
	if _preview_camera != null:
		_preview_camera.set_process(not enabled)
		_preview_camera.set_process_unhandled_input(not enabled)
		if _preview_camera.camera != null:
			_preview_camera.camera.current = not enabled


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

	if _player_mode and _player != null:
		focus = _player.global_position
		ground_h = focus.y
		surface_name = _player.current_surface_name
	elif _preview_camera != null:
		focus = _preview_camera.get_focus_world_position()
		if _terrain != null:
			ground_h = _terrain.get_height_at(focus.x, focus.z)
			var normal := _terrain.get_normal_at(focus.x, focus.z)
			surface_name = SurfaceRegistry.get_surface_name(SurfaceRegistry.get_surface_at(focus.x, focus.z, normal.y))

	var hint := "Joystick izq · Arrastrar der cámara · Esquiva"
	if not _player_mode:
		hint = "Táctil: 1 dedo orbita · 2 dedos zoom/paneo"
	elif dialogue_box != null and dialogue_box.is_open():
		hint = "En diálogo · [E]/Tocar para avanzar · [Esc] cerrar"
	elif _player != null and _player.nearby_interactable != null:
		hint = "Cerca de Bram · Pulsa [Hablar] o [E]"

	telemetry_label.text = (
		"CRUCE DE SOMBRAS · Hito 4 (Vulkan Mobile)\n"
		+ "FPS: %d  |  Draw Calls: %d  |  Tris: %d  |  VRAM: %.1f MB\n"
		+ "Pos: (%.1f, %.1f) m  |  Cota: %.2f m  |  Suelo: %s\n"
		+ "%s"
	) % [fps, draw_calls, primitives, vram_mb, focus.x, focus.z, ground_h, surface_name, hint]
