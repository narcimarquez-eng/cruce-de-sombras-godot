class_name PlayerController
extends CharacterBody3D
## Controlador del protagonista en 3ª persona (Android táctil + teclado/ratón).
## Gestiona locomoción sobre pendientes, sprint, esquiva con cooldown, consulta de
## superficie en cada pisada y animación procedural del esqueleto `ArmadurasCharacter`.

signal surface_changed(surface_name: String)
signal interactable_changed(target: Node3D)
signal interact_requested(target: Node3D)
signal stats_changed(hp: float, max_hp: float, stamina: float, max_stamina: float)
signal combat_feedback(text: String)

@export var terrain_path: NodePath
@export var walk_speed: float = 3.8
@export var sprint_speed: float = 6.6
@export var dodge_speed: float = 10.2
@export var dodge_duration: float = 0.34
@export var dodge_cooldown: float = 0.45
@export var attack_duration: float = 0.42
@export var max_stamina: float = 100.0
@export var stamina_regen: float = 26.0
@export var acceleration: float = 18.0
@export var turn_speed: float = 11.0

var input_enabled: bool = true
var virtual_move: Vector2 = Vector2.ZERO
var virtual_sprint: bool = false
var current_surface_name: String = "Calzada Empedrada"
var nearby_interactable: Node3D = null
var stamina: float = 100.0

var _spawn_pos: Vector3 = Vector3(-2.6, 2.5, 4.2)
var _dialogue_locked: bool = false
var _is_dodging: bool = false
var _dodge_timer: float = 0.0
var _dodge_cooldown_timer: float = 0.0
var _dodge_dir: Vector3 = Vector3.FORWARD
var _is_attacking: bool = false
var _attack_timer: float = 0.0
var _attack_combo: int = 1
var _combo_window: float = 0.0
var _attack_hitbox_on: bool = false
var _attack_forward: Vector3 = Vector3.FORWARD
var _is_blocking: bool = false
var _stamina_pause: float = 0.0
var _respawn_timer: float = 0.0
var _gravity: float = 19.6
var _terrain: TerrainController = null

@onready var character_rig: ArmadurasCharacter = $Visuals/ArmadurasCharacter
@onready var camera_rig: PlayerCameraRig = $CameraRig
@onready var health: HealthComponent = $HealthComponent
@onready var sword_hitbox: Hitbox3D = $Visuals/SwordHitbox


func _ready() -> void:
	stamina = max_stamina
	_spawn_pos = global_position
	if not terrain_path.is_empty():
		_terrain = get_node_or_null(terrain_path) as TerrainController
	if _terrain != null:
		var gy := _terrain.get_height_at(global_position.x, global_position.z)
		global_position.y = gy + 0.08
		_spawn_pos = global_position
	character_rig.set_footstep_callback(_on_footstep)
	if health != null:
		health.health_changed.connect(_on_health_changed)
		health.damaged.connect(_on_player_damaged)
		health.died.connect(_on_player_died)
	if sword_hitbox != null:
		sword_hitbox.hit_landed.connect(func(_area: Area3D) -> void:
			AudioManager.play_sfx("sword_hit", -2.0, 0.08)
			combat_feedback.emit("Impacto crítico" if _attack_combo == 2 else "Corte certero")
		)
	# Orientar cámara mirando hacia el poste del cruce y la aldea al arrancar
	camera_rig.set_view(deg_to_rad(-18.0), -14.0, 4.6)
	_refresh_surface()
	_emit_stats()


func _emit_stats() -> void:
	if health != null:
		stats_changed.emit(health.current_hp, health.max_hp, stamina, max_stamina)


func _on_health_changed(_cur: float, _max: float) -> void:
	_emit_stats()


func _spend_stamina(cost: float) -> bool:
	if stamina < cost:
		return false
	stamina = maxf(0.0, stamina - cost)
	_stamina_pause = 0.65
	_emit_stats()
	return true


func set_active_mode(enabled: bool) -> void:
	input_enabled = enabled
	camera_rig.set_camera_active(enabled)
	if not enabled:
		set_blocking(false)


func set_nearby_interactable(target: Node3D) -> void:
	if nearby_interactable != target:
		nearby_interactable = target
		interactable_changed.emit(target)


func clear_nearby_interactable(target: Node3D) -> void:
	if nearby_interactable == target:
		nearby_interactable = null
		interactable_changed.emit(null)


func request_interact() -> void:
	if not input_enabled or _dialogue_locked or _respawn_timer > 0.0 or nearby_interactable == null:
		return
	interact_requested.emit(nearby_interactable)


func set_dialogue_locked(locked: bool, look_target: Vector3 = Vector3.ZERO) -> void:
	_dialogue_locked = locked
	if locked:
		virtual_move = Vector2.ZERO
		velocity.x = 0.0
		velocity.z = 0.0
		_is_dodging = false
		_is_attacking = false
		set_blocking(false)
		if sword_hitbox != null:
			sword_hitbox.deactivate()
		_attack_hitbox_on = false
		var to_target := look_target - global_position
		to_target.y = 0.0
		if to_target.length_squared() > 0.01:
			_face_direction(to_target.normalized(), 1.0)


func set_virtual_move(vec: Vector2) -> void:
	virtual_move = vec.limit_length(1.0)


func set_virtual_sprint(active: bool) -> void:
	virtual_sprint = active


func set_blocking(active: bool) -> void:
	var next_block := active and input_enabled and not _dialogue_locked and not _is_dodging and not _is_attacking and _respawn_timer <= 0.0 and stamina >= 14.0
	if _is_blocking != next_block:
		_is_blocking = next_block
		if character_rig != null:
			character_rig.set_blocking(_is_blocking)
		if health != null:
			health.damage_multiplier = 0.30 if _is_blocking else 1.0


func request_attack() -> void:
	if not input_enabled or _dialogue_locked or _is_dodging or _is_attacking or _respawn_timer > 0.0:
		return
	if not _spend_stamina(14.0):
		combat_feedback.emit("Sin resistencia")
		return
	set_blocking(false)
	_attack_combo = 2 if (_combo_window > 0.0 and _attack_combo == 1) else 1
	_is_attacking = true
	_attack_timer = attack_duration
	_combo_window = 0.85
	_attack_hitbox_on = false
	var move_dir := _get_world_move_direction()
	if move_dir.length_squared() > 0.05:
		_face_direction(move_dir, 1.0)
	_attack_forward = -$Visuals.global_transform.basis.z
	_attack_forward.y = 0.0
	_attack_forward = _attack_forward.normalized()
	character_rig.trigger_attack_pose(_attack_combo, attack_duration)
	AudioManager.play_sfx("sword_swing", -2.5, 0.09)


func request_dodge() -> void:
	if not input_enabled or _dialogue_locked or _is_dodging or _dodge_cooldown_timer > 0.0 or _respawn_timer > 0.0:
		return
	if not _spend_stamina(22.0):
		combat_feedback.emit("Sin resistencia")
		return
	set_blocking(false)
	if _is_attacking:
		_is_attacking = false
		_attack_hitbox_on = false
		if sword_hitbox != null:
			sword_hitbox.deactivate()
	var dir := _get_world_move_direction()
	if dir.length_squared() < 0.05:
		dir = -global_transform.basis.z
	_dodge_dir = dir.normalized()
	_is_dodging = true
	_dodge_timer = dodge_duration
	_dodge_cooldown_timer = dodge_duration + dodge_cooldown
	_face_direction(_dodge_dir, 1.0)
	AudioManager.play_sfx("dodge_whoosh", -3.0, 0.08)


func _on_player_damaged(amount: float, _source_pos: Vector3) -> void:
	if _is_blocking:
		stamina = maxf(0.0, stamina - 18.0)
		_stamina_pause = 0.75
		AudioManager.play_sfx("shield_block", -1.5, 0.06)
		combat_feedback.emit("¡Bloqueado! (-%d)" % int(round(amount)))
		if stamina < 14.0:
			set_blocking(false)
	else:
		AudioManager.play_sfx("player_hurt", -2.0, 0.07)
		character_rig.trigger_hit_recoil(0.24)
		combat_feedback.emit("-%d PV" % int(round(amount)))
	_emit_stats()


func _on_player_died() -> void:
	_respawn_timer = 2.5
	_is_dodging = false
	_is_attacking = false
	set_blocking(false)
	if sword_hitbox != null:
		sword_hitbox.deactivate()
	combat_feedback.emit("Has caído — Regresando al cruce...")


func _unhandled_input(event: InputEvent) -> void:
	if not input_enabled or _dialogue_locked or _respawn_timer > 0.0:
		return
	if event.is_action_pressed("interact"):
		request_interact()
	elif event.is_action_pressed("dodge"):
		request_dodge()
	elif event.is_action_pressed("attack_light"):
		request_attack()
	elif event is InputEventKey:
		var ke := event as InputEventKey
		if ke.pressed and not ke.echo and (ke.keycode == KEY_F or ke.keycode == KEY_J):
			request_attack()
		elif ke.keycode == KEY_Q:
			set_blocking(ke.pressed)
	elif event.is_action_pressed("block"):
		set_blocking(true)
	elif event.is_action_released("block"):
		set_blocking(false)


func _physics_process(delta: float) -> void:
	if _respawn_timer > 0.0:
		_respawn_timer -= delta
		if _respawn_timer <= 0.0:
			global_position = _spawn_pos
			velocity = Vector3.ZERO
			if health != null:
				health.reset()
			stamina = max_stamina
			_emit_stats()
			combat_feedback.emit("Reanimado en el Cruce")
		return

	if _dodge_cooldown_timer > 0.0:
		_dodge_cooldown_timer = maxf(0.0, _dodge_cooldown_timer - delta)
	if _combo_window > 0.0:
		_combo_window = maxf(0.0, _combo_window - delta)
	if _stamina_pause > 0.0:
		_stamina_pause = maxf(0.0, _stamina_pause - delta)
	elif stamina < max_stamina:
		var regen_mul := 0.35 if _is_blocking else 1.0
		stamina = minf(max_stamina, stamina + stamina_regen * regen_mul * delta)
		_emit_stats()

	if not is_on_floor():
		velocity.y -= _gravity * delta
	elif velocity.y < 0.0:
		velocity.y = -0.1

	if _dialogue_locked:
		velocity.x = lerpf(velocity.x, 0.0, clampf(acceleration * delta, 0.0, 1.0))
		velocity.z = lerpf(velocity.z, 0.0, clampf(acceleration * delta, 0.0, 1.0))
		move_and_slide()
		character_rig.update_animation(delta, 0.0, false, 0.0)
		return

	if _is_dodging:
		_dodge_timer -= delta
		var progress := 1.0 - maxf(0.0, _dodge_timer / dodge_duration)
		if health != null:
			health.invulnerable = progress < 0.70
		var speed_mul := lerpf(1.0, 0.45, progress)
		velocity.x = _dodge_dir.x * dodge_speed * speed_mul
		velocity.z = _dodge_dir.z * dodge_speed * speed_mul
		move_and_slide()
		character_rig.update_animation(delta, 1.0, true, progress)
		if _dodge_timer <= 0.0:
			_is_dodging = false
			if health != null:
				health.invulnerable = false
		return

	if _is_attacking:
		_attack_timer -= delta
		var elapsed := attack_duration - _attack_timer
		if elapsed >= 0.10 and elapsed <= 0.28:
			if not _attack_hitbox_on and sword_hitbox != null:
				_attack_hitbox_on = true
				sword_hitbox.activate(34.0 if _attack_combo == 2 else 28.0)
		elif _attack_hitbox_on:
			_attack_hitbox_on = false
			if sword_hitbox != null:
				sword_hitbox.deactivate()
		var lunge := 2.8 if elapsed < 0.18 else 0.0
		velocity.x = lerpf(velocity.x, _attack_forward.x * lunge, clampf(acceleration * delta, 0.0, 1.0))
		velocity.z = lerpf(velocity.z, _attack_forward.z * lunge, clampf(acceleration * delta, 0.0, 1.0))
		move_and_slide()
		character_rig.update_animation(delta, 0.0, false, 0.0)
		if _attack_timer <= 0.0:
			_is_attacking = false
			_attack_hitbox_on = false
			if sword_hitbox != null:
				sword_hitbox.deactivate()
		return

	var move_dir := Vector3.ZERO
	var move_mag := 0.0
	if input_enabled:
		var raw := _get_raw_move_vector()
		move_mag = clampf(raw.length(), 0.0, 1.0)
		move_dir = _get_world_move_direction(raw)

	var sprinting := (virtual_sprint or Input.is_key_pressed(KEY_SHIFT) or move_mag > 0.86) and not _is_blocking
	var target_speed := (sprint_speed if sprinting else walk_speed) * move_mag
	if _is_blocking:
		target_speed *= 0.45
	var desired_h := move_dir * target_speed

	velocity.x = lerpf(velocity.x, desired_h.x, clampf(acceleration * delta, 0.0, 1.0))
	velocity.z = lerpf(velocity.z, desired_h.z, clampf(acceleration * delta, 0.0, 1.0))

	move_and_slide()

	if move_dir.length_squared() > 0.04:
		_face_direction(move_dir, clampf(turn_speed * delta, 0.0, 1.0))

	var h_speed := Vector2(velocity.x, velocity.z).length()
	character_rig.update_animation(delta, clampf(h_speed / sprint_speed, 0.0, 1.0), false, 0.0)


func _get_raw_move_vector() -> Vector2:
	var kb := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if virtual_move.length_squared() > kb.length_squared():
		return virtual_move
	return kb


func _get_world_move_direction(raw_opt: Vector2 = Vector2.INF) -> Vector3:
	var raw := _get_raw_move_vector() if raw_opt == Vector2.INF else raw_opt
	if raw.length_squared() < 0.01:
		return Vector3.ZERO
	var cam_yaw := camera_rig.get_yaw()
	var basis := Basis(Vector3.UP, cam_yaw)
	var forward := -basis.z
	var right := basis.x
	forward.y = 0.0
	right.y = 0.0
	return (right * raw.x - forward * raw.y).normalized()


func _face_direction(dir: Vector3, weight: float) -> void:
	var target_yaw := atan2(-dir.x, -dir.z)
	$Visuals.rotation.y = lerp_angle($Visuals.rotation.y, target_yaw, weight)


func _on_footstep() -> void:
	var s_id := _refresh_surface()
	AudioManager.play_footstep(s_id)


func _refresh_surface() -> int:
	var n_y := get_floor_normal().y if is_on_floor() else 1.0
	var s_id := SurfaceRegistry.get_surface_at(global_position.x, global_position.z, n_y)
	var s_name := SurfaceRegistry.get_surface_name(s_id)
	if s_name != current_surface_name:
		current_surface_name = s_name
		surface_changed.emit(current_surface_name)
	return s_id
