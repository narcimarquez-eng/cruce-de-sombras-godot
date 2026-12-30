class_name VeladoresStele
extends StaticBody3D
## Estela de los Veladores: monolito tallado en piedra PBR junto al muro de Piedralta
## con runas emisivas que despiertan el arte «Tajo de Ceniza» (h1) de Kaelen.

@export var terrain_path: NodePath

var _player_in_range: Node3D = null
var _inspected: bool = false
var _rune_mat: StandardMaterial3D = null
var _rune_light: OmniLight3D = null
var _nameplate: Label3D = null
var _pulse_phase: float = 0.0


func _ready() -> void:
	collision_layer = 2
	collision_mask = 0

	if not terrain_path.is_empty():
		var terrain := get_node_or_null(terrain_path) as TerrainController
		if terrain != null:
			global_position.y = terrain.get_height_at(global_position.x, global_position.z)

	_build_stele()


func _build_stele() -> void:
	var stone_mat := MaterialLibrary.get_wall_stone_material()

	# Pedestal escalonado hundido para asentarse firme en el relieve
	var base := MeshInstance3D.new()
	var base_mesh := BoxMesh.new()
	base_mesh.size = Vector3(1.55, 0.72, 1.15)
	base.mesh = base_mesh
	base.material_override = stone_mat
	base.position = Vector3(0.0, 0.08, 0.0)
	add_child(base)

	# Monolito vertical
	var pillar := MeshInstance3D.new()
	var pillar_mesh := BoxMesh.new()
	pillar_mesh.size = Vector3(0.88, 2.35, 0.46)
	pillar.mesh = pillar_mesh
	pillar.material_override = stone_mat
	pillar.position = Vector3(0.0, 1.48, 0.0)
	add_child(pillar)

	# Coronamiento piramidal
	var cap := MeshInstance3D.new()
	var cap_mesh := CylinderMesh.new()
	cap_mesh.top_radius = 0.14
	cap_mesh.bottom_radius = 0.56
	cap_mesh.height = 0.50
	cap_mesh.radial_segments = 4
	cap.mesh = cap_mesh
	cap.material_override = stone_mat
	cap.rotation.y = PI * 0.25
	cap.position = Vector3(0.0, 2.86, 0.0)
	add_child(cap)

	# Runa vertical ámbar/dorada (delante y detrás)
	_rune_mat = StandardMaterial3D.new()
	_rune_mat.albedo_color = Color(1.0, 0.76, 0.30, 1.0)
	_rune_mat.emission_enabled = true
	_rune_mat.emission = Color(1.0, 0.65, 0.18, 1.0)
	_rune_mat.emission_energy_multiplier = 1.65

	for side_z: float in [0.24, -0.24]:
		# Espiga central fina
		var glyph := MeshInstance3D.new()
		var gm := BoxMesh.new()
		gm.size = Vector3(0.065, 1.38, 0.04)
		glyph.mesh = gm
		glyph.material_override = _rune_mat
		glyph.position = Vector3(0.0, 1.54, side_z)
		add_child(glyph)

		# Rombo arcano superior
		var diamond := MeshInstance3D.new()
		var dm := BoxMesh.new()
		dm.size = Vector3(0.28, 0.28, 0.045)
		diamond.mesh = dm
		diamond.material_override = _rune_mat
		diamond.rotation.z = PI * 0.25
		diamond.position = Vector3(0.0, 1.96, side_z)
		add_child(diamond)

		# Alas en chevrón ascendente (emblema de los Veladores)
		for side_x: float in [-1.0, 1.0]:
			var wing := MeshInstance3D.new()
			var wm := BoxMesh.new()
			wm.size = Vector3(0.32, 0.06, 0.04)
			wing.mesh = wm
			wing.material_override = _rune_mat
			wing.rotation.z = deg_to_rad(36.0 * side_x)
			wing.position = Vector3(0.18 * side_x, 1.56, side_z)
			add_child(wing)

			var low_wing := MeshInstance3D.new()
			var lwm := BoxMesh.new()
			lwm.size = Vector3(0.22, 0.05, 0.04)
			low_wing.mesh = lwm
			low_wing.material_override = _rune_mat
			low_wing.rotation.z = deg_to_rad(-36.0 * side_x)
			low_wing.position = Vector3(0.13 * side_x, 1.24, side_z)
			add_child(low_wing)

	_rune_light = OmniLight3D.new()
	_rune_light.light_color = Color(1.0, 0.68, 0.24, 1.0)
	_rune_light.light_energy = 1.8
	_rune_light.omni_range = 5.5
	_rune_light.position = Vector3(0.0, 1.70, 0.45)
	add_child(_rune_light)

	# Colisión física
	var col := CollisionShape3D.new()
	var cs := BoxShape3D.new()
	cs.size = Vector3(1.45, 2.8, 1.05)
	col.shape = cs
	col.position = Vector3(0.0, 1.3, 0.0)
	add_child(col)

	# Área de interacción
	var area := Area3D.new()
	area.name = "InteractArea"
	area.collision_layer = 128
	area.collision_mask = 4
	var acol := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 3.2
	acol.shape = sph
	acol.position = Vector3(0.0, 1.0, 0.0)
	area.add_child(acol)
	area.body_entered.connect(_on_body_entered)
	area.body_exited.connect(_on_body_exited)
	add_child(area)

	_nameplate = Label3D.new()
	_nameplate.position = Vector3(0.0, 3.35, 0.0)
	_nameplate.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	_nameplate.alpha_cut = Label3D.ALPHA_CUT_DISABLED
	_nameplate.font_size = 26
	_nameplate.pixel_size = 0.0032
	_nameplate.outline_size = 8
	_nameplate.outline_modulate = Color(0.05, 0.04, 0.03, 0.9)
	add_child(_nameplate)
	_refresh_nameplate(false)


func _on_body_entered(body: Node3D) -> void:
	if body.has_method("set_nearby_interactable"):
		_player_in_range = body
		body.call("set_nearby_interactable", self)
		_refresh_nameplate(true)


func _on_body_exited(body: Node3D) -> void:
	if body == _player_in_range:
		if body.has_method("clear_nearby_interactable"):
			body.call("clear_nearby_interactable", self)
		_player_in_range = null
		_refresh_nameplate(false)


func get_interact_label() -> String:
	return "Examinar"


func begin_dialogue() -> DialogueData:
	if _nameplate != null:
		_nameplate.visible = false
	return DialogueData.create_stele_dialogue(_inspected)


func end_dialogue() -> void:
	if not _inspected:
		_inspected = true
		QuestManager.on_stele_inspected()
		AudioManager.play_sfx("dialogue_open", -1.5, 0.02)
	_refresh_nameplate(_player_in_range != null)


func _refresh_nameplate(in_range: bool) -> void:
	if _nameplate == null:
		return
	if in_range:
		_nameplate.text = "Estela de los Veladores\n[Examinar]"
		_nameplate.modulate = Color(1.0, 0.88, 0.48, 1.0)
	else:
		_nameplate.text = "Estela de los Veladores"
		_nameplate.modulate = Color(0.96, 0.84, 0.56, 0.92)


func _process(delta: float) -> void:
	_pulse_phase += delta * (3.2 if _inspected else 2.0)
	var pulse := 0.5 + 0.5 * sin(_pulse_phase)
	if _rune_mat != null:
		_rune_mat.emission_energy_multiplier = lerpf(2.2, 3.6, pulse) if _inspected else lerpf(1.1, 2.1, pulse)
	if _rune_light != null:
		_rune_light.light_energy = lerpf(2.1, 3.4, pulse) if _inspected else lerpf(1.1, 1.9, pulse)
	if _nameplate != null:
		var cam := get_viewport().get_camera_3d()
		if cam != null:
			_nameplate.visible = cam.global_position.distance_to(global_position) < 13.0
