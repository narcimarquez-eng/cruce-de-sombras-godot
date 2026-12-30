class_name Hurtbox3D
extends Area3D
## Zona receptora de daño desacoplada (Layer 7 Hurtbox).

signal hit_received(amount: float, source_pos: Vector3)

@export var owner_team: String = "enemy"
@export var health_component_path: NodePath

var _health: HealthComponent = null


func _ready() -> void:
	collision_layer = 64
	collision_mask = 0
	monitoring = false
	monitorable = true
	if not health_component_path.is_empty():
		_health = get_node_or_null(health_component_path) as HealthComponent


func receive_hit(amount: float, source_pos: Vector3) -> bool:
	if _health == null and not health_component_path.is_empty():
		_health = get_node_or_null(health_component_path) as HealthComponent
	if _health == null:
		return false
	var ok := _health.take_damage(amount, source_pos)
	if ok:
		hit_received.emit(amount, source_pos)
	return ok
