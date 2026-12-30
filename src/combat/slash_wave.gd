class_name SlashWave
extends Area3D
## Onda luminosa «Tajo de Ceniza» lanzada por la habilidad h1 de Kaelen.
## Viaja en línea recta atravesando enemigos y aplicando daño una sola vez por objetivo.

signal hit_enemy(target_area: Area3D)

@export var damage: float = 42.0
@export var speed: float = 15.0
@export var lifetime: float = 0.85

var _dir: Vector3 = Vector3.FORWARD
var _age: float = 0.0
var _hit_ids: Dictionary = {}
var _visual: MeshInstance3D = null
var _light: OmniLight3D = null


func setup(start_pos: Vector3, direction: Vector3, override_damage: float = -1.0) -> void:
	global_position = start_pos
	_dir = Vector3(direction.x, 0.0, direction.z).normalized()
	if _dir.length_squared() < 0.01:
		_dir = Vector3.FORWARD
	if override_damage > 0.0:
		damage = override_damage
	look_at(start_pos + _dir, Vector3.UP)


func _ready() -> void:
	collision_layer = 32
	collision_mask = 64
	monitoring = true
	monitorable = false

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.8, 1.5, 1.1)
	col.shape = box
	add_child(col)

	_visual = MeshInstance3D.new()
	_visual.mesh = _build_crescent_mesh()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = Color(1.0, 0.72, 0.24, 0.92)
	_visual.material_override = mat
	_visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_visual)

	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.68, 0.26, 1.0)
	_light.light_energy = 2.6
	_light.omni_range = 6.0
	add_child(_light)

	area_entered.connect(_on_area_entered)


func _build_crescent_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SEGS := 14
	for i in range(SEGS):
		var a0 := lerpf(-1.05, 1.05, float(i) / SEGS)
		var a1 := lerpf(-1.05, 1.05, float(i + 1) / SEGS)
		var r_out0 := 1.42
		var r_out1 := 1.42
		var t0 := sin((float(i) / SEGS) * PI)
		var t1 := sin((float(i + 1) / SEGS) * PI)
		var r_in0 := r_out0 - 0.16 - 0.44 * t0
		var r_in1 := r_out1 - 0.16 - 0.44 * t1
		var p0 := Vector3(sin(a0) * r_out0, 0.0, -cos(a0) * r_out0 + 0.95)
		var p1 := Vector3(sin(a1) * r_out1, 0.0, -cos(a1) * r_out1 + 0.95)
		var q0 := Vector3(sin(a0) * r_in0, 0.0, -cos(a0) * r_in0 + 0.95)
		var q1 := Vector3(sin(a1) * r_in1, 0.0, -cos(a1) * r_in1 + 0.95)
		# Horizontal blade arc slightly tilted for dramatic 3D visibility
		st.add_vertex(p0 + Vector3(0.0, 0.08, 0.0))
		st.add_vertex(p1 + Vector3(0.0, 0.08, 0.0))
		st.add_vertex(q0 - Vector3(0.0, 0.08, 0.0))
		st.add_vertex(q0 - Vector3(0.0, 0.08, 0.0))
		st.add_vertex(p1 + Vector3(0.0, 0.08, 0.0))
		st.add_vertex(q1 - Vector3(0.0, 0.08, 0.0))
	return st.commit()


func _physics_process(delta: float) -> void:
	_age += delta
	global_position += _dir * speed * delta
	var u := clampf(_age / lifetime, 0.0, 1.0)
	if _visual != null:
		_visual.scale = Vector3(1.0 + u * 0.45, 1.0, 1.0 + u * 0.18)
		var m := _visual.material_override as StandardMaterial3D
		if m != null:
			m.albedo_color = Color(1.0, 0.72, 0.24, (1.0 - u) * 0.94)
	if _light != null:
		_light.light_energy = 2.6 * (1.0 - u)

	for area in get_overlapping_areas():
		_try_hit(area)

	if _age >= lifetime:
		queue_free()


func _on_area_entered(area: Area3D) -> void:
	_try_hit(area)


func _try_hit(area: Area3D) -> void:
	if area == null or not area.has_method("receive_hit"):
		return
	if str(area.get("owner_team")) == "player":
		return
	var id := area.get_instance_id()
	if _hit_ids.has(id):
		return
	if bool(area.call("receive_hit", damage, global_position)):
		_hit_ids[id] = true
		hit_enemy.emit(area)
