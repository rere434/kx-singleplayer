extends SceneTree
## Real older loaded and empty paid profiles; only read old actual slots.
## Direct same-map selection is no-op, plus no new auxiliary cross.
const Move=preload("res://game/cargo_movement.gd")
const World=preload("res://world/kx_world.gd")
const Compare=preload("res://quests/bamboo_trial/trial.gd")
const App=preload("res://app/main.gd")
var n=0;var errors=[]
func ck(ok:bool,msg:String)->bool:
	n+=1;if not ok:errors.append(msg);printerr("CROSS_CARGO_FAIL ",msg)
	return ok
func _initialize():call_deferred("run")
func run():
	var args={}
	for a in OS.get_cmdline_user_args():args[a.get_slice("=",0)]=a.get_slice("=",1)
	if not args.has("--source") or not args.has("--supplement") or not args.has("--loaded") or not args.has("--empty"):quit(2);return
	var source=args["--source"];var extra=args["--supplement"];var a=args["--loaded"];var b=args["--empty"];var h1=FileAccess.get_sha256(a);var h2=FileAccess.get_sha256(b)
	var saved=JSON.parse_string(FileAccess.get_file_as_string(a));var p=saved.profile;var empty=JSON.parse_string(FileAccess.get_file_as_string(b)).profile
	if not ck(Move.status(p).ok and Move.status(p).loaded and Move.status(p).cargo==15000 and Move.status(empty).ok and Move.status(empty).cargo==0,"real loaded and empty paid tool slots"):quit(1);return
	var w=World.new();w.size=Vector2(900,600);w.set_avatar_enabled(false);w.set_supplement_root(extra);root.add_child(w)
	if not ck(w.setup(source,"bamboo") and w.restore_state(saved.world) and w.state().tile_present==120,"actual full original source and true saved foot"):w.free();quit(1);return
	var app=App.new();app.profile=p;app.world_view=w;app.training=false
	w.set_auxiliary_move_guard(func(_kind:String):return Move.reason(app.profile))
	var prev=w.save_state()
	ck(not app.select_world_map("5topure05-01") and Compare.same_data(w.save_state(),prev) and app.log_text.contains("运输车"),"ordinary map shortcut refuses loaded cargo and retains actual foothold")
	ck(app.select_world_map("bamboo") and Compare.same_data(w.save_state(),prev),"same-map shortcut only no-op; cannot reset loaded cart to spawn")
	var trip=preload("res://world/local_travel_host.gd").new();trip.w=w;trip.app=app
	ck(trip._why("5topure05-01",{"ok":true}).contains("运输车"),"ordinary local station rejects nonnative crossing")
	trip.free()
	var desert=preload("res://quests/local_routes/desert_story_link.gd").new()
	var city=preload("res://quests/local_routes/city_story_link.gd").new()
	ck(not desert.decision(w,"2080").ok and desert.decision(w,"2080").reason.contains("运输车"),"non-native desert quest bridge also refuses loaded cargo")
	ck(not city.decision(w,"1000").ok and city.decision(w,"1000").reason.contains("运输车"),"non-native city quest bridge also refuses loaded cargo")
	var hall=preload("res://game/cooking_hall.gd").new()
	ck(not hall.dispatch(w,true) and hall.why.contains("运输车"),"local cooking hall cross refuses loaded cargo")
	var follow=preload("res://quests/glowcat/followup.gd").new()
	ck(not follow.transfer(w,p),"local followup cross refuses loaded cargo")
	var here=Vector2i(prev.cell[0],prev.cell[1]);var goal=Vector2i(-1,-1)
	for step in [Vector2i.UP,Vector2i.LEFT,Vector2i.RIGHT,Vector2i.DOWN]:
		var pt=here+step
		if w.is_reachable_cell(pt) and [pt.x,pt.y]!=w.state().portal:goal=pt;break
	if not ck(goal.x>=0 and w.move_to_cell(goal,false,true),"actual legal adjacent ordinary walking still allowed"):app.free();w.free();quit(1);return
	for i in 100:
		w._process(.1)
		if w.state().steps_left==0:break
	ck(w.state().cell==[goal.x,goal.y] and Move.status(app.profile).cargo==15000,"actual walked adjacent, all original cargo intact")
	app.profile=empty;app.journey.attach_profile(empty);app.journey.set_available(w.list_maps())
	ck(app.select_world_map("5topure05-01") and w.state().map=="5topure05-01" and Move.status(empty).cargo==0,"real empty paid slot preserves old ordinary shortcut behavior")
	var one=empty.duplicate(true);one.inventory.erase("840010");one[Move.RAW].cargo={"121":1}
	ck(Move.status(one).ok and Move.status(one).cargo==1 and Move.reason(one)=="","explicit hypothetical legacy no-cart one-unit retains default policy")
	one[Move.RAW].cargo={"121":2};app.profile=one
	ck(not app.select_world_map("bamboo") and w.state().map=="5topure05-01","invalid cargo refuses auxiliary shortcut")
	ck(FileAccess.get_sha256(a)==h1 and FileAccess.get_sha256(b)==h2,"neither original profile modified")
	print("CARGO_AUXILIARY_CROSS_GUARD ",JSON.stringify({"checks":n,"errors":errors,"actual_loaded":15000}));app.world_view=null;app.free();w.free();quit(0 if errors.is_empty() else 1)
