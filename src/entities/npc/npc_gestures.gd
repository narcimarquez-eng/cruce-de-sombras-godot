class_name NpcGestures
## Genera animaciones esqueléticas (`idle`, `talk`, `arms_crossed`) para NPCs con huesos
## que no incluyen clips (como `sira.glb`), y oculta la malla duplicada de LOD lejano (`Lejos`).


static func create_for(model: Node3D) -> AnimationPlayer:
	if model == null:
		return null

	# Ocultar malla de distancia lejana para evitar solapamiento de LODs en el modelo
	for g in model.find_children("*", "MeshInstance3D", true, false):
		var mi := g as MeshInstance3D
		if mi.name == "Lejos":
			mi.visible = false
		else:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	var existing := model.find_children("*", "AnimationPlayer", true, false)
	if not existing.is_empty():
		var ap := existing[0] as AnimationPlayer
		for loop_name: String in ["idle", "talk", "arms_crossed"]:
			if ap.has_animation(loop_name):
				ap.get_animation(loop_name).loop_mode = Animation.LOOP_LINEAR
		for once_name: String in ["thumbs_up", "repair"]:
			if ap.has_animation(once_name):
				ap.get_animation(once_name).loop_mode = Animation.LOOP_NONE
		return ap

	var skels := model.find_children("*", "Skeleton3D", true, false)
	if skels.is_empty():
		return null
	var skel := skels[0] as Skeleton3D
	var lib := AnimationLibrary.new()

	var idle_anim := _build_clip(skel, model, 4.8, {
		"Cuerpo": [[0, 0, -0.6], [0, 0, 0.8], [0, 0, -0.6]],
		"Cabeza": [[1, -7, 0], [3, 8, 1], [1, -7, 0]],
		"BrazoD": [[-3, 0, 2], [2, 0, 4], [-3, 0, 2]],
		"BrazoI": [[2, 0, -4], [-3, 0, -2], [2, 0, -4]],
		"AntebrazoD": [[-14, 0, 0], [-19, 0, 0], [-14, 0, 0]],
		"AntebrazoI": [[-18, 0, 0], [-13, 0, 0], [-18, 0, 0]],
	})
	idle_anim.loop_mode = Animation.LOOP_LINEAR
	lib.add_animation("idle", idle_anim)

	var talk_anim := _build_clip(skel, model, 2.6, {
		"Cuerpo": [[0, -3, 0], [0, 3, 0], [0, -3, 0]],
		"Cabeza": [[2, -5, 2], [-4, 4, -3], [3, 6, 1], [2, -5, 2]],
		"BrazoD": [[-16, 0, 6], [-34, 0, 10], [-20, 0, 8], [-16, 0, 6]],
		"BrazoI": [[-8, 0, -6], [-14, 0, -8], [-28, 0, -10], [-8, 0, -6]],
		"AntebrazoD": [[-62, 0, 0], [-88, 0, 14], [-54, 0, 0], [-62, 0, 0]],
		"AntebrazoI": [[-30, 0, 0], [-42, 0, 0], [-80, 0, -12], [-30, 0, 0]],
	})
	talk_anim.loop_mode = Animation.LOOP_LINEAR
	lib.add_animation("talk", talk_anim)

	var cross_anim := _build_clip(skel, model, 5.0, {
		"Cuerpo": [[2, 5, 1], [2, -5, -1], [2, 5, 1]],
		"Cabeza": [[-4, 24, 0], [-4, -22, 0], [-4, 24, 0]],
		"BrazoD": [[-20, 0, -4], [-22, 0, -4], [-20, 0, -4]],
		"BrazoI": [[-20, 0, 4], [-22, 0, 4], [-20, 0, 4]],
		"AntebrazoD": [[-58, 0, -34], [-60, 0, -34], [-58, 0, -34]],
		"AntebrazoI": [[-58, 0, 34], [-60, 0, 34], [-58, 0, 34]],
	})
	cross_anim.loop_mode = Animation.LOOP_LINEAR
	lib.add_animation("arms_crossed", cross_anim)

	var ap_new := AnimationPlayer.new()
	ap_new.add_animation_library("", lib)
	model.add_child(ap_new)
	return ap_new


static func _build_clip(skel: Skeleton3D, model: Node, duration: float, poses: Dictionary) -> Animation:
	var anim := Animation.new()
	anim.length = duration
	var skel_path := str(model.get_path_to(skel))
	for bone_name: String in poses.keys():
		var bone_idx := skel.find_bone(bone_name)
		if bone_idx < 0:
			continue
		var rest_q := skel.get_bone_rest(bone_idx).basis.get_rotation_quaternion()
		var track := anim.add_track(Animation.TYPE_ROTATION_3D)
		anim.track_set_path(track, skel_path + ":" + bone_name)
		anim.track_set_interpolation_type(track, Animation.INTERPOLATION_CUBIC)
		var keys: Array = poses[bone_name]
		var denom := maxf(1.0, float(keys.size() - 1))
		for i in range(keys.size()):
			var deg_v: Array = keys[i]
			var euler_rad := Vector3(float(deg_v[0]), float(deg_v[1]), float(deg_v[2])) * (PI / 180.0)
			anim.rotation_track_insert_key(track, duration * float(i) / denom, rest_q * Quaternion.from_euler(euler_rad))
	return anim
