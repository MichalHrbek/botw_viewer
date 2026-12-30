extends Node3D

@export var terrain: Terrain
@export var prop_material: StandardMaterial3D

var props: Dictionary = {}
var actor_info: Dictionary = {}
var _spawned_areas: Array[String] = []
var _data_loaded: bool = false

func _ready() -> void:
	WorkerThreadPool.add_task(_load_json_task)

func _load_json_task() -> void:
	print("Parsing props.json")
	props = JSON.parse_string(FileAccess.get_file_as_string(terrain.path + "props.json"))
	print("Parsing actor_info.json")
	actor_info = JSON.parse_string(FileAccess.get_file_as_string(terrain.path + "actor_info.json"))
	print("Done parsing json")
	_data_loaded = true

func _process(_delta: float) -> void:
	if not _data_loaded:
		return
	
	var area := terrain.get_map_area()
	if area in _spawned_areas or not props.has(area):
		return
	
	_spawned_areas.push_back(area)
	WorkerThreadPool.add_task(func(): _spawn_area_task(area))

func _spawn_area_task(area: String) -> void:
	print("Spawning %s" % area)
	for i in props[area]["Objs"]:
		if META_PROPS.get(i["UnitConfigName"], true):
			spawn_prop(i, terrain.path, terrain.custom_scale)
	print("Done spawning %s" % area)

func spawn_prop(prop: Dictionary, base_path: String, custom_scale: float) -> void:
	var conf_name: String = prop["UnitConfigName"]
	var info = actor_info.get(conf_name)
	
	var node: Node3D
	if info and info.get("mainModel"):
		node = load_glb_at_runtime(base_path + "models/" + info["mainModel"] + ".glb")
		if node:
			apply_material_recursive(node, prop_material, info.get("traverseDist", 0.0) * custom_scale)
	
	if not node:
		node = Label3D.new()
		node.text = conf_name
		node.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		node.visibility_range_end = (info.get("traverseDist", 200.0) if info else 200.0) * custom_scale
	else:
		node.scale = _parse_scale(prop["Scale"]) * custom_scale
	
	node.position = _parse_position(prop["Translate"]) * custom_scale
	node.quaternion = Basis.from_euler(
		_parse_rotation(prop["Rotate"]),
		EULER_ORDER_ZYX
	).get_rotation_quaternion()
	
	add_child.call_deferred(node)

func load_glb_at_runtime(path: String) -> Node3D:
	var gltf_document := GLTFDocument.new()
	var gltf_state := GLTFState.new()

	var error := gltf_document.append_from_file(path, gltf_state)

	if error == OK:
		var root_node := gltf_document.generate_scene(gltf_state)
		return root_node
	else:
		push_error("Failed to load GLB file: " + path + " (Error code: " + str(error) + ")")
		return null

func apply_material_recursive(node: Node, material: Material, visibility_range_end: float) -> void:
	if node is MeshInstance3D:
		node.material_override = material
		node.visibility_range_end = visibility_range_end

	for child in node.get_children():
		apply_material_recursive(child, material, visibility_range_end)

func _parse_info_scale(info: Dictionary) -> Vector3:
	var base: float = info.get("actorScale", 1.0)
	return Vector3(
		info.get("baseScaleX", 1.0),
		info.get("baseScaleY", 1.0),
		info.get("baseScaleZ", 1.0)
	) * base

func _parse_rotation(value) -> Vector3:
	if value is float:
		return Vector3(0, value, 0)
	if value is Array:
		return Vector3(value[0], value[1], value[2])
	return Vector3.ZERO

func _parse_scale(value) -> Vector3:
	if value is float:
		return Vector3(value, value, value)
	if value is Array:
		return Vector3(value[0], value[1], value[2])
	return Vector3.ONE

func _parse_position(value) -> Vector3:
	if value is float:
		return Vector3(value, value, value)
	if value is Array:
		return Vector3(value[0], value[1], value[2])
	return Vector3.ZERO

const META_PROPS = {
	'ActorObserverByActorTagTag': false,
	'ActorObserverByGroupTag': false,
	'ActorObserverTag': false,
	'AirOcta_Tag': false,
	'AirWallCurseGanon': false,
	'AirWallForE3': false,
	'AirWallHorse': false,
	'AirWallHorse_HiddnKorok': false,
	'AlarmLynelTag': false,
	'AnchorAction1': false,
	'AnchorAction10': false,
	'AnchorAction1_Rain': false,
	'AnchorAction2': false,
	'AnchorAction2_Rain': false,
	'AnchorAction3': false,
	'AnchorAction3_Rain': false,
	'AnchorAction4': false,
	'AnchorAction4_Rain': false,
	'AnchorAction5': false,
	'AnchorAction5_Rain': false,
	'AnchorAction6': false,
	'AnchorAction6_Rain': false,
	'AnchorAction7': false,
	'AnchorAction8': false,
	'AnchorAction9': false,
	'AnchorSleep': false,
	'AnchorWander2_Rain': false,
	'AnchorWander_Rain': false,
	'Area': false,
	'AreaCulling_InnerHide': false,
	'AreaCulling_InnerOn': false,
	'AreaCulling_OuterNPCMementary': false,
	'ArmorProcessingEventTag': false,
	'AwakeStalGiantTag': false,
	'BasicSignalTag': false,
	'BasinTag': false,
	'BattleBgmRequestFinishTag': false,
	'BombEffectControlTag': false,
	'BossCreateAreaTag': false,
	'BottomTag': false,
	'BoxWater': false,
	'CallObserveActorTag': false,
	'ChangeWeatherTag': false,
	'ChangeWindTag': false,
	'ClusterRenderCheckTag': false,
	'CollaboShootingStarArea': false,
	'ConstraintDummy': false,
	'DarknessAreaTag': false,
	'Darkness_Distance': false,
	'DenseFogEftLocater': false,
	'DestinationAnchor': false,
	'Dm_Locator': false,
	'DragonDropItemTarget': false,
	'DragonFireEffectHolder': false,
	'DynamicCuttingForKokko': false,
	'EfLocater_GrudgeRib_L': false,
	'EfLocater_GrudgeRib_LL': false,
	'EfLocater_GrudgeRib_M': false,
	'EfLocater_GrudgeSolid_L': false,
	'EfLocater_GrudgeSolid_LL': false,
	'EfLocater_GrudgeSolid_LL_02': false,
	'EfLocater_GrudgeSolid_L_02': false,
	'EfLocater_GrudgeSolid_M': false,
	'EfLocater_GrudgeSolid_M_02': false,
	'EnemyChatFortMgrTag': false,
	'EnemyDanceFortMgrTag': false,
	'EnemyFortressMgrTag': false,
	'EnemyLookTag': false,
	'EnemyLookTag_Happy': false,
	'EnemyLookTag_Noise': false,
	'EnemyNoticeTag': false,
	'EventTag': false,
	'FarModelCullingArea': false,
	'FireObserverTag': false,
	'FirstHighlandFog': false,
	'FldObj_DeathMountain_AirWall': false,
	'FldObj_StairWood_A_M_Dummy_01': false,
	'FlyingBalloonObserverTag': false,
	'ForbidWolfLinkAreaTag': false,
	'ForceSetPosDirAutoSaveAnchor': false,
	'FrontierVillageSpotBgmTag': false,
	'GrassCutTag': false,
	'HorsePlacmentAnchor': false,
	'HorseSpeedLimitTag': false,
	'InStoreTag': false,
	'KorokAnswerResponce': false,
	'LineCheckTag': false,
	'LinkTagAnd': false,
	'LinkTagCount': false,
	'LinkTagNAnd': false,
	'LinkTagNOr': false,
	'LinkTagNone': false,
	'LinkTagOr': false,
	'LinkTagPulse': false,
	'LinkTagXOr': false,
	'LocationTag': false,
	'LookTag': false,
	'LookTagAoC': false,
	'MayoiFogEftLocater': false,
	'MoonNameTag': false,
	'MoveTriggerTag': false,
	'MusicianSpotBgmTag': false,
	'NoUseDRCAppTag': false,
	'Obj_SweepCollision': false,
	'OwnedHorseObserverTag': false,
	'PlayerDivingJumpAreaTag': false,
	'PlayerForbidComebackTag': false,
	'PlayerForbidHangTag': false,
	'PlayerInAreaAutoEnemyForbidTag': false,
	'PlayerOnScaffoldCheckTag': false,
	'PlayerSetComebackPositionTag': false,
	'PointWindSetTag': false,
	'PosAfterDemoSkip': false,
	'Rain_Distance': false,
	'RegistedActorDeadCheck': false,
	'RegistedActorMessageBroadCastTag': false,
	'RemainsFireChallengeYunBoFlagControlTag': false,
	'RememberTag': false,
	'SandStorm_Distance_A8': false,
	'SandStorm_Distance_Battle': false,
	'SandStorm_Distance_Ibutsu': false,
	'SandStorm_Distance_daytime': false,
	'ShelterFromRainTag': false,
	'SignalFlowchart': false,
	'SignaledSpotBgmTag': false,
	'Snow_Distance_Gerudo': false,
	'Snow_Distance_Lanayru': false,
	'SoundOcclusionTagComplete': false,
	'SoundProxyClappers': false,
	'SoundProxyDeathMountain': false,
	'SoundProxyFirstShrine': false,
	'SoundProxyLavafallL': false,
	'SoundProxyLavafallS': false,
	'SoundProxyWatefallS': false,
	'SoundReverbAreaTag': false,
	'SpotBgmTag': false,
	'StaminaParashawlTag': false,
	'SwitchTimeLag': false,
	'SwitchTimeLimited': false,
	'SwitchTimer': false,
	'TerrainHideCenterTag': false,
	'Thundercloud_Distance': false,
	'TimeControlTag': false,
	'TwnObj_HyruleCastleGround_Culling_A_01': false,
	'TwnObj_HyruleCastleGround_Culling_A_01_Far': false,
	'TwnObj_HyruleCastleGround_Culling_A_02': false,
	'TwnObj_HyruleCastleGround_Culling_A_02_Far': false,
	'TwnObj_HyruleCastleGround_Culling_A_03': false,
	'TwnObj_HyruleCastleGround_Culling_A_03_Far': false,
	'TwnObj_HyruleCastleGround_Culling_A_04': false,
	'TwnObj_HyruleCastleGround_Culling_A_04_Far': false,
	'TwnObj_HyruleCastleGround_Culling_A_05': false,
	'TwnObj_HyruleCastleGround_Culling_A_05_Far': false,
	'TwnObj_HyruleCastleGround_Culling_A_06': false,
	'TwnObj_HyruleCastleGround_Culling_A_06_Far': false,
	'TwnObj_HyruleCastleGround_Culling_A_07': false,
	'TwnObj_HyruleCastleGround_Culling_A_07_Far': false,
	'TwnObj_HyruleCastleGround_Culling_A_08': false,
	'TwnObj_HyruleCastleGround_Culling_A_08_Far': false,
	'TwnObj_HyruleCastleGround_Culling_A_09': false,
	'TwnObj_HyruleCastleGround_Culling_A_09_Far': false,
	'TwnObj_HyruleCastleGround_Culling_A_10': false,
	'TwnObj_HyruleCastleGround_Culling_A_10_Far': false,
	'TwnObj_HyruleCastleGround_Culling_A_11': false,
	'TwnObj_HyruleCastleGround_Culling_A_11_Far': false,
	'TwnObj_HyruleCastleGround_Culling_A_12': false,
	'TwnObj_HyruleCastleGround_Culling_A_12_Far': false,
	'TwnObj_HyruleCastleGround_Culling_A_13': false,
	'TwnObj_HyruleCastleGround_Culling_A_13_Far': false,
	'TwnObj_HyruleCastleGround_Culling_A_14': false,
	'TwnObj_HyruleCastleGround_Culling_A_14_Far': false,
	'TwnObj_HyruleCastleGround_Culling_A_15': false,
	'TwnObj_HyruleCastleGround_Culling_A_15_Far': false,
	'TwnObj_HyruleCastleGround_Culling_A_16': false,
	'TwnObj_HyruleCastleGround_Culling_A_16_Far': false,
	'TwnObj_HyruleCastleGround_Culling_A_17': false,
	'TwnObj_HyruleCastleGround_Culling_A_17_Far': false,
	'TwnObj_HyruleCastleGround_Culling_A_18': false,
	'TwnObj_HyruleCastleGround_Culling_A_18_Far': false,
	'ValleyEffectLocater': false,
	'ViewfrustumCheckTag': false,
	'WarpSafeTag': false,
	'WarpTag': false,
	'WildHorseCreateTag': false,
	'WildHorseCreateTag01': false,
	'WildHorseCreateTag02': false,
	'WildHorseCreateTag03': false,
}
