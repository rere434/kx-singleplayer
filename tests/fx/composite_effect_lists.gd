extends SceneTree
## Actual original composite source negative verification + explicitly
## synthetic C3/DDS fixture for delay, anchor, lifecycle and hash tests.
const L=preload("res://fx/native_effect_lists.gd")
const FX=preload("res://fx/skill_fx.gd")
const N=preload("res://fx/native_pet_presentation.gd")
const REF={"field":"strBackEffect","phase":"back","anchor":"caster","name":"backtrack"}
var n=0;var errors=[]
var a=Vector2(70,90);var b=Vector2(660,340);var feet=Vector2(70,120)
func ck(ok:bool,msg:String):
	n+=1
	if not ok:errors.append(msg);printerr("EFFECT_LIST_FAIL ",msg)
func _initialize():run.call_deferred()
func make(r:String,c:String):
	var fx=FX.new();root.add_child(fx)
	ck(fx.setup(r,c),"local prepared manifest")
	N.install(fx,r,{"500052":true,"500050":true});return fx
func discard(fx):
	fx.retire_turn_fx();fx.audio.shutdown();fx.free()
func write(path:String,body:PackedByteArray)->void:
	var f=FileAccess.open(path,FileAccess.WRITE)
	if f:f.store_buffer(body)
	else:ck(false,"controlled writable fixture "+path)
func run():
	var args=OS.get_cmdline_user_args()
	if args.size()!=4:quit(2);return
	var actual_root=args[0];var actual_cache=args[1];var fixture_root=args[2];var fixture_cache=args[3]
	if not fixture_root.get_base_dir().get_file().begins_with("kx-composite-fixture-") or not fixture_cache.get_base_dir().get_file().begins_with("kx-composite-fixture-"):quit(2);return
	var real=L.source(actual_root);ck(real.get("definitions",{}).size()==19 and L.expand(real.definitions,"backtrack")==[{"group":"surf_fish01","delay_ms":0},{"group":"surf_fish02","delay_ms":0},{"group":"surf_water01","delay_ms":0},{"group":"surf_water02","delay_ms":0},{"group":"surf_water03","delay_ms":0}],"actual original 19 definitions and exact return compound order")
	var r=L.parse("[A]\nAmount=2\nB 100\nC 200\n[C]\nAmount=1\nD 300")
	ck(L.expand(r,"a")==[{"group":"b","delay_ms":100},{"group":"d","delay_ms":500}],"recursive source relative delays, stable order")
	for s in ["[a]\nAmount=1\nb 0\n[b]\nAmount=1\na 0","[a]\nAmount=2\nb 0\nB 1","[a]\nAmount=1\n../b 0","[a]\nAmount=1\nb -1","[a]\nAmount=2\nb 0","[a]\nAmount=1\nb 0\n[A]\nAmount=1\nc 0"]:
		ck(L.parse(s).is_empty(),"invalid composite source rejected "+s.substr(0,20))
	var fx=make(actual_root,actual_cache)
	ck(fx.effect_lists.plans.has("backtrack") and fx.effect_lists.known.size()==19,"actual strict table/cache match: "+fx.effect_lists.failure)
	for grade in range(1,13):
		var route=fx.describe("500052",grade)
		ck(fx.effect_lists.phase_leaves("500052",grade,REF,route).size()==5,"actual each ordinary rank source return branch "+str(grade))
		var cues=[];var cv=func(id,ph,code):cues.append([id,ph,code])
		fx.action_cue.connect(cv);var before=[fx.issued_fx,fx.issued_sounds]
		fx.play_phase("500052","back",a,b,grade)
		ck(cues.size()==1 and cues[0][1]=="back" and fx.issued_fx==before[0] and fx.issued_sounds==before[1] and fx._queue.is_empty(),"one original return cue, cloud child originals all absent")
		ck(fx.material_notice("500052",grade).contains("0/5子组"),"actual composition shortage not hidden")
		fx.action_cue.disconnect(cv);fx.retire_turn_fx()
	ck(fx.effect_lists.phase_leaves("500050",1,REF,fx.describe("500050",1)).is_empty(),"raw non-admitted skill not automatically played")
	ck(fx.effect_lists.phase_leaves("500052",89,REF,fx.describe("500052",1)).is_empty(),"wrong rank not borrowing lower source")
	discard(fx)
	# Fixture has a deliberately authored delayed child and a DDS-only child.
	fx=make(fixture_root,fixture_cache);var verified=fx.effect_lists.plans.get("backtrack",[])
	ck(verified==[{"group":"fixture_first","delay_ms":0},{"group":"fixture_late","delay_ms":400},{"group":"fixture_dds_only","delay_ms":500}],"controlled actual parser and Python-to-Godot cache state")
	ck(fx.effect_lists.check_child("fixture_first",fx.groups).get("ok",false) and fx.effect_lists.check_child("fixture_late",fx.groups).get("ok",false),"source files and prepared original-format atlas hashes all agree: "+str(fx.effect_lists.proof_results))
	ck(fx.groups.get("fixture_dds_only",{}).get("status")=="source_texture_only_no_c3" and not fx.effect_lists.check_child("fixture_dds_only",fx.groups).get("ok",false),"DDS-only cannot become a dynamic group")
	var cues=[];var cb=func(id,ph,code):cues.append([id,ph,code])
	fx.action_cue.connect(cb);var old=[fx.issued_fx,fx.issued_sounds]
	fx.play_phase("500052","back",a,b,12)
	ck(fx.issued_fx==old[0]+1 and fx.issued_sounds==old[1] and fx.active.size()==1 and fx.active[0].source_group=="fixture_first" and fx.active[0].pos==a and fx.active[0].anchor_kind=="caster","first source child only at actual caster phase anchor")
	ck(fx._queue.size()==1 and fx._queue[0].child_ref.name=="fixture_late" and is_equal_approx(float(fx._queue[0].time),.4),"delayed original child scheduled, missing DDS-only not queued")
	ck(fx.presentation_timings().has_media and fx.presentation_timings().span>=.4,"gate respects actual usable delayed child")
	fx.scale_pending_presentation(.5);fx._process(.19)
	ck(fx.issued_fx==old[0]+1,"scaled delayed child not early")
	fx._process(.02)
	ck(fx.issued_fx==old[0]+2 and fx.active.any(func(v):return v.source_group=="fixture_late" and v.pos==a) and cues.size()==1 and fx.issued_sounds==old[1],"delayed child one actual root anchor, no new cue or sound")
	fx.retire_turn_fx();fx.play_phase("500052","back",a,b,1);var once=fx.issued_fx;fx.retire_seat("hero1",a,feet);fx._process(1.)
	ck(fx._queue.is_empty() and fx.active.is_empty() and fx.issued_fx==once,"retired original caster removes delayed/visible children")
	fx.retire_turn_fx();fx.play_phase("500052","back",a,b,1);once=fx.issued_fx;fx.retire_turn_fx();fx._process(1.)
	ck(fx.issued_fx==once and fx._queue.is_empty(),"next turn does not leak composite child")
	fx.action_cue.disconnect(cb);discard(fx)
	var c3=fixture_root.path_join("c3/effect/scene/mine/fixture_first/1.c3")
	var old_source=FileAccess.get_file_as_bytes(c3);var altered=old_source.duplicate();altered.append(0);write(c3,altered)
	fx=make(fixture_root,fixture_cache)
	ck(not fx.effect_lists.check_child("fixture_first",fx.groups).get("ok",false) and fx.effect_lists.check_child("fixture_late",fx.groups).get("ok",false),"changed actual fixture source blocks only changed group")
	discard(fx);write(c3,old_source)
	fx=make(fixture_root,fixture_cache);var atlas_path=fixture_cache.path_join(fx.groups.fixture_first.src);var atlas=FileAccess.get_file_as_bytes(atlas_path)
	discard(fx);var corrupted=atlas.duplicate();corrupted.append(0);write(atlas_path,corrupted)
	fx=make(fixture_root,fixture_cache);ck(not fx.effect_lists.check_child("fixture_first",fx.groups).get("ok",false),"changed prepared pixel hash fails closed");discard(fx);write(atlas_path,atlas)
	var list_path=fixture_root.path_join("ini/3deffectlist.ini");var raw=FileAccess.get_file_as_bytes(list_path)
	write(list_path,"[backtrack]\nAmount=1\nfixture_first 0\n".to_utf8_buffer())
	fx=make(fixture_root,fixture_cache);ck(fx.effect_lists.is_composite("backtrack") and fx.effect_lists.phase_leaves("500052",1,REF,fx.describe("500052",1)).is_empty(),"changed source list cannot use stale original parent/cache")
	var prev=fx.issued_fx;fx.play_phase("500052","back",a,b,1)
	ck(fx.issued_fx==prev and fx._queue.is_empty(),"changed source list stays silent");discard(fx);write(list_path,raw)
	print("COMPOSITE_EFFECT_SOURCE ",JSON.stringify({"checks":n,"errors":errors,"scope":"actual original 19 source definitions, actual absent cloud backtrack children, controlled authored C3/DDS playback/retirement; no real client composite pixels claimed"}))
	quit(0 if errors.is_empty() else 1)
