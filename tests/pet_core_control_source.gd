extends SceneTree
const Core=preload("res://game/pet_core.gd")
const Book=preload("res://rules/rule_book.gd")
const Birth=preload("res://game/pet_birth_stats.gd")
const Role=preload("res://game/role_creation.gd")
const Growth=preload("res://game/progression.gd")
const J=preload("res://game/pet_journal.gd")
const Sim=preload("res://game/battle_sim.gd")
const Seal=preload("res://game/school_control.gd")
const Rec=preload("res://game/school_recovery.gd")
var checked=0;var failed=[]
func ck(ok:bool,msg:String)->bool:
	checked+=1
	if not ok:failed.append(msg);printerr(msg)
	return ok
func _initialize():call_deferred("go")
func grant(b,birth,p,wins:int,key:String="starter")->bool:
	var pet=p.pets[key];var j=J.fresh();var r=J.put(j,pet,key,birth,true)
	if r.is_empty():return false
	r.entered=true;r.wins=wins;r.earned=wins*20;p[J.KEY]=j
	var q=b.pet_core.quote(p,key)
	if not q.ok:print("CONTROL_SOURCE_QUOTE ",pet.type_id," ",b.pet_core.plans.get(pet.type_id,{}).keys()," ",q)
	return q.ok and b.pet_core.commit(p,q,func(_x):return {"ok":true}).ok
func pattern(first:bool,second:bool,resistance:int)->int:
	var rng=RandomNumberGenerator.new()
	for i in range(1,10000):
		rng.seed=i
		if (rng.randf()<.2)==first and (rng.randf()<resistance*.01)==second:return i
	return 1
func go():
	var src=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
	var b=Book.new();b.setup();var native=b.load_native_traits(src);var birth=Birth.new();var actual=birth.open(src,"");b.attach_egg_source(src,birth);var core=b.pet_core
	var role=Role.new();role.load_local(src);var g=Growth.new().setup(b);g.initials=birth
	if not ck(native.ok and actual.ok and core.plans.size()==122 and b.load_school_training(src).ok and Seal.CONTROL_IDS.all(func(id):return b.combat_school_advanced[3].rows.has(id)),"actual original plans and both Shura source root rows"):done();return
	for spec in [[2,"402600",[[6,1,30],[8,2,50],[54,6,70]]],[1,"402700",[[6,1,30],[12,3,50],[84,7,70]]],[3,"301800",[[464,12,80]]]]:
		for part in spec[2]:
			var p=role.candidate(g,int(spec[0]),0,"验抗性","adventure").profile
			if not ck(p.pets.starter.type_id==spec[1] and grant(b,birth,p,int(part[0])),"source exact breed and controlled acquired rank "+str(spec[1])+"/"+str(part[1])):continue
			var view=core.effects(p,"starter",p.pets.starter);var s=Sim.new().setup(b);s.start(p,77);var u=s.units.pet1
			var resistance=int(part[2])
			ck(view.rank==part[1] and u.source_type==spec[1] and int(u.get("core_stone_resist",0))==(resistance if spec[0]==2 else 0) and int(u.get("core_confusion_resist",0))==(resistance if spec[0]!=2 else 0) and not s.units.hero1.has("core_stone_resist") and not s.units.hero1.has("core_confusion_resist"),"original conditional resistance belongs only to actual combat body "+str(spec[1])+"/"+str(part))
			var code=Seal.STONE if spec[0]==2 else Seal.CONFUSE
			var sk=b.combat_school_advanced[3].rows[code].duplicate(true)
			# Controlled use of the actual verified status mechanic against
			# the real owned pet; not a claim wild enemies learn Shura.
			s.rng.seed=pattern(true,true,resistance);var e=[]
			Seal.cast(s,e,s.units.enemy1,code,"pet1",["pet1"],sk)
			ck(e.size()==1 and e[0].kind=="resist" and e[0].reason=="内丹抵抗" and e[0].chance_pct==20 and e[0].core_resist_pct==resistance and Seal.state(u,code).is_empty(),"actual source resistance protects actual pet only after genuine initial hit")
			s.rng.seed=pattern(true,false,resistance);e=[]
			Seal.cast(s,e,s.units.enemy1,code,"pet1",["pet1"],sk)
			ck(e.size()==1 and e[0].kind in ["stone","confusion"] and Seal.state(u,code).turns==2 and code in Rec.cleanse(u,false) and Seal.state(u,code).is_empty(),"nonresisted original control and actual new negative-state removal")
	var conflict=role.candidate(g,1,0,"验冲突","adventure").profile
	ck(core.plans["402700"].size()==9 and not grant(b,birth,conflict,464) and not conflict.pets.starter.has(Core.KEY),"402700 original grade10 mirror count disagreement remains locked; no guessed later skill")
	var fox=role.candidate(g,5,0,"混乱验","experience").profile
	if not ck(grant(b,birth,fox,8,"pet1"),"actual Firecloud original grade2 with extra dodge"):done();return
	var dodged=false;var landed=false
	for i in range(1,64):
		var s=Sim.new().setup(b);s.start(fox,i);var u=s.units.pet2
		s.units.hero2.hp=0;s.units.pet1.hp=0
		var e=[];var before=int(u.hp)
		Seal.forced_attack(s,e,s.units.hero1,{"include_self":false,"confusion_scope":"own_side"})
		if e.any(func(x):return x.kind=="evade" and x.target=="pet2" and x.skill=="6197200"):
			dodged=dodged or (u.hp==before and e[0].kind=="confusion_attack" and e[0].target=="pet2")
		if e.any(func(x):return x.kind=="damage" and x.get("phase")=="confusion" and x.target=="pet2"):
			landed=landed or u.hp<before
		if dodged and landed:break
	ck(dodged and landed,"actual same-side confusion attack can hit or be avoided by earned original extra dodge")
	var senior=role.candidate(g,5,0,"复活验","experience").profile
	if not ck(grant(b,birth,senior,764,"pet1"),"actual original rank15 Firecloud isolated compare"):done();return
	var senior_sim=Sim.new().setup(b);senior_sim.start(senior,1);var target=senior_sim.units.pet2
	var sk=b.combat_school_advanced[3].rows[Seal.CONFUSE].duplicate(true)
	senior_sim.rng.seed=pattern(true,false,0);var e=[]
	Seal.cast(senior_sim,e,senior_sim.units.enemy1,Seal.CONFUSE,"pet2",["pet2"],sk)
	if not ck(not Seal.state(target,Seal.CONFUSE).is_empty(),"actual control applied to high Firecloud before death"):done();return
	target.hp=0;target.core_clear_temp=false;e=[]
	senior_sim._defeat(e,"enemy1",target,"attack")
	ck(e.size()==2 and e[0].kind=="defeat" and e[1].phase=="core_auto_revive" and target.hp>0 and Seal.state(target,Seal.CONFUSE).is_empty(),"actual same-body death automatically clears native confusion independently of optional broader temporary clear")
	done()
func done():
	print("CORE_CONTROL_SOURCE ",JSON.stringify({"checks":checked,"errors":failed,"scope":"real original records and isolated controlled individual journey counts, not naturally acquired high ranks"}));quit(0 if failed.is_empty() else 1)
