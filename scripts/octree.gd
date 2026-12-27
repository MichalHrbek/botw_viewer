class_name OctreeLOD

var tree: Dictionary[Vector3i, Array] = {}
var tiles: Dictionary[Vector3i, Dictionary] = {}

static func tile_to_idx(tile: Dictionary) -> Vector3i:
	return Vector3i(
		int(roundf(tile["x"] / tile["scale"])),
		int(tile["lod"]),
		int(roundf(tile["z"] / tile["scale"]))
	)

static func pos_to_idx(x: float, z: float, lod: int) -> Vector3i:
	return Vector3i(
		int(roundf(x / LEVEL2SCALE[lod])),
		int(lod),
		int(roundf(z / LEVEL2SCALE[lod]))
	)

static func idx_to_pos(idx: Vector3i) -> Vector2:
	return Vector2(idx.x - 0.5 * signi(idx.x), idx.z - 0.5 * signi(idx.z)) * LEVEL2SCALE[idx.y]

static func get_possible_children(idx: Vector3i) -> Array[Vector3i]:
	if idx.y + 1 > 8:
		return []
	
	var scale := LEVEL2SCALE[idx.y]
	var pos := idx_to_pos(idx)
	var child_radius := scale / 4.0
	
	return [
		pos_to_idx(pos.x + child_radius, pos.y + child_radius, idx.y + 1),
		pos_to_idx(pos.x + child_radius, pos.y - child_radius, idx.y + 1),
		pos_to_idx(pos.x - child_radius, pos.y - child_radius, idx.y + 1),
		pos_to_idx(pos.x - child_radius, pos.y + child_radius, idx.y + 1),
	]

func _init(header: Dictionary) -> void:
	for i in header["tiles"]:
		var idx := tile_to_idx(i)
		tiles[idx] = i
	
	var frontier: Array[Vector3i] = [Vector3i(0, 0, 0)]
	
	while frontier:
		var node: Vector3i = frontier.pop_front()
		var children := get_possible_children(node)
		
		tree[node] = []
		for child in children:
			if child not in tiles:
				continue
			tree[node].append(child)
			frontier.append(child)

func get_visible(pos: Vector2, split_factor: float = 2.0) -> Array[Vector3i]:
	var root := Vector3i(0, 0, 0)
	if root not in tree:
		return []
	
	var visible: Array[Vector3i] = []
	var stack: Array[Vector3i] = [root]
	
	while stack:
		var node: Vector3i = stack.pop_back()
		var children: Array = tree.get(node, [])
		
		if len(children) < 4: # Avoid sparse branches
			visible.append(node)
			continue
		
		var scale := LEVEL2SCALE[node.y]
		var half_size := scale * 0.5
		var center := idx_to_pos(node)
		
		var dx := maxf(absf(pos.x - center.x) - half_size, 0.0)
		var dz := maxf(absf(pos.y - center.y) - half_size, 0.0)
		var dist := sqrt(dx * dx + dz * dz)
		
		var split_distance := scale * split_factor
		
		if dist < split_distance:
			for child in children:
				stack.append(child)
		else:
			visible.append(node)
	
	return visible

const LEVEL2SCALE: Array[float] = [
	32.0,
	16.0,
	8.0,
	4.0,
	2.0,
	1.0,
	0.5,
	0.25,
	0.125,
]
