class_name TerrainMeshBuilder
extends Node3D
## Genera el terreno esculpido en chunks espaciales (4x4 = 16 chunks de 40x40 m)
## desde un heightmap de 16 bits, con tangentes exactas y colisión por chunk para móvil.

@export var heightmap_texture: Texture2D
@export var terrain_size_m: float = 160.0
@export var max_height_m: float = 20.0
@export var chunks_per_axis: int = 4
@export var cells_per_chunk: int = 40
@export var generate_collision: bool = true

var _height_grid: PackedFloat32Array = PackedFloat32Array()
var _grid_res: int = 0
var _chunk_meshes: Array[MeshInstance3D] = []


func build(material: Material) -> void:
	for child in get_children():
		child.queue_free()
	_chunk_meshes.clear()

	if heightmap_texture == null:
		push_error("TerrainMeshBuilder: heightmap_texture no asignado.")
		return

	var img := heightmap_texture.get_image()
	if img == null:
		push_error("TerrainMeshBuilder: no se pudo leer Image del heightmap.")
		return

	_grid_res = chunks_per_axis * cells_per_chunk + 1
	_sample_height_grid(img)

	var step_m := terrain_size_m / float(_grid_res - 1)
	var half_size := terrain_size_m * 0.5

	for cz in range(chunks_per_axis):
		for cx in range(chunks_per_axis):
			var chunk_node := _build_chunk(cx, cz, step_m, half_size, material)
			add_child(chunk_node)


func _sample_height_grid(img: Image) -> void:
	var w := img.get_width()
	var h := img.get_height()
	_height_grid.resize(_grid_res * _grid_res)

	for gz in range(_grid_res):
		var v := float(gz) / float(_grid_res - 1)
		var fy := v * float(h - 1)
		var y0 := int(floor(fy))
		var y1 := mini(y0 + 1, h - 1)
		var ty := fy - float(y0)
		for gx in range(_grid_res):
			var u := float(gx) / float(_grid_res - 1)
			var fx := u * float(w - 1)
			var x0 := int(floor(fx))
			var x1 := mini(x0 + 1, w - 1)
			var tx := fx - float(x0)

			var h00 := img.get_pixel(x0, y0).r
			var h10 := img.get_pixel(x1, y0).r
			var h01 := img.get_pixel(x0, y1).r
			var h11 := img.get_pixel(x1, y1).r
			var hx0 := lerpf(h00, h10, tx)
			var hx1 := lerpf(h01, h11, tx)
			_height_grid[gz * _grid_res + gx] = lerpf(hx0, hx1, ty) * max_height_m


func _grid_height(gx: int, gz: int) -> float:
	var cx := clampi(gx, 0, _grid_res - 1)
	var cz := clampi(gz, 0, _grid_res - 1)
	return _height_grid[cz * _grid_res + cx]


func _grid_normal(gx: int, gz: int, step_m: float) -> Vector3:
	var hl := _grid_height(gx - 1, gz)
	var hr := _grid_height(gx + 1, gz)
	var hd := _grid_height(gx, gz - 1)
	var hu := _grid_height(gx, gz + 1)
	return Vector3(hl - hr, 2.0 * step_m, hd - hu).normalized()


func _build_chunk(
	cx: int,
	cz: int,
	step_m: float,
	half_size: float,
	material: Material
) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var start_x := cx * cells_per_chunk
	var start_z := cz * cells_per_chunk
	var verts_x := cells_per_chunk + 1
	var verts_z := cells_per_chunk + 1
	var inv_span := 1.0 / float(_grid_res - 1)

	for lz in range(verts_z):
		var gz := start_z + lz
		var wz := -half_size + float(gz) * step_m
		var uv_y := float(gz) * inv_span
		for lx in range(verts_x):
			var gx := start_x + lx
			var wx := -half_size + float(gx) * step_m
			var wy := _grid_height(gx, gz)
			var uv_x := float(gx) * inv_span

			st.set_normal(_grid_normal(gx, gz, step_m))
			st.set_uv(Vector2(uv_x, uv_y))
			st.add_vertex(Vector3(wx, wy, wz))

	for lz in range(cells_per_chunk):
		for lx in range(cells_per_chunk):
			var i0 := lz * verts_x + lx
			var i1 := i0 + 1
			var i2 := i0 + verts_x
			var i3 := i2 + 1

			# Winding clockwise desde arriba (+Y normal en Godot)
			st.add_index(i0)
			st.add_index(i1)
			st.add_index(i2)

			st.add_index(i1)
			st.add_index(i3)
			st.add_index(i2)

	st.generate_tangents()
	var array_mesh := st.commit()

	var mi := MeshInstance3D.new()
	mi.name = "TerrainChunk_%d_%d" % [cx, cz]
	mi.mesh = array_mesh
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	if generate_collision:
		var body := StaticBody3D.new()
		body.name = "Collision"
		body.collision_layer = 1
		body.collision_mask = 0
		var col := CollisionShape3D.new()
		col.shape = array_mesh.create_trimesh_shape()
		body.add_child(col)
		mi.add_child(body)

	_chunk_meshes.append(mi)
	return mi


func get_height_at(world_x: float, world_z: float) -> float:
	if _grid_res <= 1:
		return 0.0
	var u := clampf((world_x / terrain_size_m) + 0.5, 0.0, 1.0)
	var v := clampf((world_z / terrain_size_m) + 0.5, 0.0, 1.0)
	var fx := u * float(_grid_res - 1)
	var fz := v * float(_grid_res - 1)
	var x0 := int(floor(fx))
	var z0 := int(floor(fz))
	var x1 := mini(x0 + 1, _grid_res - 1)
	var z1 := mini(z0 + 1, _grid_res - 1)
	var tx := fx - float(x0)
	var tz := fz - float(z0)

	var h00 := _grid_height(x0, z0)
	var h10 := _grid_height(x1, z0)
	var h01 := _grid_height(x0, z1)
	var h11 := _grid_height(x1, z1)
	return lerpf(lerpf(h00, h10, tx), lerpf(h01, h11, tx), tz)


func get_normal_at(world_x: float, world_z: float) -> Vector3:
	if _grid_res <= 1:
		return Vector3.UP
	var step := terrain_size_m / float(_grid_res - 1)
	var hl := get_height_at(world_x - step, world_z)
	var hr := get_height_at(world_x + step, world_z)
	var hd := get_height_at(world_x, world_z - step)
	var hu := get_height_at(world_x, world_z + step)
	return Vector3(hl - hr, 2.0 * step, hd - hu).normalized()
