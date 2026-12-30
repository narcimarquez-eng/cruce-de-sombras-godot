class_name DialogueBox
extends Control
## Panel táctil/teclado de diálogo medieval oscuro para NPCs.

signal dialogue_started()
signal dialogue_finished()

var _data: DialogueData = null
var _current_index: int = -1
var _choice_style: StyleBoxFlat = null
var _choice_hover_style: StyleBoxFlat = null

@onready var speaker_label: Label = $CenterWrap/Panel/Margin/VBox/Header/SpeakerLabel
@onready var title_label: Label = $CenterWrap/Panel/Margin/VBox/Header/TitleLabel
@onready var body_label: Label = $CenterWrap/Panel/Margin/VBox/BodyLabel
@onready var choices_box: VBoxContainer = $CenterWrap/Panel/Margin/VBox/ChoicesBox


func _ready() -> void:
	visible = false
	_choice_style = StyleBoxFlat.new()
	_choice_style.bg_color = Color(0.14, 0.12, 0.10, 0.90)
	_choice_style.border_width_left = 1
	_choice_style.border_width_top = 1
	_choice_style.border_width_right = 1
	_choice_style.border_width_bottom = 1
	_choice_style.border_color = Color(0.76, 0.61, 0.36, 0.85)
	_choice_style.corner_radius_top_left = 6
	_choice_style.corner_radius_top_right = 6
	_choice_style.corner_radius_bottom_right = 6
	_choice_style.corner_radius_bottom_left = 6
	_choice_style.content_margin_left = 14.0
	_choice_style.content_margin_top = 10.0
	_choice_style.content_margin_right = 14.0
	_choice_style.content_margin_bottom = 10.0

	_choice_hover_style = _choice_style.duplicate() as StyleBoxFlat
	_choice_hover_style.bg_color = Color(0.24, 0.19, 0.12, 0.95)
	_choice_hover_style.border_color = Color(0.95, 0.80, 0.48, 1.0)


func is_open() -> bool:
	return visible


func open_dialogue(data: DialogueData) -> void:
	if data == null or data.nodes.is_empty():
		return
	_data = data
	speaker_label.text = data.speaker_name
	title_label.text = data.speaker_title
	visible = true
	AudioManager.play_sfx("dialogue_open", -4.0, 0.03)
	dialogue_started.emit()
	_show_node(0)


func close_dialogue() -> void:
	if not visible:
		return
	visible = false
	_data = null
	_current_index = -1
	_clear_choices()
	dialogue_finished.emit()


func _show_node(index: int) -> void:
	if _data == null or index < 0 or index >= _data.nodes.size():
		close_dialogue()
		return
	_current_index = index
	var node: Dictionary = _data.nodes[index]
	body_label.text = str(node.get("text", ""))
	_clear_choices()

	var choices: Array = node.get("choices", [])
	if choices.is_empty():
		var next_idx: int = int(node.get("next", -1))
		var lbl := "Continuar [E]" if next_idx >= 0 else "Cerrar [E]"
		_add_button(lbl, next_idx)
	else:
		for ch in choices:
			if ch is Dictionary:
				var cd: Dictionary = ch
				_add_button(str(cd.get("label", "...")), int(cd.get("next", -1)))


func _add_button(label_text: String, target_index: int) -> void:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(0, 46)
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.text = label_text
	btn.add_theme_color_override("font_color", Color(0.96, 0.90, 0.78, 1.0))
	btn.add_theme_color_override("font_hover_color", Color(1.0, 0.95, 0.84, 1.0))
	btn.add_theme_font_size_override("font_size", 15)
	btn.add_theme_stylebox_override("normal", _choice_style)
	btn.add_theme_stylebox_override("hover", _choice_hover_style)
	btn.add_theme_stylebox_override("pressed", _choice_hover_style)
	btn.add_theme_stylebox_override("focus", _choice_hover_style)
	btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -5.0, 0.04)
		_show_node(target_index)
	)
	choices_box.add_child(btn)


func _clear_choices() -> void:
	for c in choices_box.get_children():
		c.queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or _data == null or _current_index < 0:
		return
	if not (event is InputEventKey):
		return
	var ke := event as InputEventKey
	if not ke.pressed or ke.echo:
		return

	if ke.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close_dialogue()
		return

	var node: Dictionary = _data.nodes[_current_index]
	var choices: Array = node.get("choices", [])

	if choices.is_empty():
		if ke.keycode == KEY_E or ke.keycode == KEY_ENTER or ke.keycode == KEY_KP_ENTER or ke.keycode == KEY_SPACE:
			get_viewport().set_input_as_handled()
			_show_node(int(node.get("next", -1)))
	else:
		var pick := -1
		if ke.keycode == KEY_1:
			pick = 0
		elif ke.keycode == KEY_2:
			pick = 1
		elif ke.keycode == KEY_3:
			pick = 2
		if pick >= 0 and pick < choices.size():
			var cd: Dictionary = choices[pick]
			get_viewport().set_input_as_handled()
			_show_node(int(cd.get("next", -1)))
