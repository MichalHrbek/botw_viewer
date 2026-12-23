class_name TerrainMesher

const GRID_SIZE: int = 256
const SPACING: float = 1.0/255.0

static func generate_tile_mesh(heightmap: PackedByteArray) -> Array:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()

	var total_vertices: int = GRID_SIZE * GRID_SIZE
	vertices.resize(total_vertices)
	normals.resize(total_vertices)
	uvs.resize(total_vertices)

	for z in range(GRID_SIZE):
		for x in range(GRID_SIZE):
			var i: int = (x % GRID_SIZE) + z * GRID_SIZE
			var y: float = float(heightmap.decode_u16(i*2))/65535.0
			vertices[i] = Vector3(x * SPACING, y, z * SPACING)
			normals[i] = Vector3.ZERO
			uvs[i] = Vector2(float(x) / (GRID_SIZE - 1), float(z) / (GRID_SIZE - 1))

	var num_quads: int = (GRID_SIZE - 1) * (GRID_SIZE - 1)
	indices.resize(num_quads * 6)

	var idx_ptr: int = 0
	for z in range(GRID_SIZE - 1):
		for x in range(GRID_SIZE - 1):
			var top_left: int = x + z * GRID_SIZE
			var top_right: int = (x + 1) + z * GRID_SIZE
			var bottom_left: int = x + (z + 1) * GRID_SIZE
			var bottom_right: int = (x + 1) + (z + 1) * GRID_SIZE

			# Triangle 1 (clockwise winding)
			indices[idx_ptr] = top_left
			indices[idx_ptr + 1] = top_right
			indices[idx_ptr + 2] = bottom_left

			var v0: Vector3 = vertices[top_left]
			var v1: Vector3 = vertices[top_right]
			var v2: Vector3 = vertices[bottom_left]
			# Cross product order gives +Y upward normal for clockwise winding in Godot
			var n1: Vector3 = (v2 - v0).cross(v1 - v0)
			normals[top_left] += n1
			normals[top_right] += n1
			normals[bottom_left] += n1

			# Triangle 2 (clockwise winding)
			indices[idx_ptr + 3] = top_right
			indices[idx_ptr + 4] = bottom_right
			indices[idx_ptr + 5] = bottom_left

			var v3: Vector3 = vertices[bottom_right]
			var n2: Vector3 = (v2 - v1).cross(v3 - v1)
			normals[top_right] += n2
			normals[bottom_right] += n2
			normals[bottom_left] += n2

			idx_ptr += 6

	for i in range(total_vertices):
		normals[i] = normals[i].normalized()

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices

	return arrays

const WATER_GRID_SIZE = 64
#const WATER_HEIGHT_SCALE = 0.0122075;
const WATER_SPACING = 1/63.0

static var _water_plane: ArrayMesh

static func get_water_mesh() -> ArrayMesh:
	if _water_plane:
		return _water_plane
	
	print("Generating")
	
	var vertices = PackedVector3Array()
	var normals = PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	
	vertices.resize(WATER_GRID_SIZE*WATER_GRID_SIZE)
	normals.resize(WATER_GRID_SIZE*WATER_GRID_SIZE)
	uvs.resize(WATER_GRID_SIZE*WATER_GRID_SIZE)
	var num_quads: int = (WATER_GRID_SIZE - 1) * (WATER_GRID_SIZE - 1)
	indices.resize(num_quads * 6)
	normals.fill(Vector3.UP)
	
	for z in range(WATER_GRID_SIZE):
		for x in range(WATER_GRID_SIZE):
			var i: int = (x % WATER_GRID_SIZE) + z * WATER_GRID_SIZE
			var y: float = 0.0
			vertices[i] = Vector3(x * WATER_SPACING, y, z * WATER_SPACING)
			uvs[i] = Vector2(float(x) / (WATER_GRID_SIZE - 1), float(z) / (WATER_GRID_SIZE - 1))
	
	var idx_ptr := 0
	for z in range(WATER_GRID_SIZE - 1):
		for x in range(WATER_GRID_SIZE - 1):
			var top_left: int = x + z * WATER_GRID_SIZE
			var top_right: int = (x + 1) + z * WATER_GRID_SIZE
			var bottom_left: int = x + (z + 1) * WATER_GRID_SIZE
			var bottom_right: int = (x + 1) + (z + 1) * WATER_GRID_SIZE

			indices[idx_ptr] = top_left
			indices[idx_ptr + 1] = top_right
			indices[idx_ptr + 2] = bottom_left
			
			indices[idx_ptr + 3] = top_right
			indices[idx_ptr + 4] = bottom_right
			indices[idx_ptr + 5] = bottom_left
			
			idx_ptr += 6
	
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices

	_water_plane = ArrayMesh.new()
	_water_plane.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return _water_plane
