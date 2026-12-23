extends SceneTree
const Core=preload("res://game/pet_core.gd")
const Book=preload("res://rules/rule_book.gd")
const Birth=preload("res://game/pet_birth_stats.gd")
const Role=preload("res://game/role_creation.gd")
const Growth=preload("res://game/progression.gd")
const J=preload("res://game/pet_journal.gd")
const Sim=preload("res://game/battle_sim.gd")
const Recovery=preload("res://game/school_recovery.gd")
var n=0;var errors=[];var facts={}
func ck(ok:bool,msg:String)->bool:
	n+=1
	if not ok:errors.append(msg);printerr("CORE_DEFENSE_FAIL ",msg)
	return ok
func _initialize():call_deferred("go")
func seed_for(first:bool,second:int=-1)->int:
	for seed_ in range(1,1000):
		var gen=RandomNumberGenerator.new();gen.seed=seed_
		if (gen.randf()<.30)!=first:continue
		if second<0 or int(gen.randf()<.40)==second:return seed_
	return 0
func field(b,p):
	var s=Sim.new().setup(b);s.start(p,11);return s
func turn(s,id:String):
	s.actor=id;s.pos=s.order.find(id)
func grant(b,birth,p:Dictionary,key:String,wins:int)->bool:
	# Deliberately controlled comparator journal. No player save is written,
	# and the source-level effects are checked on actual original type rows.
	var pet=p.pets[key];var j=J.fresh();var item=J.put(j,pet,key,birth,true)
	if item.is_empty():return false
	item.entered=true;item.wins=wins;item.earned=wins*20;p[J.KEY]=j
	var q=b.pet_core.quote(p,key)
	return q.ok and b.pet_core.commit(p,q,func(_p):return {"ok":true}).ok
func harm(s,v:Dictionary,amount:int,seed_:int,by:String="attack",n_:int=1)->Array:
	var e=[];s.rng.seed=seed_;s._apply(e,s.units.enemy1,v,by,amount,n_);return e
func goes_before(s,id:String):
	s.pos=s.order.find(id)-1
func go():
	var src=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):src=arg.trim_prefix("--asset-root=")
	var b=Book.new();b.setup();var valid=b.load_native_traits(src);var birth=Birth.new();var original=birth.open(src,"");b.attach_egg_source(src,birth)
	if not valid.ok or not original.ok:quit(3);return
	var role=Role.new();role.load_local(src);var g=Growth.new().setup(b);g.initials=birth
	var base=role.candidate(g,5,0,"验内丹续","experience").profile
	var high=base.duplicate(true);var low=base.duplicate(true)
	if not ck(base.pets.pet1.type_id=="200110" and grant(b,birth,high,"pet1",764) and grant(b,birth,low,"pet1",20),"isolated exact source Firecloud final and grade4 comparators"):done();return
	var raw=b.pet_core.effects(high,"pet1",high.pets.pet1)
	ck(raw.revive.id=="6897197" and raw.revive.chance==100 and raw.revive.cap==15000 and raw.revive.percent==80 and raw.regen==4000 and raw.evade==30 and raw.active.has("6197191") and raw.active.has("6197196"),"real source rank15 high revival, recovery, extra dodge and 2 support rows")
	var lower=b.pet_core.effects(low,"pet1",low.pets.pet1)
	ck(lower.rank==4 and lower.revive.id=="6197197" and lower.revive.chance==40 and lower.revive.percent==30 and lower.revive.cap==10000 and not lower.active.has("6197191"),"actual original lower grade, no prematurely learned active")
	var hit_seed=seed_for(false);var dodge_seed=seed_for(true);var successful=seed_for(false,1);var failed=seed_for(false,0)
	var s=field(b,high);var u=s.units.pet2;var at=int(u.hp);var e=harm(s,u,500,dodge_seed,"attack",4)
	ck(e.size()==1 and e[0].kind=="evade" and e[0].skill=="6197200" and e[0].chance==30 and int(u.hp)==at,"one source extra dodge rejects entire actual segmented damage action")
	e=harm(s,u,500,hit_seed)
	ck(int(u.hp)==at-500 and e[0].kind=="damage" and e[0].amount==500,"other seeded attack actually lands")
	s=field(b,base);u=s.units.pet2;at=int(u.hp);e=harm(s,u,100,dodge_seed)
	ck(u.hp==at-100 and e[0].kind=="damage","same roll no granted extra dodge on untrained individual")
	s=field(b,high);u=s.units.pet2;u.core_evade_scope="physical";at=int(u.hp);e=harm(s,u,100,dodge_seed,"100003")
	ck(u.hp==at-100 and not e.any(func(x):return x.kind=="evade"),"local alternative physical-only excludes magic rather than silently changing source rate")
	s=field(b,high);u=s.units.pet2;u.max_hp=20000;u.hp=10;u.bleed=2;u.weak=2;var mp=int(u.mp);var id=u.source_pet_id
	e=harm(s,u,100,hit_seed,"attack",3)
	ck(e.size()==3 and e[0].kind=="damage" and e[1].kind=="defeat" and e[2].kind=="revive" and e[2].amount==15000 and e[2].core_pet_key==id and u.hp==15000 and u.mp==mp and u.bleed==0 and u.weak==0,"same original body immediately revives to cap once; lethal segmented batch stops; temporary states only clear")
	e=harm(s,u,30000,hit_seed)
	ck(u.hp==0 and e.size()==2 and e[-1].kind=="defeat" and u.core_revived,"second death no duplicate revive")
	s=field(b,low);u=s.units.pet2;u.hp=1;e=harm(s,u,100,successful)
	ck(u.hp==roundi(u.max_hp*.30) and e[-1].phase=="core_auto_revive","lower raw 40% roll succeeds and recovers 30% max")
	s=field(b,low);u=s.units.pet2;u.hp=1;e=harm(s,u,100,failed)
	ck(u.hp==0 and u.core_revive_attempted and not u.core_revived and e[-1].kind=="defeat","first actual failed roll consumes local attempt, not a revival")
	# Isolated comparator for subsequently external restoration (not a saved
	# user resurrection); the same living Dictionary does not reset its gate.
	u.hp=1;e=harm(s,u,100,successful)
	ck(u.hp==0 and not e.any(func(x):return x.kind=="revive"),"external restoration cannot reset the default once-attempt rule")
	u.core_revive_first_attempt_only=false;u.hp=1;e=harm(s,u,100,successful)
	ck(u.hp>0 and e[-1].kind=="revive","explicit alternate policy allows a further unsuccessful-attempt retry but still single success")
	s=field(b,high);u=s.units.pet2;u.hp=100;u.max_hp=30000;goes_before(s,"pet2");e=[];s._advance(e)
	ck(u.hp==4100 and e.size()==1 and e[0].phase=="core_regen" and e[0].amount==4000 and u.core_regen_id=="6398076","actual personal turn capped original 20% recovery, no mana cost")
	s=field(b,high);u=s.units.pet2;u.hp=1;u.bleed=2;u.bleed_power=100;u.bleed_from="enemy1";goes_before(s,"pet2");e=[];s._advance(e)
	ck(e.size()>=3 and e[0].kind=="bleed" and e[1].kind=="defeat" and e[2].phase=="core_auto_revive" and not e.any(func(x):return x.get("phase")=="core_regen") and u.hp>0 and s.actor!="pet2","lethal real bleed advances without duplicate turn healing, native same-body revival")
	s=field(b,high);u=s.units.pet2;u.mp=1500;turn(s,"pet2");s.units.hero1.hp=0;var corpse=s.units.hero1;var maxhp=int(corpse.max_hp);var self_mp=int(corpse.mp)
	ck(s.targets("6197191")==["hero1"] and s.targets("6197192").size()==0,"only actual present dead friend eligible for core active resurrection, lower heal not retained")
	var r=s.act("6197191","hero1");var result=r.events.filter(func(x):return x.kind=="revive" and x.skill=="6197191")
	ck(r.ok and result.size()==1 and result[0].amount==roundi(maxhp*.8) and corpse.hp==roundi(maxhp*.8) and corpse.mp==self_mp and u.mp==0 and u.core_active_revived and r.events[0].core_actor_appearance=="monster_101" and r.events[0].source_route.groups.is_empty(),"1500 MP same actual corpse, 80% local maximum formula, raw empty group")
	s.units.hero2.hp=0;turn(s,"pet2");u.mp=1500;var old=s.snapshot();ck(s.targets("6197191").is_empty() and not s.act("6197191","hero2").ok and s.snapshot()==old,"only one active success per individual per battle")
	s=field(b,high);u=s.units.pet2;turn(s,"pet2");u.mp=1000;var v=s.units.hero2
	v.bleed=2;v.bleed_power=10;v.sleep=1;v.bind=2;v.hg_turns=1;v.guard=true;v.fatigue_phase=1;v.fatigue_pct=20;v.socket_weapon_damage=250
	r=s.act("6197196","hero2");var clean=r.events.filter(func(x):return x.phase=="core_cleanse" if x.has("phase") else false)
	ck(r.ok and clean.size()==1 and clean[0].removed.size()==4 and v.bleed==0 and v.sleep==0 and v.bind==0 and int(v.get("hg_turns",0))==0 and v.socket_weapon_damage==250 and u.mp==0 and r.events[0].source_route.groups.size()==2,"source 1000MP cleanse removes actual implemented negative states, retains gear and exact source routes")
	s=field(b,high);u=s.units.pet2;turn(s,"pet2");u.mp=1000;r=s.act("6197196","hero2");clean=r.events.filter(func(x):return x.kind=="cleanse")
	ck(r.ok and clean.size()==1 and clean[0].amount==0 and u.mp==0,"legal no-negative cleanse emits zero and still costs true MP")
	# Available actual original secondary school starter type. Test source
	# effect on combat data; native 536 mesh is absent from this sample.
	var reduce=role.candidate(g,2,0,"防御对照","adventure").profile
	if not ck(reduce.pets.starter.type_id=="402600" and grant(b,birth,reduce,"starter",264),"original 402600 rank10 comparator"):done();return
	s=field(b,reduce);u=s.units.pet1;at=int(u.hp);e=harm(s,u,100,hit_seed)
	ck(u.core_reduce==10 and u.core_reduce_id=="6199305" and u.hp==at-90 and e[0].amount==90,"raw ten-percent native reduction actually reduces hostile damage")
	# Independent verified tiger-injury state and Dao cross-module boundary:
	# controlled status storage, not a newly granted enemy spell or natural high-rank player.
	var Injury=preload("res://game/school_injury.gd")
	var Support=preload("res://game/school_support.gd")
	var wounded={"turns":3,"power":50,"source_id":"enemy1","source_body":s.units.enemy1.source_appearance,"percent":5,"scope":"personal_turn","cap":50,"initial_damage":1000}
	u[Support.SKEY]={};u[Support.SKEY]["400001"]=wounded.duplicate(true)
	at=int(u.hp);e=[];var lethal=Injury.tick(s,e,u)
	ck(not lethal and u.hp==at-45 and e[0].phase=="tick" and e[0].amount==45 and Support.state(u,"400001").turns==2,"real stored tiger wound loses actual 45 after independent original 10% Dao reduction; no other multipliers")
	facts={"actual_species":raw.revive.id,"regen":raw.regen,"first_chance":lower.revive.chance,"last_cap":raw.revive.cap,"reduce_type":u.source_type,"reduce_id":u.core_reduce_id}
	s=field(b,high);u=s.units.pet2;u.hp=1;u.core_clear_temp=false
	u[Support.SKEY]={};u[Support.SKEY]["400001"]=wounded.duplicate(true);goes_before(s,"pet2");e=[];s._advance(e)
	ck(e.size()>=3 and e[0].phase=="tick" and e[0].amount==1 and e[1].kind=="defeat" and e[1].phase=="tick" and e[2].phase=="core_auto_revive" and u.hp>0 and Support.state(u,"400001").is_empty() and s.actor!="pet2" and not e.any(func(x):return x.get("phase")=="core_regen"),"lethal tiger wound clears even if other temporary states retained; real same-body immediate revival with no extra turn")
	done()
func done():
	print("CORE_DEFENSE_GUARD ",JSON.stringify({"checks":n,"errors":errors,"facts":facts}));quit(0 if errors.is_empty() else 1)
