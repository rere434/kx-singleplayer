extends SceneTree
## Source ranks plus explicitly controlled bodies. No true new money or body.
const C=preload("res://game/pet_batch_art_contract.gd")
const E=preload("res://game/pet_batch_art_effects.gd")
const A=preload("res://game/pet_arts.gd")
const Batch=preload("res://game/pet_batch_arts.gd")
const Strikes=preload("res://game/pet_batch_strikes.gd")
const Birth=preload("res://game/pet_birth_stats.gd")
const DB=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
const Recovery=preload("res://game/school_recovery.gd")
const Fixtures={C.CRUSH:"412100",C.HOLY:"413700",C.TRIPLE:"401900",C.BITE:"100200",C.PUNCTURE:"402400",C.BREATH:"402200",C.LIGHTNING:"402300"}
var checks=0;var errors=[];var allow=false;var writer_requests=0
func _initialize():call_deferred("run")
func ck(ok:bool,msg:String)->bool:
	checks+=1
	if not ok:errors.append(msg);printerr("FAIL ",msg)
	return ok
func done():
	print("PET_BATCH_STRIKES_GUARD ",JSON.stringify({"checks":checks,"failed":errors,"controlled":true,"real_account_writes":0,"writer_requests":writer_requests}))
	quit(0 if errors.is_empty() else 1)
func writer(_p:Dictionary)->Dictionary:writer_requests+=1;return {"ok":allow}
func seed_for(chance:int,success:bool)->int:
	var rng=RandomNumberGenerator.new()
	for n in range(1,500):
		rng.seed=n
		if (rng.randi_range(1,100)<=chance)==success:return n
	return 0
func make(m,id:String,n:int,count:int=2,patch:Dictionary={}):
	var rb=DB.new();rb.setup();var s=Sim.new().setup(rb);s.start({},21)
	var sid=Fixtures[id];var u=s.units.pet1;var body="monster_"+C.SPEC[sid][2];var uid="fixture-"+sid
	u.merge({"source_type":sid,"source_appearance":body,"auto_template":"hatched_catalog","birth_source_uid":uid,"source_pet_id":"fixture","attack":400,"atk":400,"hp":5000,"max_hp":5000,"mp":3000,"max_mp":3000,"skills":[id]},true)
	var r=m.grades[id][n].duplicate(true);var policy=m.policy.duplicate(true);policy.merge(patch,true)
	r.merge({"appearance":body,"species_id":sid,"source_pet_key":"fixture","source_pet_uid":uid,"policy":policy},true)
	u[C.KEY]=r.duplicate(true);s._pet_rows["fixture"]={id:r};s.rng.seed=seed_for(50,true)
	var foe=s.units.enemy1.duplicate(true)
	for k in s.units.keys():
		if str(k).begins_with("enemy"):s.units.erase(k)
	for i in range(1,count+1):
		var key="enemy"+str(i);var v=foe.duplicate(true);v.id=key;v.hp=5000;v.max_hp=5000;v.def=80;v.core_evade=0;v.erase("physical_slot");s.units[key]=v
	s.order=["pet1","hero1","hero2","pet2"]
	for i in range(1,count+1):s.order.append("enemy"+str(i))
	s.actor="pet1";s.pos=0;return s
func profile(path:String)->Dictionary:
	var x=JSON.parse_string(FileAccess.get_file_as_string(path));return x.get("profile",{}) if x is Dictionary else {}
func results(z:Dictionary,id:String)->Array:return z.get("events",[]).filter(func(e):return e.get("skill")==id and e.get("kind")=="damage" and e.get("art_scope")=="owned_divine_batch" and e.has("strike_index"))
func run():
	var args={}
	for i in OS.get_cmdline_user_args():
		if i.begins_with("--") and i.contains("="):var n=i.find("=");args[i.substr(2,n-2)]=i.substr(n+1)
	var root_=str(args.get("asset-root",""));var chef=str(args.get("chef-profile",""));var croc=str(args.get("croc-profile",""))
	if not ck(root_.is_absolute_path() and chef.is_absolute_path() and croc.is_absolute_path() and OS.get_environment("HOME").get_file().begins_with("kx-batch-strikes-"),"isolated actual source/archives"):done();return
	var art=A.new();art.load_local(root_);var m=art.batch
	print("STRIKE_SOURCE ",JSON.stringify({"grades":m.grades.keys(),"counts":m.grades.keys().map(func(k):return m.grades[k].size()),"new_candidates":m.candidate_species,"accepted_source_ids":m.species.keys()}))
	if not ck(C.STRIKES.all(func(k):return m.grades.get(k,{}).size()==9),"seven finite original families each have all nine source ranks"):done();return
	ck(m.candidate_species.keys().filter(func(k):return m.candidate_species[k].id in C.STRIKES).size()==22,"22 proven identity candidate rows independently of actual acquisition")
	ck(not m.species.has("413700") and not m.species.has("312100") and not m.species.has("413100") and not m.species.has("413200") and not m.species.has("402300"),"two special storage mounts, two original birth discrepancies, one original price conflict cannot enter real teaching")
	ck(m.species.has("200600") and m.species.has("100200"),"actual archived two ordinary species eligible exact source")
	for id in C.STRIKES:
		for n in range(1,10):
			var row=m.grades[id][n]
			ck(row==C.row(id,n) and row.cost==C.FACT[id].mp[n-1] and row.route_proof.actions.uHitCount=="1","exact source/cost/one visual beat "+id+"/"+str(n))
			var s=make(m,id,n,2);var u=s.units.pet1
			s.rng.seed=seed_for(int(row.secondary_pct),true) if id==C.TRIPLE else 123+n
			var target="enemy2" if id==C.BREATH else "enemy1";var z=s.act(id,target)
			if not ck(z.ok and u.mp==3000-row.cost and z.events[0].rank==n and z.events[0].source_type==Fixtures[id] and z.events[0].source_route==row.route_proof and z.events[0].art_scope=="owned_divine_batch","one actual in-memory act/cost/proof "+id+"/"+str(n)):continue
			var action=z.events[0];var hits=results(z,id)
			ck(hits.all(func(e):return e.source_pet_uid==u.birth_source_uid and e.rank==n and e.target in action.batch_targets and e.hp_before-e.hp_after==e.amount and e.source_visual_beats==1),"actual HP receipt and body/grade/source once "+id+"/"+str(n))
			if id in C.DEFENSE+C.DOT:
				ck(not hits.is_empty() and hits.all(func(e):var st=E.state(s.units[e.target],id);return not st.is_empty() and st.turns==row.turns and st.percent==row.secondary_pct and (id!=C.BITE or st.basis==e.amount)),"actual selected state after positive loss only "+id+"/"+str(n))
			if id==C.TRIPLE:ck(action.proc_success and action.planned_hits==3 and hits.size()==3 and hits.map(func(e):return e.strike_index)==[1,2,3],"successful single proc produces three real damage packets, no second cost")
			if id==C.BREATH:ck(action.batch_targets==["enemy2","enemy1"] and hits.size()==2 and hits[0].nominal_percent==row.percent and hits[1].nominal_percent==row.rear_pct,"actual local front/rear distinct, exact per-role amount")
			if id==C.PUNCTURE:ck(hits.size()==1 and hits[0].ignore_defense_pct==row.percent and hits[0].effective_defense==roundi(80.*(1.-.01*int(row.percent))),"actual initial defense reduction with untouched raw def")
			if id==C.LIGHTNING:
				ck(hits.size()<=row.targets and hits.map(func(e):return e.target)==action.batch_targets and action.batch_targets.size()<=2 and action.attack_attempts==hits.size(),"chain uses true live unique attempts, original cap "+str(n))
	# State/tick tests in the actual battle engine, from controlled paid stamps.
	var s=make(m,C.BITE,5);var z=s.act(C.BITE,"enemy1");var v=s.units.enemy1
	ck(z.ok and E.state(v,C.BITE).turns==3 and E.state(v,C.BITE).source_status_turns==2,"rank V official priority with raw 2 retained")
	var state=E.state(v,C.BITE);var wanted=roundi(int(state.basis)*.19)
	var hp=int(v.hp);var ev=[]
	for i in 3:E.tick(s,ev,v)
	ck(hp-v.hp==3*wanted and ev.size()==3 and ev.all(func(e):return e.phase=="batch_dot_tick" and e.requested_damage==wanted and e.source_status_group=="Eud_Skill_sy_2") and E.state(v,C.BITE).is_empty(),"actual three receiver packets and removal by source state, no repeat cast")
	s=make(m,C.BITE,5,2,{"bite_duration_mode":"client_status"});z=s.act(C.BITE,"enemy1")
	ck(z.ok and E.state(s.units.enemy1,C.BITE).turns==2,"explicit raw V mode two turns")
	s=make(m,C.BITE,5,2,{"bite_duration_mode":"strict"});ck(not s.act(C.BITE,"enemy1").ok and s.units.pet1.mp==3000,"strict V conflict rejects before MP")
	s=make(m,C.BREATH,1,2,{"breath_mode":"strict"});ck(not s.act(C.BREATH,"enemy2").ok and s.units.pet1.mp==3000,"strict I target-text conflict rejects before MP")
	s=make(m,C.BREATH,9);ck(s.targets(C.BREATH)==["enemy2"] and not s.act(C.BREATH,"enemy1").ok and s.units.pet1.mp==3000,"true rear cannot be selected as front")
	s.units.enemy1.hp=0;z=s.act(C.BREATH,"enemy2");ck(z.ok and z.events[0].batch_targets==["enemy2"] and results(z,C.BREATH).size()==1,"dead rear not replaced with arbitrary unit")
	s=make(m,C.PUNCTURE,9);z=s.act(C.PUNCTURE,"enemy1");v=s.units.enemy1;hp=int(v.hp);v.max_hp=4000;ev=[];E.tick(s,ev,v)
	ck(hp-v.hp==600 and ev[0].source_status_group=="NULL" and ev[0].hp_basis==4000,"original no status media, actual current maxHP damage")
	s=make(m,C.PUNCTURE,9,2,{"dot_hp_basis":"cast_maximum"});z=s.act(C.PUNCTURE,"enemy1");v=s.units.enemy1;hp=int(v.hp);v.max_hp=4000;ev=[];E.tick(s,ev,v)
	ck(hp-v.hp==750 and ev[0].hp_basis==5000,"explicit locked maxHP basis")
	ck(not C.PUNCTURE in Recovery.removable(v,false) and C.PUNCTURE in Recovery.cleanse(v,true) and E.state(v,C.PUNCTURE).is_empty(),"periodic negative existing cleanse only under allowed scope")
	s=make(m,C.CRUSH,9);z=s.act(C.CRUSH,"enemy1");v=s.units.enemy1;var old_def=v.def
	ck(E.defense(v)==56 and old_def==80,"actual reduction layer changes effective not raw defense")
	var old_r=s._pet_rows.fixture[C.CRUSH];var m2=make(m,C.HOLY,1);var holy=m2._pet_rows.fixture[C.HOLY]
	E.apply_strike(m2.units.pet1,v,holy,1)
	ck(E.defense(v)==56 and v.def==old_def,"same kind strongest default, not additive")
	E.state(v,C.CRUSH).policy.defense_stack="multiplicative";E.state(v,C.HOLY).policy.defense_stack="multiplicative"
	ck(E.defense(v)==45,"explicit multiplicative independent layers")
	E.age(v);ck(E.state(v,C.CRUSH).turns==1,"recipient own action ages once")
	E.age(v);ck(E.state(v,C.CRUSH).is_empty() and E.state(v,C.HOLY).is_empty() and E.defense(v)==old_def,"both expire; original raw armor preserved")
	s=make(m,C.TRIPLE,1);s.rng.seed=seed_for(50,false);z=s.act(C.TRIPLE,"enemy1")
	ck(z.ok and not z.events[0].proc_success and results(z,C.TRIPLE).is_empty() and s.units.pet1.mp==2500,"failed proc no damage default, charge once")
	s=make(m,C.TRIPLE,1,2,{"triple_failure":"ordinary_single"});s.rng.seed=seed_for(50,false);z=s.act(C.TRIPLE,"enemy1")
	ck(z.ok and results(z,C.TRIPLE).size()==1 and results(z,C.TRIPLE)[0].nominal_percent==100,"explicit failure mode one basic-strength direct packet")
	s=make(m,C.LIGHTNING,9,10);var best=[]
	for seed in range(1,80):
		s=make(m,C.LIGHTNING,9,10);s.rng.seed=seed;z=s.act(C.LIGHTNING,"enemy1");var h=results(z,C.LIGHTNING)
		if h.size()>best.size():best=h
		if h.size()==5:break
	ck(best.size()==5 and best.map(func(e):return e.nominal_percent).all(func(x):return x>0) and absf(best[-1].nominal_percent-float(130)*pow(.9,4))<.0001 and best.map(func(e):return e.target).size()==5 and not best[-1].target in best.slice(0,4).map(func(e):return e.target),"true random chain reaches five different live targets, progressive attenuation")
	ck(C.row(C.LIGHTNING,6).targets==3 and C.row(C.LIGHTNING,5).targets==4,"source VI genuinely lower cap")
	s=make(m,C.TRIPLE,1);var r=s._pet_rows.fixture[C.TRIPLE];r.source_pet_uid="wrong"
	ck(not s.act(C.TRIPLE,"enemy1").ok and s.units.pet1.mp==3000,"bad stamp rejected before cost")
	ck(not Batch.dispatch(C.BITE,{"kind":"attack"}) and Batch.dispatch(C.BITE,C.row(C.BITE,1)),"new owned bite and old ordinary ID dispatch are distinct")
	# Actual historical ordinary fallback; no owned stamp, no new scope.
	s=make(m,C.BITE,1);s._pet_rows.clear();s.units.pet1.erase(C.KEY);s.units.pet1.source_type="100100"
	if ck(s.book.catalog.skills.has(C.BITE),"old ordinary bite route remains catalog"):
		z=s.act(C.BITE,"enemy1")
		ck(z.ok and z.events[0].get("art_scope","")!="owned_divine_batch" and z.events.any(func(e):return e.get("kind")=="bleed_apply") and E.state(s.units.enemy1,C.BITE).is_empty(),"ordinary bite original branch/bleed, no owned god skill addition")
	var ledger=Birth.new()
	if not ck(ledger.open(root_,"").ok,"actual birth source opens"):done();return
	for entry in [[chef,"hatched_30",C.TRIPLE,"200600"],[croc,"hatched_31",C.BITE,"100200"]]:
		var old=profile(entry[0]);var p=old.duplicate(true);var sha=FileAccess.get_sha256(entry[0]);var proof=m.owned(p,entry[1],ledger);var q=art.offer(p,entry[1],ledger)
		if not ck(not proof.is_empty() and proof.type==entry[3] and q.ok and q.skill==entry[2] and q.batch_rank==1,"true archived original acquisition and own UID I quote "+entry[3]+" "+str(q)):continue
		ck(not FileAccess.file_exists(root_.path_join("c3/monster/"+C.SPEC[entry[3]][2]+"/1.c3")),"actual original body missing; this is not playable real model")
		allow=false;var tx=art.learn(p,q,writer,ledger)
		ck(not tx.ok and p==old,"writer refusal exact no-loss archival clone")
		allow=true;tx=art.learn(p,q,writer,ledger)
		ck(tx.ok and p.gold==old.gold-q.fee and m.rank_of(p.pets[entry[1]])==1 and m.owned(p,entry[1],ledger).uid==proof.uid and p.pets[entry[1]].attrs==old.pets[entry[1]].attrs and p.wins==old.wins,"in-memory paid clone only, exact old identity/values")
		ck(FileAccess.get_sha256(entry[0])==sha,"actual original archival bytes unchanged")
		print("STRIKE_OWNED_PROOF ",JSON.stringify({"type":entry[3],"key":entry[1],"uid":proof.uid,"true_old_sha":sha,"original_gold":old.gold,"quote_fee":q.fee,"controlled":true,"actual_personal_wins":proof.wins,"body_present":false}))
	done()
