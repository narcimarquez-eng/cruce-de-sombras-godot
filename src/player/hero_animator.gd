class_name HeroAnimator
extends Node
## Controlador de animaciones esqueléticas reales para los héroes de `rpg-cruce-de-caminos`.
## Mezcla suavemente `Idle`, `Walk` y `run` con histéresis, conservación de fase y
## emisión de pisadas sincronizadas con el apoyo real de cada pie.

const WALK_MATCH := 1.02
const RUN_MATCH := 5.7
const RUN_THRESHOLD := 2.2
const FOOT_SUPPORTS := {
	"Walk": [0.46, 0.97],
	"run": [0.03, 0.53],
}

signal footstep(is_running: bool)

var _ap: AnimationPlayer = null
var _phase: float = 0.0


func bind_model(model: Node) -> void:
	_ap = null
	_phase = 0.0
	if model == null:
		return
	var players := model.find_children("*", "AnimationPlayer", true, false)
	if players.is_empty():
		push_warning("HeroAnimator: el modelo no contiene AnimationPlayer.")
		return
	_ap = players[0] as AnimationPlayer
	var loops := ["Idle", "Walk", "run"]
	for anim_name: String in _ap.get_animation_list():
		var anim_res := _ap.get_animation(anim_name)
		if anim_res != null:
			anim_res.loop_mode = Animation.LOOP_LINEAR if loops.has(anim_name) else Animation.LOOP_NONE
	if _ap.has_animation("Idle"):
		_ap.play("Idle")


func is_ready() -> bool:
	return _ap != null


func update_locomotion(horizontal_speed: float) -> void:
	if _ap == null:
		return
	if horizontal_speed < 0.15:
		_set_cycle("Idle", 1.0)
		return

	var current := _ap.assigned_animation
	var running := horizontal_speed > RUN_THRESHOLD + (-0.3 if current == "run" else 0.3)
	if running and _ap.has_animation("run"):
		_set_cycle("run", clampf(horizontal_speed / RUN_MATCH, 0.6, 1.3))
	elif _ap.has_animation("Walk"):
		_set_cycle("Walk", clampf(horizontal_speed / WALK_MATCH, 0.5, 2.1))

	var active := _ap.assigned_animation
	var len_s := _ap.current_animation_length if _ap.is_playing() else 0.0
	if len_s > 0.001:
		var f := _ap.current_animation_position / len_s
		var supports: Array = FOOT_SUPPORTS.get(active, [])
		for a_v in supports:
			var a := float(a_v)
			if (_phase < a and f >= a) or (f < _phase - 0.5 and (a > _phase or f >= a)):
				footstep.emit(active == "run")
		_phase = f


func play_action(clip_name: String, from_sec: float = 0.0, speed_scale: float = 1.0, blend: float = 0.1) -> void:
	if _ap == null or not _ap.has_animation(clip_name):
		return
	_ap.speed_scale = 1.0
	_ap.play(clip_name, blend, speed_scale)
	if from_sec > 0.0:
		_ap.seek(from_sec)


func hold_air_pose(max_time: float = 0.45) -> void:
	if _ap == null:
		return
	if _ap.assigned_animation == "jump" and _ap.is_playing() and _ap.current_animation_position >= max_time:
		_ap.speed_scale = 0.0


func _set_cycle(clip_name: String, speed_scale: float) -> void:
	if _ap == null or not _ap.has_animation(clip_name):
		return
	if _ap.assigned_animation != clip_name:
		var saved_phase := -1.0
		if (_ap.assigned_animation == "Walk" or _ap.assigned_animation == "run") and clip_name != "Idle":
			var cur_len := _ap.current_animation_length
			if cur_len > 0.001:
				saved_phase = _ap.current_animation_position / cur_len
		_ap.play(clip_name, 0.22)
		if saved_phase >= 0.0:
			_ap.seek(saved_phase * _ap.current_animation_length)
	_ap.speed_scale = speed_scale
