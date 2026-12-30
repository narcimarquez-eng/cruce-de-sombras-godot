class_name VillagerNPC
extends CharacterBody3D
## NPC animado de `rpg-cruce-de-caminos` (`torin.glb` / `sira.glb`).
## Soporta animaciones nativas (`idle`, `talk`, `arms_crossed`, `thumbs_up`) o
## generadas por `NpcGestures` cuando el modelo trae esqueleto sin clips.

@export var terrain_path: NodePath
@export var npc_id: String = "torin"
@export var npc_name: String = "Torin"
@export var npc_role: String = "Herrero de Piedralta"
@export var model_scene_path: String = "res://assets/models/characters/npcs/torin.glb"
@export var model_scale: float = 1.0
@export var look_at_default: Vector3 = Vector3(-23.5, 0.0, 4.5)

var _player_in_range: Node3D = null
var _talking: bool = false
var _default_yaw: float = 0.0
var _ap: AnimationPlayer = null
var _idle_timer: float = 4.5
var _celebrate_timer: float = 0.0

@onready var visuals: Node3D = $Visuals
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

	_load_model()

	interact_area.body_entered.connect(_on_body_entered)
	interact_area.body_exited.connect(_on_body_exited)
	_refresh_nameplate(false)


func _load_model() -> void:
	for c in visuals.get_children():
		c.queue_free()
	if model_scene_path.is_empty() or not ResourceLoader.exists(model_scene_path):
		push_error("VillagerNPC: modelo no encontrado " + model_scene_path)
		return
	var packed := load(model_scene_path) as PackedScene
	if packed == null:
		return
	var inst := packed.instantiate() as Node3D
	inst.name = "NpcModel"
	# Los modelos de rpg-cruce-de-caminos miran hacia +Z; rotamos PI para alinear con -Z de Visuals
	inst.rotation.y = PI
	inst.scale = Vector3.ONE * model_scale
	visuals.add_child(inst)

	_ap = NpcGestures.create_for(inst)
	if _ap != null and _ap.has_animation("idle"):
		_ap.play("idle")


func play_celebrate() -> void:
	if _ap == null:
		return
	if _ap.has_animation("thumbs_up"):
		_ap.play("thumbs_up", 0.18)
		_celebrate_timer = 2.4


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
	if _ap != null and _ap.has_animation("talk"):
		_ap.play("talk", 0.25)
	if nameplate != null:
		nameplate.visible = false
	if npc_id == "torin":
		return DialogueData.create_torin_dialogue(QuestManager.current_step)
	return DialogueData.create_sira_dialogue(QuestManager.current_step)


func end_dialogue() -> void:
	_talking = false
	if npc_id == "torin":
		QuestManager.on_torin_talked()
	if _celebrate_timer <= 0.0 and _ap != null and _ap.has_animation("idle"):
		_ap.play("idle", 0.30)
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
	if (_player_in_range != null or _talking) and _player_in_range != null:
		var to_player := _player_in_range.global_position - global_position
		to_player.y = 0.0
		if to_player.length_squared() > 0.01:
			target_yaw = atan2(-to_player.x, -to_player.z)

	visuals.rotation.y = lerp_angle(visuals.rotation.y, target_yaw, clampf(delta * 4.5, 0.0, 1.0))

	if _celebrate_timer > 0.0:
		_celebrate_timer -= delta
		if _celebrate_timer <= 0.0 and not _talking and _ap != null and _ap.has_animation("idle"):
			_ap.play("idle", 0.35)
	elif not _talking and _ap != null:
		_idle_timer -= delta
		if _idle_timer <= 0.0:
			var crossed := _ap.assigned_animation == "arms_crossed"
			if not crossed and _ap.has_animation("arms_crossed"):
				_ap.play("arms_crossed", 0.35)
				_idle_timer = 3.2
			elif _ap.has_animation("idle"):
				_ap.play("idle", 0.35)
				_idle_timer = randf_range(5.0, 8.5)

	if not _talking and nameplate != null:
		var cam := get_viewport().get_camera_3d()
		if cam != null:
			nameplate.visible = cam.global_position.distance_to(global_position) < 11.0
