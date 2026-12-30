extends CanvasLayer
## HUD híbrido (v1.0 Vertical Slice): modo Jugador 3ª persona (joystick, Atacar, Escudo,
## Esquiva, Correr, Hablar, barras numéricas PV/RES, barra de Fenrok, diálogo y Audio ON/OFF)
## y modo Mapa de inspección.

@export var player_path: NodePath
@export var enemy_path: NodePath
@export var preview_camera_path: NodePath
@export var terrain_path: NodePath

var _player: PlayerController = null
var _enemy: Node = null
var _preview_camera: SlicePreviewCamera = null
var _terrain: TerrainController = null
var _active_npc: Node3D = null
var _player_mode: bool = true
var _sprint_locked: bool = false
var _update_accum: float = 0.0
var _feedback_timer: float = 0.0

@onready var telemetry_panel: PanelContainer = $RootMargin/TopRow/TelemetryPanel
@onready var telemetry_label: Label = $RootMargin/TopRow/TelemetryPanel/TelemetryMargin/TelemetryLabel
@onready var mode_button: Button = $RootMargin/TopRow/RightControls/ModeButton
@onready var quality_button: Button = $RootMargin/TopRow/RightControls/QualityButton
@onready var mute_button: Button = $RootMargin/TopRow/RightControls/MuteButton
@onready var toggle_info_button: Button = $RootMargin/TopRow/RightControls/ToggleInfoButton
@onready var bottom_views: HBoxContainer = $RootMargin/BottomBar
@onready var touch_controls: Control = $RootMargin/TouchControls
@onready var boss_bar_panel: PanelContainer = $RootMargin/TouchControls/BossBarPanel
@onready var boss_name_label: Label = $RootMargin/TouchControls/BossBarPanel/BossMargin/VBox/BossNameLabel
@onready var boss_hp_bar: ProgressBar = $RootMargin/TouchControls/BossBarPanel/BossMargin/VBox/BossHPBar
@onready var combat_feedback_label: Label = $RootMargin/TouchControls/CombatFeedback
@onready var hp_bar: ProgressBar = $RootMargin/TouchControls/PlayerBars/Margin/VBox/HPBar
@onready var hp_label: Label = $RootMargin/TouchControls/PlayerBars/Margin/VBox/HPBar/HPLabel
@onready var stamina_bar: ProgressBar = $RootMargin/TouchControls/PlayerBars/Margin/VBox/StaminaBar
@onready var stamina_label: Label = $RootMargin/TouchControls/PlayerBars/Margin/VBox/StaminaBar/StaminaLabel
@onready var joystick: VirtualJoystick = $RootMargin/TouchControls/VirtualJoystick
@onready var interact_button: Button = $RootMargin/TouchControls/InteractButton
@onready var attack_button: Button = $RootMargin/TouchControls/AttackButton
@onready var shield_button: Button = $RootMargin/TouchControls/ShieldButton
@onready var dodge_button: Button = $RootMargin/TouchControls/DodgeButton
@onready var sprint_button: Button = $RootMargin/TouchControls/SprintButton
@onready var dialogue_box: DialogueBox = $RootMargin/DialogueBox


func _ready() -> void:
	if not player_path.is_empty():
		_player = get_node_or_null(player_path) as PlayerController
	if not enemy_path.is_empty():
		_enemy = get_node_or_null(enemy_path)
	if not preview_camera_path.is_empty():
		_preview_camera = get_node_or_null(preview_camera_path) as SlicePreviewCamera
	if not terrain_path.is_empty():
		_terrain = get_node_or_null(terrain_path) as TerrainController

	GameManager.debug_toggled.connect(_on_debug_toggled)
	RenderProfile.preset_applied.connect(_on_preset_applied)
	AudioManager.mute_changed.connect(_on_mute_changed)

	_connect_view_button("RootMargin/BottomBar/BtnCrossroads", "crossroads")
	_connect_view_button("RootMargin/BottomBar/BtnVillage", "village_road")
	_connect_view_button("RootMargin/BottomBar/BtnForest", "forest_edge")
	_connect_view_button("RootMargin/BottomBar/BtnDetail", "blend_detail")
	_connect_view_button("RootMargin/BottomBar/BtnOverview", "overview")

	mode_button.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -5.0, 0.04)
		if dialogue_box != null and dialogue_box.is_open():
			dialogue_box.close_dialogue()
		_set_player_mode(not _player_mode)
	)
	quality_button.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -5.0, 0.04)
		RenderProfile.cycle_preset()
	)
	if mute_button != null:
		mute_button.pressed.connect(func() -> void:
			var now_muted := AudioManager.toggle_mute()
			GameManager.save_settings()
			if not now_muted:
				AudioManager.play_sfx("ui_click", -5.0, 0.04)
		)
	toggle_info_button.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -5.0, 0.04)
		GameManager.set_debug_overlay(not GameManager.debug_overlay_enabled)
	)

	if joystick != null:
		joystick.direction_changed.connect(func(vec: Vector2) -> void:
			if _player != null:
				_player.set_virtual_move(vec)
		)
	if interact_button != null:
		interact_button.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_click", -5.0, 0.04)
			if _player != null:
				_player.request_interact()
		)
	if attack_button != null:
		attack_button.pressed.connect(func() -> void:
			if _player != null:
				_player.request_attack()
		)
	if shield_button != null:
		shield_button.button_down.connect(func() -> void:
			if _player != null:
				_player.set_blocking(true)
		)
		shield_button.button_up.connect(func() -> void:
			if _player != null:
				_player.set_blocking(false)
		)
	if dodge_button != null:
		dodge_button.pressed.connect(func() -> void:
			if _player != null:
				_player.request_dodge()
		)
	if sprint_button != null:
		sprint_button.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_click", -5.0, 0.04)
			_sprint_locked = not _sprint_locked
			sprint_button.text = "Correr\nON" if _sprint_locked else "Correr"
			if _player != null:
				_player.set_virtual_sprint(_sprint_locked)
		)

	if _player != null:
		_player.interactable_changed.connect(_on_interactable_changed)
		_player.interact_requested.connect(_on_interact_requested)
		_player.stats_changed.connect(_on_player_stats_changed)
		_player.combat_feedback.connect(_on_combat_feedback)

	if _enemy != null and _enemy.has_signal("boss_status_changed"):
		_enemy.connect("boss_status_changed", _on_boss_status_changed)

	if dialogue_box != null:
		dialogue_box.dialogue_finished.connect(_on_dialogue_finished)

	_on_preset_applied(RenderProfile.current_preset, RenderProfile.get_preset_label())
	_on_mute_changed(AudioManager.is_muted())
	_on_debug_toggled(GameManager.debug_overlay_enabled)
	_set_player_mode(true)


func _on_mute_changed(muted: bool) -> void:
	if mute_button != null:
		mute_button.text = "Audio: OFF" if muted else "Audio: ON"


func _on_player_stats_changed(hp: float, max_hp: float, sta: float, max_sta: float) -> void:
	if hp_bar != null:
		hp_bar.max_value = max_hp
		hp_bar.value = hp
	if hp_label != null:
		hp_label.text = "PV %d/%d" % [int(round(hp)), int(round(max_hp))]
	if stamina_bar != null:
		stamina_bar.max_value = max_sta
		stamina_bar.value = sta
	if stamina_label != null:
		stamina_label.text = "RES %d/%d" % [int(round(sta)), int(round(max_sta))]


func _on_boss_status_changed(ename: String, hp: float, max_hp: float, visible_bar: bool) -> void:
	if boss_bar_panel == null:
		return
	boss_name_label.text = "%s (%d/%d)" % [ename, int(round(hp)), int(round(max_hp))]
	boss_hp_bar.max_value = max_hp
	boss_hp_bar.value = hp
	boss_bar_panel.visible = visible_bar and _player_mode


func _on_combat_feedback(text: String) -> void:
	if combat_feedback_label == null:
		return
	combat_feedback_label.text = text
	combat_feedback_label.visible = true
	_feedback_timer = 1.35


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
			AudioManager.play_sfx("ui_click", -5.0, 0.04)
			if _preview_camera != null:
				_preview_camera.go_to_viewpoint(view_id, false)
		)


func _on_debug_toggled(enabled: bool) -> void:
	telemetry_panel.visible = enabled


func _on_preset_applied(_preset: int, label: String) -> void:
	quality_button.text = "Calidad: %s" % label


func _process(delta: float) -> void:
	if _feedback_timer > 0.0:
		_feedback_timer -= delta
		if _feedback_timer <= 0.0 and combat_feedback_label != null:
			combat_feedback_label.visible = false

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

	var hint := "WASD/Joy · Clic/[F] Atacar · Der/[Q] Escudo · Espacio Esquiva"
	if not _player_mode:
		hint = "Táctil: 1 dedo orbita · 2 dedos zoom/paneo"
	elif dialogue_box != null and dialogue_box.is_open():
		hint = "En diálogo · [E]/Tocar para avanzar · [Esc] cerrar"
	elif _player != null and _player.nearby_interactable != null:
		hint = "Cerca de Bram · Pulsa [Hablar] o [E]"

	telemetry_label.text = (
		"CRUCE DE SOMBRAS · v1.0 Vertical Slice (Vulkan Mobile)\n"
		+ "FPS: %d  |  Draw Calls: %d  |  Tris: %d  |  VRAM: %.1f MB\n"
		+ "Pos: (%.1f, %.1f) m  |  Cota: %.2f m  |  Suelo: %s\n"
		+ "%s"
	) % [fps, draw_calls, primitives, vram_mb, focus.x, focus.z, ground_h, surface_name, hint]
