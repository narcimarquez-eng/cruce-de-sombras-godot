class_name ArmadurasCharacter
extends Node3D
## Ensamblador modular reutilizable de personajes basado en `Armaduras-glb`.
## Construye un esqueleto humanoide articulado con cota de malla base (underlayer) y
## acopla dinámicamente cualquier conjunto de piezas GLB rígidas (casco, coraza, hombreras,
## guanteletes, cinturón, escarcelas, musleras, rodilleras, grebas, espada y escudo)
## preservando el anclaje exacto respecto a cada hueso de `CreadorHumano_hombre`.

@export var skin_texture_path: String = "res://assets/models/characters/armaduras/head/piel_hombre.webp"
@export var head_scene_path: String = "res://assets/models/characters/armaduras/head/cabeza.glb"
@export var hair_scene_path: String = "res://assets/models/characters/armaduras/head/corto.glb"
@export var hair_tint: Color = Color(0.14, 0.10, 0.075, 1.0)
@export var skin_tint: Color = Color(0.84, 0.72, 0.64, 1.0)
@export var armor_set_dir: String = "res://assets/models/characters/armaduras/leon"
@export var armor_albedo_tint: Color = Color(1.0, 1.0, 1.0, 1.0)
@export var disable_armor_emission: bool = false
@export var include_helmet: bool = true
@export var include_weapon: bool = true
@export var include_shield: bool = true
@export var underlayer_tint: Color = Color(0.14, 0.145, 0.16, 1.0)
@export var underlayer_metallic: float = 0.72
@export var underlayer_roughness: float = 0.56
@export var idle_style: String = "combat"
@export var weapon_mount_mode: String = "auto"

# Posiciones de reposo exactas extraídas de `Armaduras-glb/piezas/` (metros, pies en y=0)
const BONE_REST := {
	"Torso": Vector3(0.0, 1.416, 0.0),
	"Head": Vector3(0.0, 1.775, 0.023),
	"UpperArm_L": Vector3(0.188, 1.631, -0.004),
	"UpperArm_R": Vector3(-0.188, 1.631, -0.004),
	"Forearm_L": Vector3(0.372, 1.384, -0.004),
	"Forearm_R": Vector3(-0.372, 1.384, -0.004),
	"hand_L": Vector3(0.531, 1.147, 0.025),
	"hand_R": Vector3(-0.531, 1.147, 0.025),
	"Thigh_L": Vector3(0.105, 1.151, 0.0),
	"Thigh_R": Vector3(-0.105, 1.151, 0.0),
	"Shin_L": Vector3(0.117, 0.603, 0.0),
	"Shin_R": Vector3(-0.117, 0.603, 0.0),
	"Ankle_L": Vector3(0.138, 0.082, -0.021),
	"Ankle_R": Vector3(-0.138, 0.082, -0.021),
}

const ARMOR_FILES := [
	"torso.glb",
	"belt.glb",
	"shoulders.glb",
	"gloves.glb",
	"tassets.glb",
	"cuisses.glb",
	"knees.glb",
	"boots.glb",
]

var _model_root: Node3D = null
var _hips_pivot: Node3D = null
var _bones: Dictionary = {}
var _rest_rot: Dictionary = {}
var _anim_phase: float = 0.0
var _stride_prev_sign: float = 1.0
var _footstep_callback: Callable = Callable()
var _action_timer: float = 0.0
var _action_name: String = ""
var _is_talking: bool = false
var _attack_timer: float = 0.0
var _attack_duration: float = 0.42
var _attack_combo: int = 1
var _is_blocking: bool = false
var _hit_timer: float = 0.0


func _ready() -> void:
	build_character()


func set_footstep_callback(cb: Callable) -> void:
	_footstep_callback = cb


func set_talking(active: bool) -> void:
	_is_talking = active


func trigger_attack_pose(combo_step: int = 1, duration: float = 0.42) -> void:
	_attack_combo = combo_step
	_attack_duration = maxf(0.18, duration)
	_attack_timer = _attack_duration


func set_blocking(active: bool) -> void:
	_is_blocking = active


func trigger_hit_recoil(duration: float = 0.24) -> void:
	_hit_timer = maxf(0.1, duration)


func trigger_action_pose(action_name: String, duration: float = 0.35) -> void:
	_action_name = action_name
	_action_timer = duration


func build_character() -> void:
	for c in get_children():
		c.queue_free()
	_bones.clear()
	_rest_rot.clear()

	# Las piezas de Armaduras-glb miran hacia +Z; rotamos PI para alinear con -Z (forward de Godot).
	_model_root = Node3D.new()
	_model_root.name = "ModelRoot"
	_model_root.rotation.y = PI
	add_child(_model_root)

	_hips_pivot = Node3D.new()
	_hips_pivot.name = "HipsPivot"
	_hips_pivot.position = Vector3(0.0, 1.151, 0.0)
	_model_root.add_child(_hips_pivot)

	_create_skeleton_hierarchy()
	_build_underlayer_body()
	_attach_head()
	_attach_armor_pieces()

	for bname in _bones.keys():
		_rest_rot[bname] = (_bones[bname] as Node3D).rotation

	# Pose natural de reposo con brazos ligeramente bajados respecto a A-pose
	_apply_idle_pose(0.0)


func _create_skeleton_hierarchy() -> void:
	# Torso relativo a HipsPivot (1.151)
	var torso := _make_bone("Torso", _hips_pivot, BONE_REST["Torso"] - _hips_pivot.position)
	_make_bone("Head", torso, BONE_REST["Head"] - BONE_REST["Torso"])

	for side: String in ["L", "R"]:
		var u_name: String = "UpperArm_" + side
		var f_name: String = "Forearm_" + side
		var h_name: String = "hand_" + side
		var ua := _make_bone(u_name, torso, BONE_REST[u_name] - BONE_REST["Torso"])
		var fa := _make_bone(f_name, ua, BONE_REST[f_name] - BONE_REST[u_name])
		_make_bone(h_name, fa, BONE_REST[h_name] - BONE_REST[f_name])

		var t_name: String = "Thigh_" + side
		var s_name: String = "Shin_" + side
		var a_name: String = "Ankle_" + side
		var th := _make_bone(t_name, _hips_pivot, BONE_REST[t_name] - _hips_pivot.position)
		var sh := _make_bone(s_name, th, BONE_REST[s_name] - BONE_REST[t_name])
		_make_bone(a_name, sh, BONE_REST[a_name] - BONE_REST[s_name])


func _make_bone(bname: String, parent_node: Node3D, local_pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = bname
	n.position = local_pos
	parent_node.add_child(n)
	_bones[bname] = n
	return n


func _build_underlayer_body() -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = underlayer_tint
	mat.metallic = underlayer_metallic
	mat.roughness = underlayer_roughness

	var torso := _bones["Torso"] as Node3D
	# Tronco interior más estilizado (achatado en Z) para no asomar por la espalda de la coraza
	_add_capsule(torso, mat, 0.132, 0.42, Vector3(0.0, 0.04, 0.0), Vector3(1.0, 1.0, 0.72))
	_add_capsule(torso, mat, 0.118, 0.22, Vector3(0.0, -0.22, 0.0), Vector3(1.0, 1.0, 0.74))
	_add_capsule(torso, mat, 0.062, 0.20, Vector3(0.0, 0.28, 0.01), Vector3.ONE)

	for side: String in ["L", "R"]:
		var sign_x: float = 1.0 if side == "L" else -1.0
		var ua := _bones["UpperArm_" + side] as Node3D
		var fa := _bones["Forearm_" + side] as Node3D
		var th := _bones["Thigh_" + side] as Node3D
		var sh := _bones["Shin_" + side] as Node3D

		_add_limb_between(ua, mat, 0.056, Vector3.ZERO, fa.position)
		_add_limb_between(fa, mat, 0.048, Vector3.ZERO, (_bones["hand_" + side] as Node3D).position)
		_add_limb_between(th, mat, 0.082, Vector3(0.0, 0.02, 0.0), sh.position)
		_add_limb_between(sh, mat, 0.064, Vector3.ZERO, (_bones["Ankle_" + side] as Node3D).position)
		_add_capsule(_bones["hand_" + side] as Node3D, mat, 0.042, 0.10, Vector3(sign_x * 0.02, -0.02, 0.0), Vector3.ONE)


func _add_capsule(parent_node: Node3D, mat: Material, radius: float, height: float, offset: Vector3, sc: Vector3 = Vector3.ONE) -> void:
	var mi := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = radius
	cm.height = maxf(height, radius * 2.02)
	cm.radial_segments = 10
	cm.rings = 4
	mi.mesh = cm
	mi.material_override = mat
	mi.position = offset
	mi.scale = sc
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent_node.add_child(mi)


func _add_limb_between(parent_node: Node3D, mat: Material, radius: float, p0: Vector3, p1: Vector3) -> void:
	var delta := p1 - p0
	var length := delta.length()
	if length < 0.02:
		return
	var mi := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = radius
	cm.height = maxf(length + radius * 0.8, radius * 2.04)
	cm.radial_segments = 10
	cm.rings = 3
	mi.mesh = cm
	mi.material_override = mat
	mi.position = (p0 + p1) * 0.5
	var dir := delta.normalized()
	var up := Vector3.UP
	if absf(dir.dot(up)) < 0.99:
		var axis := up.cross(dir).normalized()
		var angle := acos(clampf(up.dot(dir), -1.0, 1.0))
		mi.basis = Basis(axis, angle)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent_node.add_child(mi)


func _attach_head() -> void:
	if head_scene_path.is_empty() or not ResourceLoader.exists(head_scene_path):
		return
	var head_scene := load(head_scene_path) as PackedScene
	if head_scene == null:
		return
	var head_inst := head_scene.instantiate() as Node3D

	var skin_mat := StandardMaterial3D.new()
	if not skin_texture_path.is_empty() and ResourceLoader.exists(skin_texture_path):
		skin_mat.albedo_texture = load(skin_texture_path)
	skin_mat.albedo_color = skin_tint
	skin_mat.roughness = 0.66
	skin_mat.metallic = 0.0

	var head_bone := _bones["Head"] as Node3D
	_reparent_head_meshes(head_inst, head_bone, skin_mat)
	head_inst.queue_free()

	# Ojos basados en las coordenadas exactas de `cabeza.glb` (`extras.ojos.base`)
	_attach_eyes(head_bone)

	# Pelo modular (ajustado si lleva casco/corona o a volumen natural si va descubierto)
	if not hair_scene_path.is_empty() and ResourceLoader.exists(hair_scene_path):
		var hair_scene := load(hair_scene_path) as PackedScene
		if hair_scene != null:
			var hair_inst := hair_scene.instantiate() as Node3D
			var hair_mat := StandardMaterial3D.new()
			hair_mat.albedo_color = hair_tint
			hair_mat.roughness = 0.78
			_apply_hair_mat(hair_inst, hair_mat)
			if include_helmet:
				# El GLB ya tiene el scale 0.5 horneado; 0.99x0.96 abraza el cráneo sin calvas en las sienes
				hair_inst.scale = Vector3(0.99, 0.96, 0.99)
				hair_inst.position = Vector3(0.0, 0.002, 0.0)
			else:
				hair_inst.scale = Vector3(1.03, 1.02, 1.03)
				hair_inst.position = Vector3(0.0, 0.005, 0.0)
			head_bone.add_child(hair_inst)


func _attach_eyes(head_bone: Node3D) -> void:
	var sclera_mat := StandardMaterial3D.new()
	sclera_mat.albedo_color = Color(0.84, 0.80, 0.75, 1.0)
	sclera_mat.roughness = 0.16
	sclera_mat.metallic = 0.0

	var iris_mat := StandardMaterial3D.new()
	iris_mat.albedo_color = Color(0.14, 0.10, 0.06, 1.0)
	iris_mat.roughness = 0.12

	var pupil_mat := StandardMaterial3D.new()
	pupil_mat.albedo_color = Color(0.02, 0.02, 0.02, 1.0)
	pupil_mat.roughness = 0.08

	for sign_x: float in [1.0, -1.0]:
		var eye_pivot := Node3D.new()
		eye_pivot.position = Vector3(sign_x * 0.03671, 0.12244, 0.09508)
		head_bone.add_child(eye_pivot)

		var sclera := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.0177
		sm.height = 0.0354
		sm.radial_segments = 12
		sm.rings = 8
		sclera.mesh = sm
		sclera.material_override = sclera_mat
		eye_pivot.add_child(sclera)

		var iris := MeshInstance3D.new()
		var im := SphereMesh.new()
		im.radius = 0.0102
		im.height = 0.0204
		im.radial_segments = 10
		im.rings = 6
		iris.mesh = im
		iris.material_override = iris_mat
		# Colocar el iris ligeramente por fuera del radio de la esclerótica (0.0177) para que sea visible
		iris.position = Vector3(0.0, 0.0, 0.0138)
		iris.scale = Vector3(1.0, 1.0, 0.45)
		eye_pivot.add_child(iris)

		var pupil := MeshInstance3D.new()
		var pm := SphereMesh.new()
		pm.radius = 0.0052
		pm.height = 0.0104
		pm.radial_segments = 8
		pm.rings = 4
		pupil.mesh = pm
		pupil.material_override = pupil_mat
		pupil.position = Vector3(0.0, 0.0, 0.0168)
		pupil.scale = Vector3(1.0, 1.0, 0.40)
		eye_pivot.add_child(pupil)


func _apply_hair_mat(node: Node, mat: Material) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for c in node.get_children():
		_apply_hair_mat(c, mat)


func _reparent_head_meshes(node: Node, target_bone: Node3D, skin_mat: Material) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.name == "Colmillos" or mi.name == "Aros":
			return
		var dup := MeshInstance3D.new()
		dup.name = mi.name
		dup.mesh = mi.mesh
		dup.transform = mi.transform
		if mi.name == "Pestanas":
			var lash := StandardMaterial3D.new()
			lash.albedo_color = Color(0.10, 0.08, 0.06, 1.0)
			lash.roughness = 0.85
			dup.material_override = lash
		else:
			dup.material_override = skin_mat
		dup.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		target_bone.add_child(dup)
		return
	for c in node.get_children():
		_reparent_head_meshes(c, target_bone, skin_mat)


func _attach_armor_pieces() -> void:
	var files: Array[String] = []
	for f in ARMOR_FILES:
		files.append(f)
	if include_helmet:
		files.append("helmet.glb")
	if include_weapon:
		files.append("weapon.glb")
	if include_shield:
		files.append("shield.glb")

	for fname in files:
		var full_path := armor_set_dir.path_join(fname)
		if not ResourceLoader.exists(full_path):
			continue
		var packed := load(full_path) as PackedScene
		if packed == null:
			continue
		var inst := packed.instantiate() as Node3D
		if fname == "shield.glb":
			_attach_shield_on_forearm(inst)
		elif fname == "weapon.glb" and weapon_mount_mode == "staff":
			_attach_staff_in_hand(inst)
		elif fname == "helmet.glb":
			_attach_glb_bone_children(inst, 1.18, Vector3(0.0, 0.012, -0.002))
		else:
			_attach_glb_bone_children(inst)
		inst.queue_free()


func _attach_staff_in_hand(inst: Node3D) -> void:
	var staff_mesh := _find_first_mesh(inst)
	if staff_mesh == null:
		return
	var hand_r := _bones["hand_R"] as Node3D
	var mount := Node3D.new()
	mount.name = "StaffMount"
	# Baculo_Recluta mide de y=-1.142 a y=+0.650; agarrado por el origen en hand_R la base roza el suelo
	mount.position = Vector3(-0.025, 0.02, 0.025)
	mount.scale = Vector3.ONE
	hand_r.add_child(mount)

	var copy := staff_mesh.duplicate() as MeshInstance3D
	copy.transform = Transform3D.IDENTITY
	copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_apply_armor_material_overrides(copy)
	mount.add_child(copy)


func _attach_shield_on_forearm(inst: Node3D) -> void:
	var shield_mesh := _find_first_mesh(inst)
	if shield_mesh == null:
		return
	var forearm_l := _bones["Forearm_L"] as Node3D
	var mount := Node3D.new()
	mount.name = "ShieldMount"
	# Sujeto a la cara exterior del antebrazo izquierdo, cresta vertical y emblema mirando afuera/delante
	mount.position = Vector3(0.14, -0.14, 0.05)
	mount.basis = Basis(Vector3.UP, deg_to_rad(84.0)) * Basis(Vector3.RIGHT, deg_to_rad(22.0))
	mount.scale = Vector3.ONE * 0.96
	forearm_l.add_child(mount)

	var copy := shield_mesh.duplicate() as MeshInstance3D
	copy.transform = Transform3D.IDENTITY
	copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_apply_armor_material_overrides(copy)
	mount.add_child(copy)


func _find_first_mesh(node: Node) -> MeshInstance3D:
	if node is MeshInstance3D:
		return node as MeshInstance3D
	for c in node.get_children():
		var found := _find_first_mesh(c)
		if found != null:
			return found
	return null


func _attach_glb_bone_children(node: Node, extra_scale: float = 1.0, extra_offset: Vector3 = Vector3.ZERO) -> void:
	if _bones.has(node.name) and node is Node3D:
		var src_bone := node as Node3D
		var target_bone := _bones[node.name] as Node3D
		# Envolver en un nodo que preserva la rotación/escala de reposo exacta del hueso del GLB
		var adapter := Node3D.new()
		adapter.name = src_bone.name + "_Adapter"
		adapter.basis = src_bone.basis.scaled(Vector3.ONE * extra_scale)
		adapter.position = extra_offset
		target_bone.add_child(adapter)
		for c in src_bone.get_children():
			if c is Node3D:
				var copy := (c as Node3D).duplicate() as Node3D
				_ensure_shadow_casting(copy)
				_apply_armor_material_overrides(copy)
				adapter.add_child(copy)
		return
	for c in node.get_children():
		_attach_glb_bone_children(c, extra_scale, extra_offset)


func _apply_armor_material_overrides(node: Node) -> void:
	var needs_tint := not armor_albedo_tint.is_equal_approx(Color.WHITE)
	if not needs_tint and not disable_armor_emission:
		return
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			for s_idx in range(mi.mesh.get_surface_count()):
				var base_mat := mi.get_active_material(s_idx)
				if base_mat is StandardMaterial3D:
					var dup := (base_mat as StandardMaterial3D).duplicate() as StandardMaterial3D
					if needs_tint:
						dup.albedo_color = dup.albedo_color * armor_albedo_tint
					if disable_armor_emission:
						dup.emission_enabled = false
					mi.set_surface_override_material(s_idx, dup)
	for c in node.get_children():
		_apply_armor_material_overrides(c)


func _ensure_shadow_casting(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for c in node.get_children():
		_ensure_shadow_casting(c)


func update_animation(delta: float, speed_ratio: float, is_dodging: bool = false, dodge_progress: float = 0.0) -> void:
	if _hips_pivot == null:
		return

	if _action_timer > 0.0:
		_action_timer = maxf(0.0, _action_timer - delta)
	if _hit_timer > 0.0:
		_hit_timer = maxf(0.0, _hit_timer - delta)

	if is_dodging:
		_attack_timer = 0.0
		var arc := sin(clampf(dodge_progress, 0.0, 1.0) * PI)
		_hips_pivot.position.y = lerpf(_hips_pivot.position.y, 0.90 - arc * 0.14, clampf(delta * 16.0, 0.0, 1.0))
		(_bones["Torso"] as Node3D).rotation = Vector3(-0.62 * arc, 0.25 * arc, 0.0)
		(_bones["UpperArm_R"] as Node3D).rotation = Vector3(0.45, -0.20, 0.54)
		(_bones["UpperArm_L"] as Node3D).rotation = Vector3(-0.35, 0.20, -0.52)
		(_bones["Thigh_L"] as Node3D).rotation = Vector3(-0.65 * arc, 0.0, 0.0)
		(_bones["Thigh_R"] as Node3D).rotation = Vector3(0.35 * arc, 0.0, 0.0)
		(_bones["Shin_L"] as Node3D).rotation = Vector3(0.85 * arc, 0.0, 0.0)
		(_bones["Shin_R"] as Node3D).rotation = Vector3(0.45 * arc, 0.0, 0.0)
		return

	if _attack_timer > 0.0:
		_attack_timer = maxf(0.0, _attack_timer - delta)
		var p := 1.0 - (_attack_timer / _attack_duration)
		_apply_attack_pose(p, _attack_combo)
		return

	if speed_ratio < 0.06:
		_anim_phase += delta * 1.9
		_apply_idle_pose(_anim_phase)
	else:
		var freq := lerpf(6.5, 11.4, clampf((speed_ratio - 0.15) / 0.85, 0.0, 1.0))
		_anim_phase += delta * freq
		_apply_locomotion_pose(_anim_phase, clampf(speed_ratio, 0.0, 1.0))

	if _is_blocking and idle_style == "combat":
		_apply_block_overlay()

	if _hit_timer > 0.0:
		var r := _hit_timer / 0.24
		(_bones["Torso"] as Node3D).rotation.x += 0.26 * r
		(_bones["Head"] as Node3D).rotation.x += 0.20 * r


func _apply_attack_pose(progress: float, combo_step: int) -> void:
	# Curva rápida: windup (0..0.28), slash (0.28..0.68), recovery (0.68..1.0)
	var slash_t: float
	if progress < 0.28:
		slash_t = -sin((progress / 0.28) * PI * 0.5) * 0.55
	elif progress < 0.68:
		var u := (progress - 0.28) / 0.40
		slash_t = lerpf(-0.55, 1.0, u * u * (3.0 - 2.0 * u))
	else:
		var u := (progress - 0.68) / 0.32
		slash_t = lerpf(1.0, 0.0, u)

	var dir := 1.0 if combo_step == 1 else -1.0
	_hips_pivot.position.y = 1.11 - absf(slash_t) * 0.03
	(_bones["Torso"] as Node3D).rotation = Vector3(-0.18 - maxf(0.0, slash_t) * 0.14, -dir * slash_t * 0.52, dir * 0.06)
	(_bones["Head"] as Node3D).rotation = Vector3(0.14, dir * slash_t * 0.34, 0.0)

	# Brazo derecho ejecuta tajo diagonal firme de espada
	(_bones["UpperArm_R"] as Node3D).rotation = Vector3(-0.85 - slash_t * 0.42, dir * (-0.55 + slash_t * 1.15), 0.25 + (1.0 - slash_t) * 0.35)
	(_bones["Forearm_R"] as Node3D).rotation = Vector3(-0.35 - maxf(0.0, slash_t) * 0.25, -dir * 0.25, 0.05)

	# Escudo izquierdo mantiene guardia durante el tajo
	(_bones["UpperArm_L"] as Node3D).rotation = Vector3(-0.42, 0.38, -0.34)
	(_bones["Forearm_L"] as Node3D).rotation = Vector3(-0.78, 0.45, 0.0)

	# Piernas firmes en estocada
	(_bones["Thigh_L"] as Node3D).rotation = Vector3(-0.28, 0.0, 0.04)
	(_bones["Thigh_R"] as Node3D).rotation = Vector3(0.24, 0.0, -0.04)
	(_bones["Shin_L"] as Node3D).rotation = Vector3(0.32, 0.0, 0.0)
	(_bones["Shin_R"] as Node3D).rotation = Vector3(0.18, 0.0, 0.0)


func _apply_block_overlay() -> void:
	(_bones["Torso"] as Node3D).rotation = Vector3(-0.12, -0.32, 0.0)
	(_bones["Head"] as Node3D).rotation = Vector3(0.10, 0.28, 0.0)
	# Escudo alzado claramente delante del pecho/flanco izquierdo
	(_bones["UpperArm_L"] as Node3D).rotation = Vector3(-0.72, 0.52, -0.18)
	(_bones["Forearm_L"] as Node3D).rotation = Vector3(-0.95, 0.85, 0.16)
	# Espada retrasada lista para contraatacar
	(_bones["UpperArm_R"] as Node3D).rotation = Vector3(0.22, -0.12, 0.48)
	(_bones["Forearm_R"] as Node3D).rotation = Vector3(-0.68, -0.15, 0.08)


func _apply_idle_pose(phase: float) -> void:
	var breath := sin(phase)
	_hips_pivot.position.y = 1.151 + breath * 0.008

	if idle_style == "villager":
		var nod := sin(phase * 1.55) * 0.055 if _is_talking else 0.0
		var gesture := sin(phase * 1.35) * 0.14 if _is_talking else 0.0
		(_bones["Torso"] as Node3D).rotation = Vector3(breath * 0.018, 0.03 + nod * 0.25, 0.0)
		(_bones["Head"] as Node3D).rotation = Vector3(-breath * 0.015 + nod, -0.03 + nod * 0.35, 0.0)

		# Postura relajada de aldeano/guarda con báculo vertical apoyado junto al pie derecho
		(_bones["UpperArm_R"] as Node3D).rotation = Vector3(0.08 + breath * 0.015, 0.02, 0.62)
		(_bones["Forearm_R"] as Node3D).rotation = Vector3(-0.45, 0.0, 0.0)
		# Compensar la rotación de brazo/antebrazo para mantener el báculo recto respecto al suelo
		(_bones["hand_R"] as Node3D).rotation = Vector3(0.37, 0.0, -0.62)

		(_bones["UpperArm_L"] as Node3D).rotation = Vector3(0.06 - breath * 0.015 - absf(gesture) * 0.8, -0.08, -0.62)
		(_bones["Forearm_L"] as Node3D).rotation = Vector3(-0.22 - absf(gesture) * 2.2, 0.08, 0.0)

		(_bones["Thigh_L"] as Node3D).rotation = Vector3(-0.02, 0.04, 0.01)
		(_bones["Thigh_R"] as Node3D).rotation = Vector3(0.02, -0.04, -0.01)
		(_bones["Shin_L"] as Node3D).rotation = Vector3(0.04, 0.0, 0.0)
		(_bones["Shin_R"] as Node3D).rotation = Vector3(0.03, 0.0, 0.0)
		(_bones["Ankle_L"] as Node3D).rotation = Vector3(-0.02, 0.0, 0.0)
		(_bones["Ankle_R"] as Node3D).rotation = Vector3(-0.01, 0.0, 0.0)
		return

	(_bones["Torso"] as Node3D).rotation = Vector3(breath * 0.022, 0.05, 0.0)
	(_bones["Head"] as Node3D).rotation = Vector3(-breath * 0.018, -0.05, 0.0)

	# Guardia medieval heroica: espada visible y separada del muslo derecho, escudo alzado en antebrazo izq
	(_bones["UpperArm_R"] as Node3D).rotation = Vector3(0.06 + breath * 0.03, 0.08, 0.44)
	(_bones["Forearm_R"] as Node3D).rotation = Vector3(-0.54, -0.10, 0.06)
	(_bones["UpperArm_L"] as Node3D).rotation = Vector3(0.10 - breath * 0.02, -0.12, -0.44)
	(_bones["Forearm_L"] as Node3D).rotation = Vector3(-0.42, 0.14, -0.06)

	(_bones["Thigh_L"] as Node3D).rotation = Vector3(-0.04, 0.05, 0.02)
	(_bones["Thigh_R"] as Node3D).rotation = Vector3(0.03, -0.05, -0.02)
	(_bones["Shin_L"] as Node3D).rotation = Vector3(0.06, 0.0, 0.0)
	(_bones["Shin_R"] as Node3D).rotation = Vector3(0.05, 0.0, 0.0)
	(_bones["Ankle_L"] as Node3D).rotation = Vector3(-0.02, 0.0, 0.0)
	(_bones["Ankle_R"] as Node3D).rotation = Vector3(-0.02, 0.0, 0.0)


func _apply_locomotion_pose(phase: float, speed_ratio: float) -> void:
	var s := sin(phase)
	var c := cos(phase)

	# Disparar aviso de pisada en cada cruce por cero
	var cur_sign := 1.0 if s >= 0.0 else -1.0
	if cur_sign != _stride_prev_sign:
		_stride_prev_sign = cur_sign
		if _footstep_callback.is_valid():
			_footstep_callback.call()

	var amp := lerpf(0.32, 0.72, speed_ratio)
	var bob := absf(c) * lerpf(0.025, 0.068, speed_ratio)
	_hips_pivot.position.y = 1.151 - bob

	var lean := lerpf(0.06, 0.24, speed_ratio)
	(_bones["Torso"] as Node3D).rotation = Vector3(-lean, -s * 0.12 * speed_ratio, 0.0)
	(_bones["Head"] as Node3D).rotation = Vector3(lean * 0.65, s * 0.08 * speed_ratio, 0.0)

	# Piernas en contrafase con flexión natural de rodilla
	var th_l := s * amp
	var th_r := -s * amp
	(_bones["Thigh_L"] as Node3D).rotation = Vector3(th_l, 0.0, 0.02)
	(_bones["Thigh_R"] as Node3D).rotation = Vector3(th_r, 0.0, -0.02)

	var knee_l := maxf(0.04, -c * 0.58 * speed_ratio + maxf(0.0, s) * 0.42)
	var knee_r := maxf(0.04, c * 0.58 * speed_ratio + maxf(0.0, -s) * 0.42)
	(_bones["Shin_L"] as Node3D).rotation = Vector3(knee_l, 0.0, 0.0)
	(_bones["Shin_R"] as Node3D).rotation = Vector3(knee_r, 0.0, 0.0)
	(_bones["Ankle_L"] as Node3D).rotation = Vector3(-knee_l * 0.32, 0.0, 0.0)
	(_bones["Ankle_R"] as Node3D).rotation = Vector3(-knee_r * 0.32, 0.0, 0.0)

	# Brazos equilibrando la zancada (espada y escudo listos para el combate)
	(_bones["UpperArm_R"] as Node3D).rotation = Vector3(-s * amp * 0.52 + 0.10, 0.08, 0.46)
	(_bones["Forearm_R"] as Node3D).rotation = Vector3(-0.52 - maxf(0.0, s) * 0.16, -0.08, 0.06)
	(_bones["UpperArm_L"] as Node3D).rotation = Vector3(s * amp * 0.44 + 0.12, -0.14, -0.46)
	(_bones["Forearm_L"] as Node3D).rotation = Vector3(-0.46, 0.14, -0.06)
