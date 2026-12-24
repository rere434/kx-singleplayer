extends SceneTree
const H=preload("res://game/pet_fortitude_art.gd")
const C=preload("res://game/pet_fortitude_contract.gd")
const P=preload("res://fx/pet_fortitude_presentation.gd")
const A=preload("res://game/pet_arts.gd")
const Helper=preload("res://game/native_pet_traits.gd")
const B=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
const L=preload("res://game/school_vital_layers.gd")
const S=preload("res://game/school_support.gd")
const Recovery=preload("res://game/school_recovery.gd")
var errors=[]
var checks=0
func _initialize():call_deferred("run")
func ck(ok:bool,msg:String):
	checks+=1
	if not ok:errors.append(msg)
func finish():
	print("PET_FORTITUDE_GUARD ",JSON.stringify({"passed":checks-errors.size(),"errors":errors}));quit(0 if errors.is_empty() else 1)
func set_mode(mode:String,relation:String="keep",refresh:String="replace"):
	var f=FileAccess.open(H.OVER,FileAccess.WRITE)
	f.store_string(JSON.stringify({"duration_mode":mode,"current_hp":relation,"refresh":refresh}));f.close()
func fixture(model,sid:String,n:int):
	# Controlled actual Sim fixture only. The original bodies 409/589 are
	# missing in our source sample; no original paid pet battle is claimed.
	var b=B.new();b.setup();var sim=Sim.new().setup(b);sim.start({},21)
	var u:Dictionary=sim.units.pet1;var r:Dictionary=model.grades[n].duplicate(true)
	var body="monster_"+C.SPEC[sid][1];var uid="fixture-"+sid
	u.merge({"source_type":sid,"source_appearance":body,"auto_template":"hatched_catalog","birth_source_uid":uid,"source_pet_id":"fixture","mp":3000,"max_mp":3000,"hp":500,"max_hp":1000,"skills":[C.ID]},true)
	r.merge({"appearance":body,"species_id":sid,"policy":model.policy.duplicate(),"source_pet_uid":uid,"source_pet_key":"fixture"},true)
	u[C.KEY]={"id":C.ID,"rank":n,"uid":uid,"type":sid,"body":body,"key":"fixture","policy":r.policy.duplicate(true),"source_route":r.route_proof.duplicate(true)}
	sim._pet_rows["fixture"]={C.ID:r}
	sim.order=["pet1","hero1","hero2","pet2","enemy1","enemy2"];sim.actor="pet1";sim.pos=0
	return sim
func looks(s)->Dictionary:
	var out={}
	for k in s.units:out[k]=s.units[k].source_appearance
	return out
func reset_turn(s):s.actor="pet1";s.pos=0
func buffs(z:Dictionary)->Array:return z.events.filter(func(e):return e.get("skill")==C.ID and e.get("kind")=="buff")
func index(model,source,h,raw,ex,magic,st,mode:String="guide_explain",relation:String="keep",refresh:String="replace"):
	set_mode(mode,relation,refresh)
	model.index(source,h,raw,ex,magic,st)
func run():
	var source=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):source=a.trim_prefix("--asset-root=")
	if not OS.get_environment("HOME").get_file().begins_with("kx-fort-guard-"):
		ck(false,"isolated HOME required");finish();return
	var art=A.new();art.load_local(source);var model=art.fortitude
	ck(model.species.size()==2 and model.grades.size()==9 and model.source_grades.size()==9 and art.venom.grades.size()==9 and art.spring.grades.size()==9 and art.rows.size()==2,"source two unique species, one root nine grades; old roots unchanged "+str(model.grades.keys()))
	if model.grades.size()!=9:finish();return
	for n in range(1,10):
		var r=model.grades[n]
		ck(C.route_ok(r.route_proof) and r.cost==C.MP[n-1] and r.percent==C.PCT[n-1] and r.targets==1 and r.turns==C.GUIDE[n-1] and r.source_duration==C.RAW[n-1] and r.guide_duration==C.GUIDE[n-1] and r.source_status_good==0 and r.source_status_show==0 and r.tick_group=="NULL" and r.status_group=="magic600_2","actual independent raw+description rank "+str(n))
	var h=Helper.new();h.c.root_path=source;h.c._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var pet=h.blob("ini/EudemonType.ini");var ex=h.sections(h.blob("ini/MagicExplain.ini"),{C.ID:true})[C.ID]
	var magic=h.blob("ini/sdb_tsv/MagicType.tsv").get_string_from_utf8().trim_prefix("\uFEFF").split("\n",false);var st=h.blob("ini/sdb_tsv/SkillStatus.tsv").get_string_from_utf8().trim_prefix("\uFEFF").split("\n",false)
	var dup=magic.duplicate()
	for line in magic:
		if line.begins_with(C.ID+"\t4\t"):dup.append(line);break
	index(model,source,h,pet,ex,dup,st);ck(model.grades.size()==3,"duplicate IV rejects later grades")
	var changed=ex.duplicate();changed.Explain7+="?"
	index(model,source,h,pet,changed,magic,st);ck(model.grades.size()==6,"changed original text locks VII")
	var st_dup=st.duplicate()
	for line in st:
		if line.begins_with(C.ID+"05\t"):st_dup.append(line);break
	index(model,source,h,pet,ex,magic,st_dup);ck(model.grades.size()==4,"duplicate raw V status locks")
	index(model,source,h,pet,ex,magic,st,"strict")
	ck(model.source_grades.size()==9 and model.grades.size()==4 and not model.grades.has(5),"strict mode locks conflict V onward, retains source all nine")
	index(model,source,h,pet,ex,magic,st,"client_status")
	ck(model.grades.size()==9 and model.grades[5].turns==2 and model.grades[5].guide_duration==3,"explicit client V=2; original Explain V=3 retained")
	var sc=fixture(model,"401600",5);var rc=sc.act(C.ID,"pet1")
	ck(rc.ok and H.status(sc.units.pet1).turns==2,"client status actual two turns")
	index(model,source,h,pet,ex,magic,st)
	for sid in C.SPEC:
		for n in range(1,10):
			var s=fixture(model,sid,n);var u=s.units.pet1;var pre=s.snapshot();var a0=looks(s);var z=s.act(C.ID,"pet1")
			var results=buffs(z);var expect=1000+10*C.PCT[n-1]
			ck(z.ok and results.size()==1 and results[0].rank==n and results[0].source_pet_uid=="fixture-"+sid and u.max_hp==expect and u.hp==500 and u.mp==3000-C.MP[n-1] and z.events.all(func(e):return e.get("skill")!=C.ID or e.kind in ["cast","buff"]),"actual one-self cast rank/MP/cap/no heal "+sid+"/"+str(n))
			ck(H.status(u).turns==C.GUIDE[n-1] and not S.state(s.units.hero1,C.ID).size(),"fresh self gets complete duration, no others")
			var p=P.plan(pre,a0,z.events,0,model.grades[n].route_proof)
			ck(p.get("motion")==950 and p.get("beat_count")==1 and p.get("old_hp")==500 and p.get("new_hp")==500,"single exact original route receipt")
			var wrong=z.events.duplicate(true)
			wrong[1].source_pet_uid="other"
			ck(P.plan(pre,a0,wrong,0,model.grades[n].route_proof).is_empty(),"wrong UID refused")
			for elapsed in range(1,C.GUIDE[n-1]+1):
				reset_turn(s);s.act("defend","pet1")
				if elapsed<C.GUIDE[n-1]:ck(H.status(u).turns==C.GUIDE[n-1]-elapsed and u.max_hp==expect,"actual personal turn once")
			ck(H.status(u).is_empty() and u.max_hp==1000 and u.hp==500,"real expiry reversible no free heal")
	var s=fixture(model,"401600",1);var u=s.units.pet1;var before=s.snapshot()
	ck(s.targets(C.ID)==["pet1"] and not s.act(C.ID,"hero1").ok and s.snapshot()==before,"cannot buff allies/enemies")
	s.act(C.ID,"pet1");reset_turn(s);var z=s.act(C.ID,"pet1")
	ck(z.ok and buffs(z)[0].refreshed and u.max_hp==1250 and u.hp==500 and H.status(u).turns==2,"refresh not compounding")
	u.hp=1200;reset_turn(s);s.act("defend","pet1");reset_turn(s);s.act("defend","pet1")
	ck(u.max_hp==1000 and u.hp==1000,"expiry clamps current only if over base")
	s=fixture(model,"413500",9);u=s.units.pet1
	u.max_hp=1100;u[L.ABSOLUTE]={"max_hp":{"amount":100}}
	L.set_status(u,"200000",3,20,true);L.set_status(u,"300000",3,-10,true)
	s.act(C.ID,"pet1")
	ck(u.max_hp==1800 and u.hp==500 and u[L.UNIT].max_hp==700,"fortitude +60% and school +20/-10 of genuine permanent 1000, independent absolute +100")
	ck(not C.ID in Recovery.removable(u,true),"positive effect not negative cleanse despite source raw flags 0")
	ck("300000" in Recovery.cleanse(u,true) and u.max_hp==1900 and not H.status(u).is_empty(),"cleanse negative recomposes leave positive separate")
	ck(L.remove(u,C.ID) and u.max_hp==1300 and u.hp==500,"remove own layer only, retain other bonuses")
	s=fixture(model,"413500",9);u=s.units.pet1;s.act(C.ID,"pet1");u.hp=0
	ck(L.clear(u) and u.hp==0 and u.max_hp==1000 and H.status(u).is_empty(),"dead body clear never revives")
	s=fixture(model,"401600",1);u=s.units.pet1;s.act(C.ID,"pet1");u.birth_source_uid="other"
	L.age(u)
	ck(H.status(u).is_empty() and u.max_hp==1000 and u.hp==500,"same-looking UID replacement cannot inherit stale layer")
	index(model,source,h,pet,ex,magic,st,"guide_explain","proportional")
	s=fixture(model,"401600",9);u=s.units.pet1;s.act(C.ID,"pet1")
	ck(u.max_hp==1600 and u.hp==800,"optional proportional explicit retains ratio")
	reset_turn(s);s.act(C.ID,"pet1")
	ck(u.hp==800 and u.max_hp==1600,"proportional same-rank refresh cannot heal again")
	for i in 3:reset_turn(s);s.act("defend","pet1")
	ck(u.hp==500 and u.max_hp==1000,"proportional expiry symmetric")
	index(model,source,h,pet,ex,magic,st,"guide_explain","keep","keep_existing")
	s=fixture(model,"401600",1);u=s.units.pet1;s.act(C.ID,"pet1");reset_turn(s)
	var pre=s.snapshot();z=s.act(C.ID,"pet1")
	ck(z.ok and not buffs(z)[0].refreshed and H.status(u).turns==1 and u.max_hp==1250 and not P.plan(pre,looks(s),z.events,0,model.grades[1].route_proof).get("refreshed",true),"keep old state ages normally, no renewed impact")
	index(model,source,h,pet,ex,magic,st)
	s=fixture(model,"401600",1);u=s.units.pet1;u.mp=899;before=s.snapshot()
	ck(not s.act(C.ID,"pet1").ok and s.snapshot()==before,"insufficient MP atomically rejects")
	s=fixture(model,"413500",9);u=s.units.pet1;u.birth_source_uid="wrong"
	ck(s.targets(C.ID).is_empty() and not s.act(C.ID,"pet1").ok,"wrong UID blocks cast")
	finish()
