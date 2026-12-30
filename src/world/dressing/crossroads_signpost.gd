class_name CrossroadsSignpost
extends Node3D
## Hito narrativo central en (0, y, 0): poste PBR de madera oscura con base empedrada,
## tablones indicadores hacia la Aldea de Umbría y el Bosque Sombrío, y farol colgante.

const LANTERN_PROP_SCENE := preload("res://assets/models/props/wooden_lantern_01.glb")
const LANTERN_LIGHT_SCENE := preload("res://src/world/lighting/lantern_light.tscn")


func _ready() -> void:
	_build_signpost()


func _build_signpost() -> void:
	var wood_mat := MaterialLibrary.get_dark_wood_material()
	var stone_mat := MaterialLibrary.get_pebble_material()

	var iron_mat := StandardMaterial3D.new()
	iron_mat.albedo_color = Color(0.14, 0.135, 0.13, 1.0)
	iron_mat.metallic = 0.85
	iron_mat.roughness = 0.48

	# Base de piedra octogonal asentada en el terreno
	var base := MeshInstance3D.new()
	var base_mesh := CylinderMesh.new()
	base_mesh.top_radius = 0.42
	base_mesh.bottom_radius = 0.58
	base_mesh.height = 0.45
	base_mesh.radial_segments = 8
	base.mesh = base_mesh
	base.material_override = stone_mat
	base.position = Vector3(0.0, 0.08, 0.0)
	add_child(base)

	# Poste principal
	var post := MeshInstance3D.new()
	var post_mesh := BoxMesh.new()
	post_mesh.size = Vector3(0.20, 3.25, 0.20)
	post.mesh = post_mesh
	post.material_override = wood_mat
	post.position = Vector3(0.0, 1.62, 0.0)
	add_child(post)

	# Sombrerete superior de madera
	var cap := MeshInstance3D.new()
	var cap_mesh := BoxMesh.new()
	cap_mesh.size = Vector3(0.30, 0.09, 0.30)
	cap.mesh = cap_mesh
	cap.material_override = wood_mat
	cap.position = Vector3(0.0, 3.26, 0.0)
	add_child(cap)

	# Tablón oeste (-X): Aldea de Umbría
	_add_sign_plank("Aldea de Umbría", -1.0, 2.38, -0.10, wood_mat)
	# Tablón este (+X): Bosque Sombrío
	_add_sign_plank("Bosque Sombrío", 1.0, 2.04, 0.12, wood_mat)

	# Brazo metálico para farol colgante
	var arm := MeshInstance3D.new()
	var arm_mesh := BoxMesh.new()
	arm_mesh.size = Vector3(0.68, 0.045, 0.045)
	arm.mesh = arm_mesh
	arm.material_override = iron_mat
	arm.position = Vector3(0.34, 2.94, 0.0)
	add_child(arm)

	var hook := MeshInstance3D.new()
	var hook_mesh := CylinderMesh.new()
	hook_mesh.top_radius = 0.015
	hook_mesh.bottom_radius = 0.015
	hook_mesh.height = 0.24
	hook.mesh = hook_mesh
	hook.material_override = iron_mat
	hook.position = Vector3(0.64, 2.81, 0.0)
	add_child(hook)

	# Farol de madera CC0 + luz cálida sin poste duplicado
	var lantern_prop := LANTERN_PROP_SCENE.instantiate() as Node3D
	lantern_prop.name = "HangingLanternModel"
	lantern_prop.position = Vector3(0.64, 2.28, 0.0)
	lantern_prop.scale = Vector3.ONE * 1.15
	add_child(lantern_prop)

	var lantern_fx := LANTERN_LIGHT_SCENE.instantiate() as LanternLight
	lantern_fx.name = "HangingLanternLight"
	lantern_fx.include_post = false
	lantern_fx.base_energy = 3.1
	lantern_fx.light_offset = Vector3(0.64, 2.50, 0.0)
	add_child(lantern_fx)

	# Colisión estática en capa 2 (StaticWorld)
	var body := StaticBody3D.new()
	body.name = "SignpostCollision"
	body.collision_layer = 2
	body.collision_mask = 0
	var col := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.48
	cyl.height = 3.3
	col.shape = cyl
	col.position = Vector3(0.0, 1.65, 0.0)
	body.add_child(col)
	add_child(body)


func _add_sign_plank(label_text: String, dir_sign: float, height_y: float, yaw: float, mat: Material) -> void:
	var pivot := Node3D.new()
	pivot.position = Vector3(0.0, height_y, 0.0)
	pivot.rotation.y = yaw
	add_child(pivot)

	var plank := MeshInstance3D.new()
	var plank_mesh := BoxMesh.new()
	plank_mesh.size = Vector3(1.18, 0.28, 0.055)
	plank.mesh = plank_mesh
	plank.material_override = mat
	plank.position = Vector3(dir_sign * 0.62, 0.0, 0.0)
	pivot.add_child(plank)

	var tip := MeshInstance3D.new()
	var tip_mesh := PrismMesh.new()
	tip_mesh.size = Vector3(0.28, 0.22, 0.055)
	tip.mesh = tip_mesh
	tip.material_override = mat
	tip.rotation.z = -dir_sign * (PI * 0.5)
	tip.position = Vector3(dir_sign * 1.32, 0.0, 0.0)
	pivot.add_child(tip)

	for side in [-1.0, 1.0]:
		var lbl := Label3D.new()
		lbl.text = label_text
		lbl.font_size = 34
		lbl.pixel_size = 0.0027
		lbl.modulate = Color(0.96, 0.90, 0.76, 1.0)
		lbl.outline_modulate = Color(0.05, 0.04, 0.03, 0.95)
		lbl.outline_size = 3
		lbl.alpha_cut = Label3D.ALPHA_CUT_DISABLED
		lbl.shaded = false
		lbl.double_sided = false
		lbl.position = Vector3(dir_sign * 0.70, 0.01, side * 0.044)
		lbl.rotation.y = 0.0 if side > 0.0 else PI
		pivot.add_child(lbl)
