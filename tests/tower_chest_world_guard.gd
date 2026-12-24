extends SceneTree
## Actual World navigation and genuine panel/F dispatch on an explicitly
## authored checker map; source-only true input and only reject-only writer.
const S=preload("res://quests/tower_entry/source.gd")
const K=preload("res://quests/tower_entry/contract.gd")
const W=preload("res://world/kx_world.gd")
const Native=preload("res://world/native_gate.gd")
const Owner=preload("res://game/local_rest.gd")
const Compare=preload("res://quests/bamboo_trial/trial.gd")
class FixtureSource:
	extends "res://quests/tower_entry/source.gd"
	func receipt_stamp()->String:return "a".repeat(64)
	func fresh()->bool:return source_ok and FileAccess.get_sha256(root.path_join("map/map/dragon.dmap"))==maps["2060"].digest
	func terrain(id:String)->Dictionary:
		if id!="2060" or not fresh():return {"ok":false,"message":"author fixture only"}
		var gate=Native.new()
		# Actual authored raw floor decoder, specifically NOT original PUL.
		return gate.terrain(root,extra,"dragon",Vector2i(S.CHEST.cell[0],S.CHEST.cell[1]))
class UIApp extends Node:
	var screen="world";var training=false;var block_save=false
	var world_view;var profile={};var source="";var supplement="";var notice=""
	func tell(msg:String):notice=msg
class UIJournal extends Node:
	var world;var skin=preload("res://app/quest_journal_skin.gd").new();var model=preload("res://app/quest_journal_model.gd").new()
	var story_level_step=100;var page=Control.new();var overview=Control.new()
	var cultivation_story;var cultivation_followup;var npc_dispatch;var multi_hunt;var local_routes
	var _track_hunt=false;var _track_story=false;var story_routing=false;var depot_writer:Callable
	func _ready():add_child(page);add_child(overview)
var passed=0;var errors=[];var writer_calls=0;var fired=0
var w
func ck(ok:bool,msg:String)->bool:
	if ok:passed+=1
	else:errors.append(msg);push_error(msg)
	return ok
func refuse(_c:Dictionary)->Dictionary:
	writer_calls+=1;return {"ok":false}
func finish():
	print("TOWER_CHEST_WORLD_GUARD ",JSON.stringify({"checks":passed,"failed":errors,"authored_checker":true,"actual_world_walk_and_panel_f":true,"real_player_writes":0,"reject_only_writer_calls":writer_calls,"f_events":fired}))
	if is_instance_valid(w):w.free()
	quit(0 if errors.is_empty() else 1)
func _initialize():call_deferred("run")
func run():
	var a={}
	for arg in OS.get_cmdline_user_args():
		if arg.contains("="):a[arg.get_slice("=",0)]=arg.substr(arg.find("=")+1)
	var home=str(a.get("--fixture-root",""));var local=ProjectSettings.globalize_path("user://")
	if not home.begins_with("/tmp/kx-tower-chest-proof-") or not local.begins_with(home+"/") or FileAccess.file_exists(K.LOCAL):quit(2);return
	var root_path=str(a.get("--asset-root",""));var profile_path=str(a.get("--profile",""));var old_sha=FileAccess.get_sha256(profile_path)
	var raw=JSON.parse_string(FileAccess.get_file_as_string(profile_path))
	if not raw is Dictionary or not raw.get("profile") is Dictionary:quit(2);return
	var original:Dictionary=raw.profile;var actual=S.new()
	if not ck(actual.prepare(root_path) and not actual.maps["2060"].file_exists,"actual original flag/task source; true DMAP absent"):finish();return
	var f=FileAccess.open(K.LOCAL,FileAccess.WRITE);f.store_string('{"local_link_enabled":true}');f.close()
	var t=FixtureSource.new();t.source_ok=true;t.root=home.path_join("authored-source");t.quests=actual.quests.duplicate(true);t.maps=actual.maps.duplicate(true)
	for id in ["2050","2060"]:t.maps[id].file_exists=true;t.maps[id].actual_refs=int(t.maps[id].refs)
	t.maps["2060"].digest=FileAccess.get_sha256(t.root.path_join("map/map/dragon.dmap"))
	if not ck(t.terrain("2060").ok,"authored checker terrain really decoded through current engine"):finish();return
	var p=original.duplicate(true)
	# Prior receipt is a DETACHED authored test setup, never actual earned
	# 6175/6182 nor sourced from the real profile. The real input is read only.
	p[K.KEY]={"v":1,"owner":Owner.owner(p),"uid":"b".repeat(64),"stamp":t.receipt_stamp(),"phase":3,"bag":{},"paid":{"6175":{"id":"6175","original_xp":12400,"original_gold":10000,"xp_divisor":100,"silver_divisor":100,"xp":124,"silver":100,"token":""}}}
	var app=UIApp.new();app.profile=p;app.source=t.root;root.add_child(app)
	w=W.new();w.size=Vector2(900,600);w.set_avatar_enabled(false);root.add_child(w);w.set_travel_gate(func(_id):return true);w.set_auxiliary_move_guard(func(_key):return "")
	app.world_view=w
	if not ck(w.setup(t.root,"dragon") and w.restore_state({"map":"dragon","cell":[120,133],"logical_arrival":"2060","leader":0,"zoom":1.1}),"authored actual world loaded into correct explicit logical domain"):finish();return
	w.resume_world()
	var j=UIJournal.new();j.world=w;j.skin.root=t.root;j.depot_writer=refuse;w.add_child(j)
	var pane=preload("res://quests/tower_entry/panel.gd").new();j.add_child(pane);pane.setup(j,app);pane.rules.set_source(t,100)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED;root.size=Vector2i(900,570)
	w.source_quest_requested.connect(func(dom,npc,point):fired+=1;pane.from_here(dom,npc,point))
	ck(not w.navigate_source_quest("2060","1782",Vector2i(113,130)),"actual engine generic endpoint navigation cannot address raw objective-only chest")
	pane.open();await process_frame;await process_frame
	var before=p.duplicate(true)
	if not ck(pane.win.visible and pane.rules.status(p).phase==3 and not pane.nav.disabled and pane.act.disabled,"real panel open chest task, cannot click before actual F"):finish();return
	pane.act.pressed.emit();ck(writer_calls==0 and Compare.same_data(p,before),"panel action without F cannot write")
	pane.nav.pressed.emit()
	for i in 6000:
		if w.state().steps_left==0:break
		w._process(.09)
	ck(w.state().cell==[113,130] and w.state().poi_npc_id=="1782" and pane.pending_at(),"actual authored World path reaches exact raw 2060/1782 objective and panel pending")
	ck(w.request_source_quest() and fired==1,"actual engine F emits original chest identity before generic interaction")
	await process_frame
	if ck(pane.win.visible and not pane.act.disabled and pane.rules.contact_proof.get("phase")==3,"real actual panel opens and chest click enabled after F"):
		pane.act.pressed.emit();await process_frame
		ck(writer_calls==1 and Compare.same_data(p,before) and pane.rules.state(p).bag.is_empty(),"actual reject-only writer preserves prior candidate, no authored free token")
	ck(FileAccess.get_sha256(profile_path)==old_sha and not original.has(K.KEY),"true original archived slot unmodified; fixture-only route/receipt")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(K.LOCAL));finish()
