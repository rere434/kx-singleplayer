extends SceneTree
## Actual 5670 source facts and two actual prior player files; positive transfers
## occur only on plainly authored isolated terrain, with an in-memory writer.
const P=preload("res://game/production_travel.gd")
const Move=preload("res://game/cargo_movement.gd")
const Compare=preload("res://quests/bamboo_trial/trial.gd")
const World=preload("res://world/kx_world.gd")
var n=0;var errors=[]
var current={}
var writes=0;var allow_write=false;var destination={}
class UiApp extends Node:
	var screen="world"
	var world_view
	var training=false
	var block_save=false
	var scan_result={"ok":true}
	var profile={}
	var SLOT=""
	var source=""
	var live=true
	var last=""
	func tell(t:String):last=t
	func _wild_slot_current()->bool:return live
class UiRaw extends Node:
	var task=""
	func _has_pending()->bool:return false
	func close():pass
func writer(rec:Dictionary)->Dictionary:
	writes+=1;destination=rec.duplicate(true)
	return {"ok":allow_write,"message":"authored fixture in-memory writer, never a real slot"}
func ck(ok:bool,msg:String)->bool:
	n+=1;if not ok:errors.append(msg);printerr("PRODUCTION_TRAVEL_FAIL ",msg)
	return ok
func _initialize():call_deferred("run")
func put_(a:Dictionary):
	var f=FileAccess.open(P.LOCAL,FileAccess.WRITE);f.store_string(JSON.stringify(a));f.close()
func prepare(p,source:String,check_only:bool=false)->bool:
	if not p.begin(source,"",check_only):return false
	var ticks=0
	while p.phase in ["checking","finding"] and ticks<4000:p.step(128,50000);ticks+=1
	return p.phase=="ready" and p.fresh()
func walk_real(w,p,profile)->bool:
	var q=p.walk(w,profile)
	if not q.ok:printerr("TRIP_WALK ",q);return false
	for i in 4000:
		if w.state().steps_left==0:break
		w._process(.08)
	return p.world_ok(w,P.domain(w.state()),true)
func run():
	var args={}
	for a in OS.get_cmdline_user_args():args[a.get_slice("=",0)]=a.get_slice("=",1)
	var home=OS.get_environment("HOME")
	if not home.get_file().begins_with("kx-production-trip-") or not args.has("--real") or not args.has("--fixture") or not args.has("--empty") or not args.has("--loaded"):quit(2);return
	var real=args["--real"];var fixture=args["--fixture"];var ep=args["--empty"];var lp=args["--loaded"];var eh=FileAccess.get_sha256(ep);var lh=FileAccess.get_sha256(lp)
	var empty=JSON.parse_string(FileAccess.get_file_as_string(ep)).profile;var loaded=JSON.parse_string(FileAccess.get_file_as_string(lp)).profile
	ck(not P.config().enabled and not P.config().allow_loaded_return and not P.new().begin(fixture),"default local route and loaded return both disabled, no scan")
	var cloud=P.new()
	ck(not cloud.begin(real,"",true) and cloud.missing.has("centercity03.DMap") and cloud.missing.has("pet021.DMap"),"actual source proves original aliases/routes but both real DMaps absent; no substitution")
	ck(P.domain({"map":"pet021","known_travel_domain":"520"})=="" and P.domain({"map":"pet021","known_travel_domain":"520000"})=="" and P.domain({"map":"pet021","known_travel_domain":""})=="" and P.domain({"map":"centercity03","known_travel_domain":"9000"})=="","same actual physical shared-map aliases do not authorize production")
	put_({"enabled":true,"allow_loaded_return":false})
	var p=P.new()
	if not ck(prepare(p,fixture),"AUTHORED test floors only: source tables and both actual fixture ground/station checks"):printerr(p.summary());quit(1);return
	ck(p.proof[P.C].station!=Vector2i(252,269) and p.proof[P.C].station!=Vector2i(252,276) and p.proof[P.A].work_sites.size()==8,"separate station and eight deterministic local resource/processor work cells on authored fixture")
	ck(p.cargo(empty,P.C).ok and not p.cargo(loaded,P.C).ok and not p.cargo(loaded,P.A).ok,"actual original prior empty and 15k cart guards, loaded return closed")
	current=empty
	var w=World.new();w.size=Vector2(900,600);w.set_avatar_enabled(false);root.add_child(w)
	w.set_travel_gate(func(_id):return true);w.set_travel_persist(writer);w.set_auxiliary_move_guard(func(_k):return Move.reason(current))
	if not ck(w.setup(fixture,P.PHYSICAL[P.C]) and w.restore_state({"map":P.PHYSICAL[P.C],"cell":[p.terrains[P.C].start.x,p.terrains[P.C].start.y],"logical_arrival":P.C,"leader":0,"zoom":1.1}),"AUTHORED city fixture placed at real fixture spawn, no player file write"):w.free();quit(1);return
	w.resume_world()
	ck(not p.quote(w,current,"fixture-only").ok,"not actual station; cannot use remote transfer")
	if not ck(walk_real(w,p,current),"AUTHORED actual engine walked through fixture to checked local station"):w.free();quit(1);return
	var t=p.quote(w,current,"fixture-only")
	if not ck(t.ok and t.from==P.C and t.to==P.A and t.hold.units==0,"explicit empty-city quote only points to collection"):w.free();quit(1);return
	var pos=w.save_state();var wrong=t.duplicate(true);wrong.to="520"
	ck(not p.transfer(w,current,"fixture-only",wrong).ok and not p.transfer(w,current,"wrong-slot",t).ok and writes==0,"wrong destination identity/slot never reaches in-memory writer")
	ck(not p.transfer(w,current,"fixture-only",t).ok and writes==1 and Compare.same_data(pos,w.save_state()),"isolated rejected writer leaves current real fixture foot and domain unchanged")
	allow_write=true
	if not ck(p.transfer(w,current,"fixture-only",t).ok and writes==2 and w.state().known_travel_domain==P.A and destination.logical_arrival==P.A and Compare.same_data(empty,current),"AUTHORED fixture transfer exact 10481 only; real old profile untouched"):w.free();quit(1);return
	ck(P.work_points(w._m,w._spawn)==p.proof[P.A].work_sites,"local actual fixture entry produces same eight audited work points")
	var at=p.proof[P.A].station
	ck(w.restore_state({"map":"pet021","cell":[at.x,at.y],"logical_arrival":"520000","leader":0,"zoom":1.1}) and P.domain(w.state())=="" and not p.quote(w,current,"fixture-only").ok,"same physical fixture intentionally different original logical instance rejects")
	ck(w.restore_state({"map":"pet021","cell":[at.x,at.y],"logical_arrival":P.A,"leader":0,"zoom":1.1}),"back to proper logical fixture for read-only proof")
	current=loaded
	ck(not p.cargo(current,P.A).ok and not p.quote(w,current,"fixture-only").ok,"actual loaded cart cannot return with setting off")
	put_({"enabled":true,"allow_loaded_return":true})
	ck(not p.fresh(),"changing return configuration invalidates existing proof")
	p=P.new()
	if not ck(prepare(p,fixture),"AUTHORED re-preflight under explicit loaded-return override"):printerr(p.summary());w.free();quit(1);return
	var hold=p.cargo(current,P.A)
	if not ck(hold.ok and hold.units==15000 and hold.vehicle=="840021" and P.Raw.Production.digest(hold.uid) and not p.cargo(current,P.C).ok,"actual original true cart UID, explicit one-way 15k return only"):w.free();quit(1);return
	if not ck(walk_real(w,p,current),"AUTHORED true fixture collection station is reached before quote"):w.free();quit(1);return
	t=p.quote(w,current,"fixture-only")
	if not ck(t.ok and t.from==P.A and t.to==P.C and t.hold.uid==hold.uid,"specific confirmed collection→original city only, exact real loaded UID"):w.free();quit(1);return
	var altered=current.duplicate(true);altered[P.Raw.KEY].cargo["121"]-=1
	ck(not p.transfer(w,altered,"fixture-only",t).ok and writes==2,"changing actual raw cargo invalidates prior confirmation")
	if not ck(p.transfer(w,current,"fixture-only",t).ok and writes==3 and destination.logical_arrival==P.C and w.state().known_travel_domain==P.C and Compare.same_data(current,loaded),"AUTHORED fixture returned exact same true 15k cart profile and no inventory/quest reward"):w.free();quit(1);return
	ck(not p.quote(w,current,"fixture-only").ok and Move.status(current).cargo==15000 and w.auxiliary_move_reason("other")!="","loaded return exception cannot go outbound or bypass other auxiliary movement afterward")
	# Actual window controls on the authored fixture only. Deliberately use a
	# no-save UI façade; full game was not started and no user file is changed.
	at=p.proof[P.A].station
	if not ck(w.restore_state({"map":"pet021","cell":[at.x,at.y],"logical_arrival":P.A,"leader":0,"zoom":1.1}) and walk_real(w,p,current),"AUTHORED fixture set up explicit UI return test station"):w.free();quit(1);return
	var fake=UiApp.new();fake.world_view=w;fake.profile=current;fake.SLOT=lp;fake.source=fixture;root.add_child(fake)
	var rr=UiRaw.new();w.add_child(rr)
	var ui=preload("res://world/production_travel_host.gd").new();w.add_child(ui);ui.setup(fake,w,rr);ui.plan=p;ui.open();await process_frame
	ck(is_instance_valid(ui.pane) and ui.pane.visible and not ui.primary.disabled and ui.confirm.disabled and ui.ticket.is_empty(),"AUTHORED UI actual window initially requires explicit route quote")
	ui.commit()
	ck(writes==3 and ui.ticket.is_empty(),"direct final UI action without quote cannot write")
	ui.primary.pressed.emit()
	ck(not ui.ticket.is_empty() and not ui.confirm.disabled and ui.cargo_text.text.contains("15000"),"actual UI first confirmation displays exact held amount and enables final button")
	ui.close()
	ck(ui.ticket.is_empty() and writes==3,"actual cancellation clears token without writer")
	ui.open();await process_frame;ui.primary.pressed.emit();fake.live=false;ui.confirm.pressed.emit()
	ck(ui.ticket.is_empty() and writes==3 and ui.status.text.contains("档已变"),"changed slot status blocks actual final UI button, no writer call")
	ui.close();fake.free()
	ck(FileAccess.get_sha256(ep)==eh and FileAccess.get_sha256(lp)==lh,"real source player files unchanged")
	print("PRODUCTION_TRAVEL_GUARD ",JSON.stringify({"checks":n,"errors":errors,"authored_fixture":true,"durable_player_writes":0,"in_memory_writer_calls":writes,"actual_original_source_missing":cloud.missing,"station_candidate":p.summary()}));w.free();quit(0 if errors.is_empty() else 1)
