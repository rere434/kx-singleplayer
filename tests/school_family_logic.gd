extends "res://tests/school_assistance_logic.gd"
const Kin=preload("res://game/school_family_passives.gd")
func finish():print("SCHOOL_FAMILY_LOGIC ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence}));quit(0 if failures.is_empty() else 1)
func go():
	if not ck(OS.get_environment("HOME").get_file().begins_with("kx-school-family-logic-"),"isolated exact source fixture"):finish();return
	var src=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
	var b=Book.new();b.setup()
	if not ck(b.load_school_training(src).ok and b.pet_arts.load_local(src).ok,"actual source tables"):finish();return
	var g=Growth.new().setup(b);var role=Role.new();role.load_local(src);var m=b.school_training
	if not ck(m.rows.has(Kin.SEA) and m.rows[Kin.SEA].reviewed.size()==22,"sea actual 22 individually reviewed exact rows "+m.family.error):finish();return
	var p=role.candidate(g,2,0,"海纳真修","adventure").profile;p.level=15;p.gold=72
	ck(not m.quote(p,Kin.SEA).ok,"official predecessor")
	if not ck(learn(m,p,"200022") and learn(m,p,Kin.SEA),"actual native lawful payment"):finish();return
	# Isolated valid old source contract record exercises actual battle seat construction.
	# Actual capture/individual identity tested by separate natural host.
	p.pets["sea"]={"type_id":"100110","avatar":"monster_400","name":"海狮","origin":"local_taming_contract","taming_contract":"100110","contract_mp":150,"deployed":false,"level":15,"xp":0,"total_stars":0,"loyalty":100,"attrs":{"hp":1000,"atk":200,"def":120,"spd":120}}
	var registered=Rescue.register(p,"sea",func(_x):return {"ok":true})
	var s=Sim.new().setup(b);s.start(p,31);focus(s,"hero1");var first=s.units.pet1
	var reg=Reg.new();reg.load_local(src);var rot=Rescue.new()
	var ok_prepare=rot.prepare(s,p,reg)
	if not ck(registered.ok and ok_prepare and not first.has(Kin.KEY) and rot.bank.has("sea") and rot.bank.sea.has(Kin.KEY),"verified original body reserve carries own effect, actual on-field native starter has none"):finish();return
	s.relief=rot
	var swap=rot.manual(s,"sea",rot.ticket(s))
	if not ck(swap.ok and s.units.pet1.source_pet_id=="sea" and s.units.pet1.source_appearance=="monster_400" and s.units.pet1[Kin.KEY].key=="sea","genuine source-validated substitute gets own effect"):finish();return
	var sea=s.units.pet1;var enemy=s.units.enemy1;var oldhp=sea.hp
	s._apply([],enemy,sea,"attack",100)
	ck(oldhp-sea.hp==98,"actual direct damage hook reduces 2% once")
	ck(Kin.incoming(sea,100)==98 and Kin.outgoing(sea,100)==100 and Kin.incoming(s.units.hero1,100)==100,"no owner/outgoing or wrong-body leaked effect")
	# Controlled combined-effect comparator only: the admitted real sea body is
	# copied and a synthetic 10% Dao effect inserted to check kernel ordering.
	# This is not a claim the sample sea lion naturally earned that exact Dao rank.
	var joint=sea.duplicate(true);joint.core_reduce=10;var before_joint=int(joint.hp);var ej=[]
	s._apply(ej,enemy,joint,"attack",100)
	ck(before_joint-joint.hp==88 and s.core_reduce_damage(joint,100)==88,"source sea effect plus controlled Dao10% each apply once to direct/central damage")
	var PoisonModel=preload("res://game/school_poison.gd");var SupportModel=preload("res://game/school_support.gd")
	var toxin={"turns":3,"power":100,"source_id":enemy.id,"source_body":enemy.source_appearance,"source_pet_key":"","source_pet_uid":""}
	joint[SupportModel.SKEY]={PoisonModel.BLOOD:toxin.duplicate(true)};before_joint=joint.hp;ej=[]
	ck(not PoisonModel.tick(s,ej,joint) and before_joint-joint.hp==88 and ej[0].amount==88 and SupportModel.state(joint,PoisonModel.BLOOD).turns==2,"actual combined poison tick uses common mitigation only once, no double sea reduction")
	var cap_layer=preload("res://game/school_vital_layers.gd");var natural_max=int(joint.max_hp)
	ck(not cap_layer.set_status(joint,"200000",2,6,true).is_empty() and joint.max_hp==natural_max+roundi(natural_max*.06),"controlled skill-limited sea body gains reversible cap before lethal toxin")
	joint.hp=1;joint.core_clear_temp=false;joint.core_revive={"chance":100,"percent":80,"cap":10000,"id":"6199308"}
	joint[SupportModel.SKEY][PoisonModel.GROUP]=toxin.duplicate(true);ej=[]
	ck(PoisonModel.tick(s,ej,joint) and joint.hp>0 and joint.core_revived and SupportModel.state(joint,PoisonModel.BLOOD).is_empty() and SupportModel.state(joint,PoisonModel.GROUP).is_empty() and ej.count({})==0,"lethal periodic tick signals turn skip even if controlled same-body revive succeeds; both toxins clear")

	ck(joint.max_hp==natural_max and not joint.has(cap_layer.UNIT) and SupportModel.state(joint,"200000").is_empty() and joint.hp==mini(10000,roundi(natural_max*.8)),"central defeat removes temporary cap before original auto-revive calculates restored health")
	var copied=sea.duplicate(true);copied.assist_uid="wrong";ck(Kin.incoming(copied,100)==100,"wrong actual birth UID gets no reduction")
	copied=sea.duplicate(true);copied.source_pet_id="other";ck(Kin.incoming(copied,100)==100,"no applying effect copied to wrong individual")
	copied=sea.duplicate(true);copied.source_appearance="monster_101";ck(Kin.incoming(copied,100)==100,"no borrowed appearance")
	focus(s,"hero1");s.round_no+=1
	var back=rot.manual(s,"starter",rot.ticket(s));ck(back.ok and not s.units.pet1.has(Kin.KEY) and Kin.incoming(s.units.pet1,100)==100 and rot.bank.sea.hp==oldhp-98,"actual recall stops on-field benefit, separate wounded sea individual retained")
	focus(s,"hero1");s.round_no+=1;rot.manual(s,"sea",rot.ticket(s));sea=s.units.pet1;sea.hp=1;focus(s,"enemy1")
	var ko=s.act("attack","pet1");ck(ko.ok and rot.bank.sea.hp==0,"defeated physical individual ends its own benefit; no restored stale HP") if rot.bank.has("sea") else ck(ko.ok and sea.hp==0 and Kin.incoming(sea,100)==100,"dead sea cannot use active passive")
	# True Ghost source row present but media absent in sample: controlled logic fixture only.
	m=b.combat_school_advanced[3]
	if not ck(m.rows.has(Kin.GHOST) and m.rows[Kin.GHOST].reviewed.size()==13,"ghost reviewed row source "+m.family.error):finish();return
	var other=role.candidate(g,3,0,"阴风真修","adventure").profile;other.level=15;other.gold=72
	ck(learn(m,other,"300526") and learn(m,other,Kin.GHOST),"actual Shura prerequisite and paid passive")
	s.start(other,31);u_fixture(s,"ghost",m.current_row(other,Kin.GHOST))
	var ghost=s.units.pet1;var v=s.units.enemy1;oldhp=v.hp
	s._apply([],ghost,v,"attack",100)
	ck(oldhp-v.hp==102 and Kin.outgoing(ghost,100)==102 and Kin.incoming(ghost,100)==100 and not Kin.GHOST in s.units.hero1.skills,"actual direct attacker path, owner cannot cast")
	var x=ghost.duplicate(true);x.source_pet_id="unknown";ck(Kin.outgoing(x,100)==100,"different source body no outgoing")
	# Config alternative defense modifier applies once and not incoming twice.
	var f=FileAccess.open(Kin.LOCAL,FileAccess.WRITE);f.store_string('{"sea_mode":"defense_pct"}');f.close()
	var pm=preload("res://game/penglai_ranks.gd").new();pm.load_source(src);var row=pm.rows[Kin.SEA]
	var def_fixture={"id":"pet1","side":"ally","source_pet_id":"sea","source_type":"100110","source_appearance":"monster_400","auto_template":"tamed_local_100110","def":100,"hp":100}
	var active={"id":"sea","type_id":"100110","avatar":"monster_400","deployed":true}
	Kin.apply_start(def_fixture,active,row)
	ck(def_fixture.def==102 and Kin.incoming(def_fixture,100)==100,"source conflicting defense mode adds 2% defense only")
	f=FileAccess.open(Kin.LOCAL,FileAccess.WRITE);f.store_string('{"sea_mode":"invalid"}');f.close()
	ck(Kin.settings().is_empty(),"invalid overrides refuse")
	evidence={"sea":[100,98],"ghost":[100,102],"reviewed_ocean":22,"reviewed_ghost":13}
	finish()
func u_fixture(s,key:String,row:Dictionary):
	var u=s.units.pet1
	u.source_pet_id=key;u.source_type="300400";u.source_appearance="monster_464";u.auto_template="controlled_ghost_fixture";u.assist_uid=""
	var act={"id":key,"type_id":"300400","avatar":"monster_464","deployed":true}
	Kin.apply_start(u,act,row)
