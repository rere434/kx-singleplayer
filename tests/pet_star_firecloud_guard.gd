extends SceneTree
## Exact original source + controlled branch witnesses. The seed search in
## this guard is purely fixture testing, never player-world RNG or real wins.
const H=preload("res://game/native_pet_traits.gd")
const F=preload("res://game/pet_star_firecloud.gd")
const S=preload("res://game/pet_star_melee.gd")
const Star=preload("res://game/local_star_assessment.gd")
const Birth=preload("res://game/pet_birth_stats.gd")
const B=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
const Acc=preload("res://game/school_accuracy.gd")
var passed=0
var errors=[]
func _initialize():call_deferred("run")
func ck(ok:bool,m:String)->bool:
	if ok:passed+=1
	else:errors.append(m)
	return ok
func finish():
	print("PET_STAR_FIRECLOUD_GUARD ",JSON.stringify({"passed":passed,"errors":errors}))
	quit(0 if errors.is_empty() else 1)
func set_stamp(u:Dictionary,m,stars:int,mode:String):
	var n=F.gate(stars);var c=m.policy.duplicate(true);c.probability_mode=mode
	var q=F.at(n)
	u.merge({"id":"pet1","side":"ally","source_type":F.TYPE,"source_appearance":F.BODY,"source_pet_id":"fixture-fire","birth_source_uid":"fixture-uid","auto_template":"natural_firecloud","hp":3000,"max_hp":3000,"mp":1000,"max_mp":1000,"atk":250,"def":100,"spd":220,"skills":[]},true)
	u[F.KEY]={"schema":F.SCHEMA,"source_uid":"fixture-uid","source_key":"fixture-fire","source_body":F.BODY,"source_type":F.TYPE,"source_seat":"pet1","source_stars":stars,"original_stars":stars,"gate":n,"facts":q,"chance":F.chance(q,mode),"mana_choice":F.mana_choice(q,c.mana_mode,true),"guide_mp_bridge":true,"mp_delta":F.mana_plan(1000,1000,F.mana_choice(q,c.mana_mode,true).pct,c.rounding).delta,"mp_base":1000,"policy":c}
func fixture(m,stars:int,mode:String,seed_:int):
	var b=B.new();b.setup()
	var sim=Sim.new().setup(b);sim.start({},seed_)
	var u=sim.units.pet1
	set_stamp(u,m,stars,mode)
	var v=sim.units.enemy1;v.hp=5000;v.max_hp=5000;v.core_evade=0
	sim.order=["pet1","hero1","hero2","pet2","enemy1","enemy2"];sim.actor="pet1";sim.pos=0
	return sim
func run():
	var a=OS.get_cmdline_user_args()
	if not ck(a.size()==3 and a[2].length()==64 and FileAccess.get_sha256(a[1])==a[2],"original asset source and exact real prior qualification archive"):finish();return
	var h=H.new();var src=h.load_local(a[0]);var m=h.star_firecloud
	if not ck(src.ok and m.source_sha.length()==64 and m.facts.size()==5 and m.nodes.size()==12 and m.guide_mp_bridge,"actual five independent original roots, all12 actual source nodes "+str(m.facts.keys())+" "+str(m.nodes.keys())):finish();return
	for k in F.FACT:
		ck(not m.facts[k].motion_enabled and m.facts[k].target_family_field==0 and m.facts[k].object_field==0 and m.facts[k].event_group==("eud_skill_62101301_start" if k==F.M1 else "NULL"),"exact source ordinary owner trait target fields and no active media "+k)
	for s in [0,5,10,20,30,40,50,60,70,80,90,92]:
		var q=m.nodes[s];var expect_hand=s>=10
		if not ck(q.accuracy==(10 if expect_hand else 0) and q.guide_chance==(0 if s<20 else 10 if s<40 else 20) and q.client_chance==(0 if s<20 else 20) and q.extra_pct==(20 if s>=20 else 0) and q.client_mp_pct==(0 if s<60 else 10) and q.guide_mp_pct==(0 if s<60 else 10 if s<90 else 20) and (s<90 or q.family=="702" and q.guide_family=="703"),"source true star tier "+str(s)):finish();return
		ck(F.chance(q,"strict")== (0 if s<40 else 20),"strict locks only disputed probability 20-39 "+str(s))
	var raw=JSON.parse_string(FileAccess.get_file_as_string(a[1]));var p=raw.profile;var key=""
	for k in p.pets:
		if p.pets[k].get("type_id")==F.TYPE and p.pets[k].get("deployed",false) and Star.effective(p.pets[k])==21:key=k;break
	if not ck(key!="","actual earlier same identified earned 21-star Firecloud"):finish();return
	var pet=p.pets[key];var ledger=Birth.new()
	if not ck(ledger.open(a[0],"").ok,"exact birth source for genuinely earlier profile"):finish();return
	var u={"id":"pet1","side":"ally","source_type":F.TYPE,"source_appearance":F.BODY,"source_pet_id":key,"birth_source_uid":pet.birth6.uid,"auto_template":"natural_firecloud","max_mp":1000,"mp":1000}
	m.apply_entry(u,p,key,pet,ledger);var real=F.state(u)
	if not ck(not real.is_empty() and real.source_uid==pet.birth6.uid and real.source_stars==21 and real.chance==10 and real.facts.hand_id==F.A and real.facts.proc_id==F.L1 and real.mp_delta==0,"true prior same UID qualifies exactly hand/rank I, no manufactured paid skill/MP at21: "+str(real)):finish();return
	ck(F.accuracy(u,"attack").points==10. and F.accuracy(u,"6101374").id==F.A,"one common original hand hit probability source, no second hit")
	var fake=u.duplicate(true);fake.erase(F.KEY);fake.birth_source_uid="fake";m.apply_entry(fake,p,key,pet,ledger);ck(not fake.has(F.KEY),"wrong specific earlier owner rejected")
	ck(FileAccess.get_sha256(a[1])==a[2],"actual prior file unchanged")
	var sim=fixture(m,21,"official_guide",1);u=sim.units.pet1;var v=sim.units.enemy1
	ck(Acc.chance_terms(u,v,"attack").star_accuracy.id==F.A and Acc.chance_terms(u,v,"attack").accuracy==10.,"unified actual hit terms use one hand root")
	var rng_before=sim.rng.state
	ck(F.primary_bonus(sim,u,v,"attack",250,1,false).is_empty() and sim.rng.state==rng_before,"no roll from secondary book attack (distinct primary flag)")
	ck(F.primary_bonus(sim,u,v,"6101374",250,1,true).is_empty() and sim.rng.state==rng_before,"no unsupported active skill proc or RNG")
	ck(F.primary_bonus(sim,u,v,"attack",250,2,true).is_empty() and sim.rng.state==rng_before,"no double multi-hit proc")
	u.birth_source_uid="wrong";ck(F.primary_bonus(sim,u,v,"attack",250,1,true).is_empty() and sim.rng.state==rng_before,"wrong real actor identity no roll")
	for mode in ["official_guide","client_5670","strict"]:
		var found_proc=false;var found_miss=false
		for seed_ in range(1,160):
			sim=fixture(m,21,mode,seed_);u=sim.units.pet1;v=sim.units.enemy1
			var rng=sim.rng.state
			var z=F.primary_bonus(sim,u,v,"attack",250,1,true)
			if mode=="strict":
				ck(z.is_empty() and sim.rng.state==rng and F.accuracy(u,"attack").points==10.,"strict only locks disputed chance, not known hand source")
				break
			if z.is_empty():continue
			if z.proc:
				found_proc=true
				ck(z.after==300 and z.pre_pipeline_extra==50 and z.extra_pct==20 and z.source_uid=="fixture-uid" and z.chance==(10 if mode=="official_guide" else 20),"controlled accepted roll exactly +20% one existing contact "+mode)
			elif not found_miss:
				found_miss=true
				ck(z.after==250 and z.pre_pipeline_extra==0,"controlled non-proc unchanged "+mode)
			if found_proc and found_miss:break
		if mode!="strict":ck(found_proc and found_miss,"both genuine fixture RNG branches found "+mode)
	# Controlled normal command through real BattleSim. Not a claimed earlier
	# player action: use a deterministic fixture solely to test mechanism.
	var accepted=false
	for seed_ in range(1,180):
		sim=fixture(m,21,"official_guide",seed_);v=sim.units.enemy1
		var z=sim.act("attack","enemy1");var hits=z.events.filter(func(x):return x.kind=="damage" and x.skill=="attack" and x.actor=="pet1" and x.target=="enemy1")
		if not ck(z.ok and hits.size()==1 and hits[0].get("pet_star_hit",{}).get("proof",{}).get("id")==F.A and hits[0].has("pet_star_human"),"one actual controlled sim command, hand and proc result attached, never fake second hit"):finish();return
		var proof=hits[0].pet_star_human
		if proof.proc:
			accepted=true
			ck(proof.after==proof.pre_pipeline_base+proof.pre_pipeline_extra and proof.pre_pipeline_extra==roundi(proof.pre_pipeline_base*.2) and not z.events.any(func(x):return x.kind=="cast" and x.skill in [F.L1,F.L2]),"triggered controlled sim increases single base before reductions, no second/active native motion")
			break
	ck(accepted,"controlled primary command proc exists")
	sim=fixture(m,40,"strict",10)
	ck(F.state(sim.units.pet1).chance==20 and F.accuracy(sim.units.pet1,"attack").points==10.,"agreed 40+ chance remains strict")
	# Upper tiers use exact at() percentage; prior genuine 21★ is NOT
	# reclassified as 60/90 to claim a real acquisition.
	ck(F.at(60).client_mp_pct==10 and F.at(90).client_mp_pct==10 and F.at(90).guide_mp_pct==20 and F.at(40).guide_mp_pct==0,"actual source higher mana tiers and unlinked original 703 difference")
	for mode in ["official_guide","client_5670","strict"]:
		var x=F.mana_choice(F.at(90),mode,true);var pct=20 if mode=="official_guide" else 10 if mode=="client_5670" else 0
		ck(x.pct==pct and F.mana_plan(1000,1000,pct,"nearest").maximum==1000+10*pct and F.mana_plan(1000,800,pct,"nearest").current==800,"controlled ninety mana mode, full spawn and non-full no gift "+mode)
	ck(F.mana_choice(F.at(90),"official_guide",false).pct==0 and F.mana_choice(F.at(60),"strict",false).pct==10,"missing approved guide bridge fails closed, known agreeing sixty remains")
	finish()
