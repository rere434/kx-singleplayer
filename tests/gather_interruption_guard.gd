extends SceneTree
## Actual source, original complete map and prior paid tool slot; temporary
## work/win receipts are memory-only contract probes, not new saved battles.
const I=preload("res://game/gather_interruption.gd")
const D=preload("res://game/cargo_loss.gd")
const Raw=preload("res://game/raw_collection.gd")
const World=preload("res://world/kx_world.gd")
const Compare=preload("res://quests/bamboo_trial/trial.gd")
var n=0;var errors=[]
func ck(ok:bool,msg:String)->bool:
	n+=1;if not ok:errors.append(msg);printerr("GATHER_INTERRUPT_FAIL ",msg)
	return ok
func _initialize():call_deferred("run")
func put_(o:Dictionary):
	var f=FileAccess.open(I.LOCAL,FileAccess.WRITE);f.store_string(JSON.stringify(o));f.close()
func run():
	var args={}
	for a in OS.get_cmdline_user_args():args[a.get_slice("=",0)]=a.get_slice("=",1)
	if not OS.get_environment("HOME").get_file().begins_with("kx-gather-guard-") or not args.has("--source") or not args.has("--supplement") or not args.has("--slot"):quit(2);return
	var source=args["--source"];var extra=args["--supplement"];var slot=args["--slot"];var hash=FileAccess.get_sha256(slot)
	var p=JSON.parse_string(FileAccess.get_file_as_string(slot)).profile
	var raw=Raw.new()
	if not ck(raw.prepare(source,true) and not raw.ledger(p).is_empty() and raw.ledger(p).cargo.is_empty(),"real prior paid iron pick and empty cart, real source catalog"):quit(1);return
	var w=World.new();w.size=Vector2(900,600);w.set_avatar_enabled(false);w.set_supplement_root(extra);root.add_child(w)
	if not ck(w.setup(source,"bamboo") and w.state().tile_present==120 and w.state().tile_references==120 and w.has_local_encounter(),"actual bamboo terrain and existing ordinary encounter"):w.free();quit(1);return
	var s=w.state();var site=s.map+"/%d,%d/121"%[int(s.cell[0]),int(s.cell[1])];var dur=ceili(raw.duration("121",p)*1000.)
	ck(I.config().enabled==false and I.prepare(p,w,raw,source,extra,slot,"121",site,dur,0).is_empty(),"off by default even if roll zero")
	put_({"enabled":true,"chance_percent":0,"trigger_progress_percent":25})
	ck(I.prepare(p,w,raw,source,extra,slot,"121",site,dur,0).is_empty(),"zero chance skip")
	put_({"enabled":true,"chance_percent":100,"trigger_progress_percent":25})
	var t=I.prepare(p,w,raw,source,extra,slot,"121",site,dur,99)
	if not ck(not t.is_empty() and t.total_ms==dur and t.trigger_ms==ceili(dur*.25) and t.before.cargo.is_empty() and t.where.domain=="202","source-guarded true paid tool/job can plan with explicitly forced test chance"):w.free();quit(1);return
	ck(not I.freeze(t,int(t.trigger_ms)-1) and t.state=="work" and I.freeze(t,int(t.trigger_ms)+1000) and not I.freeze(t,dur) and t.elapsed_ms==t.trigger_ms,"one interrupt even if frame overshoots progress, no completed product")
	ck(I.match_(t,p,w,raw,source,extra,slot,site,"121"),"exact same original context matches frozen work")
	var mutated=p.duplicate(true);mutated[Raw.KEY].cargo={"121":1}
	ck(not I.match_(t,mutated,w,raw,source,extra,slot,site,"121"),"changed raw escrow refuses")
	mutated=p.duplicate(true);mutated.inventory.erase("811010")
	ck(not I.match_(t,mutated,w,raw,source,extra,slot,site,"121"),"lost original tool refuses")
	ck(not I.match_(t,p,w,raw,source,extra,slot+"-other",site,"121") and not I.match_(t,p,w,raw,source,extra,slot,site,"200"),"other save or material refuses")
	ck(I.prepare(p,w,raw,source,extra,slot,"121",site+"/other",dur,0).is_empty(),"invented worksite string refuses")
	var before=Vector2i(s.cell[0],s.cell[1]);var goal=Vector2i(-1,-1)
	for d in [Vector2i.UP,Vector2i.LEFT,Vector2i.RIGHT,Vector2i.DOWN]:
		var at=before+d
		if w.is_reachable_cell(at) and [at.x,at.y]!=s.portal:goal=at;break
	if not ck(goal.x>=0 and w.move_to_cell(goal,false,true),"actual reachable neighboring original cell"):w.free();quit(1);return
	ck(not I.match_(t,p,w,raw,source,extra,slot,site,"121"),"moving work cannot interrupt/resume")
	for k in 100:
		w._process(.1)
		if w.state().steps_left==0:break
	ck(not I.match_(t,p,w,raw,source,extra,slot,site,"121"),"stationary wrong original foot refuses")
	ck(w.move_to_cell(before,false,true),"walk back original tile")
	for k in 100:
		w._process(.1)
		if w.state().steps_left==0:break
	ck(I.match_(t,p,w,raw,source,extra,slot,site,"121"),"same original tile and source verified again")
	var snap={"battle_id":"guard-memory-only","result":"win"};var field={"gather_token":t.token}
	ck(I.bind(t,snap) and not I.bind(t,snap) and t.state=="battle","single exact battle binding, memory test only")
	ck(not I.won(t,p,snap,field),"no actual saved claim no resume")
	var q=p.duplicate(true);q.claimed.append(snap.battle_id)
	ck(not I.won(t,q,snap,{"gather_token":"wrong"}) and not I.won(t,q,snap,{"gather_token":t.token,"custom":true}) and not I.won(t,q,{"battle_id":snap.battle_id,"result":"lose"},field),"wrong token, custom and defeat cannot become ready")
	ck(I.won(t,q,snap,field) and I.remaining(t)==dur-int(t.trigger_ms) and I.ready_at(t,q,w,source,extra,slot),"matching claim models pending resume and exact real remaining time")
	ck(I.match_(t,q,w,raw,source,extra,slot,site,"121"),"legitimate reward claim may not alter original cargo")
	put_({"enabled":true,"chance_percent":100,"trigger_progress_percent":50})
	ck(not I.match_(t,q,w,raw,source,extra,slot,site,"121"),"config drift cancels unfinished work")
	put_({"enabled":true,"chance_percent":101})
	ck(I.config().is_empty(),"invalid probability not silently used")
	ck(FileAccess.get_sha256(slot)==hash and raw.ledger(p).cargo.is_empty(),"no actual slot write or raw reward")
	print("GATHER_INTERRUPT_GUARD ",JSON.stringify({"checks":n,"errors":errors,"actual_ground":s.cell,"total_ms":dur,"test_case_remaining":I.remaining(t)}));w.free();quit(0 if errors.is_empty() else 1)
