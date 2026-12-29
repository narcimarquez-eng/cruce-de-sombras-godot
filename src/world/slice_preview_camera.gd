class_name SlicePreviewCamera
extends Node3D
## Cámara de inspección táctil (móvil/tablet) y de escritorio para verificar el Hito 1
## (terreno, height-blending, iluminación HDRI, CSM y niebla) antes del Hito 3 (jugador).

@export var terrain_path: NodePath
@export var min_distance: float = 3.5
@export var max_distance: float = 65.0
@export var min_pitch_deg: float = -72.0
@export var max_pitch_deg: float = -6.0
@export var orbit_sensitivity: float = 0.0055
@export var pan_speed: float = 0.025
@export var damping: float = 10.0

var _target_focus := Vector3(0.0, 2.5, 0.0)
var _focus := Vector3(0.0, 2.5, 0.0)
var _target_yaw: float = -0.55
var _yaw: float = -0.55
var _target_pitch: float = deg_to_rad(-24.0)
var _pitch: float = deg_to_rad(-24.0)
var _target_dist: float = 22.0
var _dist: float = 22.0

var _touches: Dictionary = {}
var _last_pinch_dist: float = 0.0
var _last_two_finger_mid := Vector2.ZERO
var _mouse_orbiting: bool = false
var _mouse_panning: bool = false
var _terrain: TerrainController = null

@onready var camera: Camera3D = $Camera3D

const VIEWPOINTS := {
	"crossroads": {
		"focus": Vector3(0.0, 0.0, 0.0),
		"yaw": -0.55,
		"pitch_deg": -22.0,
		"dist": 22.0,
	},
	"village_road": {
		"focus": Vector3(-24.0, 0.0, 2.0),
		"yaw": 0.45,
		"pitch_deg": -19.0,
		"dist": 18.0,
	},
	"forest_edge": {
		"focus": Vector3(26.0, 0.0, -2.0),
		"yaw": -1.35,
		"pitch_deg": -21.0,
		"dist": 20.0,
	},
	"blend_detail": {
		"focus": Vector3(4.5, 0.0, 1.2),
		"yaw": -0.85,
		"pitch_deg": -38.0,
		"dist": 5.5,
	},
	"overview": {
		"focus": Vector3(-2.0, 0.0, 0.0),
		"yaw": -0.45,
		"pitch_deg": -48.0,
		"dist": 56.0,
	},
}


func _ready() -> void:
	if not terrain_path.is_empty():
		_terrain = get_node_or_null(terrain_path) as TerrainController
	call_deferred("go_to_viewpoint", "crossroads", true)


func go_to_viewpoint(view_id: String, instant: bool = false) -> void:
	if not VIEWPOINTS.has(view_id):
		return
	var vp: Dictionary = VIEWPOINTS[view_id]
	var f: Vector3 = vp["focus"]
	var ground_y := _sample_ground(f.x, f.z)
	_target_focus = Vector3(f.x, ground_y + 1.0, f.z)
	_target_yaw = float(vp["yaw"])
	_target_pitch = deg_to_rad(float(vp["pitch_deg"]))
	_target_dist = clampf(float(vp["dist"]), min_distance, max_distance)
	if instant:
		_focus = _target_focus
		_yaw = _target_yaw
		_pitch = _target_pitch
		_dist = _target_dist
		_apply_transform()


func _unhandled_input(event: InputEvent) -> void:
	# Táctil Android (1 dedo = orbitar, 2 dedos = zoom pellizco + paneo)
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			_touches[st.index] = st.position
		else:
			_touches.erase(st.index)
		_reset_two_finger_state()
		return

	if event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		_touches[sd.index] = sd.position
		if _touches.size() == 1:
			_target_yaw -= sd.relative.x * orbit_sensitivity
			_target_pitch = clampf(
				_target_pitch - sd.relative.y * orbit_sensitivity,
				deg_to_rad(min_pitch_deg),
				deg_to_rad(max_pitch_deg)
			)
		elif _touches.size() >= 2:
			var keys := _touches.keys()
			var p0: Vector2 = _touches[keys[0]]
			var p1: Vector2 = _touches[keys[1]]
			var dist := p0.distance_to(p1)
			var mid := (p0 + p1) * 0.5
			if _last_pinch_dist > 1.0:
				var ratio := _last_pinch_dist / maxf(dist, 1.0)
				_target_dist = clampf(_target_dist * ratio, min_distance, max_distance)
				var pan_delta := mid - _last_two_finger_mid
				_pan_focus(pan_delta)
			_last_pinch_dist = dist
			_last_two_finger_mid = mid
		return

	# Ratón para pruebas rápidas en escritorio
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_mouse_orbiting = mb.pressed
		elif mb.button_index == MOUSE_BUTTON_RIGHT or mb.button_index == MOUSE_BUTTON_MIDDLE:
			_mouse_panning = mb.pressed
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_target_dist = clampf(_target_dist * 0.88, min_distance, max_distance)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_target_dist = clampf(_target_dist * 1.12, min_distance, max_distance)
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _mouse_orbiting:
			_target_yaw -= mm.relative.x * orbit_sensitivity
			_target_pitch = clampf(
				_target_pitch - mm.relative.y * orbit_sensitivity,
				deg_to_rad(min_pitch_deg),
				deg_to_rad(max_pitch_deg)
			)
		elif _mouse_panning:
			_pan_focus(mm.relative)


func _reset_two_finger_state() -> void:
	if _touches.size() >= 2:
		var keys := _touches.keys()
		var p0: Vector2 = _touches[keys[0]]
		var p1: Vector2 = _touches[keys[1]]
		_last_pinch_dist = p0.distance_to(p1)
		_last_two_finger_mid = (p0 + p1) * 0.5
	else:
		_last_pinch_dist = 0.0


func _pan_focus(screen_delta: Vector2) -> void:
	var scale_factor := pan_speed * (_target_dist * 0.08)
	var right := Vector3(cos(_yaw), 0.0, -sin(_yaw))
	var forward := Vector3(-sin(_yaw), 0.0, -cos(_yaw))
	_target_focus -= right * screen_delta.x * scale_factor
	_target_focus += forward * screen_delta.y * scale_factor
	_target_focus.x = clampf(_target_focus.x, -68.0, 68.0)
	_target_focus.z = clampf(_target_focus.z, -68.0, 68.0)
	_target_focus.y = _sample_ground(_target_focus.x, _target_focus.z) + 1.0


func _process(delta: float) -> void:
	# Movimiento opcional WASD para escritorio
	var move_vec := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if move_vec.length_squared() > 0.01:
		var speed := 18.0 * delta
		var right := Vector3(cos(_yaw), 0.0, -sin(_yaw))
		var forward := Vector3(-sin(_yaw), 0.0, -cos(_yaw))
		_target_focus += (right * move_vec.x - forward * move_vec.y) * speed
		_target_focus.x = clampf(_target_focus.x, -68.0, 68.0)
		_target_focus.z = clampf(_target_focus.z, -68.0, 68.0)
		_target_focus.y = _sample_ground(_target_focus.x, _target_focus.z) + 1.0

	var t := 1.0 - exp(-damping * delta)
	_focus = _focus.lerp(_target_focus, t)
	_yaw = lerpf(_yaw, _target_yaw, t)
	_pitch = lerpf(_pitch, _target_pitch, t)
	_dist = lerpf(_dist, _target_dist, t)
	_apply_transform()


func _apply_transform() -> void:
	var dir := Vector3(
		sin(_yaw) * cos(_pitch),
		-sin(_pitch),
		cos(_yaw) * cos(_pitch)
	).normalized()
	var cam_pos := _focus + dir * _dist
	var min_cam_y := _sample_ground(cam_pos.x, cam_pos.z) + 0.9
	if cam_pos.y < min_cam_y:
		cam_pos.y = min_cam_y
	camera.global_position = cam_pos
	camera.look_at(_focus, Vector3.UP)


func _sample_ground(wx: float, wz: float) -> float:
	if _terrain != null:
		return _terrain.get_height_at(wx, wz)
	return 2.5


func get_focus_world_position() -> Vector3:
	return _focus
