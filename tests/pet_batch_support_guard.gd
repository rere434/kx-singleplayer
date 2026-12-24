extends SceneTree
## One batch checks all 63 real source rows and controlled battle consumers.
## A genuine archived owner is read-only; no real body/purchase is synthesized.
const C=preload("res://game/pet_batch_art_contract.gd")
const E=preload("res://game/pet_batch_art_effects.gd")
const A=preload("res://game/pet_arts.gd")
const B=preload("res://game/pet_batch_arts.gd")
const D=preload("res://game/pet_batch_dispel.gd")
const S=preload("res://game/pet_batch_support.gd")
const Birth=preload("res://game/pet_birth_stats.gd")
const DB=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
const Cap=preload("res://game/school_vital_layers.gd")
const Dual=preload("res://game/school_combat_dual_attributes.gd")
const Recovery=preload("res://game/school_recovery.gd")
const Core=preload("res://game/pet_core.gd")
const F={C.PURIFY:"111300",C.HEAL_BOOST:"211200",C.DEF_BOOST:"201800",C.CRIT_BOOST:"403100",C.MANA_RESTORE:"211700",C.DAMAGE_BOOST:"202040",C.MANA_DRAIN:"301200"}
var checks=0;var errors=[];var allow=false;var writer_requests=0
func _initialize():call_deferred("run")
func ck(ok:bool,msg:String)->bool:
	checks+=1
	if not ok:errors.append(msg);printerr("FAIL ",msg)
	return ok
func done():
	print("PET_BATCH_SUPPORT_GUARD ",JSON.stringify({"checks":checks,"failed":errors,"controlled":true,"real_account_writes":0,"writer_requests":writer_requests}))
	quit(0 if errors.is_empty() else 1)
func writer(_p:Dictionary)->Dictionary:writer_requests+=1;return {"ok":allow}
func seed_for(chance:int,n:int,success:bool)->int:
	var rng=RandomNumberGenerator.new()
	for seed in range(1,100000):
		rng.seed=seed;var good=true
		for i in n:
			if (rng.randi_range(1,100)<=chance)!=success:good=false;break
		if good:return seed
	return 0
func make(m,id:String,n:int,count:int=6,patch:Dictionary={}):
	var rb=DB.new();rb.setup();var s=Sim.new().setup(rb);s.start({},21)
	var sid=F[id];var u=s.units.pet1;var body="monster_"+C.SPEC[sid][2];var uid="fixture-"+sid
	u.merge({"source_type":sid,"source_appearance":body,"auto_template":"hatched_catalog","birth_source_uid":uid,"source_pet_id":"fixture","atk":400,"hp":5000,"max_hp":5000,"mp":5000,"max_mp":5000,"skills":[id]},true)
	var r=m.grades[id][n].duplicate(true);var policy=m.policy.duplicate(true);policy.merge(patch,true)
	r.merge({"appearance":body,"species_id":sid,"source_pet_key":"fixture","source_pet_uid":uid,"policy":policy},true)
	u[C.KEY]=r.duplicate(true);s._pet_rows["fixture"]={id:r};s.rng.seed=seed_for(40,5,true)
	var foe=s.units.enemy1.duplicate(true)
	for k in s.units.keys():
		if str(k).begins_with("enemy"):s.units.erase(k)
	for i in range(1,count+1):
		var key="enemy"+str(i);var v=foe.duplicate(true);v.id=key;v.hp=5000;v.max_hp=5000;v.def=80;v.mp=3500;v.max_mp=4000;v.core_evade=0;v.formation=2;v.formation_rate=.2;v.weak=2;v.core_reduce=0;v.guard=true;v.erase("physical_slot");s.units[key]=v
		v.erase("original_monster_target");v.erase("original_monster_type")
	for k in ["hero1","hero2","pet2"]:
		s.units[k].hp=4000;s.units[k].max_hp=5000;s.units[k].mp=100;s.units[k].max_mp=5000;s.units[k].def=80
	s.order=["pet1","hero1","hero2","pet2"]
	for i in range(1,count+1):s.order.append("enemy"+str(i))
	s.actor="pet1";s.pos=0;return s
func records(z:Dictionary,id:String)->Array:return z.get("events",[]).filter(func(e):return e.get("skill")==id and e.get("kind") in ["buff","dispel","resist","restore_mp","drain_mp"])
func profile(path:String)->Dictionary:
	var d=JSON.parse_string(FileAccess.get_file_as_string(path));return d.get("profile",{}) if d is Dictionary else {}
func run():
	var args={}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and a.contains("="):var i=a.find("=");args[a.substr(2,i-2)]=a.substr(i+1)
	var root_=str(args.get("asset-root",""));var archive=str(args.get("archive-profile",""))
	if not ck(root_.is_absolute_path() and archive.is_absolute_path() and OS.get_environment("HOME").get_file().begins_with("kx-batch-support-"),"isolated actual source/old profile"):done();return
	var art=A.new();art.load_local(root_);var m=art.batch
	print("SUPPORT_SOURCE ",JSON.stringify({"ranks":m.grades.keys().map(func(id):return [id,m.grades[id].size()]),"support_candidates":m.candidate_species.keys().filter(func(k):return m.candidate_species[k].id in C.SUPPORT),"source_pass":m.species.keys().filter(func(k):return m.species[k].id in C.SUPPORT)}))
	if not ck(C.SUPPORT.all(func(id):return m.grades.get(id,{}).size()==9),"seven exact support/resource roots, all 63 original grade rows"):done();return
	ck(m.candidate_species.keys().filter(func(k):return m.candidate_species[k].id in C.SUPPORT).size()==8,"eight independent official/direct species candidates")
	ck(not m.species.has("312200") and not m.species.has("200800"),"raw same skill ID flying carpet and corrupt official not legitimate god-skill owners")
	ck(m.species.has("201800") and m.species.has("403100") and m.species.has("202040"),"three genuine historic archive species source checked")
	for id in C.SUPPORT:
		for n in range(1,10):
			var row=m.grades[id][n]
			ck(row==C.row(id,n) and row.cost==C.FACT[id].mp[n-1] and row.route_proof.actions.uHitCount=="1" and row.route_proof.actions.uHitAction=="0","actual exact source and one visual beat "+id+"/"+str(n))
			var s=make(m,id,n);var u=s.units.pet1;var target="hero1" if id in C.BOOST+[C.MANA_RESTORE] else "enemy1"
			var ui=s.actions().filter(func(x):return x.id==id)
			ck(ui.size()==1 and ui[0].enabled and target in s.targets(id),"actual legal strict menu before UI decorations "+id+"/"+str(n))
			var z=s.act(id,target)
			if not ck(z.ok and u.mp==5000-row.cost and z.events[0].rank==n and z.events[0].source_type==F[id] and z.events[0].source_route==row.route_proof and z.events[0].art_scope=="owned_divine_batch","actual one valid controlled cast and one true MP debit "+id+"/"+str(n)):continue
			var action=z.events[0];var rr=records(z,id)
			var cap=C.target_cap(row,m.policy);var expected=mini(cap,3 if id==C.MANA_RESTORE else 4 if id in C.BOOST else 6)
			ck(action.batch_targets==action.support_targets and action.target_count==expected and action.effective_target_cap==cap and rr.size()==expected and rr.all(func(e):return e.rank==n and e.source_pet_uid==u.birth_source_uid and e.target in action.batch_targets),"actual selected target source result "+id+"/"+str(n))
			if id in C.BOOST:
				ck(rr.all(func(e):var q=E.state(s.units[e.target],id);return q.get("rank")==n and q.get("turns")==2 and q.get("percent")==row.percent and e.stat==S.stat(id) and e.refreshed),"actual positive two-own-turn layer only on live selected bodies")
			elif id==C.PURIFY:
				ck(rr.all(func(e):return e.success and e.chance_pct==row.percent and not e.target_is_original_monster and "100001" in e.removed and s.units[e.target].formation==0 and s.units[e.target].weak==2 and s.units[e.target].guard),"real known positive status removed, negative & action guard unchanged")
			elif id==C.MANA_DRAIN:
				ck(rr[0].before_mp-rr[0].after_mp==row.percent and rr[0].after_mp==s.units.enemy1.mp and rr[0].source_status_turns==0 and E.state(s.units.enemy1,id).is_empty() and s.units.enemy1.hp==5000,"actual current MP loss, no HP or timed status")
			else:
				ck(not u.id in action.batch_targets and rr.all(func(e):return e.after_mp-e.before_mp==row.percent and e.after_mp==s.units[e.target].mp) and action.source_camera==row.source_camera,"actual resource restore only legitimate other live targets; original camera metadata")
	var s=make(m,C.PURIFY,9,6,{"purify_mode":"client_explain"});var z=s.act(C.PURIFY,"enemy1")
	ck(z.ok and z.events[0].target_count==5 and z.events[0].guide_targets==3 and z.events[0].client_targets==5,"explicit raw client target count; both source facts preserved")
	s=make(m,C.PURIFY,4,6,{"purify_mode":"strict"})
	ck(not s.act(C.PURIFY,"enemy1").ok and s.units.pet1.mp==5000,"strict target conflict no charge")
	s=make(m,C.PURIFY,1);s.rng.seed=seed_for(40,3,false);z=s.act(C.PURIFY,"enemy1")
	ck(z.ok and records(z,C.PURIFY).all(func(e):return not e.success and e.removed.is_empty() and s.units[e.target].formation==2),"true failed draws preserve all positives")
	s=make(m,C.PURIFY,1,6,{"purify_chance":"shared"});var actual_sid=str(art.monster_types.keys()[0]);s.book.pet_arts.monster_types=art.monster_types.duplicate()
	var monster=s.units.enemy1;monster.source_type=actual_sid;monster.original_monster_target=true;monster.original_monster_type=actual_sid;monster.source_pet_id=""
	s.units.enemy2.source_type=actual_sid;s.units.enemy2.source_appearance=monster.source_appearance # same visual/type without true provenance is not a monster fact
	s.rng.seed=seed_for(40,1,false)
	z=s.act(C.PURIFY,"enemy1");var rr=records(z,C.PURIFY)
	ck(rr.size()==3 and rr[0].target_is_original_monster and rr[0].chance_pct==70 and rr[0].original_monster_type==actual_sid and not rr[1].target_is_original_monster and rr[1].chance_pct==40 and rr.all(func(e):return e.roll==rr[0].roll),"explicit shared draw but independently verified original monster chance; appearance not proof")
	# The actual cap/dual consumers safely remove only positive temporary layers.
	s=make(m,C.PURIFY,9);var v=s.units.enemy1
	Cap.set_status(v,"200000",3,20,true)
	Cap.set_status(v,"300000",3,-10,true)
	Dual.set_status(v,{"scope":"attack_defense_pct","turns":2,"percent":20,"rank":1,"rounding":"nearest"},true,Dual.POS)
	Dual.set_status(v,{"scope":"attack_defense_pct","turns":2,"percent":-10,"rank":1,"rounding":"nearest"},true,Dual.ID)
	v.school_support_status["200007"]={"turns":2,"percent":10}
	v.school_support_status["unknown_fixture"]={"turns":2,"percent":9}
	v.penglai_guardians=2;v.penglai_guardians_pct=10;v.core_reduce=25
	var old_max=int(v.max_hp);var old_def=int(v.def);var neg=Cap.states(v)["300000"].duplicate(true)
	z=s.act(C.PURIFY,"enemy1");rr=records(z,C.PURIFY)
	ck(z.ok and ["200000","200114","200007","200005","100001"].all(func(k):return k in rr[0].removed) and v.max_hp<old_max and v.def<old_def and Cap.states(v)["300000"]==neg and not Dual.state(v,Dual.ID).is_empty(),"actual known positive cap/dual/temporary removal recomposes real stats, no old negative loss")
	ck(v.core_reduce==25 and v.weak==2 and v.guard and v.school_support_status.has("unknown_fixture"),"permanent innate grade/action defense/unknown state not erased")
	s=make(m,C.MANA_RESTORE,9);s.units.hero1.mp=4980;s.units.hero2.hp=0;z=s.act(C.MANA_RESTORE,"hero1")
	ck(z.ok and z.events[0].batch_targets==["hero1","pet2"] and records(z,C.MANA_RESTORE)[0].amount==20 and s.units.hero1.mp==5000 and s.units.pet1.mp==800,"actual missing MP cap, dead target excluded; no self-refund")
	s=make(m,C.MANA_RESTORE,1);ck(not s.act(C.MANA_RESTORE,"pet1").ok and s.units.pet1.mp==5000,"self not a teammate for this spell")
	for k in ["hero1","hero2","pet2"]:s.units[k].hp=0
	var ui=s.actions().filter(func(x):return x.id==C.MANA_RESTORE);ck(ui.size()==1 and not ui[0].enabled and s.targets(C.MANA_RESTORE).is_empty(),"no living teammate disables actual menu")
	s=make(m,C.MANA_DRAIN,9,6,{"mana_drain_mode":"client_status"});z=s.act(C.MANA_DRAIN,"enemy1")
	ck(z.ok and s.units.enemy1.mp==1500 and z.events[0].source_mp_amount==2000 and z.events[0].guide_mp_amount==3000,"actual raw zero-turn version differs correctly from official")
	s=make(m,C.MANA_DRAIN,6,6,{"mana_drain_mode":"strict"})
	ck(not s.act(C.MANA_DRAIN,"enemy1").ok and s.units.pet1.mp==5000,"strict raw amount conflict before cost")
	s=make(m,C.MANA_DRAIN,9);s.units.enemy1.mp=17;z=s.act(C.MANA_DRAIN,"enemy1")
	ck(z.ok and s.units.enemy1.mp==0 and records(z,C.MANA_DRAIN)[0].amount==17 and s.units.enemy1.hp==5000,"zero floor and actual resource receipt, not a fabricated 3000 HP hit")
	s=make(m,C.HEAL_BOOST,9);z=s.act(C.HEAL_BOOST,"hero1");v=s.units.hero1;v.hp=4200;var e=[]
	Core.heal(s,e,s.units.hero2,v,{"id":"6197192","heal_cap":400})
	ck(z.ok and v.hp==4800 and e[0].amount==600 and E.heal(v,80,"medicine")==80 and E.heal(v,80,"drain")==80,"existing actual core heal consumer boosts once, default medicine/drain unchanged")
	var state=E.state(v,C.HEAL_BOOST);state.policy.heal_boost_scope="all_living_recovery"
	ck(E.heal(v,80,"medicine")==120 and E.heal(v,80,"drain")==120,"explicit broad recovery mode")
	v.weak=2;ck("weak" in Recovery.cleanse(v,true) and not E.state(v,C.HEAL_BOOST).is_empty(),"negative cleanse leaves positive")
	E.age(v);ck(E.state(v,C.HEAL_BOOST).turns==1,"actual positive expiry per recipient turn")
	E.age(v);ck(E.state(v,C.HEAL_BOOST).is_empty() and E.heal(v,80)==80,"no lasting heal or stats after expiry")
	s=make(m,C.DEF_BOOST,9);z=s.act(C.DEF_BOOST,"hero1");v=s.units.hero1
	ck(z.ok and E.defense(v)==104 and v.def==80 and E.defense(v,75)==26,"effective armor boost, raw armor unchanged, later ignore applies to actual effective value")
	var other=v.duplicate(true);other.source_appearance="different_body"
	ck(E.state(other,C.DEF_BOOST).is_empty() and E.defense(other)==80,"same slot replacement not the source body")
	s=make(m,C.CRIT_BOOST,9);z=s.act(C.CRIT_BOOST,"hero1");v=s.units.hero1
	var base=float(s._v.crit_chance);var boosted=E.crit_chance(v,base);var unbuffed=v.duplicate(true);unbuffed.erase(C.STATUS)
	var test_seed=0;var probe=RandomNumberGenerator.new()
	for seed in range(1,10000):
		probe.seed=seed;var r=probe.randf()
		if r>=base and r<boosted:test_seed=seed;break
	s.rng.seed=test_seed;var plain=s._damage(unbuffed,s.units.enemy1,1.);var after_rng=s.rng.state
	s.rng.seed=test_seed;var crit=s._damage(v,s.units.enemy1,1.)
	ck(z.ok and absf(boosted-clampf(base+.30,0.,1.))<.0001 and test_seed>0 and s.rng.state==after_rng and absf(float(crit)-float(plain)*float(s._v.crit_multiplier))<=2.0,"actual single RNG critical draw boosted by exact percentage points")
	s=make(m,C.DAMAGE_BOOST,9);z=s.act(C.DAMAGE_BOOST,"hero1");v=s.units.hero1;var foe=s.units.enemy1
	e=[];s._apply(e,v,foe,"attack",100)
	var actual=e.filter(func(x):return x.get("kind")=="damage" and x.get("skill")=="attack")
	ck(z.ok and actual.size()==1 and actual[0].divine_damage_boost.before==100 and actual[0].divine_damage_boost.after==120,"one genuine direct damage pipeline multiplies once, receipt retains exact before/after")
	ck(E.outgoing(v,foe,"100027",100).is_empty() and E.outgoing(v,s.units.hero2,"attack",100).is_empty(),"literal current HP cut and same-side attacks excluded")
	E.state(v,C.DAMAGE_BOOST).policy.direct_boost_scope="basic_only"
	ck(E.outgoing(v,foe,"attack",100).after==120 and E.outgoing(v,foe,"100003",100).is_empty(),"explicit narrower direct boost")
	s=make(m,C.DAMAGE_BOOST,1);s._pet_rows.fixture[C.DAMAGE_BOOST].source_pet_uid="wrong"
	ck(not s.act(C.DAMAGE_BOOST,"hero1").ok and s.units.pet1.mp==5000,"invalid UID/stamp no cost")
	ck(not B.dispatch(C.PURIFY,{"kind":"ordinary"}) and not B.dispatch(C.MANA_RESTORE,{"kind":"ordinary"}) and not B.dispatch(C.BITE,{"kind":"ordinary"}),"same original raw ID without paid owned row never enters new god-skill scope")
	var ledger=Birth.new()
	if not ck(ledger.open(root_,"").ok,"actual birth source opens"):done();return
	for ent in [["hatched_17",C.DAMAGE_BOOST,"202040"],["hatched_19",C.CRIT_BOOST,"403100"],["hatched_20",C.DEF_BOOST,"201800"]]:
		var old=profile(archive);var p=old.duplicate(true);var sha=FileAccess.get_sha256(archive);var proof=m.owned(p,ent[0],ledger);var q=art.offer(p,ent[0],ledger)
		if not ck(not proof.is_empty() and proof.type==ent[2] and proof.wins==0 and q.ok and q.skill==ent[1] and q.batch_rank==1,"real old acquisition/UID and exact I quote "+ent[2]+" "+str(q)):continue
		ck(not FileAccess.file_exists(root_.path_join("c3/monster/"+C.SPEC[ent[2]][2]+"/1.c3")),"original body absent from cloud: not true action proof")
		allow=false;var tx=art.learn(p,q,writer,ledger)
		ck(not tx.ok and p==old,"writer refusal leaves entire archival clone")
		allow=true;tx=art.learn(p,q,writer,ledger)
		ck(tx.ok and p.gold==old.gold-q.fee and m.rank_of(p.pets[ent[0]])==1 and m.owned(p,ent[0],ledger).uid==proof.uid and p.wins==old.wins,"candidate actual I payment only in memory")
		ck(not art.next_rank(p,ent[0],ledger).ok and FileAccess.get_sha256(archive)==sha,"true zero personal wins II blocked, archive bytes unchanged")
		print("SUPPORT_OWNED_PROOF ",JSON.stringify({"key":ent[0],"type":ent[2],"uid":proof.uid,"true_old_sha":sha,"gold":old.gold,"quote_fee":q.fee,"true_personal_wins":proof.wins,"body_present":false,"controlled":true}))
	done()
