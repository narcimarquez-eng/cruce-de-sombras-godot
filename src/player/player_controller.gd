class_name PlayerController
extends CharacterBody3D
## Controlador del protagonista Kaelen (modelos esqueléticos reales de `rpg-cruce-de-caminos`).
## Usa `HeroAnimator` (`Idle`, `Walk`, `run`, `jump`, `golpe1`, `golpe2`, `dodge`, `Hit`,
## `victory`, `Death`, `h1`) con mezcla suave, coyote time, combo de espada, salto,
## esquiva con i-frames y la habilidad «Tajo de Ceniza» (`SlashWave`).

signal surface_changed(surface_name: String)
signal interactable_changed(target: Node3D)
signal interact_requested(target: Node3D)
signal stats_changed(hp: float, max_hp: float, stamina: float, max_stamina: float)
signal skill_state_changed(unlocked: bool, cooldown: float, max_cooldown: float)
signal combat_feedback(text: String)

enum State { GROUND, AIR, LAND, DODGE, ATTACK, SKILL, HURT, DEAD }

const DEFAULT_HERO_MODEL := "res://assets/models/characters/heroes/kaelen.glb"
const SENTINEL_HERO_MODEL := "res://assets/models/characters/heroes/centinela.glb"

@export var terrain_path: NodePath
@export var walk_speed: float = 2.6
@export var sprint_speed: float = 5.9
@export var jump_velocity: float = 8.4
@export var dodge_speed: float = 9.8
@export var dodge_duration: float = 0.56
@export var dodge_cooldown: float = 0.35
@export var coyote_time: float = 0.14
@export var skill_cooldown_max: float = 7.0
@export var max_stamina: float = 100.0
@export var stamina_regen: float = 28.0
@export var acceleration: float = 24.0
@export var friction: float = 28.0
@export var turn_speed: float = 12.0

var state: State = State.GROUND
var input_enabled: bool = true
var virtual_move: Vector2 = Vector2.ZERO
var virtual_sprint: bool = false
var current_surface_name: String = "Calzada Empedrada"
var nearby_interactable: Node3D = null
var stamina: float = 100.0
var skill_unlocked: bool = false
var damage_scale: float = 1.0

var _spawn_pos: Vector3 = Vector3(-23.5, 2.5, 4.5)
var _dialogue_locked: bool = false
var _state_time: float = 0.0
var _air_time: float = 0.0
var _dodge_cooldown_timer: float = 0.0
var _dodge_dir: Vector3 = Vector3.FORWARD
var _attack_combo: int = 1
var _combo_queued: bool = false
var _attack_hitbox_on: bool = false
var _attack_dir: Vector3 = Vector3.FORWARD
var _skill_cooldown: float = 0.0
var _skill_fired: bool = false
var _stamina_pause: float = 0.0
var _respawn_timer: float = 0.0
var _gravity: float = 22.0
var _terrain: TerrainController = null
var _model_instance: Node3D = null

@onready var visuals: Node3D = $Visuals
@onready var model_root: Node3D = $Visuals/ModelRoot
@onready var hero_animator: HeroAnimator = $HeroAnimator
@onready var camera_rig: PlayerCameraRig = $CameraRig
@onready var health: HealthComponent = $HealthComponent
@onready var sword_hitbox: Hitbox3D = $Visuals/SwordHitbox


func _ready() -> void:
	stamina = max_stamina
	_spawn_pos = global_position
	if not terrain_path.is_empty():
		_terrain = get_node_or_null(terrain_path) as TerrainController
	if _terrain != null:
		global_position.y = _terrain.get_height_at(global_position.x, global_position.z) + 0.06
		_spawn_pos = global_position

	hero_animator.footstep.connect(_on_footstep)
	equip_hero_model(DEFAULT_HERO_MODEL, false)

	if health != null:
		health.health_changed.connect(_on_health_changed)
		health.damaged.connect(_on_player_damaged)
		health.died.connect(_on_player_died)
	if sword_hitbox != null:
		sword_hitbox.hit_landed.connect(func(_area: Area3D) -> void:
			AudioManager.play_sfx("sword_hit", -2.0, 0.08)
			combat_feedback.emit("¡Tajo firme!" if _attack_combo == 2 else "Corte certero")
		)

	# Mirar inicialmente hacia la fuente y Torin en la plaza de Piedralta
	visuals.rotation.y = deg_to_rad(28.0)
	camera_rig.set_view(deg_to_rad(22.0), -13.0, 4.7)
	_refresh_surface()
	_emit_stats()
	skill_state_changed.emit(skill_unlocked, _skill_cooldown, skill_cooldown_max)


func equip_hero_model(scene_path: String, boost_stats: bool = false) -> void:
	if not ResourceLoader.exists(scene_path):
		push_error("PlayerController: no existe el modelo " + scene_path)
		return
	if _model_instance != null:
		_model_instance.queue_free()
		_model_instance = null
	var packed := load(scene_path) as PackedScene
	if packed == null:
		return
	var inst := packed.instantiate() as Node3D
	inst.name = "HeroModel"
	_ensure_shadows(inst)
	model_root.add_child(inst)
	_model_instance = inst
	hero_animator.bind_model(inst)

	if boost_stats:
		damage_scale = 1.35
		if health != null:
			health.max_hp = 145.0
			health.reset()
		stamina = max_stamina
		_emit_stats()


func _ensure_shadows(node: Node) -> void:
	if node is MeshInstance3D:
		(node as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for c in node.get_children():
		_ensure_shadows(c)


func unlock_skill() -> void:
	skill_unlocked = true
	_skill_cooldown = 0.0
	skill_state_changed.emit(true, 0.0, skill_cooldown_max)


func play_victory() -> void:
	if state == State.DEAD:
		return
	velocity.x = 0.0
	velocity.z = 0.0
	hero_animator.play_action("victory", 0.0, 1.0, 0.14)


func _emit_stats() -> void:
	if health != null:
		stats_changed.emit(health.current_hp, health.max_hp, stamina, max_stamina)


func _on_health_changed(_cur: float, _max: float) -> void:
	_emit_stats()


func _spend_stamina(cost: float) -> bool:
	if stamina < cost:
		return false
	stamina = maxf(0.0, stamina - cost)
	_stamina_pause = 0.55
	_emit_stats()
	return true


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
	if not input_enabled or _dialogue_locked or state == State.DEAD or nearby_interactable == null:
		return
	interact_requested.emit(nearby_interactable)


func set_dialogue_locked(locked: bool, look_target: Vector3 = Vector3.ZERO) -> void:
	_dialogue_locked = locked
	if locked:
		virtual_move = Vector2.ZERO
		velocity.x = 0.0
		velocity.z = 0.0
		_deactivate_hitbox()
		state = State.GROUND
		hero_animator.update_locomotion(0.0)
		var to_target := look_target - global_position
		to_target.y = 0.0
		if to_target.length_squared() > 0.01:
			_face_direction(to_target.normalized(), 1.0)


func set_virtual_move(vec: Vector2) -> void:
	virtual_move = vec.limit_length(1.0)


func set_virtual_sprint(active: bool) -> void:
	virtual_sprint = active


func request_jump() -> void:
	if not input_enabled or _dialogue_locked or state == State.DEAD or state == State.HURT:
		return
	if state != State.GROUND and state != State.LAND:
		return
	if _air_time > coyote_time:
		return
	velocity.y = jump_velocity
	state = State.AIR
	_state_time = 0.0
	hero_animator.play_action("jump", 0.08, 1.0, 0.06)
	AudioManager.play_sfx("dodge_whoosh", -6.0, 0.12)


func request_dodge() -> void:
	if not input_enabled or _dialogue_locked or state == State.DEAD or state == State.DODGE or _dodge_cooldown_timer > 0.0:
		return
	if _air_time > coyote_time:
		return
	if not _spend_stamina(20.0):
		combat_feedback.emit("Sin resistencia")
		return
	_deactivate_hitbox()
	var dir := _get_world_move_direction()
	if dir.length_squared() < 0.05:
		dir = -visuals.global_transform.basis.z
	_dodge_dir = Vector3(dir.x, 0.0, dir.z).normalized()
	state = State.DODGE
	_state_time = 0.0
	_dodge_cooldown_timer = dodge_duration + dodge_cooldown
	_face_direction(_dodge_dir, 1.0)
	hero_animator.play_action("dodge", 0.0, 1.25, 0.06)
	AudioManager.play_sfx("dodge_whoosh", -2.5, 0.08)


func request_attack() -> void:
	if not input_enabled or _dialogue_locked or state == State.DEAD or state == State.DODGE or state == State.SKILL:
		return
	if _air_time > coyote_time:
		return
	if state == State.ATTACK:
		if _attack_combo == 1 and _state_time >= 0.30:
			_combo_queued = true
		return
	if not _spend_stamina(12.0):
		combat_feedback.emit("Sin resistencia")
		return
	_start_attack_step(1)


func request_skill() -> void:
	if not input_enabled or _dialogue_locked or state == State.DEAD or state == State.DODGE or state == State.SKILL:
		return
	if not skill_unlocked:
		combat_feedback.emit("Examina la Estela en Piedralta")
		return
	if _skill_cooldown > 0.0:
		return
	if _air_time > coyote_time:
		return
	if not _spend_stamina(20.0):
		combat_feedback.emit("Sin resistencia")
		return
	_deactivate_hitbox()
	state = State.SKILL
	_state_time = 0.0
	_skill_fired = false
	_skill_cooldown = skill_cooldown_max
	skill_state_changed.emit(true, _skill_cooldown, skill_cooldown_max)
	_attack_dir = _find_aim_direction(14.0)
	_face_direction(_attack_dir, 1.0)
	hero_animator.play_action("h1", 0.30, 1.25, 0.08)
	AudioManager.play_sfx("sword_swing", -1.0, 0.05)


func _start_attack_step(step: int) -> void:
	_attack_combo = step
	_combo_queued = false
	_attack_hitbox_on = false
	state = State.ATTACK
	_state_time = 0.0
	_attack_dir = _find_aim_direction(4.0)
	_face_direction(_attack_dir, 1.0)
	hero_animator.play_action("golpe1" if step == 1 else "golpe2", 0.0, 1.08, 0.08)
	AudioManager.play_sfx("sword_swing", -2.5, 0.09)


func _find_aim_direction(max_dist: float) -> Vector3:
	var raw_dir := _get_world_move_direction()
	var preferred := raw_dir if raw_dir.length_squared() > 0.05 else -visuals.global_transform.basis.z
	preferred.y = 0.0
	preferred = preferred.normalized()

	var best_dir := preferred
	var best_dist := max_dist
	for n in get_tree().get_nodes_in_group("enemies"):
		if n is Node3D:
			var en := n as Node3D
			var hp := en.get_node_or_null("HealthComponent") as HealthComponent
			if hp != null and hp.is_dead:
				continue
			var to_e := en.global_position - global_position
			to_e.y = 0.0
			var d := to_e.length()
			if d > 0.2 and d < best_dist:
				if preferred.dot(to_e.normalized()) > 0.15 or d < 3.0:
					best_dist = d
					best_dir = to_e.normalized()
	return best_dir


func _spawn_slash_wave() -> void:
	var wave := SlashWave.new()
	get_tree().current_scene.add_child(wave)
	var origin := global_position + Vector3(0.0, 1.05, 0.0) + _attack_dir * 1.15
	wave.setup(origin, _attack_dir, 42.0 * damage_scale)
	wave.hit_enemy.connect(func(_area: Area3D) -> void:
		AudioManager.play_sfx("sword_hit", -1.0, 0.06)
		combat_feedback.emit("¡Tajo de Ceniza!")
	)


func _deactivate_hitbox() -> void:
	_attack_hitbox_on = false
	if sword_hitbox != null:
		sword_hitbox.deactivate()


func _on_player_damaged(amount: float, _source_pos: Vector3) -> void:
	if state == State.DEAD:
		return
	AudioManager.play_sfx("player_hurt", -2.0, 0.07)
	combat_feedback.emit("-%d PV" % int(round(amount)))
	if state != State.SKILL and state != State.DODGE:
		_deactivate_hitbox()
		state = State.HURT
		_state_time = 0.0
		hero_animator.play_action("Hit", 0.0, 1.15, 0.06)
	_emit_stats()


func _on_player_died() -> void:
	state = State.DEAD
	_state_time = 0.0
	_respawn_timer = 2.6
	_deactivate_hitbox()
	hero_animator.play_action("Death", 0.0, 1.0, 0.1)
	combat_feedback.emit("Has caído — Volviendo a Piedralta...")


func _unhandled_input(event: InputEvent) -> void:
	if not input_enabled or _dialogue_locked or state == State.DEAD:
		return
	if event.is_action_pressed("interact"):
		request_interact()
	elif event.is_action_pressed("dodge"):
		request_jump()
	elif event.is_action_pressed("attack_light"):
		request_attack()
	elif event.is_action_pressed("block"):
		request_skill()
	elif event is InputEventKey:
		var ke := event as InputEventKey
		if ke.pressed and not ke.echo:
			if ke.keycode == KEY_F or ke.keycode == KEY_J:
				request_attack()
			elif ke.keycode == KEY_R or ke.keycode == KEY_Q:
				request_skill()
			elif ke.keycode == KEY_C or ke.keycode == KEY_K or ke.keycode == KEY_CTRL:
				request_dodge()


func _physics_process(delta: float) -> void:
	_state_time += delta
	if _dodge_cooldown_timer > 0.0:
		_dodge_cooldown_timer = maxf(0.0, _dodge_cooldown_timer - delta)
	if _skill_cooldown > 0.0:
		_skill_cooldown = maxf(0.0, _skill_cooldown - delta)
		skill_state_changed.emit(skill_unlocked, _skill_cooldown, skill_cooldown_max)
	if _stamina_pause > 0.0:
		_stamina_pause = maxf(0.0, _stamina_pause - delta)
	elif stamina < max_stamina and state != State.DEAD:
		stamina = minf(max_stamina, stamina + stamina_regen * delta)
		_emit_stats()

	if state == State.DEAD:
		velocity.x = lerpf(velocity.x, 0.0, clampf(10.0 * delta, 0.0, 1.0))
		velocity.z = lerpf(velocity.z, 0.0, clampf(10.0 * delta, 0.0, 1.0))
		velocity.y = maxf(velocity.y - _gravity * delta, -28.0)
		move_and_slide()
		_respawn_timer -= delta
		if _respawn_timer <= 0.0:
			global_position = _spawn_pos
			velocity = Vector3.ZERO
			if health != null:
				health.reset()
			stamina = max_stamina
			state = State.GROUND
			_state_time = 0.0
			hero_animator.update_locomotion(0.0)
			_emit_stats()
			combat_feedback.emit("Reanimado en Piedralta")
		return

	_air_time = 0.0 if is_on_floor() else _air_time + delta
	if _dialogue_locked:
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)
		velocity.z = move_toward(velocity.z, 0.0, friction * delta)
		velocity.y = maxf(velocity.y - _gravity * delta, -28.0)
		move_and_slide()
		hero_animator.update_locomotion(0.0)
		return

	var raw := _get_raw_move_vector() if input_enabled else Vector2.ZERO
	var move_mag := clampf(raw.length(), 0.0, 1.0)
	var move_dir := _get_world_move_direction(raw)

	match state:
		State.GROUND, State.LAND:
			_apply_ground_move(move_dir, move_mag, delta, 1.0)
			if state == State.LAND and (move_mag > 0.1 or _state_time > 0.42):
				state = State.GROUND
			if _air_time > 0.25:
				state = State.AIR
				_state_time = 0.0
				hero_animator.play_action("jump", 0.30, 1.0, 0.15)
			elif state == State.GROUND:
				var h_speed := Vector2(velocity.x, velocity.z).length()
				hero_animator.update_locomotion(h_speed)

		State.AIR:
			_apply_ground_move(move_dir, move_mag, delta, 0.40)
			hero_animator.hold_air_pose(0.45)
			if is_on_floor() and _state_time > 0.12:
				state = State.LAND
				_state_time = 0.0
				hero_animator.play_action("jump", 0.60, 1.35, 0.08)
				AudioManager.play_footstep(_refresh_surface())

		State.DODGE:
			if health != null:
				health.invulnerable = _state_time < 0.34
			var decel := smoothstep(dodge_duration * 0.48, dodge_duration, _state_time)
			var spd := dodge_speed * (1.0 - decel)
			velocity.x = _dodge_dir.x * spd
			velocity.z = _dodge_dir.z * spd
			_face_direction(_dodge_dir, clampf(10.0 * delta, 0.0, 1.0))
			if _state_time >= dodge_duration:
				if health != null:
					health.invulnerable = false
				state = State.GROUND
				_state_time = 0.0

		State.ATTACK:
			var is_first := _attack_combo == 1
			var hit_start := 0.20 if is_first else 0.32
			var hit_end := 0.38 if is_first else 0.52
			var end_t := 0.66 if is_first else 0.86
			var lunge := 2.8 if _state_time < 0.20 else 0.0
			velocity.x = move_toward(velocity.x, _attack_dir.x * lunge, friction * 0.7 * delta)
			velocity.z = move_toward(velocity.z, _attack_dir.z * lunge, friction * 0.7 * delta)

			if _state_time >= hit_start and _state_time <= hit_end:
				if not _attack_hitbox_on and sword_hitbox != null:
					_attack_hitbox_on = true
					sword_hitbox.activate((18.0 if is_first else 28.0) * damage_scale)
			elif _attack_hitbox_on:
				_deactivate_hitbox()

			if is_first and _combo_queued and _state_time >= 0.44:
				if _spend_stamina(12.0):
					_start_attack_step(2)
				else:
					_combo_queued = false
			elif _state_time >= end_t:
				_deactivate_hitbox()
				state = State.GROUND
				_state_time = 0.0

		State.SKILL:
			if health != null:
				health.invulnerable = _state_time < 0.40
			velocity.x = move_toward(velocity.x, 0.0, friction * delta)
			velocity.z = move_toward(velocity.z, 0.0, friction * delta)
			if not _skill_fired and _state_time >= 0.32:
				_skill_fired = true
				_spawn_slash_wave()
			if _state_time >= 0.88:
				if health != null:
					health.invulnerable = false
				state = State.GROUND
				_state_time = 0.0

		State.HURT:
			velocity.x = move_toward(velocity.x, 0.0, friction * 0.65 * delta)
			velocity.z = move_toward(velocity.z, 0.0, friction * 0.65 * delta)
			if _state_time >= 0.38:
				state = State.GROUND
				_state_time = 0.0

	velocity.y = maxf(velocity.y - _gravity * delta, -28.0)
	move_and_slide()

	# Mantener al jugador dentro de los límites del terreno esculpido
	position.x = clampf(position.x, -74.0, 74.0)
	position.z = clampf(position.z, -74.0, 74.0)


func _apply_ground_move(move_dir: Vector3, move_mag: float, delta: float, control: float) -> void:
	var kb_sprint := Input.is_key_pressed(KEY_SHIFT) or virtual_sprint
	var target_spd := 0.0
	if move_mag > 0.08:
		if kb_sprint:
			target_spd = sprint_speed
		else:
			# Media palanca anda con `Walk`, a fondo corre con `run`
			target_spd = lerpf(walk_speed, sprint_speed, clampf((move_mag - 0.55) / 0.45, 0.0, 1.0)) if move_mag > 0.55 else walk_speed * (move_mag / 0.55)
	var desired := move_dir * target_spd
	var rate := (acceleration if move_mag > 0.08 else friction) * control
	velocity.x = move_toward(velocity.x, desired.x, rate * delta)
	velocity.z = move_toward(velocity.z, desired.z, rate * delta)
	if move_mag > 0.08:
		_face_direction(move_dir, clampf(turn_speed * control * delta, 0.0, 1.0))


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
	visuals.rotation.y = lerp_angle(visuals.rotation.y, target_yaw, weight)


func _on_footstep(_is_running: bool) -> void:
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
