class_name PlayerController
extends CharacterBody3D
## Controlador del protagonista en 3ª persona (Android táctil + teclado/ratón).
## Gestiona locomoción sobre pendientes, sprint, esquiva con cooldown, consulta de
## superficie en cada pisada y animación procedural del esqueleto `ArmadurasCharacter`.

signal surface_changed(surface_name: String)
signal interactable_changed(target: Node3D)
signal interact_requested(target: Node3D)

@export var terrain_path: NodePath
@export var walk_speed: float = 3.8
@export var sprint_speed: float = 6.6
@export var dodge_speed: float = 10.2
@export var dodge_duration: float = 0.34
@export var dodge_cooldown: float = 0.45
@export var acceleration: float = 18.0
@export var turn_speed: float = 11.0

var input_enabled: bool = true
var virtual_move: Vector2 = Vector2.ZERO
var virtual_sprint: bool = false
var current_surface_name: String = "Calzada Empedrada"
var nearby_interactable: Node3D = null

var _dialogue_locked: bool = false
var _is_dodging: bool = false
var _dodge_timer: float = 0.0
var _dodge_cooldown_timer: float = 0.0
var _dodge_dir: Vector3 = Vector3.FORWARD
var _gravity: float = 19.6
var _terrain: TerrainController = null

@onready var character_rig: ArmadurasCharacter = $Visuals/ArmadurasCharacter
@onready var camera_rig: PlayerCameraRig = $CameraRig


func _ready() -> void:
	if not terrain_path.is_empty():
		_terrain = get_node_or_null(terrain_path) as TerrainController
	if _terrain != null:
		var gy := _terrain.get_height_at(global_position.x, global_position.z)
		global_position.y = gy + 0.08
	character_rig.set_footstep_callback(_on_footstep)
	# Orientar cámara mirando hacia el poste del cruce y la aldea al arrancar
	camera_rig.set_view(deg_to_rad(-18.0), -14.0, 4.6)
	_refresh_surface()


func set_active_mode(enabled: bool) -> void:
	input_enabled = enabled
	camera_rig.set_camera_active(enabled)


func set_nearby_interactable(target: Node3D) -> void:
	if nearby_interactable != target:
		nearby_interactable = target
		interactable_changed.emit(target)


func clear_nearby_interactable(target: Node3D) -> void:
	if nearby_interactable == target:
		nearby_interactable = null
		interactable_changed.emit(null)


func request_interact() -> void:
	if not input_enabled or _dialogue_locked or nearby_interactable == null:
		return
	interact_requested.emit(nearby_interactable)


func set_dialogue_locked(locked: bool, look_target: Vector3 = Vector3.ZERO) -> void:
	_dialogue_locked = locked
	if locked:
		virtual_move = Vector2.ZERO
		velocity.x = 0.0
		velocity.z = 0.0
		_is_dodging = false
		var to_target := look_target - global_position
		to_target.y = 0.0
		if to_target.length_squared() > 0.01:
			_face_direction(to_target.normalized(), 1.0)


func set_virtual_move(vec: Vector2) -> void:
	virtual_move = vec.limit_length(1.0)


func set_virtual_sprint(active: bool) -> void:
	virtual_sprint = active


func request_dodge() -> void:
	if not input_enabled or _dialogue_locked or _is_dodging or _dodge_cooldown_timer > 0.0:
		return
	var dir := _get_world_move_direction()
	if dir.length_squared() < 0.05:
		dir = -global_transform.basis.z
	_dodge_dir = dir.normalized()
	_is_dodging = true
	_dodge_timer = dodge_duration
	_dodge_cooldown_timer = dodge_duration + dodge_cooldown
	_face_direction(_dodge_dir, 1.0)


func _unhandled_input(event: InputEvent) -> void:
	if not input_enabled or _dialogue_locked:
		return
	if event.is_action_pressed("interact"):
		request_interact()
	elif event.is_action_pressed("dodge"):
		request_dodge()


func _physics_process(delta: float) -> void:
	if _dodge_cooldown_timer > 0.0:
		_dodge_cooldown_timer = maxf(0.0, _dodge_cooldown_timer - delta)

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
		var speed_mul := lerpf(1.0, 0.45, progress)
		velocity.x = _dodge_dir.x * dodge_speed * speed_mul
		velocity.z = _dodge_dir.z * dodge_speed * speed_mul
		move_and_slide()
		character_rig.update_animation(delta, 1.0, true, progress)
		if _dodge_timer <= 0.0:
			_is_dodging = false
		return

	var move_dir := Vector3.ZERO
	var move_mag := 0.0
	if input_enabled:
		var raw := _get_raw_move_vector()
		move_mag = clampf(raw.length(), 0.0, 1.0)
		move_dir = _get_world_move_direction(raw)

	var sprinting := virtual_sprint or Input.is_key_pressed(KEY_SHIFT) or move_mag > 0.86
	var target_speed := (sprint_speed if sprinting else walk_speed) * move_mag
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
	_refresh_surface()


func _refresh_surface() -> void:
	var n_y := get_floor_normal().y if is_on_floor() else 1.0
	var s_id := SurfaceRegistry.get_surface_at(global_position.x, global_position.z, n_y)
	var s_name := SurfaceRegistry.get_surface_name(s_id)
	if s_name != current_surface_name:
		current_surface_name = s_name
		surface_changed.emit(current_surface_name)
