extends SceneTree
## True original source and a true archived role are READ ONLY; positive
## atomic transaction tests below use explicitly synthetic world/contact
## fixtures, not an actual original world/route or actual save.
const S=preload("res://quests/tower_entry/source.gd")
const K=preload("res://quests/tower_entry/contract.gd")
const Send=preload("res://quests/tower_entry/npc_transfer.gd")
class FixtureSource:
	extends "res://quests/tower_entry/source.gd"
	func receipt_stamp()->String:return "f".repeat(64)
	func fresh()->bool:return source_ok
	func terrain(id:String)->Dictionary:return {"ok":id in ["2050","2060","10080"] and maps[id].file_exists,"fixture_geometry_not_native":true}
class FixtureWorld:
	extends Node2D
	var v={}
	var _loaded_dmap=""
	func state()->Dictionary:return v
	func _merchant_open()->bool:return false
	func is_reachable_cell(_cell)->bool:return true
	func can_talk_source_quest(_v)->bool:return true
	func _can_step(_a,_b)->bool:return true
	func set_at(source,n:Dictionary,domain:String):
		_loaded_dmap=source.maps[n.map].digest
		v={"map":source.maps[n.map].physical,"known_travel_domain":domain,"source":source.root,"supplement_root":source.extra,"external":true,"tour":false,"engaged":false,"jumping":false,"sword_flying":false,"steps_left":0,"tile_references":10,"tile_present":10,"poi_domain":n.map,"poi_npc_id":n.id,"poi_cell":n.cell.duplicate(),"cell":n.cell.duplicate()}
class Writer:
	extends RefCounted
	var allow=false
	var attempts=0
	var writes=0
	func save(_candidate:Dictionary)->Dictionary:
		attempts+=1
		if not allow:return {"ok":false}
		writes+=1;return {"ok":true}
var good=0;var bad=[]
func check(ok:bool,s:String):
	if ok:good+=1
	else:bad.append(s);push_error(s)
func at(k,p,w,s,n,dom:String)->bool:
	w.set_at(s,n,dom);return k.contact(p,w,n.map,n.id,Vector2i(n.cell[0],n.cell[1]))
func _initialize():call_deferred("_run")
func _run():
	var args={}
	for a in OS.get_cmdline_user_args():
		if a.contains("="):args[a.get_slice("=",0)]=a.substr(a.find("=")+1)
	var root=str(args.get("--asset-root",""));var file=str(args.get("--profile",""));var fixture_root=str(args.get("--fixture-root",""))
	var u=ProjectSettings.globalize_path("user://")
	if not fixture_root.begins_with("/tmp/") or not u.begins_with(fixture_root+"/") or FileAccess.file_exists(K.LOCAL):push_error("需要独立临时XDG_DATA_HOME（不进入真实用户参数）") ;quit(1);return
	var raw=FileAccess.get_file_as_string(file);var slot=JSON.parse_string(raw)
	if not slot is Dictionary or not slot.get("profile") is Dictionary:push_error("需要真实旧档只读输入");quit(1);return
	var original:Dictionary=slot.profile;var p=original.duplicate(true);var s=S.new()
	if not s.prepare(root):push_error(str(s.gaps));quit(1);return
	var actual=K.new();actual.set_source(s,100)
	check(not actual.config.local_link_enabled and not actual.config.local_npc_send_enabled and actual.config.admission_mode=="actual_5670","default explicit local crossing off")
	if not s.maps["2050"].file_exists or not s.maps["2060"].file_exists:
		check(actual.state(p).is_empty() and not actual.status(p).ok and not actual.paid_predecessor(p,"6182"),"missing true source maps block real live task")
	check(actual.logical({"map":"fengling","known_travel_domain":""})=="2050","unique physical domain can be identified, not prove current terrain")
	check(actual.logical({"map":"dragon","known_travel_domain":""})=="" and actual.logical({"map":"dragon","known_travel_domain":"6060"})=="" and actual.logical({"map":"dragon","known_travel_domain":"2060"})=="2060","shared dragon requires correct known domain")
	check(actual.logical({"map":"dragon-boss","known_travel_domain":""})=="" and actual.logical({"map":"dragon-boss","known_travel_domain":"2061"})=="" and actual.logical({"map":"dragon-boss","known_travel_domain":"10080"})=="10080","shared tower-top physical map requires exact 10080 (domain identity, not proof of terrain)")
	var f=FileAccess.open(K.LOCAL,FileAccess.WRITE);f.store_string('{"local_link_enabled":true}');f.close()
	var synthetic=FixtureSource.new();synthetic.root=s.root;synthetic.extra=s.extra;synthetic.source_ok=true;synthetic.quests=s.quests.duplicate(true);synthetic.maps=s.maps.duplicate(true)
	for id in ["2050","2060"]:synthetic.maps[id].file_exists=true;synthetic.maps[id].digest=("a" if id=="2050" else "b").repeat(64);synthetic.maps[id].actual_refs=int(synthetic.maps[id].refs)
	var k=K.new();k.set_source(synthetic,100)
	check(k.config.local_link_enabled and k.status(p).ok and k.status(p).phase==0,"explicit local config, independent current 45 qualifier in detached fixture")
	var low=p.duplicate(true);low.level=44
	check(not k.status(low).ok,"44 refuses")
	var w=FixtureWorld.new();get_root().add_child(w);var wr=Writer.new()
	w.set_at(synthetic,S.MONK,"")
	check(not k.confirm(p,w,wr.save).ok and wr.attempts==0,"no actual contact proof -> no writer")
	var first=at(k,p,w,synthetic,S.MONK,"")
	if not first:print("FIXTURE_ORIGIN_DIAGNOSTIC ",w.is_visible_in_tree()," ",k.normal(w)," ",k.here(w,S.MONK)," ",k.current(p)," ",k.status(p));quit(1);return
	check(first,"controlled unique origin correct F identity")
	check(not k.confirm(p,w,wr.save).ok and not p.has(K.KEY) and p==original and wr.writes==0,"controlled initial CAS refusal atomic")
	wr.allow=true
	check(k.confirm(p,w,wr.save).ok and k.state(p).phase==1 and wr.writes==1,"controlled accept => no reward")
	check(p.gold==original.gold and p.level==original.level and p.xp==original.xp and k.state(p).paid.is_empty(),"accept no premature award")
	check(not at(k,p,w,synthetic,S.CLOUD,"6060"),"controlled wrong logical instance F refuses")
	check(at(k,p,w,synthetic,S.CLOUD,"2060"),"controlled exact current destination F")
	check(k.confirm(p,w,wr.save).ok and k.state(p).phase==2 and k.state(p).paid.has("6175"),"controlled true contract 6175 award transaction")
	check(int(p.gold)==int(original.gold)+100 and k.state(p).paid["6175"].original_xp==12400 and k.state(p).paid["6175"].token=="","local 100 silver, exact source reward, no token or extra qualification")
	check(at(k,p,w,synthetic,S.CLOUD,"2060") and k.confirm(p,w,wr.save).ok and k.state(p).phase==3,"controlled independent accept 6182 only after paid 6175")
	w.set_at(synthetic,S.CHEST,"2060")
	check(not k.contact(p,w,"2060","1778",Vector2i(116,129)),"controlled wrong box contact refused")
	check(at(k,p,w,synthetic,S.CHEST,"2060"),"controlled actual original chest identity")
	var before=p.duplicate(true);wr.allow=false
	check(not k.confirm(p,w,wr.save).ok and p==before and k.state(p).bag.is_empty(),"controlled box receipt CAS refusal no token")
	wr.allow=true
	check(k.confirm(p,w,wr.save).ok and k.state(p).phase==4 and k.state(p).bag.id==S.TOKEN and k.state(p).bag.count==1,"controlled one unique token only")
	check(not k.confirm(p,w,wr.save).ok and k.state(p).get("bag",{}).get("count",0)==1 and wr.writes==4,"controlled no double box")
	var token=str(k.state(p).get("bag",{}).get("uid",""))
	if token=="":push_error("controlled missing sign after earlier check");quit(1);return
	check(at(k,p,w,synthetic,S.CLOUD,"2060") and k.confirm(p,w,wr.save).ok and k.state(p).phase==5 and k.state(p).bag.is_empty() and k.state(p).paid["6182"].token==token,"controlled return consumes exact sign once")
	check(int(p.gold)==int(original.gold)+200 and k.state(p).paid["6182"].original_xp==26740 and wr.writes==5,"controlled two actual transaction payouts, exact nominal source")
	var d=k.state(p).duplicate(true)
	check(d.paid.size()==2 and not d.paid.has("6184") and int(p.inventory.get(S.TOKEN,0))==0,"no generic sign/backing reward or future NPC/trial")
	check(not k.confirm(p,w,wr.save).ok and wr.writes==5,"no reward replay after phase5")
	var wrong=p.duplicate(true);wrong[K.KEY].paid["6182"].token="x"
	check(k.state(wrong).is_empty(),"cold malformed token receipt rejected")
	check(k.paid_predecessor(p,"6182") and not k.paid_predecessor(p,"6184"),"controlled future helper only exact paid predecessor")
	check(not actual.paid_predecessor(p,"6182"),"true actual source cannot import synthetic geometry/receipt as earned")
	# Extend the exact old phase5 in the DETACHED fixture only. This verifies
	# the original-predecessor ledger, shape guard and later settlement;
	# not a live NPC transport, terrain, scene or actual save.
	var old_paid=k.state(p).paid.duplicate(true)
	check(k.status(p).blocked!="","new NPC local send default off; old paid first two retained")
	f=FileAccess.open(K.LOCAL,FileAccess.WRITE);f.store_string('{"local_link_enabled":true,"local_npc_send_enabled":true}');f.close()
	synthetic.maps["10080"].file_exists=true;synthetic.maps["10080"].digest="c".repeat(64);synthetic.maps["10080"].actual_refs=int(synthetic.maps["10080"].refs)
	k.set_source(synthetic,100)
	check(k.state(p).phase==5 and k.state(p).paid==old_paid and k.status(p).id=="6184" and k.status(p).blocked=="","old phase5 exact receipts retained; separate 6184 opt-in")
	check(at(k,p,w,synthetic,S.CLOUD,"2060") and k.confirm(p,w,wr.save).ok and k.state(p).phase==6 and wr.writes==6,"controlled original 6184 accept without awards")
	check(int(p.gold)==int(original.gold)+200,"accept third no extra award")
	check(at(k,p,w,synthetic,S.CLOUD,"2060") and not k.confirm(p,w,wr.save).ok and wr.writes==6,"ordinary F cannot claim upstairs teleport")
	# Pure transition proof on a synthetic landing. Real validate_transition
	# must reject current actual missing DMAPs. Never call production writer.
	var before_send=p.duplicate(true);var next=p.duplicate(true);next[K.KEY].phase=7
	var send=Send.make(next[K.KEY].uid,"b".repeat(64),"c".repeat(64),[37,37]);next[K.KEY].send=send
	var destination={"map":"dragon-boss","logical_arrival":"10080","cell":[37,37],"leader":0,"zoom":1.1}
	var witness=w.state().duplicate(true);witness.loaded_dmap_sha256=w._loaded_dmap
	check(Send.shape(p,next,destination,witness),"controlled exact pure transfer shape")
	if not s.maps["10080"].file_exists or not s.maps["2060"].file_exists:
		check(not Send.validate_transition(p,next,destination,witness),"real transition validator refuses absent original DMAP despite shape")
	var cheat=next.duplicate(true);cheat.gold+=1
	check(not Send.shape(p,cheat,destination,witness),"cannot put free money through shared landing")
	cheat=next.duplicate(true);cheat[K.KEY].paid["6182"].xp+=1
	check(not Send.shape(p,cheat,destination,witness),"cannot rewrite old paid 6182 through send")
	var wrong_dest=destination.duplicate(true);wrong_dest.logical_arrival="2061"
	check(not Send.shape(p,next,wrong_dest,witness),"wrong physical alias cannot become 10080")
	wrong_dest=destination.duplicate(true);wrong_dest.cell=[12,12]
	check(not Send.shape(p,next,wrong_dest,witness),"changed landing does not match receipt")
	var wrong_witness=witness.duplicate(true);wrong_witness.known_travel_domain="6060"
	check(not Send.shape(p,next,destination,wrong_witness),"wrong originating logic rejects")
	check(p==before_send and k.state(next).phase==7,"detached proposed marker valid, old person untouched")
	# This is an explicit in-memory candidate only, not an actual scene
	# send (which is impossible on current incomplete real source).
	p.assign(next)
	check(k.state(p).send.uid==send.uid and int(p.gold)==int(original.gold)+200,"fixture retains unique send marker, no transport reward")
	check(not at(k,p,w,synthetic,S.CHILD,"2061"),"controlled incorrect top instance refuses")
	check(at(k,p,w,synthetic,S.CHILD,"10080") and k.confirm(p,w,wr.save).ok and k.state(p).phase==8 and k.state(p).send==send and wr.writes==7,"controlled actual contract turnin after hypothetical exact marker")
	check(int(p.gold)==int(original.gold)+300 and k.state(p).paid["6184"].original_xp==12400 and k.state(p).paid["6184"].token=="","third exact original reward fold (fixture only), no earlier token reused")
	check(k.state(p).paid["6175"]==old_paid["6175"] and k.state(p).paid["6182"]==old_paid["6182"],"previous receipts unchanged")
	check(not k.confirm(p,w,wr.save).ok and wr.writes==7 and not k.state(p).paid.has("6185"),"6185 strictly not admitted, no replay")
	check(not actual.paid_predecessor(p,"6184"),"actual absent source cannot import detached 6184 as earned")
	for key in ["local_ascension_v1","local_god_power_v1","local_contribution_v1","local_immortal_progress_v1","wins","inventory","pets"]:
		check(p.get(key)==original.get(key),"controlled unrelated gameplay ledger unchanged "+key)
	check(raw==FileAccess.get_file_as_string(file),"true archived profile bytes untouched")
	w.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(K.LOCAL))
	print("TOWER_ENTRY_RUNTIME ",JSON.stringify({"checks":good,"failed":bad,"source_only_real":true,"positive_fixture_not_native":true,"controlled_writer_successes":wr.writes}))
	quit(0 if bad.is_empty() else 1)
