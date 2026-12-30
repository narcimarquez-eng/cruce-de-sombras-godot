class_name LanternLight
extends Node3D
## Farol diegético medieval CC0 (`street_lamp_01.glb`, 3.87 m) con llama emisiva cálida
## y OmniLight3D acotada para presupuesto móvil Android.

@export var include_post: bool = true
@export var base_energy: float = 2.8
@export var flicker_speed: float = 3.4
@export var flicker_amplitude: float = 0.07
@export var light_offset: Vector3 = Vector3(0.0, 3.45, 0.0)

var _phase: float = 0.0

@onready var post_model: Node3D = $PostModel
@onready var flame_core: MeshInstance3D = $FlameCore
@onready var omni_light: OmniLight3D = $OmniLight3D


func _ready() -> void:
	_phase = fmod(global_position.x * 1.73 + global_position.z * 2.41, TAU)
	post_model.visible = include_post
	flame_core.position = light_offset if not include_post else Vector3(0.0, 3.45, 0.0)
	omni_light.position = flame_core.position
	omni_light.light_energy = base_energy

	if include_post:
		var body := StaticBody3D.new()
		body.name = "PostCollision"
		body.collision_layer = 2
		body.collision_mask = 0
		var col := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = 0.22
		cyl.height = 3.8
		col.shape = cyl
		col.position = Vector3(0.0, 1.9, 0.0)
		body.add_child(col)
		add_child(body)


func _process(delta: float) -> void:
	_phase += delta * flicker_speed
	var wave := sin(_phase) * 0.65 + sin(_phase * 2.37 + 1.1) * 0.35
	omni_light.light_energy = base_energy * (1.0 + wave * flicker_amplitude)
