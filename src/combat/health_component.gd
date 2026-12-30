class_name HealthComponent
extends Node
## Componente modular de salud reutilizable para jugador, NPCs y enemigos.

signal health_changed(current: float, maximum: float)
signal damaged(amount: float, source_pos: Vector3)
signal healed(amount: float)
signal died()

@export var max_hp: float = 100.0
@export var damage_multiplier: float = 1.0

var current_hp: float = 100.0
var is_dead: bool = false
var invulnerable: bool = false


func _ready() -> void:
	current_hp = max_hp


func take_damage(amount: float, source_pos: Vector3 = Vector3.ZERO) -> bool:
	if is_dead or invulnerable or amount <= 0.0:
		return false
	var applied := maxf(1.0, amount * damage_multiplier) if damage_multiplier > 0.0 else 0.0
	if applied <= 0.0:
		return false
	current_hp = maxf(0.0, current_hp - applied)
	health_changed.emit(current_hp, max_hp)
	damaged.emit(applied, source_pos)
	if current_hp <= 0.0 and not is_dead:
		is_dead = true
		died.emit()
	return true


func heal(amount: float) -> void:
	if is_dead or amount <= 0.0:
		return
	var prev := current_hp
	current_hp = minf(max_hp, current_hp + amount)
	if current_hp != prev:
		health_changed.emit(current_hp, max_hp)
		healed.emit(current_hp - prev)


func reset() -> void:
	is_dead = false
	invulnerable = false
	damage_multiplier = 1.0
	current_hp = max_hp
	health_changed.emit(current_hp, max_hp)
