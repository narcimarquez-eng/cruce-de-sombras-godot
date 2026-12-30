class_name VillagerNPC
extends CharacterBody3D
## NPC aldeano/guarda modular ensamblado con `ArmadurasCharacter`.
## Detecta la proximidad del jugador mediante `InteractArea`, gira suavemente
## para mirarle, muestra una placa flotante diegética y entrega el recurso de diálogo.

@export var terrain_path: NodePath
@export var npc_name: String = "Bram"
@export var npc_role: String = "Guarda de Umbría"
@export var look_at_default: Vector3 = Vector3(-2.6, 0.0, 4.2)

var has_met_player: bool = false
var _player_in_range: Node3D = null
var _talking: bool = false
var _default_yaw: float = 0.0

@onready var visuals: Node3D = $Visuals
@onready var character_rig: ArmadurasCharacter = $Visuals/ArmadurasCharacter
@onready var interact_area: Area3D = $InteractArea
@onready var nameplate: Label3D = $Nameplate


func _ready() -> void:
	if not terrain_path.is_empty():
		var terrain := get_node_or_null(terrain_path) as TerrainController
		if terrain != null:
			global_position.y = terrain.get_height_at(global_position.x, global_position.z)

	var dir_to_default := look_at_default - global_position
	dir_to_default.y = 0.0
	if dir_to_default.length_squared() > 0.01:
		_default_yaw = atan2(-dir_to_default.x, -dir_to_default.z)
		visuals.rotation.y = _default_yaw

	interact_area.body_entered.connect(_on_body_entered)
	interact_area.body_exited.connect(_on_body_exited)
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
	return "Hablar"


func begin_dialogue() -> DialogueData:
	_talking = true
	if character_rig != null:
		character_rig.set_talking(true)
	nameplate.visible = false
	return DialogueData.create_bram_dialogue(has_met_player)


func end_dialogue() -> void:
	_talking = false
	has_met_player = true
	if character_rig != null:
		character_rig.set_talking(false)
	_refresh_nameplate(_player_in_range != null)


func _refresh_nameplate(in_range: bool) -> void:
	if nameplate == null:
		return
	if in_range:
		nameplate.text = "%s · %s\n[Hablar]" % [npc_name, npc_role]
		nameplate.modulate = Color(1.0, 0.88, 0.56, 0.98)
	else:
		nameplate.text = "%s · %s" % [npc_name, npc_role]
		nameplate.modulate = Color(0.96, 0.90, 0.76, 0.95)


func _process(delta: float) -> void:
	var target_yaw := _default_yaw
	if _player_in_range != null or _talking:
		var focus := _player_in_range
		if focus != null:
			var to_player := focus.global_position - global_position
			to_player.y = 0.0
			if to_player.length_squared() > 0.01:
				target_yaw = atan2(-to_player.x, -to_player.z)

	visuals.rotation.y = lerp_angle(visuals.rotation.y, target_yaw, clampf(delta * 5.0, 0.0, 1.0))

	if character_rig != null:
		character_rig.update_animation(delta, 0.0, false, 0.0)

	if not _talking and nameplate != null:
		var cam := get_viewport().get_camera_3d()
		if cam != null:
			var d := cam.global_position.distance_to(global_position)
			nameplate.visible = d < 9.5
