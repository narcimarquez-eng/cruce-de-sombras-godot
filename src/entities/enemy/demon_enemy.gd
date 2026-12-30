class_name DemonEnemy
extends CharacterBody3D
## Enemigo demonio («Fenrok, Lobo del Averno» de `enemigos-demonios`).
## Usa el GLB animado con esqueleto (`Idle`, `Walk`, `Run`, `Attack`, `Hit`, `Death`, `SpecialSkill`),
## máquina de estados completa, desvío de obstáculos, flash de daño y respawn.

signal boss_status_changed(enemy_name: String, hp: float, max_hp: float, visible_bar: bool)

enum State { PATROL, CHASE, TELEGRAPH, ATTACK, RECOVER, HIT_STUN, RETURN, DEAD }

@export var terrain_path: NodePath
@export var enemy_name: String = "Fenrok"
@export var enemy_title: String = "Lobo del Averno"
@export var patrol_speed: float = 2.1
@export var chase_speed: float = 4.9
@export var aggro_radius: float = 11.5
@export var leash_radius: float = 22.0
@export var attack_range: float = 2.45
@export var respawn_seconds: float = 18.0

var state: State = State.PATROL

var _home_pos: Vector3 = Vector3.ZERO
var _waypoints: Array[Vector3] = []
var _wp_index: int = 0
var _wait_timer: float = 0.0
var _state_timer: float = 0.0
var _hitbox_on: bool = false
var _stuck_timer: float = 0.0
var _detour_dir: Vector3 = Vector3.ZERO
var _flash_timer: float = 0.0
var _gravity: float = 19.6
var _current_anim: String = ""
var _engaged_once: bool = false
var _terrain: TerrainController = null
var _player: Node3D = null
var _anim: AnimationPlayer = null
var _meshes: Array[MeshInstance3D] = []
var _flash_mat: StandardMaterial3D = null

@onready var body_col: CollisionShape3D = $CollisionShape3D
@onready var visuals: Node3D = $Visuals
@onready var model_root: Node3D = $Visuals/ModelRoot
@onready var health: HealthComponent = $HealthComponent
@onready var hurtbox: Hurtbox3D = $Hurtbox3D
@onready var bite_hitbox: Hitbox3D = $Visuals/BiteHitbox
@onready var nameplate: Label3D = $Nameplate


func _ready() -> void:
	add_to_group("enemies")
	if not terrain_path.is_empty():
		_terrain = get_node_or_null(terrain_path) as TerrainController
	if _terrain != null:
		global_position.y = _terrain.get_height_at(global_position.x, global_position.z)

	_home_pos = global_position
	_waypoints = [
		_home_pos,
		_home_pos + Vector3(4.5, 0.0, -3.2),
		_home_pos + Vector3(2.0, 0.0, 4.2),
	]
	if _terrain != null:
		for i in range(_waypoints.size()):
			var wp := _waypoints[i]
			_waypoints[i] = Vector3(wp.x, _terrain.get_height_at(wp.x, wp.z), wp.z)

	_flash_mat = StandardMaterial3D.new()
	_flash_mat.albedo_color = Color(1.0, 0.36, 0.16, 1.0)
	_flash_mat.emission_enabled = true
	_flash_mat.emission = Color(1.0, 0.25, 0.08, 1.0)
	_flash_mat.emission_energy_multiplier = 1.6

	_setup_model_and_anims(model_root)
	_play_anim("Idle")

	health.health_changed.connect(_on_health_changed)
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	_refresh_nameplate()


func _setup_model_and_anims(root: Node) -> void:
	if root is AnimationPlayer and _anim == null:
		_anim = root as AnimationPlayer
		var loops := ["Idle", "Walk", "Run"]
		for aname: String in _anim.get_animation_list():
			var anim_res := _anim.get_animation(aname)
			if anim_res != null:
				anim_res.loop_mode = Animation.LOOP_LINEAR if loops.has(aname) else Animation.LOOP_NONE
	if root is MeshInstance3D:
		var mi := root as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		_meshes.append(mi)
		# Asegurar corte alfa limpio en el pelaje para evitar recuadros negros en Vulkan Mobile
		if mi.mesh != null:
			for s in range(mi.mesh.get_surface_count()):
				var sm := mi.get_active_material(s)
				if sm is StandardMaterial3D:
					var m := sm as StandardMaterial3D
					if m.resource_name.find("pelo") != -1 or mi.name.find("pelo") != -1:
						m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
						m.alpha_scissor_threshold = 0.42
						m.cull_mode = BaseMaterial3D.CULL_DISABLED
	for c in root.get_children():
		_setup_model_and_anims(c)


func _find_player() -> Node3D:
	if _player != null and is_instance_valid(_player):
		return _player
	var p := get_tree().get_first_node_in_group("player")
	if p is Node3D:
		_player = p as Node3D
	return _player


func _is_player_alive(p: Node3D) -> bool:
	if p == null:
		return false
	var hp_node := p.get_node_or_null("HealthComponent") as HealthComponent
	if hp_node != null:
		return not hp_node.is_dead
	return true


func _play_anim(anim_name: String, force_restart: bool = false) -> void:
	if _anim == null:
		return
	if not _anim.has_animation(anim_name):
		return
	if _current_anim == anim_name and not force_restart:
		return
	_current_anim = anim_name
	_anim.play(anim_name, 0.16)


func _on_health_changed(cur: float, max_v: float) -> void:
	if _engaged_once:
		boss_status_changed.emit("%s · %s" % [enemy_name, enemy_title], cur, max_v, true)


func _on_damaged(_amount: float, source_pos: Vector3) -> void:
	if state == State.DEAD:
		return
	_engaged_once = true
	_flash_timer = 0.14
	for mi in _meshes:
		mi.material_overlay = _flash_mat

	# Encarar al atacante y entrar en HIT_STUN si no está ya muerto
	var to_src := source_pos - global_position
	to_src.y = 0.0
	if to_src.length_squared() > 0.01:
		_face_dir(to_src.normalized(), 1.0)
		velocity.x = -to_src.normalized().x * 3.4
		velocity.z = -to_src.normalized().z * 3.4

	if bite_hitbox != null:
		bite_hitbox.deactivate()
	_hitbox_on = false
	state = State.HIT_STUN
	_state_timer = 0.40
	_play_anim("Hit", true)
	AudioManager.play_sfx("wolf_hit", -3.0, 0.09)
	boss_status_changed.emit("%s · %s" % [enemy_name, enemy_title], health.current_hp, health.max_hp, true)
	_refresh_nameplate()


func _on_died() -> void:
	state = State.DEAD
	_state_timer = respawn_seconds
	if bite_hitbox != null:
		bite_hitbox.deactivate()
	_hitbox_on = false
	body_col.set_deferred("disabled", true)
	hurtbox.set_deferred("monitorable", false)
	velocity = Vector3.ZERO
	_play_anim("Death", true)
	AudioManager.play_sfx("wolf_death", -1.5, 0.05)
	QuestManager.on_fenrok_defeated()
	boss_status_changed.emit("%s · Derrotado" % enemy_name, 0.0, health.max_hp, true)
	_refresh_nameplate()


func _respawn() -> void:
	global_position = _home_pos
	velocity = Vector3.ZERO
	body_col.disabled = false
	hurtbox.monitorable = true
	health.reset()
	_engaged_once = false
	state = State.PATROL
	_wp_index = 0
	_wait_timer = 1.0
	_play_anim("Idle", true)
	boss_status_changed.emit("%s · %s" % [enemy_name, enemy_title], health.current_hp, health.max_hp, false)
	_refresh_nameplate()


func _refresh_nameplate() -> void:
	if nameplate == null:
		return
	if state == State.DEAD:
		nameplate.text = "%s · Derrotado" % enemy_name
		nameplate.modulate = Color(0.68, 0.62, 0.58, 0.85)
	elif state == State.TELEGRAPH:
		nameplate.text = "¡%s ataca!" % enemy_name
		nameplate.modulate = Color(1.0, 0.42, 0.24, 1.0)
	else:
		nameplate.text = "%s · %s" % [enemy_name, enemy_title]
		nameplate.modulate = Color(1.0, 0.72, 0.46, 0.96)


func _face_dir(dir: Vector3, weight: float) -> void:
	var target_yaw := atan2(-dir.x, -dir.z)
	visuals.rotation.y = lerp_angle(visuals.rotation.y, target_yaw, weight)


func _physics_process(delta: float) -> void:
	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _flash_timer <= 0.0:
			for mi in _meshes:
				mi.material_overlay = null

	if not is_on_floor():
		velocity.y -= _gravity * delta
	elif velocity.y < 0.0:
		velocity.y = -0.1

	var p := _find_player()
	var player_alive := _is_player_alive(p)
	var dist_player := global_position.distance_to(p.global_position) if p != null else 999.0
	var dist_home := global_position.distance_to(_home_pos)

	if nameplate != null:
		var cam := get_viewport().get_camera_3d()
		if cam != null:
			nameplate.visible = cam.global_position.distance_to(global_position) < 18.0

	match state:
		State.DEAD:
			velocity.x = lerpf(velocity.x, 0.0, clampf(10.0 * delta, 0.0, 1.0))
			velocity.z = lerpf(velocity.z, 0.0, clampf(10.0 * delta, 0.0, 1.0))
			move_and_slide()
			_state_timer -= delta
			if _state_timer <= 0.0:
				_respawn()
			return

		State.PATROL:
			if player_alive and dist_player <= aggro_radius:
				_enter_chase()
			elif _wait_timer > 0.0:
				_wait_timer -= delta
				velocity.x = lerpf(velocity.x, 0.0, clampf(12.0 * delta, 0.0, 1.0))
				velocity.z = lerpf(velocity.z, 0.0, clampf(12.0 * delta, 0.0, 1.0))
				_play_anim("Idle")
			else:
				var wp := _waypoints[_wp_index]
				var to_wp := wp - global_position
				to_wp.y = 0.0
				if to_wp.length() < 0.9:
					_wp_index = (_wp_index + 1) % _waypoints.size()
					_wait_timer = 2.0
				else:
					var d := to_wp.normalized()
					velocity.x = lerpf(velocity.x, d.x * patrol_speed, clampf(8.0 * delta, 0.0, 1.0))
					velocity.z = lerpf(velocity.z, d.z * patrol_speed, clampf(8.0 * delta, 0.0, 1.0))
					_face_dir(d, clampf(6.0 * delta, 0.0, 1.0))
					_play_anim("Walk")

		State.CHASE:
			if not player_alive or dist_home > leash_radius:
				state = State.RETURN
				boss_status_changed.emit("%s · %s" % [enemy_name, enemy_title], health.current_hp, health.max_hp, false)
			elif dist_player <= attack_range:
				state = State.TELEGRAPH
				_state_timer = 0.42
				velocity.x = 0.0
				velocity.z = 0.0
				_play_anim("Idle")
				_refresh_nameplate()
			else:
				var to_p := p.global_position - global_position
				to_p.y = 0.0
				var dir := to_p.normalized()
				if _stuck_timer > 0.0:
					_stuck_timer -= delta
					dir = _detour_dir
				elif Vector2(velocity.x, velocity.z).length() < 0.4:
					_detour_dir = Vector3(-dir.z, 0.0, dir.x).normalized()
					_stuck_timer = 0.8
				velocity.x = lerpf(velocity.x, dir.x * chase_speed, clampf(10.0 * delta, 0.0, 1.0))
				velocity.z = lerpf(velocity.z, dir.z * chase_speed, clampf(10.0 * delta, 0.0, 1.0))
				_face_dir(dir, clampf(10.0 * delta, 0.0, 1.0))
				_play_anim("Run")

		State.TELEGRAPH:
			_state_timer -= delta
			velocity.x = lerpf(velocity.x, 0.0, clampf(14.0 * delta, 0.0, 1.0))
			velocity.z = lerpf(velocity.z, 0.0, clampf(14.0 * delta, 0.0, 1.0))
			if p != null:
				var to_p := p.global_position - global_position
				to_p.y = 0.0
				if to_p.length_squared() > 0.01:
					_face_dir(to_p.normalized(), clampf(14.0 * delta, 0.0, 1.0))
			if _state_timer <= 0.0:
				state = State.ATTACK
				_state_timer = 0.95
				_hitbox_on = false
				_play_anim("Attack", true)
				AudioManager.play_sfx("wolf_bite", -2.5, 0.08)
				_refresh_nameplate()

		State.ATTACK:
			_state_timer -= delta
			var elapsed := 0.95 - _state_timer
			var fwd := -visuals.global_transform.basis.z
			fwd.y = 0.0
			fwd = fwd.normalized()
			var lunge := 3.6 if elapsed < 0.32 else 0.0
			velocity.x = lerpf(velocity.x, fwd.x * lunge, clampf(12.0 * delta, 0.0, 1.0))
			velocity.z = lerpf(velocity.z, fwd.z * lunge, clampf(12.0 * delta, 0.0, 1.0))
			if elapsed >= 0.22 and elapsed <= 0.48:
				if not _hitbox_on and bite_hitbox != null:
					_hitbox_on = true
					bite_hitbox.activate(18.0)
			elif _hitbox_on:
				_hitbox_on = false
				if bite_hitbox != null:
					bite_hitbox.deactivate()
			if _state_timer <= 0.0:
				_hitbox_on = false
				if bite_hitbox != null:
					bite_hitbox.deactivate()
				state = State.RECOVER
				_state_timer = 0.78
				_play_anim("Idle")

		State.RECOVER:
			_state_timer -= delta
			velocity.x = lerpf(velocity.x, 0.0, clampf(12.0 * delta, 0.0, 1.0))
			velocity.z = lerpf(velocity.z, 0.0, clampf(12.0 * delta, 0.0, 1.0))
			if _state_timer <= 0.0:
				if player_alive and dist_player <= aggro_radius * 1.25 and dist_home <= leash_radius:
					_enter_chase()
				else:
					state = State.PATROL

		State.HIT_STUN:
			_state_timer -= delta
			velocity.x = lerpf(velocity.x, 0.0, clampf(9.0 * delta, 0.0, 1.0))
			velocity.z = lerpf(velocity.z, 0.0, clampf(9.0 * delta, 0.0, 1.0))
			if _state_timer <= 0.0:
				if player_alive and dist_home <= leash_radius:
					_enter_chase()
				else:
					state = State.RETURN

		State.RETURN:
			var to_h := _home_pos - global_position
			to_h.y = 0.0
			if to_h.length() < 1.2:
				health.heal(health.max_hp)
				_engaged_once = false
				state = State.PATROL
				_wait_timer = 1.5
				_play_anim("Idle")
			else:
				var dh := to_h.normalized()
				velocity.x = lerpf(velocity.x, dh.x * patrol_speed * 1.4, clampf(8.0 * delta, 0.0, 1.0))
				velocity.z = lerpf(velocity.z, dh.z * patrol_speed * 1.4, clampf(8.0 * delta, 0.0, 1.0))
				_face_dir(dh, clampf(8.0 * delta, 0.0, 1.0))
				_play_anim("Walk")

	move_and_slide()


func _enter_chase() -> void:
	_engaged_once = true
	state = State.CHASE
	AudioManager.play_sfx("wolf_growl", -3.0, 0.07)
	boss_status_changed.emit("%s · %s" % [enemy_name, enemy_title], health.current_hp, health.max_hp, true)
