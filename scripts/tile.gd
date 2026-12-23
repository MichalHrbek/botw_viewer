class_name TerrainTile
extends Node3D

func load_mate(file_path: String) -> ImageTexture:
	var bytes := FileAccess.get_file_as_bytes(file_path)
	var img = Image.create_from_data(256, 256, false, Image.FORMAT_RGBA8, bytes)
	return ImageTexture.create_from_image(img)

func load_water(file_path: String) -> ImageTexture:
	var bytes := FileAccess.get_file_as_bytes(file_path)
	var img := Image.create_from_data(64, 64, false, Image.FORMAT_RGBA16, bytes)
	return ImageTexture.create_from_image(img)

func _init(tile: Dictionary, tile_material: ShaderMaterial, water_material: ShaderMaterial, max_height: float, world_scale: float, custom_scale: float, path: String) -> void:
	var tmeshi := MeshInstance3D.new()
	
	scale = Vector3(tile["scale"]*world_scale*custom_scale, custom_scale*max_height, tile["scale"]*world_scale*custom_scale)
	position = Vector3((tile["x"]-(tile["scale"]*0.5)), LOD_H_OFFSETS[tile["lod"]], (tile["z"]-(tile["scale"]*0.5)))*world_scale*custom_scale
	
	var height_bytes = FileAccess.get_file_as_bytes(path + "hght/" + tile["name"] + ".hght")
	var mat_texture = load_mate(path  + "mate/" + tile["name"] + ".mate")
	
	var arr_mesh = ArrayMesh.new()
	var array = TerrainMesher.generate_tile_mesh(height_bytes)
	arr_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, array)
	
	var mat = tile_material.duplicate()
	mat.set_shader_parameter("uv_tiling", 32.0*tile["scale"])
	mat.set_shader_parameter("splat_map", mat_texture)
	arr_mesh.surface_set_material(0, mat)
	tmeshi.mesh = arr_mesh
	add_child(tmeshi)
	
	if tile["water"]:
		var water_texture := load_water(path + "water/" + tile["name"] + ".water")
		var wmesh := TerrainMesher.get_water_mesh()
		var wmeshi := MeshInstance3D.new()
		mat = water_material.duplicate()
		mat.set_shader_parameter("water_data", water_texture)
		wmeshi.material_override = mat
		wmeshi.mesh = wmesh
		
		add_child(wmeshi)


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
