extends SceneTree
## Explicit authored toy fixture. Not an original six-native media witness.
const Native=preload("res://units/native_starter_models.gd")
const Arena=preload("res://app/arena.gd")
const Pool=preload("res://game/native_roster_discovery.gd")
const Role=preload("res://game/role_creation.gd")
const Browser=preload("res://app/native_roster_browser.gd")
const Stroll=preload("res://world/pet_stroll.gd")
class ToyWorld extends RefCounted:
	var _root=""
var errors=[];var passed=0
func ck(b:bool,msg:String):
	if b:passed+=1
	else:errors.append(msg)
func _initialize():run.call_deferred()
func finish():
	print("NATIVE_STARTER_AUTHORED_FIXTURE "+JSON.stringify({"fixture_not_original":true,"passed":passed,"errors":errors}))
	quit(0 if errors.is_empty() else 1)
func run():
	var a=OS.get_cmdline_user_args()
	if a.size()!=1 or not FileAccess.file_exists(a[0].path_join("AUTHORED_FIXTURE_NOT_CLIENT.txt")):quit(2);return
	var rootpath=a[0]
	var q=Native.verify_native(rootpath,"537")
	ck(q.ok,"authored positive exact native route "+str(q.get("message","")))
	if not q.ok:finish();return
	ck(q.body_slot==8 and q.bones==69 and q.nodes.size()==9 and q.actions.size()==6 and not q.actions.has("cast") and q.optional_missing==["c3/monster/537/520.c3"],"last body slot and optional missing 520")
	ck(q.source_signatures.size()==11 and Native.source_current(rootpath,q.source_signatures),"all exact source/table SHA linked")
	var candidate=Role.native_body_candidate(rootpath,"537")
	ck(candidate.exists and candidate.body=="c3/monster/537/537000000.c3" and Browser.default_stem("537")=="537000000" and Browser.default_stem("480")=="1","authored creation gate and verified roster default")
	var pool=Pool.new()
	ck(pool.begin(rootpath,false).ok,"authored source discovery")
	for i in 100:
		pool.step(5)
		if pool.phase=="ready":break
	ck(pool.enqueue("537"),"authored native body check queue")
	for i in 100:
		pool.step(5)
		if pool.phase=="ready":break
	ck(pool.rows.has("402700") and pool.source_current("537") and pool.local_groups["537"].actions.size()==6,"authored ordinary local roster requires exact six not absent 520")
	var browser=Browser.new();browser.source_path=rootpath;browser.body_files=OptionButton.new()
	browser._body_options(pool.local_groups["537"])
	ck(browser.body_files.item_count==1 and browser.body_files.get_item_metadata(browser.body_files.selected)=="537000000" and browser.body_stem=="537000000","actual authored browser options selected exact native first body")
	browser.body_files.free();browser.free()
	var stroll=Stroll.new();var w=ToyWorld.new();w._root=rootpath;stroll.w=w;stroll.looks={"402700":"537"}
	var path_info=stroll._paths({"type_id":"402700"})
	ck(path_info.why=="" and path_info.get("native",false) and path_info.paths.body.ends_with("/537000000.c3") and path_info.paths.size()==8,"actual stroll menu uses fully matched native eight original-path candidates")
	stroll.menu.free();stroll.free()
	var stage=Arena.new();root.add_child(stage);stage.set_process(false);stage._appearance_root=rootpath
	stage._bind_avatar({"id":"pet1","side":"ally","source_type":"402700","source_appearance":"monster_537","starter_portrait_look":"537"})
	var av=stage.actors.pet1;av.set_process(false)
	ck(stage.loaded.pet1 and av.info().parts[0].path=="c3/monster/537/537000000","authored native normal Arena used correct stem")
	ck(av.has_source_action(401) and av.play_source_action(401) and av.info().path=="c3/monster/537/401.c3" and not av.has_source_action(520),"authored native real code and no fabricated optional")
	var before=av.action;var serial=stage.clips.pet1;stage._action("pet1","cast",false)
	ck(av.action==before and stage.clips.pet1==serial,"unknown native cast cannot substitute generic attack or optional clip")
	stage.free()
	var body=Native.load_native(rootpath,"537").base
	ck(not Native.inspect_action(body,rootpath.path_join("authored-wrong-order.c3")).ok,"authored body at wrong original slot rejected")
	var hit=rootpath.path_join("c3/monster/537/320.c3")
	ck(DirAccess.remove_absolute(hit)==OK,"authored test resource removed")
	ck(not Native.source_current(rootpath,q.source_signatures) and not pool.source_current("537"),"changed mandatory source invalidates previously checked signatures")
	var rejected=Native.verify_native(rootpath,"537")
	ck(not rejected.ok and "c3/monster/537/320.c3" in rejected.missing,"missing mandatory 320 prevents native battle")
	finish()
