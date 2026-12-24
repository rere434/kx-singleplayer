extends SceneTree
## Read-only loose source probe; reports actual local evidence, not target manifest availability.
const Reader=preload("res://world/source_reader.gd")
const Terrain=preload("res://world/map_terrain_check.gd")
const World=preload("res://world/kx_world.gd")
func _initialize():call_deferred("run")
func run():
	var src="";var extra=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--source="):src=arg.trim_prefix("--source=")
		if arg.begins_with("--supplement="):extra=arg.trim_prefix("--supplement=")
	if not src.is_absolute_path() or not DirAccess.dir_exists_absolute(src):quit(2);return
	var r=Reader.new();r.open(src,extra)
	var out={"schema":"kx.world-water-report/1","map":"hou-pk01","map_file":r.locate("map/map/hou-pk01.dmap")!=""}
	var check=Terrain.new();check.begin(r,"hou-pk01")
	while check.phase=="checking":check.step(128,8000)
	out.static_terrain={"state":check.phase,"why":check.why,"present":check.present,"total":check.total,"decoded_distinct":check.decoded}
	if out.map_file:
		var viewer=World.new();viewer.set_supplement_root(extra)
		if viewer.setup(src,"hou-pk01") and viewer._current_id=="hou-pk01":
			out.water=viewer.tile_water_status()
			var water=viewer._tile_water;var ms=float(out.water.get("ms_per_frame",0));var first=water.frame(0.)
			if first!=null:
				var second=water.frame(ms/1000.0+0.00001);var wrapped=water.frame(ms*45./1000.0+0.00001)
				out.playback={"distinct_textures":first!=second,"wraps_at_45":first==wrapped,"width":first.get_width(),"height":first.get_height()}
		viewer.free()
	out.other_physical_maps={}
	for id in ["centercity03","doa01","doa02"]:
		var stage=Terrain.new();stage.begin(r,id)
		while stage.phase=="checking":stage.step(128,8000)
		out.other_physical_maps[id]={"dmap":r.locate("map/map/"+id+".dmap")!="","strict":stage.phase,"why":stage.why}
	# Physical terrain alone never asserts NPC/mission/portal/actor or original server state.
	print("WORLD_WATER ",JSON.stringify(out));quit(0)
