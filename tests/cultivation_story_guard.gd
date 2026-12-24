extends SceneTree
## Real previous player slots are READ ONLY. Positive actions and all
## transaction receipts below occur on two authored checker landscapes
## and save only to an IN-MEMORY writer; no actual player progression.
const S=preload("res://quests/cultivation_story/source.gd")
const C=preload("res://quests/cultivation_story/contract.gd")
const W=preload("res://world/kx_world.gd")
const Compare=preload("res://quests/bamboo_trial/trial.gd")
var passed=0
var errors=[]
var current={}
var task
var w
var allow=false
var quest_writes=0
var map_writes=0
var latest_profile={}
var latest_world={}
var contact_ok=false
class UIApp extends Node:
	var screen="world"
	var training=false
	var block_save=false
	var source=""
	var supplement=""
	var profile={}
	var world_view
	var notice=""
	func tell(t:String):notice=t
class UIJournal extends Node:
	var world
	var story_level_step=100
	var skin=preload("res://app/quest_journal_skin.gd").new()
	var model=preload("res://app/quest_journal_model.gd").new()
	var page=Control.new()
	var overview=Control.new()
	var npc_dispatch
	var multi_hunt
	var local_routes
	var _track_hunt=false
	var _track_story=false
	var story_routing=false
	var depot_writer:Callable
	func _ready():add_child(page);add_child(overview)
func ck(ok:bool,why:String)->bool:
	passed+=1
	if not ok:errors.append(why);printerr("CULTIVATION_STORY_FAIL ",why)
	return ok
func finish():
	print("CULTIVATION_STORY_GUARD ",JSON.stringify({"checks":passed,"errors":errors,"authored_fixture":true,"durable_player_writes":0,"in_memory_quest_writer_calls":quest_writes,"in_memory_map_writer_calls":map_writes,"receipt":latest_profile.get(C.KEY,{})}))
	if is_instance_valid(w):w.free()
	quit(0 if errors.is_empty() else 1)
func _initialize():call_deferred("run")
func wr(p:Dictionary)->Dictionary:
	quest_writes+=1
	if allow:latest_profile=p.duplicate(true)
	return {"ok":allow}
func mw(d:Dictionary)->Dictionary:
	map_writes+=1
	if allow:latest_world=d.duplicate(true)
	return {"ok":allow}
func opts(p:Dictionary):
	var f=FileAccess.open(S.LOCAL,FileAccess.WRITE);f.store_string(JSON.stringify(p));f.close()
func steps()->bool:
	for i in range(6000):
		if w.state().steps_left==0:break
		w._process(.09)
	return w.state().steps_left==0
func f_route()->bool:
	contact_ok=false
	var q=task.status(current)
	if not q.get("ok",false) or not task.route(current,w) or not steps() or not task.here(w,q.target):return false
	w.request_source_quest()
	return contact_ok
func route_station()->bool:
	return task.travel_walk(current,w) and steps() and task.travel_info(current,w).get("mode","")=="cross"
func panel_check(source,prior:Dictionary):
	# Actual game panel controls on authored terrain with fake host ONLY,
	# and reject-only in-memory saver. No full actual game/player write.
	var app=UIApp.new();app.source=source.root;app.world_view=w;app.profile=prior.duplicate(true);root.add_child(app)
	var journal=UIJournal.new();journal.world=w;journal.skin.root=source.root;journal.depot_writer=wr;root.add_child(journal)
	var pane=preload("res://quests/cultivation_story/panel.gd").new();journal.add_child(pane);pane.setup(journal,app);pane.rules.set_source(source,100)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED;root.size=Vector2i(900,570)
	pane.open();await process_frame;await process_frame
	var calls=quest_writes;var maps=map_writes;var before=app.profile.duplicate(true)
	ck(pane.win.visible and not pane.nav.disabled and pane.act.disabled and pane.reward.text.contains("110011") and pane.reward.text.contains("1000") and pane.win.size.x<=900 and pane.win.size.y<=570,"AUTHORED fixture actual historical-task panel shows source four item reward IDs and original/local numbers, accessible compact controls")
	pane.apply()
	ck(quest_writes==calls and Compare.same_data(before,app.profile),"actual panel list/open/direct action without F never sends saver")
	w.source_quest_requested.connect(func(dom,npc,pt):pane.from_here(dom,npc,pt))
	pane.nav.pressed.emit();steps();w.request_source_quest();await process_frame
	if ck(pane.win.visible and not pane.act.disabled and pane.rules.contact_proof.get("phase",-1)==0,"AUTHORED actual panel route then original engine F makes explicit action available"):
		allow=false;pane.act.pressed.emit();await process_frame
		ck(quest_writes==calls+1 and Compare.same_data(before,app.profile),"actual panel final reject-only saver keeps prior data")
	pane.cancel();w.source_quest_requested.disconnect(w.source_quest_requested.get_connections()[-1].callable)
	ck(map_writes==maps,"UI browsing/F attempt created no auxiliary transfer")
	journal.free();app.free()
func run():
	var a={}
	for arg in OS.get_cmdline_user_args():a[arg.get_slice("=",0)]=arg.get_slice("=",1)
	var home=OS.get_environment("HOME")
	if not home.get_file().begins_with("kx-culti-proof-") or not a.has("--real") or not a.has("--fixture") or not a.has("--old") or not a.has("--low") or not a.has("--loaded"):quit(2);return
	var old_hash=FileAccess.get_sha256(a["--old"]);var low_hash=FileAccess.get_sha256(a["--low"]);var loaded_hash=FileAccess.get_sha256(a["--loaded"])
	var prior=JSON.parse_string(FileAccess.get_file_as_string(a["--old"])).profile
	var low=JSON.parse_string(FileAccess.get_file_as_string(a["--low"])).profile
	var loaded=JSON.parse_string(FileAccess.get_file_as_string(a["--loaded"])).profile
	var actual=S.new()
	if not ck(not actual.prepare(a["--real"]) and actual.source_ok and not actual.terrain_ok and not actual.route_ok and actual.facts.size()==2 and actual.gear_rows.size()==4 and actual.bottle.size()==2,"ACTUAL source two original quests/four graded items/two bottles and neither real DMap; no false runtime route"):print(actual.review());finish();return
	ck(actual.route_mode=="local" and not actual.native.proof.proof("1000-5").ok and not actual.native.proof.proof("2000-2").ok,"actual client directional indices NOT reciprocal; no modified native gate")
	var disabled=S.new()
	if not ck(not disabled.prepare(a["--fixture"]) and disabled.terrain_ok and not disabled.route_ok and not disabled.policy.local_link_enabled,"AUTHORED fixture both floors, default fallback route still off"):print(disabled.review());finish();return
	opts({"local_link_enabled":true})
	var source=S.new()
	if not ck(source.prepare(a["--fixture"]) and source.fresh() and source.route_ok and source.route_mode=="local" and source.stations.size()==2,"AUTHORED fixture actual engine source/grid/tile/local station admission under explicit opt-in"):print(source.review());finish();return
	task=C.new();task.set_source(source,100)
	current=prior.duplicate(true)
	if not ck(prior.level==147 and prior.wins==34 and not prior.has(C.KEY) and task.status(current).ok and task.status(current).phase==0 and task.status(low).blocked.contains("15"),"actual prior formal 147 and 13 player slots, no old progress or altered level"):finish();return
	w=W.new();w.size=Vector2(900,600);w.set_avatar_enabled(false);root.add_child(w);w.set_travel_gate(func(_id):return true);w.set_travel_persist(mw);w.set_auxiliary_move_guard(func(_key):return "")
	var center=source.checks[S.C].start
	if not ck(w.setup(a["--fixture"],S.PHYSICAL[S.C]) and w.restore_state({"map":S.PHYSICAL[S.C],"cell":[center.x,center.y],"logical_arrival":"9000","leader":0,"zoom":1.1}),"AUTHORED city engine fixture with deliberately wrong same-skin domain"):finish();return
	w.resume_world()
	ck(not task.route(current,w) and not task.travel_info(current,w).ok and not task.confirm(current,w,wr).ok and quest_writes==0 and map_writes==0,"wrong original 9000 domain cannot receive, transfer, or award")
	if not ck(w.restore_state({"map":S.PHYSICAL[S.C],"cell":[center.x,center.y],"logical_arrival":S.C,"leader":0,"zoom":1.1}),"AUTHORED test explicit city domain; not a native arrival or actual award"):finish();return
	w.source_quest_requested.connect(func(dom:String,id:String,pos:Vector2i):contact_ok=task.contact(current,w,dom,id,pos))
	ck(not task.confirm(current,w,wr).ok and not task.travel_quote(current,w).ok and quest_writes==0 and map_writes==0,"no remote first quest, no direct teleport")
	if not ck(f_route(),"AUTHORED original source NPC walking and actual F event at city"):
		print(w.state(),task.status(current));finish();return
	var start=current.duplicate(true)
	ck(not task.confirm(current,w,wr).ok and quest_writes==1 and Compare.same_data(current,start),"actual caller write failure before acceptance preserves old profile")
	allow=true
	if not ck(task.confirm(current,w,wr).ok and quest_writes==2 and task.status(current).phase==1 and current.gold==prior.gold and current.inventory==prior.inventory,"original acceptance candidate saves only receipt, no reward or item"):
		print(task.status(current));finish();return
	ck(not task.confirm(current,w,wr).ok and not task.use_bottle(current,w,wr).ok,"cannot duplicate acceptance, deliver or use future bottle at wrong point")
	if not ck(route_station(),"AUTHORED real engine walks to local safe station; not an original R portal"):print(task.travel_info(current,w));finish();return
	ck(not task.travel_info(loaded,w).ok and not task.travel_quote(loaded,w).ok,"actual original prior 15k cart rejected even on correct station")
	var original_world=w.save_state()
	var sealed=current.duplicate(true);sealed["local_rebirth_v1"]={"active":{"sealed":true}}
	ck(not task.status(sealed).ok and not task.travel_info(sealed,w).ok and not task.travel_quote(sealed,w).ok,"active or unverifiable recovery archive cannot receive task nor locally cross even at valid station")
	var offer=task.travel_quote(current,w)
	if not ck(offer.ok and offer.from==S.C and offer.to==S.B,"local confirmed city→mountain quote exact domains"):finish();return
	var changed=current.duplicate(true);changed.gold+=1
	ck(not task.travel_confirm(changed,w) and map_writes==0,"changed profile cannot submit quoted crossing")
	allow=false;task.travel_quote(current,w)
	ck(not task.travel_confirm(current,w) and map_writes==1 and Compare.same_data(original_world,w.save_state()),"rejected actual fixture map writer leaves original foot/domain")
	allow=true;task.travel_quote(current,w)
	if not ck(task.travel_confirm(current,w) and map_writes==2 and K_domain()==S.B and latest_world.logical_arrival==S.B and task.status(current).phase==1 and current.gold==prior.gold,"AUTHORED map engine exact non-R route, no quest reward from crossing"):finish();return
	# Deliberately model duplicate item candidate in temporary in-memory test.
	var conflict=current.duplicate(true);conflict.inventory["110011"]=1
	ck(task.status(conflict).blocked.contains("110011") and task.status(conflict).phase==1 and not task.reward_quote(conflict,"6131").ok,"conflicting original naked equipment blocks whole first award, no consumption or stage advancement")
	if not ck(f_route(),"AUTHORED actual source sage F at destination for first task delivery"):print(w.state(),task.status(current));finish();return
	var pre=current.duplicate(true)
	allow=false
	ck(not task.confirm(current,w,wr).ok and Compare.same_data(pre,current),"whole first reward on rejected writer leaves both equipment, level/XP/silver unchanged")
	allow=true
	if not ck(task.confirm(current,w,wr).ok and task.status(current).phase==2 and int(current.gold)==int(prior.gold)+30 and current.inventory.get("110011",0)==1 and current.inventory.get("111011",0)==1 and current.wins==prior.wins,"first actual source-derived candidate awards both real raw-ID accessories, exact local silver and receipt once"):finish();return
	ck(not task.confirm(current,w,wr).ok and task.state(current).bag.is_empty(),"first award cannot duplicate; next bottle not automatically granted")
	if not ck(f_route() and task.confirm(current,w,wr).ok and task.status(current).phase==3 and task.state(current).bag.get(S.EMPTY)==1 and not current.inventory.has(S.EMPTY),"separate original sage F receives exactly one task bag empty bottle"):
		print(task.status(current));finish();return
	ck(not task.use_bottle(current,w,wr).ok,"empty bottle cannot use at NPC")
	if not ck(task.route(current,w) and steps() and task.here(w,S.SPRING),"AUTHORED real engine walks to exact original spring coordinate; no source spoof"):finish();return
	allow=false;pre=current.duplicate(true)
	ck(not task.use_bottle(current,w,wr).ok and Compare.same_data(current,pre),"failed save at spring leaves empty bottle and no filled duplicate")
	allow=true
	if not ck(task.use_bottle(current,w,wr).ok and task.state(current).bag.get(S.FILLED)==1 and task.status(current).phase==4 and not current.inventory.has(S.FILLED) and not task.use_bottle(current,w,wr).ok,"sole empty→full task bag at exact original goal, repeat use rejected"):finish();return
	if not ck(f_route(),"AUTHORED engine actual return to original sage F"):print(task.status(current));finish();return
	var c2=current.duplicate(true);c2.inventory["121011"]=1
	ck(task.status(c2).blocked.contains("121011") and task.state(c2).bag.get(S.FILLED)==1,"second reward conflict preserves exact full bottle and original pending stage")
	allow=false;pre=current.duplicate(true)
	ck(not task.confirm(current,w,wr).ok and Compare.same_data(pre,current),"second whole atomic reward and bottle preserved if save fails")
	allow=true
	if not ck(task.confirm(current,w,wr).ok and task.status(current).done and current.inventory.get("120011",0)==1 and current.inventory.get("121011",0)==1 and int(current.gold)==int(prior.gold)+60 and task.state(current).bag.is_empty() and current.wins==prior.wins,"second original reward exact real IDs and local silver, filled bottle consumed only in successful candidate"):finish();return
	ck(not task.confirm(current,w,wr).ok and not task.use_bottle(current,w,wr).ok,"both source tasks can never reward a third time")
	var cold=JSON.parse_string(JSON.stringify(current))
	var paid=task.state(cold)
	var receipts=[]
	for id in paid.paid:
		for x in paid.paid[id].issued:receipts.append(x.uid)
	ck(paid.phase==5 and paid.paid["6131"].xp==10 and paid.paid["6132"].xp==50 and receipts.size()==4 and receipts[0]!=receipts[1] and receipts[2]!=receipts[3] and receipts[0]!=receipts[2],"candidate cold JSON exact earned XP and four independent source award UIDs")
	var tamper=cold.duplicate(true);tamper[C.KEY].paid["6131"].issued[0].uid="0".repeat(64)
	ck(task.paid_predecessor(cold,"6131") and task.paid_predecessor(cold,"6132") and not task.paid_predecessor(tamper,"6132") and not task.paid_predecessor(prior,"6131") and not task.paid_predecessor(cold,"6133"),"public read-only predecessor authority accepts only both source-bound actually paid fixture receipts, never a visible map or invalid history")
	ck(task.state(tamper).is_empty(),"tampered original award receipt cannot establish paid predecessor")
	var all_before=current.duplicate(true)
	if not ck(route_station() and task.travel_quote(current,w).ok and task.travel_confirm(current,w) and K_domain()==S.C and Compare.same_data(all_before,current),"AUTHORED true reverse confirmed travel preserves actual quest receipts and inventory; no new reward"):finish();return
	await panel_check(source,prior)
	opts({"local_link_enabled":false})
	ck(not source.fresh() and not task.travel_quote(current,w).ok,"changed local route policy invalidates any prior route evidence")
	ck(FileAccess.get_sha256(a["--old"])==old_hash and FileAccess.get_sha256(a["--low"])==low_hash and FileAccess.get_sha256(a["--loaded"])==loaded_hash,"all actual prior player files remain byte-identical; no original maps or slots written")
	finish()
func K_domain()->String:return C.logical(w.state())
