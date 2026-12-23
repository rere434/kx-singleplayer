extends SceneTree
const Core=preload("res://game/pet_core.gd")
const Book=preload("res://rules/rule_book.gd")
const Birth=preload("res://game/pet_birth_stats.gd")
const Role=preload("res://game/role_creation.gd")
const Growth=preload("res://game/progression.gd")
const J=preload("res://game/pet_journal.gd")
const Sim=preload("res://game/battle_sim.gd")
var n=0;var errors=[]
func ck(ok:bool,msg:String):
	n+=1
	if not ok:errors.append(msg);printerr("CORE_ABILITY_FAIL ",msg)
func _initialize():call_deferred("go")
func battle(b,p):
	var x=Sim.new().setup(b);x.start(p,41);return x
func prepare_turn(sim):
	sim.actor="pet2";sim.pos=sim.order.find("pet2")
func go():
	var src=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
	var b=Book.new();b.setup();var valid=b.load_native_traits(src)
	var birth=Birth.new();var original=birth.open(src,"");b.attach_egg_source(src,birth)
	var c=b.pet_core
	if not valid.ok or not original.ok or c.plans.is_empty():quit(3);return
	# Actual level rows. These independent comparator counts are not earned
	# by a user or actual fights; the host script below exercises real wins.
	var role=Role.new();role.load_local(src);var g=Growth.new().setup(b);g.initials=birth
	var p=role.candidate(g,5,0,"验内丹","experience").profile
	if not p.pets.has("pet1") or p.pets.pet1.type_id!="200110":printerr("wanted actual Firecloud type");quit(4);return
	var pet=p.pets.pet1;var uid=pet.birth6.uid;var j=J.fresh();var entry=J.put(j,pet,"pet1",birth,true)
	if entry.is_empty():quit(5);return
	entry.wins=12;entry.entered=true;entry.earned=240;p[J.KEY]=j
	var bare=p.duplicate(true)
	var q=c.quote(p,"pet1")
	if not q.ok:printerr(q);quit(6);return
	ck(q.gain==60000 and q.after_rank==3 and c.commit(p,q,func(_p):return {"ok":true}).ok,"original 3rd threshold with isolated 12-wins comparator")
	var s=battle(b,p);var u=s.units.pet2;var control=battle(b,bare)
	ck(u.source_type=="200110" and u.source_appearance=="monster_101" and "6197192" in u.skills and not "6297192" in u.skills and not "6197192" in s.units.pet1.skills and u.max_hp-control.units.pet2.max_hp==4000,"source grade3 HP4000 and only owner's first original heal")
	prepare_turn(s);u.mp=400;s.units.hero1.max_hp=12000;s.units.hero1.hp=500
	var r=s.act("6197192","hero1")
	var hits=r.events.filter(func(e):return e.kind=="heal" and e.skill=="6197192")
	ck(r.ok and u.mp==0 and hits.size()==1 and hits[0].target=="hero1" and hits[0].amount==6000 and s.units.hero1.hp==6500,"actual selected living ally, original 400MP and capped 6000")
	if r.events.is_empty():printerr(r);quit(7);return
	var cast=r.events[0]
	ck(cast.rank==1 and cast.core_source_type=="200110" and cast.core_actor_appearance=="monster_101" and cast.source_route.groups[0].name=="magic_200020","own exact route proof, not relocated owner ability")
	var x=battle(b,p);prepare_turn(x);x.units.pet2.mp=400;var before=x.units.hero2.hp
	var full=x.act("6197192","hero2");var heals=full.events.filter(func(e):return e.kind=="heal" and e.skill=="6197192")
	ck(full.ok and heals[0].amount==0 and x.units.hero2.hp==before and x.units.pet2.mp==0,"legal full HP costs MP, no fabricated positive effect")
	x=battle(b,p);prepare_turn(x);x.units.pet2.mp=399;var old=x.snapshot()
	ck(not x.act("6197192","hero1").ok and x.snapshot()==old,"MP insufficient no mutation")
	x=battle(b,p);prepare_turn(x);x.units.hero1.hp=0
	ck("hero1" not in x.targets("6197192") and "enemy1" not in x.targets("6197192"),"dead ally and hostile not legal heal targets")
	x=battle(b,p);prepare_turn(x);x.units.pet2.mp=400;x.units.hero2.hp=60
	var auto=x.auto_step()
	ck(auto.ok and auto.events[0].skill=="6197192" and auto.events[0].target=="hero2","actual local auto heal chooses lowest living ally")
	# Test final original grade (synthetic comparator only, not natural
	# progression speed). Existing rank3 record and six separate stats remain.
	p[J.KEY].individuals[uid].wins=764
	q=c.quote(p,"pet1");ck(q.ok and q.after_rank==15 and c.commit(p,q,func(_p):return {"ok":true}).ok,"cap at real original final threshold")
	var effects=c.effects(p,"pet1",p.pets.pet1)
	var high=battle(b,p);var main=high.units.pet2
	ck(effects.hp==8000 and effects.spd==1200 and effects.def==500 and effects.mp==1000,"original Firecloud final HP/speed/defense/mana flat effects")
	ck(main.max_hp-control.units.pet2.max_hp==8000 and main.spd-control.units.pet2.spd==1200 and main.def-control.units.pet2.def==500 and main.max_mp-control.units.pet2.max_mp==1000,"all raw buffs enter actual battle")
	ck("6297192" in main.skills and not "6197192" in main.skills,"higher original heal replaces rather than duplicates")
	prepare_turn(high);main.mp=500;high.units.hero1.max_hp=15000;high.units.hero1.hp=100
	var healed=high.act("6297192","hero1");var e=healed.events.filter(func(y):return y.kind=="heal" and y.skill=="6297192")
	ck(healed.ok and e.size()==1 and e[0].amount==8000 and main.mp==0,"actual second original 500MP/8000 cap")
	var specified=c.source_plan("401800",15).filter(func(y):return y.id=="6499304")
	ck(specified.size()==1 and specified[0].amount==1500 and specified[0].effect=="atk","actual chief original grade15 attack metadata")
	ck(not c.quote(p,"pet1").ok and p.pets.pet1[Core.KEY].points==Core.MAX_POINTS,"max rank no next credit or overflow")
	print("CORE_ABILITIES_GUARD ",JSON.stringify({"checks":n,"errors":errors,"final_effects":effects}));quit(0 if errors.is_empty() else 1)
