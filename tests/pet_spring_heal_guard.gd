extends SceneTree
const H=preload("res://game/pet_spring_heal_art.gd")
const P=preload("res://fx/pet_spring_heal_presentation.gd")
const A=preload("res://game/pet_arts.gd")
const Helper=preload("res://game/native_pet_traits.gd")
const B=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
var errors=[]
var checks=0
func _initialize():call_deferred("run")
func ck(ok:bool,n:String):
	checks+=1
	if not ok:errors.append(n)
func finish():
	print("PET_SPRING_HEAL_GUARD ",JSON.stringify({"passed":checks-errors.size(),"errors":errors}));quit(0 if errors.is_empty() else 1)
# These are deliberately synthetic math/identity guards. They do not provide
# a real cloud body, paid pet, or original gameplay victory.
func fixture(h,sid:String,g:int):
	var b=B.new();b.setup();var sim=Sim.new().setup(b);sim.start({},59)
	var u:Dictionary=sim.units.pet1
	var row:Dictionary=h.grades[g].duplicate(true)
	var body="monster_"+H.SPEC[sid][1];var uid="fixture-"+sid
	u.merge({"source_type":sid,"source_appearance":body,"auto_template":"hatched_catalog","birth_source_uid":uid,"source_pet_id":"fixture","mp":3000,"max_mp":3000,"hp":200,"max_hp":1000,"skills":[H.ID]},true)
	row.merge({"appearance":body,"species_id":sid,"policy":h.policy.duplicate(),"source_pet_uid":uid,"source_pet_key":"fixture"},true)
	u[H.KEY]={"id":H.ID,"rank":g,"uid":uid,"type":sid,"body":body,"key":"fixture","policy":row.policy.duplicate(),"source_route":row.route_proof.duplicate(true)}
	sim._pet_rows["fixture"]={H.ID:row}
	sim.actor="pet1";sim.pos=sim.order.find("pet1")
	for k in ["hero1","hero2","pet2"]:
		sim.units[k].max_hp=1000;sim.units[k].hp={"hero1":500,"hero2":200,"pet2":300}[k]
	return sim
func actual_state(sim)->Dictionary:
	var appearances={}
	for key in sim.units:appearances[key]=sim.units[key].source_appearance
	return appearances
func heal_records(z:Dictionary)->Array:return z.events.filter(func(e):return e.kind=="heal" and e.skill==H.ID and e.get("art_scope")=="owned_spring_heal")
func run():
	var source=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):source=a.trim_prefix("--asset-root=")
	var art=A.new();art.load_local(source);var h=art.spring
	ck(h.species.size()==2 and h.grades.size()==9 and art.rows.size()==2 and art.native.grades.size()==9 and art.thorn.grades.size()==9,"actual source two exact species share one nine-grade root; prior roots unchanged: "+str(h.species.keys())+" "+str(h.grades.keys()))
	if h.grades.size()!=9:finish();return
	for n in range(1,10):
		var r=h.grades[n]
		ck(P.route_ok(r.route_proof) and r.cost==H.MP[n-1] and r.percent==H.PCT[n-1] and r.targets==2,"nine original magic/description exact route "+str(n))
	var helper=Helper.new();helper.c.root_path=source;helper.c._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var pet=helper.blob("ini/EudemonType.ini");var ex=helper.sections(helper.blob("ini/MagicExplain.ini"),{H.ID:true})[H.ID]
	var magic=helper.blob("ini/sdb_tsv/MagicType.tsv").get_string_from_utf8().trim_prefix("\uFEFF").split("\n",false);var sta=helper.blob("ini/sdb_tsv/SkillStatus.tsv").get_string_from_utf8().trim_prefix("\uFEFF").split("\n",false)
	var dup=magic.duplicate()
	for l in magic:
		if l.begins_with(H.ID+"\t4\t"):dup.append(l);break
	h.index(source,helper,pet,ex,dup,sta);ck(h.grades.size()==3,"duplicate IV locks later")
	var change=ex.duplicate();change.Explain6+="?"
	h.index(source,helper,pet,change,magic,sta);ck(h.grades.size()==5,"conflicting original description locks VI")
	var wrong=sta.duplicate();wrong.append(H.ID+"01\tNULL")
	h.index(source,helper,pet,ex,magic,wrong);ck(h.grades.is_empty(),"unexpected source status row refuses fake renew/revive")
	h.index(source,helper,pet,ex,magic,sta)
	for sid in H.SPEC:
		for n in range(1,10):
			var s=fixture(h,sid,n);var pre=s.snapshot();var looks=actual_state(s)
			var u=s.units.pet1;var cost=H.MP[n-1];var benefit=10*H.PCT[n-1]
			ck(s.targets(H.ID).size()==3 and not "pet1" in s.targets(H.ID) and "hero1" in s.targets(H.ID),"only living teammates, not the healer by default")
			var z=s.act(H.ID,"hero1");var r=heal_records(z)
			ck(z.ok and r.size()==2 and r[0].target=="hero1" and r[1].target=="hero2" and r.all(func(x):return x.amount==benefit and x.rank==n and x.source_type==sid and x.source_pet_uid=="fixture-"+sid) and u.mp==3000-cost and u.hp==200 and s.units.pet2.hp==300 and s.units.hero1.hp==500+benefit and s.units.hero2.hp==200+benefit,"exact actual MP, two distinct eligible recipients, grade/body-specific amounts "+sid+"/"+str(n))
			var route=h.grades[n].route_proof
			ck(P.plan(pre,looks,z.events,0,route).get("beat_count")==1,"one source attack950/one real contact pulse for both healing outcomes")
			var invalid=z.events.duplicate(true)
			invalid[0].source_pet_uid="other"
			ck(P.plan(pre,looks,invalid,0,route).is_empty(),"same look cannot borrow another UID")
			invalid=z.events.duplicate(true);invalid[1].rank=0
			ck(P.plan(pre,looks,invalid,0,route).is_empty(),"incorrect rank receipt cannot animate I or borrowed group")
	var s=fixture(h,"100300",1);var u=s.units.pet1;u.mp=899
	var old=s.snapshot();var z=s.act(H.ID,"hero1")
	ck(not z.ok and s.snapshot()==old,"insufficient real MP rejected without healing or spending")
	s=fixture(h,"101500",9);s.units.hero1.hp=0;s.units.hero2.hp=0
	ck(s.targets(H.ID)==["pet2"],"original no revival, fewer surviving recipients -> actual one")
	z=s.act(H.ID,"pet2");ck(heal_records(z).size()==1 and s.units.hero1.hp==0 and s.units.hero2.hp==0,"one actual heal, no dead ally revived")
	s=fixture(h,"101500",1);s.units.hero1.hp=1000;s.units.hero2.hp=1000;s.units.pet2.hp=1000
	var pre=s.snapshot();var looks=actual_state(s)
	z=s.act(H.ID,"hero1");ck(heal_records(z).size()==2 and heal_records(z).all(func(e):return e.amount==0 and e.requested_heal==150) and not P.plan(pre,looks,z.events,0,h.grades[1].route_proof).is_empty(),"full HP yields exact 0 receipts, no extra invented cure")
	s=fixture(h,"100300",1);var row=s._pet_rows.fixture[H.ID]
	row.policy.hp_basis="current";s.units.pet1[H.KEY].policy=row.policy.duplicate(true)
	z=s.act(H.ID,"hero1");ck(heal_records(z).map(func(e):return e.amount)==[75,30],"explicit current HP policy")
	s=fixture(h,"100300",1);row=s._pet_rows.fixture[H.ID]
	row.policy.hp_basis="missing";row.policy.include_caster=true;s.units.pet1[H.KEY].policy=row.policy.duplicate(true)
	z=s.act(H.ID,"pet1");ck(heal_records(z).map(func(e):return e.amount)==[120,120] and s.units.pet1.hp==320,"explicit self and missing HP only by chosen local policy")
	s=fixture(h,"100300",1);s.units.pet1.birth_source_uid="other"
	ck(s.targets(H.ID).is_empty() and not s.act(H.ID,"hero1").ok,"changed UID does not fall back to demonstration")
	s=fixture(h,"100300",1);s.units.pet1.source_appearance="monster_493"
	ck(s.targets(H.ID).is_empty(),"incorrect original body denied")
	s=fixture(h,"100300",1);z=s.auto_step()
	ck(z.ok and heal_records(z).size()==2 and heal_records(z)[0].target=="hero2","normal auto prefers already learned actual healing with sufficiently wounded teammates")
	finish()
