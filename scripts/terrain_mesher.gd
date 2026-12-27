class_name TerrainMesher

static var _mutex: Mutex = Mutex.new()
static var _tile_mesh_w_water: ArrayMesh
static var _tile_mesh_wo_water: ArrayMesh

static func get_tile_mesh(water: bool) -> ArrayMesh:
	_mutex.lock()
	if not _tile_mesh_w_water:
		_tile_mesh_w_water = ArrayMesh.new()
		_tile_mesh_w_water.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, generate_plane(256, 1.0/255.0))
		_tile_mesh_w_water.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, generate_plane(64, 1.0/63.0))
		
		_tile_mesh_wo_water = ArrayMesh.new()
		_tile_mesh_wo_water.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, generate_plane(256, 1.0/255.0))
	_mutex.unlock()
		
	if water:
		return _tile_mesh_w_water
	else:
		return _tile_mesh_wo_water

static func generate_plane(grid_size: int, spacing: float) -> Array:
	var vertices := PackedVector3Array()
	var indices := PackedInt32Array()
	var uvs := PackedVector2Array()

	var total_vertices: int = grid_size * grid_size
	var num_quads: int = (grid_size - 1) * (grid_size - 1)
	vertices.resize(total_vertices)
	indices.resize(num_quads * 6)
	uvs.resize(grid_size*grid_size)

	for z in range(grid_size):
		for x in range(grid_size):
			var i: int = (x % grid_size) + z * grid_size
			vertices[i] = Vector3(x * spacing, 0, z * spacing)
			uvs[i] = Vector2(float(x) / (grid_size - 1), float(z) / (grid_size - 1))

	var idx_ptr: int = 0
	for z in range(grid_size - 1):
		for x in range(grid_size - 1):
			var top_left: int = x + z * grid_size
			var top_right: int = (x + 1) + z * grid_size
			var bottom_left: int = x + (z + 1) * grid_size
			var bottom_right: int = (x + 1) + (z + 1) * grid_size

			# Triangle 1 (clockwise winding)
			indices[idx_ptr] = top_left
			indices[idx_ptr + 1] = top_right
			indices[idx_ptr + 2] = bottom_left

			# Triangle 2 (clockwise winding)
			indices[idx_ptr + 3] = top_right
			indices[idx_ptr + 4] = bottom_right
			indices[idx_ptr + 5] = bottom_left

			idx_ptr += 6

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_INDEX] = indices
	arrays[Mesh.ARRAY_TEX_UV] = uvs

	return arrays
