class_name PlayerCameraRig
extends Node3D
## Cámara RPG en 3ª persona con SpringArm3D (colisión contra terreno y edificios).
## Soporta órbita táctil en la mitad derecha de la pantalla Android, pellizco zoom
## y ratón en escritorio.

@export var min_distance: float = 2.8
@export var max_distance: float = 7.6
@export var default_distance: float = 4.6
@export var min_pitch_deg: float = -58.0
@export var max_pitch_deg: float = 16.0
@export var orbit_sensitivity: float = 0.0062
@export var damping: float = 12.0

var active_control: bool = true

var _target_yaw: float = 0.0
var _yaw: float = 0.0
var _target_pitch: float = deg_to_rad(-16.0)
var _pitch: float = deg_to_rad(-16.0)
var _target_dist: float = 4.6

var _orbit_touch_id: int = -1
var _right_touches: Dictionary = {}
var _last_pinch_dist: float = 0.0
var _mouse_dragging: bool = false

@onready var spring_arm: SpringArm3D = $SpringArm3D
@onready var camera: Camera3D = $SpringArm3D/Camera3D


func _ready() -> void:
	_target_dist = default_distance
	spring_arm.spring_length = default_distance
	_apply_rotation()


func set_camera_active(enabled: bool) -> void:
	active_control = enabled
	camera.current = enabled
	if not enabled:
		_orbit_touch_id = -1
		_right_touches.clear()
		_mouse_dragging = false


func get_yaw() -> float:
	return _yaw


func set_view(yaw_rad: float, pitch_deg: float, dist: float = -1.0) -> void:
	_target_yaw = yaw_rad
	_yaw = yaw_rad
	_target_pitch = deg_to_rad(clampf(pitch_deg, min_pitch_deg, max_pitch_deg))
	_pitch = _target_pitch
	if dist > 0.0:
		_target_dist = clampf(dist, min_distance, max_distance)
		spring_arm.spring_length = _target_dist
	_apply_rotation()


func _unhandled_input(event: InputEvent) -> void:
	if not active_control:
		return

	var half_w := get_viewport().get_visible_rect().size.x * 0.42

	# Táctil Android: cualquier toque en el lado derecho orbita; 2 dedos hacen zoom
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed and st.position.x > half_w:
			_right_touches[st.index] = st.position
			if _orbit_touch_id == -1:
				_orbit_touch_id = st.index
		else:
			_right_touches.erase(st.index)
			if st.index == _orbit_touch_id:
				_orbit_touch_id = -1
		_reset_pinch()
		return

	if event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if _right_touches.has(sd.index):
			_right_touches[sd.index] = sd.position
			if _right_touches.size() >= 2:
				var keys := _right_touches.keys()
				var p0: Vector2 = _right_touches[keys[0]]
				var p1: Vector2 = _right_touches[keys[1]]
				var dist := p0.distance_to(p1)
				if _last_pinch_dist > 2.0:
					_target_dist = clampf(_target_dist * (_last_pinch_dist / maxf(dist, 1.0)), min_distance, max_distance)
				_last_pinch_dist = dist
			elif sd.index == _orbit_touch_id:
				_target_yaw -= sd.relative.x * orbit_sensitivity
				_target_pitch = clampf(
					_target_pitch - sd.relative.y * orbit_sensitivity,
					deg_to_rad(min_pitch_deg),
					deg_to_rad(max_pitch_deg)
				)
		return

	# Ratón para escritorio
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT or mb.button_index == MOUSE_BUTTON_MIDDLE or mb.button_index == MOUSE_BUTTON_LEFT:
			_mouse_dragging = mb.pressed
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_target_dist = clampf(_target_dist * 0.90, min_distance, max_distance)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_target_dist = clampf(_target_dist * 1.10, min_distance, max_distance)
	elif event is InputEventMouseMotion and _mouse_dragging:
		var mm := event as InputEventMouseMotion
		_target_yaw -= mm.relative.x * orbit_sensitivity
		_target_pitch = clampf(
			_target_pitch - mm.relative.y * orbit_sensitivity,
			deg_to_rad(min_pitch_deg),
			deg_to_rad(max_pitch_deg)
		)


func _reset_pinch() -> void:
	if _right_touches.size() >= 2:
		var keys := _right_touches.keys()
		_last_pinch_dist = (_right_touches[keys[0]] as Vector2).distance_to(_right_touches[keys[1]] as Vector2)
	else:
		_last_pinch_dist = 0.0


func _process(delta: float) -> void:
	if not active_control:
		return
	var t := 1.0 - exp(-damping * delta)
	_yaw = lerpf(_yaw, _target_yaw, t)
	_pitch = lerpf(_pitch, _target_pitch, t)
	spring_arm.spring_length = lerpf(spring_arm.spring_length, _target_dist, t)
	_apply_rotation()


func _apply_rotation() -> void:
	rotation = Vector3(_pitch, _yaw, 0.0)
