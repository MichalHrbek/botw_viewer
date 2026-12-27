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

var _lod_section := Vector2i(-9999,-9999)
const LOD_SECTION_SIZE := 1.0 # corresponds to LOD level 5 tile

var _spawned_tiles: Dictionary[String, TerrainTile] = {}
var _loading_tiles: Dictionary[String, bool] = {} # bool representing whether the tile should be visible once finished.

var _tex_array: Texture2DArray = Texture2DArray.new()
var _uv_scales: PackedVector2Array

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
	for tile in _header["tiles"]:
		tile["lod"] = int(tile["lod"])
	
	for uv in _header["uv_scales"]:
		_uv_scales.append(Vector2(uv[0], uv[1]))
	tile_material.set_shader_parameter("uv_scales", _uv_scales)
	print(_uv_scales)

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

func ensure_no_tile(tile: Dictionary) -> void:
	var tile_name: String = tile["name"]
	
	if tile_name in _spawned_tiles:
		_spawned_tiles[tile_name].hide()
	elif tile_name in _loading_tiles:
		_loading_tiles[tile_name] = false

func calc_section(pos: Vector3) -> Vector2i:
	pos = to_local(pos)/(_world_scale*custom_scale*LOD_SECTION_SIZE)
	return Vector2i(round(pos.x), round(pos.z))

func _process(_delta: float) -> void:
	var new_section = calc_section(lod_target.global_position)
	if new_section == _lod_section:
		return
	_lod_section = new_section
	print(lod_target.global_position)
	print(new_section)
	for i in 9:
		if not lod_mask & (1<<i):
			continue
		var lodpos := Vector2(_lod_section)*LOD_SECTION_SIZE
		var lodsize := Vector2(LEVEL2SCALE[i], LEVEL2SCALE[i])
		var lodrect := Rect2(lodpos, lodsize)
		for tile in _header["tiles"]:
			if tile["lod"] != i:
				continue
			var tilerect := Rect2(Vector2(tile["x"], tile["z"]), lodsize)
			if lodrect.intersects(tilerect):
				ensure_tile(tile)
			else:
				ensure_no_tile(tile)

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
