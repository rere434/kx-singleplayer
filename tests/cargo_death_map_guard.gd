extends SceneTree
## Prior real 15000-loaded slot and actual original complete bamboo terrain.
## Hypothetical defeat snapshots below are explicit memory-only negative/transaction probes,
## not claims of actual new battle death. Actual host separately exercises loss.
const D=preload("res://game/cargo_loss.gd")
const Raw=preload("res://game/raw_collection.gd")
const Move=preload("res://game/cargo_movement.gd")
const World=preload("res://world/kx_world.gd")
const R=preload("res://game/role_creation.gd")
const Compare=preload("res://quests/bamboo_trial/trial.gd")
var n=0;var errors=[]
func ck(ok:bool,msg:String)->bool:
	n+=1;if not ok:errors.append(msg);printerr("CARGO_DEATH_FAIL ",msg)
	return ok
func _initialize():call_deferred("run")
func run():
	var args={}
	for a in OS.get_cmdline_user_args():args[a.get_slice("=",0)]=a.get_slice("=",1)
	if not args.has("--source") or not args.has("--supplement") or not args.has("--slot"):quit(2);return
	var source=args["--source"];var extra=args["--supplement"];var slot=args["--slot"];var sha=FileAccess.get_sha256(slot)
	var d=JSON.parse_string(FileAccess.get_file_as_string(slot));var p=d.profile
	ck(D.config().enabled and D.config().allow_self_recovery and Move.status(p).cargo==15000,"default real death + manual self-recovery, actual existing cargo")
	var bamboo=D.source_map(source,extra,"bamboo");var south=D.source_map(source,extra,"southgate")
	ck(bamboo.get("domain")=="202" and south.is_empty() and D.source_map(source,extra,"southgate","100").get("domain")=="100" and D.source_map(source,extra,"southgate","202").is_empty(),"original domain unique bamboo, ambiguous south gate needs proven actual alias")
	var w=World.new();w.size=Vector2(900,600);w.set_avatar_enabled(false);w.set_supplement_root(extra);root.add_child(w)
	if not w.setup(source,"bamboo") or not w.restore_state(d.world):printerr("actual terrain load failed ",w.state());w.free();quit(2);return
	var q=D.world_proof(w,source,extra)
	ck(not q.is_empty() and q.domain=="202" and Compare.same_data(q.cell,d.world.cell) and w.state().tile_present==120 and w.state().tile_references==120,"real original complete ground and exact physical foot cell")
	var role=R.get_role(p);var snap={"result":"lose","round":3,"battle_id":"isolated-candidate-loss-not-real-new-battle","units":[{"id":"hero1","name":role.name,"source_appearance":role.avatar,"side":"ally","source_type":"hero","hp":0},{"id":"pet1","side":"ally","hp":0},{"id":"enemy1","side":"enemy","hp":50}]}
	var entry=D.capture(p,w,source,extra,snap,60)
	if not ck(not entry.is_empty() and entry.cargo==p[Raw.KEY].cargo and entry.vehicle=="840021","actual loaded cart UID, actual ground; hypothetical battle receipt preflight"):w.free();quit(1);return
	var wr=w.save_state()
	ck(D.actual_death(p,snap,60),"explicit negative probe uses actual hero identity")
	var false_=snap.duplicate(true);false_.units[0].hp=1
	ck(not D.actual_death(p,false_,60) and not D.stage(p,false_,entry,source,extra,wr).get("changed",false),"living owner/timeout-style loss no drop")
	false_=snap.duplicate(true);false_.round=61
	ck(not D.actual_death(p,false_,60),"max-round loss never drop")
	false_=snap.duplicate(true);false_.result="escape"
	ck(not D.actual_death(p,false_,60),"escape never drop")
	false_=snap.duplicate(true);false_.yuanying={"active":"yuan"}
	ck(not D.actual_death(p,false_,60),"yuan body can't be treated as original owner death")
	false_=snap.duplicate(true);false_.units[0].source_appearance="other"
	ck(not D.actual_death(p,false_,60),"wrong player source body never drop")
	var altered=wr.duplicate(true);altered.cell=[0,0]
	ck(not D.stage(p,snap,entry,source,extra,altered).ok,"unverified actual foot different from captured source preserves cargo")
	var empty=p.duplicate(true);empty[Raw.KEY].cargo={}
	ck(D.capture(empty,w,source,extra,snap,60).is_empty(),"empty vehicle never eligible")
	var stage=D.stage(p,snap,entry,source,extra,wr)
	if not ck(stage.ok and stage.changed and stage.profile[Raw.KEY].cargo.is_empty() and D.cargo_units(stage.drop.cargo)==15000 and stage.profile.gold==p.gold and stage.profile.wins==p.wins,"in-memory candidate exact whole cargo to distinct ground escrow, no rewards"):printerr(stage);w.free();quit(1);return
	var dropped=stage.profile
	ck(D.pending(dropped).size()==1 and stage.drop.domain=="202" and stage.drop.vehicle_uid==entry.vehicle_uid and Move.status(dropped).cargo==0 and Move.status(p).cargo==15000,"same original vehicle and exact custody; source saved input untouched")
	var replay=D.stage(dropped,snap,entry,source,extra,wr)
	ck(replay.ok and not replay.changed and D.pending(dropped).size()==1,"same hypothetical claim never duplicates")
	var raw=Raw.new();ck(raw.prepare(source,true),"actual source raw and advanced cart table")
	var fake=q.duplicate(true);fake.domain="100"
	ck(not D.pickup(dropped,1,fake,raw).ok,"wrong domain cannot take identical physical cargo")
	var at=Vector2i(q.cell[0],q.cell[1]);var goal=Vector2i(-1,-1)
	for step in [Vector2i.UP,Vector2i.LEFT,Vector2i.RIGHT,Vector2i.DOWN]:
		var g=at+step;if w.is_reachable_cell(g) and [g.x,g.y]!=w.state().portal:goal=g;break
	if not ck(goal.x>=0 and w.move_to_cell(goal,false,true),"ordinary legal original foot walking after loss candidate"):w.free();quit(1);return
	for i in 100:
		w._process(.1);if w.state().steps_left==0:break
	var away=D.world_proof(w,source,extra)
	ck(not away.is_empty() and not D.pickup(dropped,1,away,raw).ok,"nearby but wrong actual cell no pickup")
	ck(w.move_to_cell(at,false,true),"walk back to original lost cargo tile")
	for i in 100:
		w._process(.1);if w.state().steps_left==0:break
	var home=D.world_proof(w,source,extra)
	ck(not home.is_empty() and Compare.same_data(home.cell,q.cell),"actual reached original cell, exact source again")
	var full=dropped.duplicate(true);full[Raw.KEY].cargo={"121":1}
	ck(not D.pickup(full,1,home,raw).ok and D.pending(full).size()==1,"insufficient capacity full escrow remains, no partial gift")
	var picked=D.pickup(dropped,1,home,raw)
	ck(picked.ok and picked.changed and Compare.same_data(picked.profile[Raw.KEY].cargo,p[Raw.KEY].cargo) and picked.profile.gold==p.gold and picked.profile.wins==p.wins and D.pending(picked.profile).is_empty(),"in-memory pickup restores exact original raw cargo, no reward, source record picked")
	ck(not D.pickup(picked.profile,1,home,raw).ok,"already collected receipt rejects repeated pickup")
	var bad=dropped.duplicate(true);bad[D.KEY].entries[0].cargo["121"]=25000
	ck(D.inspect(bad).is_empty() and not D.pickup(bad,1,home,raw).ok,"impossible ground custody fails closed")
	bad=dropped.duplicate(true);bad.created_role.name="别档"
	ck(D.inspect(bad).is_empty(),"owner-bound old ground cannot migrate to another formal character")
	ck(FileAccess.get_sha256(slot)==sha,"no actual slot writes")
	print("CARGO_DEATH_MAP_GUARD ",JSON.stringify({"checks":n,"errors":errors,"actual_ground":q,"candidate_drop_units":15000}));w.free();quit(0 if errors.is_empty() else 1)
