extends SceneTree
## Actual 5670 original routes and controlled actual Simulator receipts.
## No original 22 creature bodies from this cohort exist in the uploaded cloud.
const P=preload("res://fx/pet_advanced_presentation.gd")
const Base=preload("res://fx/pet_batch_presentation.gd")
const C=preload("res://game/pet_batch_art_contract.gd")
const E=preload("res://game/pet_batch_art_effects.gd")
const Batch=preload("res://game/pet_batch_arts.gd")
const Art=preload("res://game/pet_arts.gd")
const Book=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
const N=preload("res://fx/native_pet_presentation.gd")
const A=preload("res://app/arena.gd")
const Fx=preload("res://fx/skill_fx.gd")
const Proof=preload("res://fx/native_effect_lists.gd")
const Source=preload("res://game/source_encounters.gd")
const Growth=preload("res://game/progression.gd")
var checks:=0
var errors=[]
var source=""
var bite_root=""
var bite_cache=""
var model
var routes={}
func _initialize():call_deferred("run")
func ck(ok:bool,msg:String)->bool:
	checks+=1
	if not ok:errors.append(msg);printerr("ADVANCED_PET_FX_FAIL ",msg)
	return ok
func done():
	print("PET_ADVANCED_PRESENTATION_GUARD ",JSON.stringify({"checks":checks,"failed":errors,"controlled":true,"original_new_pet_bodies":0,"actual_bite_group_source_proof":bite_root!=""}))
	quit(0 if errors.is_empty() else 1)
func make(sid:String,n:int,seed_:int=19):
	var b=Book.new();b.setup()
	var sim=Sim.new().setup(b);sim.start({},21)
	var id=C.SPEC[sid][0];var body="monster_"+C.SPEC[sid][2];var uid="fixture-"+sid;var u=sim.units.pet1
	u.merge({"source_type":sid,"source_appearance":body,"auto_template":"hatched_catalog","birth_source_uid":uid,"source_pet_id":"fixture","attack":400,"atk":400,"hp":5000,"max_hp":5000,"mp":3000,"max_mp":3000,"skills":[id]},true)
	var row=model.grades[id][n].duplicate(true);row.merge({"appearance":body,"species_id":sid,"source_pet_key":"fixture","source_pet_uid":uid,"policy":model.policy.duplicate(true)},true)
	u[C.KEY]=row.duplicate(true);sim._pet_rows["fixture"]={id:row}
	var foe=sim.units.enemy1.duplicate(true)
	for i in range(1,11):
		var v=foe.duplicate(true);v.id="enemy"+str(i);v.hp=5000;v.max_hp=5000;v.def=100;v.core_evade=0;sim.units[v.id]=v
	sim.order=["pet1","hero1","hero2","pet2"]
	for i in range(1,11):sim.order.append("enemy"+str(i))
	sim.actor="pet1";sim.pos=0;sim.rng.seed=seed_
	return sim
func appearances(snap:Dictionary)->Dictionary:
	var out={}
	for u in snap.units:out[u.id]=u.source_appearance
	return out
func first_cast(events:Array,id:String)->int:
	for i in events.size():
		if events[i].get("kind")=="cast" and events[i].get("skill")==id:return i
	return -1
func action(sid:String,n:int,seed_:int=19)->Dictionary:
	var id=C.SPEC[sid][0];var sim=make(sid,n,seed_);var targets=sim.targets(id)
	if targets.is_empty():return {}
	var target=targets[0];var snap=sim.snapshot();var shapes=appearances(snap);var z=sim.act(id,target);var start=first_cast(z.get("events",[]),id)
	if not z.get("ok",false) or start<0:return {}
	var route=routes[id+":"+str(n)];var plan=P.plan(snap,shapes,z.events,start,route)
	return {"id":id,"sim":sim,"snapshot":snap,"shapes":shapes,"events":z.events,"cast_index":start,"cast":z.events[start],"route":route,"plan":plan,"target":target}
func original_bite_receipts():
	# Actual existing native sea-lion and chief encounter rows, independent
	# controlled sources. No new campaign rewards or original-body rendering.
	var b=Book.new();b.setup();var src=Source.new()
	if not ck(src.load_local(source).get("ok",false),"actual original legacy encounter source"):return
	var profile=Growth.new().setup(b).new_profile()
	for row in [[["100110","300800"],"enemy1"],[["311700","401800"],"enemy2"]]:
		var f=src.make_battle(b,profile,row[0],731)
		if not ck(f.get("ok",false),"actual existing legacy bite fixture "+str(row[0])):continue
		var sim=f.sim;sim.actor=row[1];sim.pos=sim.order.find(row[1])
		var targets=sim.targets(C.BITE)
		if not ck(not targets.is_empty(),"ordinary 6101360 still available"):continue
		var z=sim.act(C.BITE,targets[0]);var i=first_cast(z.get("events",[]),C.BITE)
		ck(z.get("ok",false) and i>=0 and not P.owns_event(z.events,i) and z.events[i].get("art_scope","")!="owned_divine_batch","actual legacy bite remains on old dispatch "+row[1])
func run():
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):source=arg.trim_prefix("--asset-root=")
		elif arg.begins_with("--bite-root="):bite_root=arg.trim_prefix("--bite-root=")
		elif arg.begins_with("--bite-cache="):bite_cache=arg.trim_prefix("--bite-cache=")
	if not ck(source.is_absolute_path() and OS.get_environment("HOME").get_file().begins_with("kx-advanced-fx-"),"isolated source test"):done();return
	var art=Art.new();art.load_local(source);model=art.batch;routes=N.routes_from_source(source,P.NAMES)
	if not ck(P.NAMES.keys().all(func(k):return model.grades.get(k,{}).size()==9) and routes.size()==63,"63 actual original new source ranks"):done();return
	for id in P.NAMES:
		for n in range(1,10):
			var r=routes[id+":"+str(n)]
			ck(r==C.route(id) and r.actions.uHitCount=="1" and r.sounds.is_empty() and int(r.actions.bHasIntone)==0,"one native raw beat, exact actions/silence "+id+":"+str(n))
	var cases={"412100":C.CRUSH,"413700":C.HOLY,"401900":C.TRIPLE,"100200":C.BITE,"402400":C.PUNCTURE,"402200":C.BREATH,"402300":C.LIGHTNING}
	var saved={}
	for sid in cases:
		for n in [1,9]:
			var d=action(sid,n)
			if not ck(not d.is_empty(),"controlled real action "+sid+":"+str(n)):continue
			if not ck(not d.plan.is_empty(),"actual source receipt accepted "+sid+":"+str(n)):continue
			ck(d.plan.selected==d.cast.batch_targets and d.plan.hits.size()<=d.cast.target_count and d.plan.motion==int(d.route.actions.uAtkAction) and d.plan.target_motion==int(d.route.actions.uHitAction),"actual hit targets only and true motion")
			var changed=d.events.duplicate(true);changed[d.cast_index].source_pet_uid="fake"
			ck(P.plan(d.snapshot,d.shapes,changed,d.cast_index,d.route).is_empty(),"wrong UID fails")
			changed=d.events.duplicate(true);changed[d.cast_index].batch_targets.append("enemy1")
			ck(P.plan(d.snapshot,d.shapes,changed,d.cast_index,d.route).is_empty(),"invented target fails")
			changed=d.events.duplicate(true);changed[d.cast_index].attack_attempts=999
			ck(P.plan(d.snapshot,d.shapes,changed,d.cast_index,d.route).is_empty(),"invented extra strike fails")
			var other=d.route.duplicate(true);other.actions.uHitCount="3"
			ck(P.plan(d.snapshot,d.shapes,d.events,d.cast_index,other).is_empty(),"invented original visual multi-hit fails")
			if sid=="100200" and n==9:saved=d
	var triple={};var fail={};var chain={}
	for seed_ in range(1,25):
		if triple.is_empty() or fail.is_empty():
			var q=action("401900",9,seed_)
			if not q.is_empty() and not q.plan.is_empty():
				if q.cast.proc_success and q.cast.attack_attempts==3:triple=q
				elif not q.cast.proc_success:fail=q
		if chain.is_empty():
			var q=action("402300",9,seed_)
			if not q.is_empty() and not q.plan.is_empty() and q.cast.attack_attempts>1:chain=q
		if not triple.is_empty() and not fail.is_empty() and not chain.is_empty():break
	ck(not triple.is_empty() and triple.plan.hits.size()==1 and triple.plan.results.filter(func(q):return q.damage).size()==3 and triple.route.actions.uHitCount=="1","three actual numeric contacts, original group one target / one beat")
	ck(not fail.is_empty() and fail.cast.attack_attempts<=1 and fail.plan.hits.size()<=1,"real failed triple proc never invents a triple effect")
	var chain_seen={}
	if not chain.is_empty():
		for dst in chain.plan.hits:chain_seen[dst]=true
	ck(not chain.is_empty() and chain.plan.hits.size()==chain.plan.selected.size() and chain.plan.selected.size()>1 and chain_seen.size()==chain.plan.hits.size(),"actual chain multiple recipients, no extra visual repeat")
	if not ck(not saved.is_empty() and saved.plan.extra_hit_refs.size()==1 and saved.plan.extra_hit_refs[0].targets==[saved.target] and saved.plan.extra_hit_refs[0].ref.name=="bloodknife","actual new bite state activates exactly one true original add ref"):done();return
	var sim=saved.sim;var victim=sim.units[saved.target]
	var prior=sim.snapshot();var ev=[]
	E.tick(sim,ev,victim)
	var tick=ev.filter(func(q):return q.get("kind")=="damage" and q.get("phase")=="batch_dot_tick")
	if ck(tick.size()==1 and P.tick_ok(prior,appearances(prior),tick[0]),"actual one periodic HP receipt, original tick group NULL"):
		var wrong=tick[0].duplicate(true);wrong.source_pet_uid="other"
		ck(not P.tick_ok(prior,appearances(prior),wrong),"periodic wrong original source UID fails")
		ck(P.owns_event(tick,0),"new periodic packet intercepted without replaying old bite")
	original_bite_receipts()
	var arena=A.new();root.add_child(arena);arena.size=Vector2(900,570);arena.sk_fx=Fx.new();arena.add_child(arena.sk_fx)
	if bite_root!="" and bite_cache!="":
		arena.sk_fx.setup(bite_root,bite_cache)
		for key in ["monster408_403","5_561_320","bloodknife"]:
			ck(arena.sk_fx.pet_direct_media.check_child(key,arena.sk_fx.groups).get("ok",false) and arena.sk_fx._material_texture(key)!=null,"actual authorized original group SHA, not rendered without body "+key)
		ck(not arena.sk_fx.pet_direct_media.check_child("eud_skill_sy_2",arena.sk_fx.groups).get("ok",false),"actual missing continuous group stays undrawn")
	else:
		arena.sk_fx.setup(source,"user://absent-advanced-cache")
	arena.sk_fx.routes=routes;arena.source_state=saved.snapshot;arena.actor_sources=saved.shapes
	arena.play_events(saved.events)
	ck(arena.toast.contains("缺原身体") and arena.sk_fx.issued_fx==0 and arena.sk_fx.issued_sounds==0,"actual new original media dispatch without body silent, never borrows sea-lion/chief")
	arena.sk_fx.audio.shutdown();arena.free()
	var proof=Proof.new()
	proof.setup_pet_direct(source,"user://none",{"schema":"kx.pet-batch-media-source/1","scope":"independent_pet_source_candidates_only","required_groups":["windfire"],"media_proofs":{"windfire":{"source_bound":true}}},"exact_embedded_name_only")
	ck(not proof.proof.has("windfire"),"ambiguous original windfire never binds even edited candidate")
	done()
