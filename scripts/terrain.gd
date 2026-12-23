extends Node3D

@export var lod_target: Node3D
@export var path: String = "../botw_utils/export/"
@export var tile_material: ShaderMaterial
@export var custom_scale: float = 0.25
@export_flags("0:1", "1:2", "2:4", "3:8", "4:16", "5:32", "6:64", "7:128", "8:256") var lod_mask: int = 0b111111111

var heightmap_cache: Dictionary[Vector3, PackedByteArray] = {}
var _header: Dictionary
var _max_height: float
var _world_scale: float

var _lod_section := Vector2i(-9999,-9999)
const LOD_SECTION_SIZE := 1.0 # corresponds to LOD level 5 tile
var _spawned_tiles: Dictionary[String, MeshInstance3D] = {}

var _tex_array: Texture2DArray = Texture2DArray.new()

# Called when the node enters the scene tree for the first time.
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

func load_mate(file_path: String) -> ImageTexture:
	var bytes := FileAccess.get_file_as_bytes(file_path)
	var img = Image.create_from_data(256, 256, false, Image.FORMAT_RGBA8, bytes)
	return ImageTexture.create_from_image(img)

func gen_tile(tile: Dictionary) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.scale = Vector3(tile["scale"]*_world_scale*custom_scale, _max_height*custom_scale, tile["scale"]*_world_scale*custom_scale)
	var height_bytes = FileAccess.get_file_as_bytes(path + "hght/" + tile["name"] + ".hght")
	var mat_texture = load_mate(path  + "mate/" + tile["name"] + ".mate")
	var array = TerrainMesher.generate_tile_mesh(height_bytes)
	var arr_mesh = ArrayMesh.new()
	arr_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, array)
	m.mesh = arr_mesh
	m.position = Vector3((tile["x"]-(tile["scale"]*0.5)), LOD_H_OFFSETS[tile["lod"]], (tile["z"]-(tile["scale"]*0.5)))*_world_scale*custom_scale
	var mat = tile_material.duplicate()
	mat.set_shader_parameter("uv_tiling", 32.0*tile["scale"])
	mat.set_shader_parameter("splat_map", mat_texture)
	m.material_override = mat
	_spawned_tiles[tile["name"]] = m
	return m

func ensure_tile(tile: Dictionary) -> void:
	if tile["name"] in _spawned_tiles:
		_spawned_tiles[tile["name"]].show()
		return
	add_child(gen_tile(tile))

func ensure_no_tile(tile: Dictionary) -> void:
	if tile["name"] in _spawned_tiles:
		_spawned_tiles[tile["name"]].hide()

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

const LOD_H_OFFSETS = {
	0: -(0.5**3),
	1: -(0.5**4),
	2: -(0.5**5),
	3: -(0.5**6),
	4: -(0.5**7),
	5: -0.0,
	6: -0.0,
	7: -0.0,
	8: -0.0,
}
