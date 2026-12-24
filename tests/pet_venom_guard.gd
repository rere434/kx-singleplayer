extends SceneTree
const V=preload("res://game/pet_venom_art.gd")
const P=preload("res://fx/pet_venom_presentation.gd")
const A=preload("res://game/pet_arts.gd")
const Helper=preload("res://game/native_pet_traits.gd")
const B=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
const Recovery=preload("res://game/school_recovery.gd")
const Draught=preload("res://game/sleep_draughts.gd")
const Bridge=preload("res://game/control_resistance_bridge.gd")
var errors=[]
var checks=0
func _initialize():call_deferred("run")
func ck(ok:bool,msg:String):
	checks+=1
	if not ok:errors.append(msg)
func finish():
	print("PET_VENOM_GUARD ",JSON.stringify({"passed":checks-errors.size(),"errors":errors}));quit(0 if errors.is_empty() else 1)
func seed_for(count:int,success:bool)->int:
	var r=RandomNumberGenerator.new()
	for n in range(1,50000):
		r.seed=n;var ok=true
		for _i in count:
			if (r.randi_range(1,100)<=50)!=success:ok=false;break
		if ok:return n
	return 0
# Synthetic mechanics/receipt fixture; the real cloud original bodies are
# absent, so these are never presented as actual paid pet battles.
func fixture(model,sid:String,n:int):
	var b=B.new();b.setup();var sim=Sim.new().setup(b);sim.start({},21)
	var u:Dictionary=sim.units.pet1;var r:Dictionary=model.grades[n].duplicate(true)
	var body="monster_"+V.SPEC[sid][1];var uid="fixture-"+sid
	u.merge({"source_type":sid,"source_appearance":body,"auto_template":"hatched_catalog","birth_source_uid":uid,"source_pet_id":"fixture","mp":3000,"max_mp":3000,"skills":[V.ID]},true)
	r.merge({"appearance":body,"species_id":sid,"policy":model.policy.duplicate(),"source_pet_uid":uid,"source_pet_key":"fixture"},true)
	u[V.KEY]={"id":V.ID,"rank":n,"uid":uid,"type":sid,"body":body,"key":"fixture","policy":r.policy.duplicate(true),"source_route":r.route_proof.duplicate(true)}
	sim._pet_rows["fixture"]={V.ID:r}
	var ordinary=sim.units.enemy1.duplicate(true)
	for i in range(1,11):
		var key="enemy"+str(i);var v=ordinary.duplicate(true);v.id=key;v.hp=1000;v.max_hp=1000;sim.units[key]=v
	sim.order=["pet1","hero1","hero2","pet2"]
	for i in range(1,11):sim.order.append("enemy"+str(i))
	sim.actor="pet1";sim.pos=0
	return sim
func looks(s)->Dictionary:
	var out={}
	for k in s.units:out[k]=s.units[k].source_appearance
	return out
func applications(z:Dictionary)->Array:return z.events.filter(func(e):return e.get("skill")==V.ID and e.has("application_result"))
func ticks(e:Array)->Array:return e.filter(func(x):return x.get("skill")==V.ID and x.get("phase")=="venom_tick" and x.kind=="damage")
func set_policy(s,patch:Dictionary):
	s._pet_rows.fixture[V.ID].policy.merge(patch,true);s.units.pet1[V.KEY].policy=s._pet_rows.fixture[V.ID].policy.duplicate(true)
func reset_turn(s):
	s.actor="pet1";s.pos=0
func run():
	var source=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):source=a.trim_prefix("--asset-root=")
	var art=A.new();art.load_local(source);var model=art.venom
	ck(model.species.size()==2 and model.grades.size()==9 and art.rows.size()==2 and art.spring.grades.size()==9,"exact two species, nine separate original ranks, older roots unchanged "+str(model.grades.keys()))
	if model.grades.size()!=9:finish();return
	for n in range(1,10):
		var r=model.grades[n]
		ck(P.route_ok(r.route_proof) and r.cost==V.MP[n-1] and r.percent==V.PCT[n-1] and r.targets==n+1 and r.turns==2 and r.chance_pct==50 and r.camera_source==P.CAMERA,"actual source rank "+str(n))
	var h=Helper.new();h.c.root_path=source;h.c._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var pet=h.blob("ini/EudemonType.ini");var ex=h.sections(h.blob("ini/MagicExplain.ini"),{V.ID:true})[V.ID]
	var magic=h.blob("ini/sdb_tsv/MagicType.tsv").get_string_from_utf8().trim_prefix("\uFEFF").split("\n",false);var st=h.blob("ini/sdb_tsv/SkillStatus.tsv").get_string_from_utf8().trim_prefix("\uFEFF").split("\n",false)
	var dup=magic.duplicate()
	for line in magic:
		if line.begins_with(V.ID+"\t4\t"):dup.append(line);break
	model.index(source,h,pet,ex,dup,st);ck(model.grades.size()==3,"duplicate IV refuses further grade")
	var bad=ex.duplicate();bad.Explain7+="?"
	model.index(source,h,pet,bad,magic,st);ck(model.grades.size()==6,"different source wording locks VII")
	var unexpected=st.duplicate();unexpected.append(V.ID+"01\tNULL")
	model.index(source,h,pet,ex,magic,unexpected);ck(model.grades.is_empty(),"unexpected source state not treated as known poison media")
	model.index(source,h,pet,ex,magic,st)
	for sid in V.SPEC:
		for n in range(1,10):
			var s=fixture(model,sid,n);var pre=s.snapshot();var before=looks(s)
			s.rng.seed=seed_for(n+1,true)
			var z=s.act(V.ID,"enemy1");var app=applications(z)
			ck(z.ok and app.size()==n+1 and app.all(func(e):return e.application_result=="applied" and e.rank==n and e.percent==V.PCT[n-1] and e.source_pet_uid=="fixture-"+sid) and s.units.pet1.mp==3000-V.MP[n-1] and ticks(z.events).is_empty(),"actual action cost, targets 2 to 10, no early direct/tick HP "+sid+"/"+str(n))
			var count=0
			for v in s.units.values():
				if not V.state(v).is_empty():count+=1
			ck(count==n+1 and s.units.enemy1.hp==1000 and V.state(s.units.enemy1).turns==2,"only actual spell targets have 2 remaining turns")
			var route=model.grades[n].route_proof;var plan=P.plan(pre,before,z.events,0,route)
			ck(plan.get("hits",[]).size()==n+1 and plan.get("beats")==1,"original 4 groups and actual contact proof once")
			var malformed=z.events.duplicate(true);malformed[1].source_pet_uid="different"
			ck(P.plan(pre,before,malformed,0,route).is_empty(),"not wrong source UID")
			var e: Array=[];var victim=s.units.enemy1;var tpre=s.snapshot()
			V.tick(s,e,victim);V.tick(s,e,victim)
			var t=ticks(e);var amount=10*V.PCT[n-1]
			ck(t.size()==2 and t[0].amount==amount and t[1].amount==amount and victim.hp==1000-2*amount and V.state(victim).is_empty() and P.tick_ok(tpre,before,t[0]),"exact two actual personal ticks, no extra hit or lingering state")
	var s=fixture(model,"101000",1);s.rng.seed=seed_for(2,false);var pre=s.snapshot();var z=s.act(V.ID,"enemy1")
	ck(z.ok and applications(z).size()==2 and applications(z).all(func(e):return e.application_result=="proc_failed") and V.state(s.units.enemy1).is_empty() and P.plan(pre,looks(s),z.events,0,model.grades[1].route_proof).get("results",[]).size()==2,"no-hit chance still has real attempts, no state")
	s=fixture(model,"200300",9);set_policy(s,{"chance_scope":"shared"});var rng=RandomNumberGenerator.new();var seed=seed_for(1,true);s.rng.seed=seed;rng.seed=seed;rng.randi_range(1,100);z=s.act(V.ID,"enemy1")
	ck(s.rng.state==rng.state and applications(z).size()==10 and applications(z).all(func(e):return e.proc_roll==applications(z)[0].proc_roll),"one shared success roll only, local explicit")
	s=fixture(model,"101000",1);set_policy(s,{"initial_tick":"immediate_then_next","mitigation":"raw"});s.rng.seed=seed_for(2,true);z=s.act(V.ID,"enemy1")
	ck(ticks(z.events).size()==2 and ticks(z.events).all(func(e):return e.tick_timing=="immediate" and e.amount==100) and V.state(s.units.enemy1).turns==1,"optional immediate tick consumes exactly first of two")
	var e=[];V.tick(s,e,s.units.enemy1);ck(ticks(e).size()==1 and s.units.enemy1.hp==800 and V.state(s.units.enemy1).is_empty(),"only second tick after optional immediate")
	s=fixture(model,"200300",1);s.rng.seed=seed_for(2,true);s.act(V.ID,"enemy1");V.tick(s,[],s.units.enemy1);reset_turn(s);s.rng.seed=seed_for(2,true);z=s.act(V.ID,"enemy1")
	ck(V.state(s.units.enemy1).turns==2 and applications(z)[0].refreshed,"same root successful refresh replaces single state, no stack")
	s=fixture(model,"200300",1);set_policy(s,{"refresh":"keep_existing"});s.rng.seed=seed_for(2,true);s.act(V.ID,"enemy1");V.tick(s,[],s.units.enemy1);reset_turn(s);s.rng.seed=seed_for(2,true);pre=s.snapshot();z=s.act(V.ID,"enemy1")
	ck(V.state(s.units.enemy1).turns==1 and not applications(z)[0].refreshed and P.plan(pre,looks(s),z.events,0,model.grades[1].route_proof).get("hits",[]).is_empty(),"alternate keep old poison, no new hit")
	s=fixture(model,"101000",9);s.rng.seed=seed_for(10,true);s.act(V.ID,"enemy1");var v=s.units.enemy1;v.max_hp=2000;e=[];V.tick(s,e,v)
	ck(ticks(e)[0].amount==300 and ticks(e)[0].hp_basis==2000,"current actual maximum at each tick")
	s=fixture(model,"101000",9);set_policy(s,{"hp_basis":"cast_maximum"});s.rng.seed=seed_for(10,true);s.act(V.ID,"enemy1");v=s.units.enemy1;v.max_hp=2000;e=[];V.tick(s,e,v)
	ck(ticks(e)[0].amount==150 and ticks(e)[0].hp_basis==1000,"explicit cast-time maximum option")
	s=fixture(model,"101000",1);s.rng.seed=seed_for(2,true);s.act(V.ID,"enemy1");v=s.units.enemy1;v.hp=20;e=[];V.tick(s,e,v)
	ck(v.hp==0 and V.state(v).is_empty() and ticks(e)[0].amount==20 and e.any(func(x):return x.kind=="defeat" and x.skill==V.ID),"lethal actual cap removes state before any revival")
	s=fixture(model,"101000",1);s.rng.seed=seed_for(2,true);s.act(V.ID,"enemy1");v=s.units.enemy1;var hp=v.hp;v.birth_source_uid="replacement";e=[];V.tick(s,e,v)
	ck(v.hp==hp and e.is_empty() and not v.has(V.STATE),"same-looking changed target UID cannot inherit state")
	s=fixture(model,"101000",1);s.rng.seed=seed_for(2,true);s.act(V.ID,"enemy1");v=s.units.enemy1;s.units.pet1.hp=0;e=[];V.tick(s,e,v)
	ck(ticks(e).size()==1 and ticks(e)[0].source_pet_uid=="fixture-101000","already applied status keeps original source after that source's death, no borrowed cast")
	s=fixture(model,"101000",1);s.rng.seed=seed_for(2,true);s.act(V.ID,"enemy1");v=s.units.enemy1
	ck("6101362" in Recovery.removable(v,true) and "6101362" in Recovery.cleanse(v,true) and not v.has(V.STATE),"existing explicit DOT cleanse clears exactly the real new state")
	s=fixture(model,"101000",1);v=s.units.pet1;v.assist_uid="fixture-101000"
	v.poison_draught={"item":"1100070","roster":"fixture","uid":"fixture-101000","points":20,"pct":100,"started":1,"expires":12}
	e=[];ck(Draught.bonus_pct(v,1,"poison")==100 and Bridge.resists_poison(s,e,s.units.enemy1,v,V.ID) and e.size()==1 and e[0].skill==V.ID and e[0].poison_draught_pct==100,"controlled real configured anti-toxin proof accepts actual new root, no impersonation")
	s=fixture(model,"101000",1);s.units.pet1.mp=899;var before=s.snapshot();z=s.act(V.ID,"enemy1")
	ck(not z.ok and s.snapshot()==before,"insufficient actual MP atomically refuses")
	s=fixture(model,"101000",1);s.units.pet1.birth_source_uid="replaced";ck(s.targets(V.ID).is_empty() and not s.act(V.ID,"enemy1").ok,"wrong source pair cannot cast through any sample route")
	finish()
