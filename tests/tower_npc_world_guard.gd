extends SceneTree
## Actual engine world and real panel controls on an explicitly authored
## two-floor checker client; original source data and archive are read-only.
## Both writers are IN-MEMORY fixture, no actual slot or true original floor.
const S=preload("res://quests/tower_entry/source.gd")
const K=preload("res://quests/tower_entry/contract.gd")
const Send=preload("res://quests/tower_entry/npc_transfer.gd")
const W=preload("res://world/kx_world.gd")
const Owner=preload("res://game/local_rest.gd")
const Native=preload("res://world/native_gate.gd")
const Compare=preload("res://quests/bamboo_trial/trial.gd")
class FixtureSource:
	extends "res://quests/tower_entry/source.gd"
	func receipt_stamp()->String:return "d".repeat(64)
	func fresh()->bool:
		if not source_ok:return false
		for id in ["2060","10080"]:
			if FileAccess.get_sha256(root.path_join("map/map/"+maps[id].physical+".dmap"))!=maps[id].digest:return false
		return true
	func terrain(id:String)->Dictionary:
		if id not in ["2060","10080"] or not fresh():return {"ok":false,"message":"author fixture only"}
		var gate=Native.new()
		return gate.terrain(root,extra,maps[id].physical,Vector2i(116,129) if id=="2060" else Vector2i(36,37))
class UIApp extends Node:
	var screen="world";var training=false;var block_save=false
	var world_view;var profile={};var source="";var supplement=""
	var SLOT="AUTHOR_ONLY_IN_MEMORY";var notice=""
	var allow_send=false;var attempts=0;var validated=0;var accepted=0;var resends=0
	var last_destination={}
	func tell(msg:String):notice=msg
	func _persist_validated_quest_landing(candidate:Dictionary,dest:Dictionary,w,expected:Dictionary,origin:String,slot:String,key:String,validator:Callable)->Dictionary:
		attempts+=1
		if w!=world_view or not is_same(profile,expected) or origin!=source or slot!=SLOT or key!=K.KEY or not validator.is_valid():return {"ok":false}
		var v=w.state();v.loaded_dmap_sha256=w._loaded_dmap
		var a=profile.duplicate(true);var b=candidate.duplicate(true);a.erase(key);b.erase(key)
		if not Compare.same_data(a,b) or not validator.call(profile.duplicate(true),candidate.duplicate(true),dest.duplicate(true),v.duplicate(true)):return {"ok":false}
		validated+=1
		if not allow_send:return {"ok":false}
		profile.assign(candidate);last_destination=dest.duplicate(true);accepted+=1
		return {"ok":true}
	func landing_only(d:Dictionary)->Dictionary:
		resends+=1;last_destination=d.duplicate(true);return {"ok":true}
class UIJournal extends Node:
	var world;var skin=preload("res://app/quest_journal_skin.gd").new();var model=preload("res://app/quest_journal_model.gd").new()
	var story_level_step=100;var page=Control.new();var overview=Control.new()
	var cultivation_story;var cultivation_followup;var npc_dispatch;var multi_hunt;var local_routes
	var _track_hunt=false;var _track_story=false;var story_routing=false;var depot_writer:Callable
	func _ready():add_child(page);add_child(overview)
var checks=0;var errors=[];var ordinary_writes=0;var fired=0
var w
func ck(ok:bool,msg:String)->bool:
	if ok:checks+=1
	else:errors.append(msg);push_error(msg)
	return ok
func save(_p:Dictionary)->Dictionary:ordinary_writes+=1;return {"ok":true}
func finish():
	print("TOWER_NPC_WORLD_GUARD ",JSON.stringify({"checks":checks,"failed":errors,"author_only_two_worlds":true,"real_player_writes":0,"actual_engine_original_flag_routes":true,"ordinary_candidate_writes":ordinary_writes,"f_events":fired}))
	if is_instance_valid(w):w.free()
	quit(0 if errors.is_empty() else 1)
func _initialize():call_deferred("run")
func step_route():
	for i in 6000:
		if w.state().steps_left==0:break
		w._process(.09)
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
	if not ck(actual.prepare(root_path) and not actual.maps["2060"].file_exists and not actual.maps["10080"].file_exists,"actual original source exists, both genuine DMAP absent"):finish();return
	var f=FileAccess.open(K.LOCAL,FileAccess.WRITE);f.store_string('{"local_link_enabled":true,"local_npc_send_enabled":true}');f.close()
	var t=FixtureSource.new();t.source_ok=true;t.root=home.path_join("authored-source");t.quests=actual.quests.duplicate(true);t.maps=actual.maps.duplicate(true);t.native=Native.new()
	if not ck(t.native.read_tables(t.root),"genuine original route tables copied, not authored route links"):finish();return
	for id in ["2050","2060","10080"]:t.maps[id].file_exists=true;t.maps[id].actual_refs=int(t.maps[id].refs)
	for id in ["2060","10080"]:t.maps[id].digest=FileAccess.get_sha256(t.root.path_join("map/map/"+t.maps[id].physical+".dmap"))
	if not ck(t.terrain("2060").ok and t.terrain("10080").ok,"two real author-only checker floors decode through world source reader"):finish();return
	var p=original.duplicate(true);var uid="b".repeat(64)
	var prior={"6175":{"id":"6175","original_xp":12400,"original_gold":10000,"xp_divisor":100,"silver_divisor":100,"xp":124,"silver":100,"token":""},"6182":{"id":"6182","original_xp":26740,"original_gold":10000,"xp_divisor":100,"silver_divisor":100,"xp":267,"silver":100,"token":K.token_uid(uid)}}
	p[K.KEY]={"v":1,"owner":Owner.owner(p),"uid":uid,"stamp":t.receipt_stamp(),"phase":5,"bag":{},"paid":prior.duplicate(true)}
	var app=UIApp.new();app.profile=p;app.source=t.root;root.add_child(app)
	w=W.new();w.size=Vector2(900,600);w.set_avatar_enabled(false);root.add_child(w);w.set_travel_gate(func(_id):return true);w.set_auxiliary_move_guard(func(_key):return "");w.set_travel_persist(app.landing_only)
	app.world_view=w
	if not ck(w.setup(t.root,"dragon") and w.restore_state({"map":"dragon","cell":[120,133],"logical_arrival":"2060","leader":0,"zoom":1.1}),"actual world loads authored lower map with explicit original logical ID"):finish();return
	w.resume_world()
	var j=UIJournal.new();j.world=w;j.skin.root=t.root;j.depot_writer=save;w.add_child(j)
	var pane=preload("res://quests/tower_entry/panel.gd").new();j.add_child(pane);pane.setup(j,app);pane.rules.set_source(t,100)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED;root.size=Vector2i(900,570)
	w.source_quest_requested.connect(func(dom,npc,pt):fired+=1;pane.from_here(dom,npc,pt))
	pane.open();await process_frame;await process_frame
	if not ck(pane.rules.status(p).phase==5 and pane.act.disabled and not pane.nav.disabled,"old paid phase5 remains readable, new stage requires actual F"):finish();return
	pane.nav.pressed.emit();step_route();w.request_source_quest();await process_frame
	if not ck(pane.win.visible and not pane.act.disabled,"actual authored walk/F at original lower NPC"):finish();return
	pane.act.pressed.emit();await process_frame
	if not ck(pane.rules.state(p).phase==6 and ordinary_writes==1 and int(p.gold)==int(original.gold),"new actual panel accept only, no reward"):finish();return
	pane.nav.pressed.emit();step_route();w.request_source_quest();await process_frame
	if not ck(pane.win.visible and not pane.act.disabled and pane.rules.contact_proof.get("phase")==6,"actual F for explicit NPC send at lower tower"):finish();return
	pane.act.pressed.emit();await process_frame
	if not ck(pane.quote.visible and pane.quote_kind=="npc","real confirmation dialog for local NPC send"):print(app.notice,pane.note);finish();return
	var before=p.duplicate(true);var old_world=w.state().duplicate(true)
	pane.quote.confirmed.emit();pane.quote.hide();await process_frame
	if not ck(app.attempts==1 and app.validated==1 and app.accepted==0 and Compare.same_data(p,before) and w.state().map==old_world.map and w.state().known_travel_domain=="2060","real validated fixture candidate, refused writer keeps lower world and old task"):print(app.notice,pane.note);finish();return
	app.allow_send=true
	pane.act.pressed.emit();await process_frame
	if not ck(pane.quote.visible and pane.quote_kind=="npc","re-quote same actual witness after writer refusal"):finish();return
	pane.quote.confirmed.emit();pane.quote.hide();await process_frame
	var d=pane.rules.state(p)
	if not ck(app.attempts==2 and app.validated==2 and app.accepted==1 and d.phase==7 and Send.valid(d,d.send) and w.state().map=="dragon-boss" and w.state().known_travel_domain=="10080" and w.state().cell==d.send.landing and w._loaded_dmap==d.send.target_sha and Compare.same_data(app.last_destination.cell,d.send.landing),"actual engine author-map install happens only after one in-memory task+world candidate save"):print(pane.note,w.state(),d);finish();return
	var marker=d.send.duplicate(true);ck(int(p.gold)==int(original.gold) and d.paid==prior,"send changes only task marker, no rewards or old receipts")
	# Controlled fixture sets *already returned to the lower tower* to
	# exercise re-contact/same-marker send; it is not a native map route.
	if not ck(w.restore_state({"map":"dragon","cell":[120,133],"logical_arrival":"2060","leader":0,"zoom":1.1}),"author fixture restores exact lower-domain setup to exercise re-send"):finish();return
	pane.refresh();pane.travel.pressed.emit();step_route();w.request_source_quest();await process_frame
	if not ck(pane.quote.visible and pane.quote_kind=="npc","actual authored lower F triggers separately confirmed re-send"):print(pane.note);finish();return
	pane.quote.confirmed.emit();pane.quote.hide();await process_frame
	if not ck(app.resends==1 and app.accepted==1 and Compare.same_data(pane.rules.state(p).send,marker) and w.state().known_travel_domain=="10080","actual author re-send preserves marker and spends no new candidate writes"):print(pane.note);finish();return
	pane.nav.pressed.emit();step_route();w.request_source_quest();await process_frame
	if not ck(pane.win.visible and not pane.act.disabled and w.state().poi_npc_id=="1783","actual authored top route/F reaches true original child marker"):print(pane.note,w.state());finish();return
	pane.act.pressed.emit();await process_frame;d=pane.rules.state(p)
	ck(d.phase==8 and d.paid.has("6184") and not d.paid.has("6185") and Compare.same_data(d.send,marker) and ordinary_writes==2 and p.gold==int(original.gold)+100,"actual author candidate 6184 award only after real world install + top F; no unknown trial")
	ck(d.paid["6175"]==prior["6175"] and d.paid["6182"]==prior["6182"],"previous old paid UIDs intact")
	ck(FileAccess.get_sha256(profile_path)==old_sha and not original.has(K.KEY),"true original archived slot unchanged")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(K.LOCAL));finish()
