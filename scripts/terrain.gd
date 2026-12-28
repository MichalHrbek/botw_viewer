class_name Terrain
extends Node3D

@export var lod_target: Node3D
@export var path: String = "../botw_utils/export/"
@export var tile_material: ShaderMaterial
@export var water_material: ShaderMaterial
@export var custom_scale: float = 0.025
@export_flags("0:1", "1:2", "2:4", "3:8", "4:16", "5:32", "6:64", "7:128", "8:256") var lod_mask: int = 0b111111111

var heightmap_cache: Dictionary[Vector3, PackedByteArray] = {}
var _header: Dictionary
var _max_height: float
var _world_scale: float

var _spawned_tiles: Dictionary[String, TerrainTile] = {}
var _loading_tiles: Dictionary[String, bool] = {} # bool representing whether the tile should be visible once finished

var _tex_array: Texture2DArray = Texture2DArray.new()
var _uv_scales: PackedVector2Array

var tree: OctreeLOD

func _ready() -> void:
	var images = []
	for i in 83:
		var image = Image.load_from_file(path + "textures/MaterialAlb-%d.png" % i)
		image.generate_mipmaps()
		images.push_back(image)
	_tex_array.create_from_images(images)
	tile_material.set_shader_parameter("terrain_textures", _tex_array)
	
	_header = JSON.parse_string(FileAccess.get_file_as_string(path + "terrain.json"))
	_max_height = _header["max_height"]
	_world_scale = _header["world_scale"]
	
	var masked_tiles = []
	for tile in _header["tiles"]:
		tile["lod"] = int(tile["lod"])
		if lod_mask & (1 << tile["lod"]):
			masked_tiles.append(tile)
	_header["tiles"] = masked_tiles
	
	for uv in _header["uv_scales"]:
		_uv_scales.append(Vector2(uv[0], uv[1]))
	tile_material.set_shader_parameter("uv_scales", _uv_scales)
	
	tree = OctreeLOD.new(_header)
	#print(tree.tree)

func load_mate(file_path: String) -> ImageTexture:
	var bytes := FileAccess.get_file_as_bytes(file_path)
	var img = Image.create_from_data(256, 256, false, Image.FORMAT_RGBA8, bytes)
	return ImageTexture.create_from_image(img)

func _gen_tile_threaded(tile: Dictionary) -> void:
	var t := TerrainTile.new(tile, tile_material, water_material, _max_height, _world_scale, custom_scale, path)
	_on_tile_generated.call_deferred(tile["name"], t)

func _on_tile_generated(tile_name: String, t: TerrainTile) -> void:
	t.visible = _loading_tiles.get(tile_name, false)
	_loading_tiles.erase(tile_name)
	_spawned_tiles[tile_name] = t
	add_child(t)

func ensure_tile(tile: Dictionary) -> void:
	var tile_name: String = tile["name"]
	
	if tile_name in _spawned_tiles:
		_spawned_tiles[tile_name].show()
		return
	
	if tile_name in _loading_tiles:
		_loading_tiles[tile_name] = true
		return
	
	_loading_tiles[tile_name] = true
	WorkerThreadPool.add_task(_gen_tile_threaded.bind(tile))

func global_to_terrain(pos: Vector3) -> Vector2:
	var lpos := to_local(pos)
	return Vector2(lpos.x/(_world_scale*custom_scale), lpos.z/(_world_scale*custom_scale))

func global_to_world(pos: Vector3) -> Vector2:
	var lpos := to_local(pos)
	return Vector2(lpos.x/custom_scale, lpos.z/custom_scale)

const ALPHABET = "ABCDEFGHIJ"
func world_to_map_unit(wpos: Vector2) -> String:
	var col: int = clampi(int(floor((wpos.x + 5000.0) / 1000.0)), 0, 9)
	var row: int = clampi(int(floor((wpos.y + 4000.0) / 1000.0)) + 1, 1, 8)
	return "%s-%d" % [ALPHABET[col], row]

func get_map_area() -> String:
	return world_to_map_unit(global_to_world(lod_target.global_position))

func ensure_no_tile(tile: Dictionary) -> void:
	var tile_name: String = tile["name"]
	
	if tile_name in _spawned_tiles:
		_spawned_tiles[tile_name].hide()
	elif tile_name in _loading_tiles:
		_loading_tiles[tile_name] = false

func _process(_delta: float) -> void:
	for i in _spawned_tiles.values():
		i.hide()
	
	var pos := global_to_terrain(lod_target.global_position)
	for i in tree.get_visible(pos):
		ensure_tile(tree.tiles[i])
	#print(pos)

const SCALE2LEVEL = {
	0.125: 8,
	0.25: 7,
	0.5: 6,
	1.0: 5,
	2.0: 4,
	4.0: 3,
	8.0: 2,
	16.0: 1,
	32.0: 0,
}

const LEVEL2SCALE = {
	8: 0.125,
	7: 0.25,
	6: 0.5,
	5: 1.0,
	4: 2.0,
	3: 4.0,
	2: 8.0,
	1: 16.0,
	0: 32.0,
}
