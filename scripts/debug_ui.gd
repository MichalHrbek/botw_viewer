extends RichTextLabel

@export var terrain: Terrain

func _ready() -> void:
	pass # Replace with function body.

func tile_fmt(idx: Vector3i) -> String:
	var tile := terrain.tree.tiles[idx]
	var tile_name = tile["name"]
	var tile_visible := false
	if tile_name in terrain._spawned_tiles:
		tile_visible = terrain._spawned_tiles[tile_name].visible
	
	return "%s vis%d water%d" % [tile_name, int(tile_visible), int(tile["water"])]

func _process(delta: float) -> void:
	text = ""
	var wpos := terrain.global_to_world(terrain.lod_target.global_position)
	for idx in terrain.tree.tiles:
		var full := terrain.tree.LEVEL2SCALE[idx.y]
		var half := full/2.0
		var pos := OctreeLOD.idx_to_pos(idx)
		var rect := Rect2(pos.x-half, pos.y-half, full, full)
		if rect.has_point(wpos):
			text += tile_fmt(idx) + "\n"
