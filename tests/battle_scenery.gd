extends SceneTree
const Arena=preload("res://app/arena.gd")
const Scenery=preload("res://world/battle_scenery.gd")
const Sim=preload("res://game/battle_sim.gd")
const Prog=preload("res://game/progression.gd")
const Book=preload("res://rules/rule_book.gd")
var checks={};var facts={}
func ck(n:String,b:bool):checks[n]=b;if not b:printerr("FAIL ",n)
func _initialize():call_deferred("run")
func run():
	var args=OS.get_cmdline_user_args()
	if args.size()!=1:quit(2);return
	var root_path=args[0]
	var src=JSON.parse_string(FileAccess.get_file_as_string(Scenery.CFG))
	var patch={"schema":"kx.battle-scenery/1","maps":{"bamboo":"6990"}}
	ck("explicit local override, no original spawn claim",Scenery.select("bamboo",src,patch).get("id")=="6990")
	patch.maps.bamboo="../escape";ck("reject traversal instead of silently using grassland",not Scenery.select("bamboo",src,patch).ok)
	ck("reject unknown world",not Scenery.select("missing",src).ok)
	# Isolated test-only byte copy of the two 6000 headers; never alter an owner's files.
	var tmp=OS.get_temp_dir().path_join("kx-battle-head-"+str(OS.get_process_id())+"-"+str(Time.get_ticks_usec()))
	var sub=tmp.path_join("map/battle");DirAccess.make_dir_recursive_absolute(sub)
	var short=FileAccess.open(sub.path_join("6000.bmap"),FileAccess.WRITE);short.store_buffer(FileAccess.get_file_as_bytes(root_path.path_join("map/battle/6000.bmap")).slice(0,128));short.close()
	var inf=FileAccess.open(sub.path_join("6000.bini"),FileAccess.WRITE);inf.store_string("[Bg]\n20024\n\n[Effect]\n\n[Map]\n# example only\n");inf.close()
	ck("mismatched BINI refuses even 6000",not Scenery.checked_pair(tmp,"6000") and not Scenery.legacy_no_folder(tmp))
	DirAccess.remove_absolute(sub.path_join("6000.bmap"))
	ck("missing BMAP not passed as legacy four-file package",not Scenery.checked_pair(tmp,"6000") and not Scenery.legacy_no_folder(tmp))
	DirAccess.remove_absolute(sub.path_join("6000.bini"));DirAccess.remove_absolute(sub);DirAccess.remove_absolute(tmp.path_join("map"));DirAccess.remove_absolute(tmp)
	var b=Book.new();b.setup();var sim=Sim.new().setup(b);var snap=sim.start(Prog.new().setup(b).new_profile(),59)
	for key in ["bamboo","southgate","hou-pk01","5topure05-01"]:
		var a=Arena.new();root.add_child(a);a.set_meta("battle_scenery_world",key);a.size=Vector2(1120,680);a.setup(root_path,{},snap)
		var d=a.diagnostics();var info=d.battle_scenery;var id=str(src.maps[key])
		ck(key+" BINI and BMAP cross-check",info.get("paired",false) and str(info.get("id",""))==id)
		ck(key+" all original meshes",d.original_stage and d.geometry.size()==Scenery.STAGES[id][1])
		ck(key+" combat unchanged",d.avatars.size()==6 and a.source_state==snap)
		ck(key+" existing cue and original camera",d.bgm and is_instance_valid(a.stage_camera))
		ck(key+" correct source OGG",info.get("music_ref","")=="music/BGM-Battle-grassland.ogg")
		if id=="6010" and d.geometry.size()==3:ck("cave own PHY3 actually drawn",d.geometry[1].vertices==3245 and d.geometry[1].triangles==2682)
		facts[key]={"id":id,"geometry":d.geometry,"paired":info.get("paired",false)}
		a.free()
	await process_frame;await process_frame
	print("BATTLE_SCENERY ",JSON.stringify({"checks":checks,"facts":facts,"ok":not false in checks.values()}));quit(1 if false in checks.values() else 0)
