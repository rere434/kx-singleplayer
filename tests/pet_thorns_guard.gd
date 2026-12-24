extends SceneTree
const T=preload("res://game/pet_thorns_art.gd")
const Art=preload("res://game/pet_arts.gd")
const H=preload("res://game/native_pet_traits.gd")
const Birth=preload("res://game/pet_birth_stats.gd")
const Book=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
var errors=[]
var checks=0
func _initialize():call_deferred("run")
func ck(ok:bool,n:String):
	checks+=1
	if not ok:errors.append(n)
func finish():
	print("PET_THORNS_GUARD ",JSON.stringify({"passed":checks-errors.size(),"errors":errors}));quit(0 if errors.is_empty() else 1)
func seed_for(pct:int,count:int,pass_:bool=true)->int:
	var r=RandomNumberGenerator.new()
	for s in range(1,40000):
		r.seed=s;var good=true
		for n in count:
			if (r.randi_range(1,100)<=pct)!=pass_:good=false
		if good:return s
	return 0
# Explicit controlled body/state fixture ONLY to test finite battle math.
# Not the cloud original model, not a real caught/hatched or played pet.
func fixture(rank_:int=9):
	var b=Book.new();b.setup();var s=Sim.new().setup(b);s.start({},123)
	var v:Dictionary=s.units.pet1;var u:Dictionary=s.units.enemy1
	v.merge({"source_pet_id":"test-egg","source_type":T.TYPE,"source_appearance":T.BODY,"auto_template":"hatched_catalog","birth_source_uid":"test-owned-lamp-uid","hp":1000,"max_hp":1000},true)
	v[T.KEY]={"id":T.ID,"rank":rank_,"uid":v.birth_source_uid,"type":T.TYPE,"body":T.BODY,"key":v.source_pet_id,"chance":T.CHANCE[rank_-1],"pct":T.PCT[rank_-1],"policy":T.settings()}
	u.hp=1000;u.max_hp=1000
	return s
func received(s,e:Array,amount:int=100,segments:int=1,id:String="attack")->bool:return s._apply(e,s.units.enemy1,s.units.pet1,id,amount,segments)
func reflected(e:Array)->Array:return e.filter(func(r):return r.kind=="damage" and r.skill==T.ID and r.get("phase")=="thorns_reflected")
func run():
	var source=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):source=a.trim_prefix("--asset-root=")
	var a=Art.new();a.load_local(source);var t=a.thorn
	ck(t.has_species(T.TYPE) and t.grades.size()==9 and t.species[T.TYPE].body==T.BODY and a.rows.size()==2 and a.native.grades.size()==9,"actual nine source grades, correct unique original body, existing active/native distinct")
	if t.grades.size()!=9:finish();return
	var h=H.new();h.c.root_path=source;h.c._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var pet=h.blob("ini/EudemonType.ini");var ex=h.sections(h.blob("ini/MagicExplain.ini"),{T.ID:true})[T.ID]
	var magic=h.blob("ini/sdb_tsv/MagicType.tsv").get_string_from_utf8().trim_prefix("\uFEFF").split("\n",false)
	var st=h.blob("ini/sdb_tsv/SkillStatus.tsv").get_string_from_utf8().trim_prefix("\uFEFF").split("\n",false)
	for n in range(1,10):
		var r:Dictionary=t.grades[n]
		ck(r.chance==T.CHANCE[n-1] and r.reflect_pct==T.PCT[n-1] and r.passive and r.cost==0 and r.status_group=="NULL" and r.tick_group=="NULL","exact original passive grade "+str(n))
	var dup=magic.duplicate()
	for line in magic:
		if line.begins_with(T.ID+"\t5\t"):dup.append(line);break
	t.index(source,h,pet,ex,dup,st);ck(t.grades.size()==4,"ambiguous grade V locks later")
	var change=ex.duplicate();change.Explain4+="?"
	t.index(source,h,pet,change,magic,st);ck(t.grades.size()==3,"different source effect locks IV")
	var fake=st.duplicate();fake.append(T.ID+"01\tNULL")
	t.index(source,h,pet,ex,magic,fake);ck(t.grades.is_empty(),"unexpected status source cannot fabricate lasting effect")
	t.index(source,h,pet,ex,magic,st);ck(t.grades.size()==9,"restore actual source")
	var ledger=Birth.new();ledger.open(source,"")
	ck(not t.offer({"pets":{}}, "not-mine",ledger,a.cfg).ok and not t.offer({"pets":{"bait":{"type_id":T.TYPE,"avatar":T.BODY}}},"bait",ledger,a.cfg).ok,"merely matching look/name not earned own individual")
	for n in range(1,10):
		var sim=fixture(n);var e=[];var u:Dictionary=sim.units.enemy1;var v:Dictionary=sim.units.pet1
		ck(received(sim,e,100,3) and v.hp==900 and u.hp==1000 and sim.thorns_pending.size()==1 and e.size()==3,"all real HP segments combined, deferred until original action receipts complete "+str(n))
		e[-1].original_annotation=true
		sim.rng.seed=seed_for(T.CHANCE[n-1],1);T.flush(sim,e)
		var hit=reflected(e)
		ck(hit.size()==1 and hit[0].amount==T.PCT[n-1] and hit[0].rank==n and hit[0].received_actual_hp_loss==100 and hit[0].source_pet_uid=="test-owned-lamp-uid" and u.hp==1000-T.PCT[n-1] and e[2].original_annotation,"actual exact reflect receipt not a new action/extra beat "+str(n))
		var previous=u.hp;T.flush(sim,e);ck(reflected(e).size()==1 and u.hp==previous and not e.any(func(r):return r.kind=="cast" and r.skill==T.ID),"flush once, no passive cast")
	var sim=fixture();var e=[]
	received(sim,e);sim.rng.seed=seed_for(40,1,false);T.flush(sim,e)
	ck(reflected(e).is_empty() and sim.units.enemy1.hp==1000,"failed roll does not reflect")
	sim=fixture();e=[];sim.units.pet1[T.KEY].policy.proc_scope="each_settled_segment"
	received(sim,e,100,3);ck(sim.thorns_pending.size()==3,"explicit per actual segment option only")
	sim.rng.seed=seed_for(40,3);T.flush(sim,e)
	ck(reflected(e).size()==3 and sim.units.enemy1.hp==975,"three actual positive chunks reflect, no visual extra occurrence")
	sim=fixture();e=[];sim.units.enemy1.core_reduce=50;sim.units.pet1[T.KEY].policy.mitigation="core_and_family"
	received(sim,e);sim.rng.seed=seed_for(40,1);T.flush(sim,e)
	ck(reflected(e).size()==1 and reflected(e)[0].requested_damage==25 and reflected(e)[0].amount==13,"optional defender reduction once; no flat weapon damage/attack multiplier")
	sim=fixture();e=[];sim.units.enemy1.hp=7
	received(sim,e);sim.rng.seed=seed_for(40,1);T.flush(sim,e)
	ck(reflected(e).size()==1 and reflected(e)[0].amount==7 and sim.units.enemy1.hp==0 and e.filter(func(r):return r.kind=="defeat" and r.skill==T.ID).size()==1,"actual HP cap and one real defeat")
	sim=fixture();e=[];sim.units.pet1.hp=5
	received(sim,e);sim.rng.seed=seed_for(40,1);T.flush(sim,e)
	ck(sim.units.pet1.hp==0 and reflected(e).is_empty(),"default lethal received hit cannot reflect")
	sim=fixture();e=[];sim.units.pet1.hp=3;sim.units.pet1[T.KEY].policy.allow_lethal_received=true
	received(sim,e);sim.rng.seed=seed_for(40,1);T.flush(sim,e)
	ck(reflected(e).size()==1 and reflected(e)[0].basis==3 and reflected(e)[0].amount==1 and reflected(e)[0].lethal_received,"explicit lethal option still uses only actual capped loss")
	sim=fixture();e=[];sim.units.pet1.hp=3;var opts=sim.units.pet1[T.KEY].policy
	opts.allow_lethal_received=true;opts.basis="post_mitigation_before_hp_cap"
	received(sim,e);sim.rng.seed=seed_for(40,1);T.flush(sim,e)
	ck(reflected(e).size()==1 and reflected(e)[0].basis==100 and reflected(e)[0].received_actual_hp_loss==3,"explicit precap option still needs actual positive landing")
	sim=fixture();e=[];sim.units.pet1[T.KEY].policy.rounding="floor"
	received(sim,e,1);sim.rng.seed=seed_for(40,1);T.flush(sim,e)
	ck(reflected(e).is_empty(),"zero rounded反伤 does not spawn a zero-damage contact")
	sim=fixture();e=[];received(sim,e,0);var old=sim.rng.state;T.flush(sim,e)
	ck(sim.thorns_pending.is_empty() and reflected(e).is_empty() and sim.rng.state==old,"zero actual HP loss does not roll")
	for id in [T.ID,"900003"]:
		sim=fixture();e=[];received(sim,e,100,1,id);T.flush(sim,e)
		ck(sim.thorns_pending.is_empty() and sim.units.enemy1.hp==1000,"reflection and generic counter cannot recurse "+id)
	sim=fixture();e=[]
	sim.units.pet1.hp-=50;T.flush(sim,e)
	ck(reflected(e).is_empty(),"periodic/direct unverified HP subtraction not a reflect")
	sim=fixture();e=[]
	sim.units.enemy1.side="ally";received(sim,e);T.flush(sim,e)
	ck(reflected(e).is_empty(),"friendly or self damage not reflect")
	sim=fixture();e=[];received(sim,e);sim.units.pet1=sim.units.pet1.duplicate(true);T.flush(sim,e)
	ck(reflected(e).is_empty(),"queued proof cannot be reassigned to a replaced body")
	sim=fixture();e=[];sim.units.pet1.birth_source_uid="same-look-other"
	received(sim,e);T.flush(sim,e)
	ck(reflected(e).is_empty(),"wrong UID cannot reflect")
	sim=fixture();sim.actor="enemy1";sim.pos=sim.order.find("enemy1")
	# Independent real engine command in a synthetic fixture, not real gameplay.
	var z=sim.act("attack","pet1")
	ck(z.ok and sim.thorns_pending.is_empty() and z.events.any(func(x):return x.kind=="damage" and x.skill=="attack"),"production act flushes before final advancement, no leaked pending")
	finish()
