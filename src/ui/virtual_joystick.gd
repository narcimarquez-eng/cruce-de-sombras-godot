class_name VirtualJoystick
extends Control
## Joystick virtual táctil (Android móvil/tablet y ratón) con retorno suave al centro.

signal direction_changed(vec: Vector2)

@export var max_radius: float = 58.0
@export var deadzone: float = 0.14

var _touch_index: int = -1
var _mouse_active: bool = false
var _value: Vector2 = Vector2.ZERO
var _knob_pos: Vector2 = Vector2.ZERO


func _draw() -> void:
	var center := size * 0.5
	# Aro exterior medieval sutil
	draw_circle(center, max_radius + 10.0, Color(0.08, 0.07, 0.06, 0.44))
	draw_arc(center, max_radius + 10.0, 0.0, TAU, 40, Color(0.74, 0.59, 0.36, 0.72), 2.5, true)
	draw_arc(center, max_radius * 0.45, 0.0, TAU, 28, Color(0.74, 0.59, 0.36, 0.25), 1.5, true)
	# Pomo interior
	var knob_center := center + _knob_pos
	draw_circle(knob_center, 26.0, Color(0.18, 0.15, 0.12, 0.85))
	draw_arc(knob_center, 26.0, 0.0, TAU, 28, Color(0.88, 0.72, 0.46, 0.90), 2.5, true)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed and _touch_index == -1:
			_touch_index = st.index
			_update_knob(st.position)
			accept_event()
		elif not st.pressed and st.index == _touch_index:
			_reset()
			accept_event()
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if sd.index == _touch_index:
			_update_knob(sd.position)
			accept_event()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_mouse_active = true
				_update_knob(mb.position)
			else:
				_reset()
			accept_event()
	elif event is InputEventMouseMotion and _mouse_active:
		_update_knob((event as InputEventMouseMotion).position)
		accept_event()


func _update_knob(local_pos: Vector2) -> void:
	var center := size * 0.5
	var offset := local_pos - center
	if offset.length() > max_radius:
		offset = offset.normalized() * max_radius
	_knob_pos = offset

	var norm := offset / max_radius
	if norm.length() < deadzone:
		_value = Vector2.ZERO
	else:
		# Remapear para arrancar suave tras la zona muerta
		var mag := (norm.length() - deadzone) / (1.0 - deadzone)
		_value = norm.normalized() * clampf(mag, 0.0, 1.0)
	# Godot input_vector usa +Y hacia abajo, -Y hacia adelante (coincide con pantalla)
	direction_changed.emit(_value)
	queue_redraw()


func _reset() -> void:
	_touch_index = -1
	_mouse_active = false
	_knob_pos = Vector2.ZERO
	_value = Vector2.ZERO
	direction_changed.emit(Vector2.ZERO)
	queue_redraw()
