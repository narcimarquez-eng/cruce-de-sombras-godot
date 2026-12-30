class_name Hitbox3D
extends Area3D
## Zona emisora de daño con registro anti doble golpe por activación (Layer 6 Hitbox).

signal hit_landed(target_hurtbox: Area3D)

@export var damage: float = 24.0
@export var owner_team: String = "player"

var _active: bool = false
var _current_damage: float = 24.0
var _hit_ids: Dictionary = {}


func _ready() -> void:
	collision_layer = 32
	collision_mask = 64
	monitoring = false
	monitorable = false
	area_entered.connect(_on_area_entered)


func activate(override_damage: float = -1.0) -> void:
	_current_damage = override_damage if override_damage > 0.0 else damage
	_hit_ids.clear()
	_active = true
	monitoring = true
	for area in get_overlapping_areas():
		_try_hit(area)


func deactivate() -> void:
	_active = false
	monitoring = false
	_hit_ids.clear()


func _physics_process(_delta: float) -> void:
	if not _active:
		return
	for area in get_overlapping_areas():
		_try_hit(area)


func _on_area_entered(area: Area3D) -> void:
	if _active:
		_try_hit(area)


func _try_hit(area: Area3D) -> void:
	if area == null or not area.has_method("receive_hit"):
		return
	var other_team := str(area.get("owner_team"))
	if other_team == owner_team:
		return
	var id := area.get_instance_id()
	if _hit_ids.has(id):
		return
	var ok := bool(area.call("receive_hit", _current_damage, global_position))
	if ok:
		_hit_ids[id] = true
		hit_landed.emit(area)
