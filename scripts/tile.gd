class_name TerrainTile
extends Node3D

func load_mate(file_path: String) -> ImageTexture:
	var bytes := FileAccess.get_file_as_bytes(file_path)
	var img = Image.create_from_data(256, 256, false, Image.FORMAT_RGBA8, bytes)
	return ImageTexture.create_from_image(img)

func load_hght(file_path: String) -> ImageTexture:
	var bytes := FileAccess.get_file_as_bytes(file_path)
	var img = Image.create_from_data(256, 256, false, Image.FORMAT_R16, bytes)
	return ImageTexture.create_from_image(img)

func load_water(file_path: String) -> ImageTexture:
	var bytes := FileAccess.get_file_as_bytes(file_path)
	var img := Image.create_from_data(64, 64, false, Image.FORMAT_RGBA16, bytes)
	return ImageTexture.create_from_image(img)

func _init(tile: Dictionary, tile_material: ShaderMaterial, water_material: ShaderMaterial, max_height: float, world_scale: float, custom_scale: float, path: String) -> void:
	var meshi := MeshInstance3D.new()
	
	scale *= custom_scale
	position = Vector3((tile["x"]-(tile["scale"]*0.5)), LOD_H_OFFSETS[tile["lod"]], (tile["z"]-(tile["scale"]*0.5)))*world_scale*custom_scale
	
	var hght_texture = load_hght(path  + "hght/" + tile["name"] + ".hght")
	var mat_texture = load_mate(path  + "mate/" + tile["name"] + ".mate")
	
	var arr_mesh = TerrainMesher.get_tile_mesh(tile["water"])
	meshi.mesh = arr_mesh
	
	tile_material = tile_material.duplicate()
	tile_material.set_shader_parameter("uv_tiling", 32.0)
	tile_material.set_shader_parameter("height_data", hght_texture)
	tile_material.set_shader_parameter("splat_map", mat_texture)
	tile_material.set_shader_parameter("height_scale", max_height)
	tile_material.set_shader_parameter("tile_size", tile["scale"]*world_scale)
	meshi.set_surface_override_material(0, tile_material)
	
	meshi.custom_aabb = AABB(
		Vector3(0.0, 0.0, 0.0),
		Vector3(tile["scale"]*world_scale*2.0, max_height, tile["scale"]*world_scale*2.0)
	)
	
	if tile["water"]:
		var water_texture := load_water(path + "water/" + tile["name"] + ".water")
		water_material = water_material.duplicate()
		water_material.set_shader_parameter("water_data", water_texture)
		water_material.set_shader_parameter("height_scale", max_height)
		water_material.set_shader_parameter("tile_size", tile["scale"]*world_scale)
		meshi.set_surface_override_material(1, water_material)
		print("Water")

	add_child(meshi)

const LOD_H_OFFSETS = {
	0: -(0.5**1),
	1: -(0.5**2),
	2: -(0.5**3),
	3: -(0.5**4),
	4: -(0.5**5),
	5: -0.0,
	6: -0.0,
	7: -0.0,
	8: -0.0,
}
