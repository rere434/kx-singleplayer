extends SceneTree
const Socket=preload("res://game/socket_smith.gd")
const Repair=preload("res://game/durability_smith.gd")
const State=preload("res://game/addition_state.gd")
const Role=preload("res://game/role_creation.gd")
const Book=preload("res://rules/rule_book.gd")
const Growth=preload("res://game/progression.gd")
const Sim=preload("res://game/battle_sim.gd")
const Forge=preload("res://game/equipment_forge.gd")
const Iron=preload("res://game/iron_weapon.gd")
const School=preload("res://game/school_weapon.gd")
var errors=[];var n=0
func ck(v:bool,msg:String):
	n+=1
	if not v:errors.append(msg);printerr("WEAPON_GEM_FAIL ",msg)
func _initialize():call_deferred("run")
func transact(s,p,op:String,id:String,writer:Callable,gem:String="",hole:=1)->bool:
	var q=s.quote(p,op,id,gem,hole);return q.ok and s.commit(p,q.token,writer).ok
func repair(s,p,op:String,id:String,writer:Callable)->bool:
	var q=s.quote(p,op,id);return q.ok and s.commit(p,q.token,writer).ok
func act(s,p,op:String,writer:Callable)->bool:
	var q=s.quote(p,op);return q.ok and s.commit(p,writer).ok
func model(b,p,svc):
	b.iron_weapon_facts=svc.facts_for(Iron.hand(p)).duplicate(true) if Iron.hand(p)!="" else {}
	var sim=Sim.new().setup(b);sim.start(p,91);return sim
func hit(sim,total:int)->int:
	var e=[];var target=sim.units.enemy1;var hp=int(target.hp)
	sim._apply(e,sim.units.hero1,target,"attack",total)
	return hp-int(target.hp)
func run():
	var home=OS.get_environment("HOME").simplify_path();var external=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	if not home.get_file().begins_with("kx-main-hand-gems-guard-") or not ProjectSettings.globalize_path("user://").begins_with(home+"/") or not external.is_absolute_path():quit(2);return
	var s=Socket.new();var repairer=Repair.new()
	if not s.setup(external) or not repairer.setup(external):printerr(s.facts.error," ",repairer.facts.error);quit(3);return
	var fs=s.facts
	ck(fs.weapon_items.size()==56 and fs.items.size()==85 and fs.belt_items.size()==8 and fs.materials.size()==20 and repairer.facts.weapon_items.size()==56,"exact original 56 weapons + 85 accessories +8 independent belts, all three blood items")
	ck(fs.materials.get(State.BLOOD3,{}).get("quantity")==3 and fs.materials.get(State.BLOOD10,{}).get("quantity")==10,"original real package content")
	if not errors.is_empty():print("MAIN_HAND_GEMS_GUARD ",JSON.stringify({"checks":n,"errors":errors,"weapons":fs.weapon_items.size(),"materials":fs.materials.keys()}));quit(1);return
	var b=Book.new();b.setup();b.load_accessories(external);b.load_quality(external);b.load_sockets(external);b.load_durability(external);b.armor.load_local(external)
	var role=Role.new();role.load_local(external);var g=Growth.new().setup(b);var p=role.candidate(g,3,1,"验轮","adventure").profile
	p.level=30;p.gold=10000;p.wins=10
	var writer=func(_p):return {"ok":true}
	var svc=School.new();ck(svc.load_catalog(external,p),"real source Shura main-hand family, original skill classes")
	var first="431000";var next="431010"
	ck(svc.select_item(first) and act(svc,p,"buy",writer),"actual original wheel purchase receipt")
	var before=p.duplicate(true);var bare=model(b,p,svc)
	ck(transact(s,p,"buy_blood3","",writer) and transact(s,p,"open_blood3","",writer) and p.inventory.get(State.BLOOD)==3 and not p.inventory.has(State.BLOOD3),"real package opens exactly three true stones")
	ck(not s.quote(p,"open_weapon",first).ok and p.inventory.get(State.BLOOD)==3,"owned but not yet equipped cannot use original main-hand opening")
	ck(act(svc,p,"wear",writer) and fs.weapon_source.equipped(p,first,true),"actual active owner and class proof")
	var raw=model(b,p,svc);var raw_atk=int(raw.units.hero1.atk)
	ck(transact(s,p,"buy_drill","",writer) and not s.quote(p,"open",first).ok and not s.quote(p,"open_weapon","110010").ok and not s.quote(p,"open_weapon2",first).ok,"nonweapon tool/wrong slot/skip hole all rejected")
	var q=s.quote(p,"open_weapon",first);before=p.duplicate(true)
	ck(q.ok and q.consume==3 and not s.commit(p,q.token,func(_p):return {"ok":false}).ok and p==before,"failure on original three-stone confirmation preserves actual materials")
	ck(transact(s,p,"open_weapon",first,writer) and not p.inventory.has(State.BLOOD) and State.record(p,first).socket=={"holes":1,"spirit":0,"gem":"","method":"weapon_blood"},"original three stones consume exactly and no fake spirit")
	var uid=State.record(p,first).uid
	var after_hole=model(b,p,svc);ck(after_hole.units.hero1.socket_recorded_power==1 and after_hole.units.hero1.atk==raw_atk,"original power recorded but no invented damage on empty hole")
	ck(transact(s,p,"buy_gem","",writer,"8001004") and not fs.compatible("110010","8001004") and not s.quote(p,"inlay",first,"8001013",1).ok and transact(s,p,"inlay",first,writer,"8001004",1),"original weapon-only first injury gem")
	var first_hit=model(b,p,svc)
	ck(hit(raw,100)==100 and hit(first_hit,100)==350 and first_hit.units.hero1.atk==raw_atk and first_hit.units.hero2.atk==bare.units.hero2.atk,"+250 is actual direct damage, not attack or other slot")
	ck(transact(s,p,"buy_blood10","",writer) and transact(s,p,"open_blood10","",writer) and p.inventory.get(State.BLOOD)==10,"real ten-stone package stock")
	ck(transact(s,p,"open_weapon2",first,writer) and not p.inventory.has(State.BLOOD) and State.record(p,first).socket.holes==2 and State.record(p,first).socket.gem=="8001004" and State.record(p,first).socket.method=="weapon_blood" and not s.quote(p,"open_weapon2",first).ok,"second consumes exactly ten, retains first and no third")
	ck(transact(s,p,"buy_gem","",writer,"8001020") and transact(s,p,"inlay",first,writer,"8001020",2),"real medium mana second hole")
	var both=model(b,p,svc)
	ck(both.units.hero1.max_mp==bare.units.hero1.max_mp+400 and both.units.hero1.socket_weapon_damage==250 and both.units.hero1.socket_recorded_power==2,"both real independent main-hand effects")
	ck(transact(s,p,"buy_gem","",writer,"8001005") and transact(s,p,"replace",first,writer,"8001005",1) and transact(s,p,"buy_gem","",writer,"8001006") and transact(s,p,"replace",first,writer,"8001006",1),"actual medium and high damage replacement, correct grade constraints")
	var strongest=model(b,p,svc)
	ck(hit(strongest,100)==600 and strongest.units.hero1.socket_recorded_power==3 and strongest.units.hero1.max_mp==bare.units.hero1.max_mp+400,"+500 direct, two hole power plus one high gem recorded only")
	p[State.KEY].pieces[first].wear=20
	var forge=Forge.new();ck(forge.load_local(external).ok and forge.weapon_routes.size()==48 and forge.target(first)==next,"source same-class registered weapon 48 edges, independent old forge graph")
	ck(not forge.quote(p,first).ok,"rank1 cannot upgrade to original rank2 weapon")
	ck(act(svc,p,"train",writer) and School.skill(p,"431",svc.policy)==2,"actual earned fixture win receipt legitimately trains original rank2")
	q=forge.quote(p,first);before=p.duplicate(true)
	ck(q.ok and not forge.commit(p,q.token,func(_p):return {"ok":false}).ok and p==before,"failed upgrade preserves source weapon, receipts, material and both holes")
	q=forge.quote(p,first)
	ck(q.ok and forge.commit(p,q.token,writer).ok and School.hand(p)==next and p.inventory.get(next)==1 and not p.inventory.has(first) and not p[School.RECEIPTS].has(first) and p[School.RECEIPTS].get(next)==1 and State.record(p,next).uid==uid and State.record(p,next).socket.gem=="8001006" and State.record(p,next).socket.gem2=="8001020" and State.wear_lost(p,next)==20,"actual weapon upgrade migrates unique physical UID + both gems + wear, receipt selected target")
	ck(svc.select_item(first) and act(svc,p,"buy",writer) and act(svc,p,"wear",writer) and model(b,p,svc).units.hero1.socket_weapon_damage==0 and State.record(p,first).is_empty(),"fresh lawful original weapon has no inherited gem")
	ck(svc.select_item(next) and act(svc,p,"wear",writer) and model(b,p,svc).units.hero1.socket_weapon_damage==500,"rewear original migrated physical weapon gains back its own gem")
	p[State.KEY].pieces[next].wear=State.wear_cap(fs.row(next))
	var broken=model(b,p,svc);var no_hand=p.duplicate(true);no_hand[School.KEY]="";var baseline=model(b,no_hand,svc)
	ck(broken.units.hero1.atk==baseline.units.hero1.atk and broken.units.hero1.max_mp==baseline.units.hero1.max_mp and broken.units.hero1.socket_weapon_damage==0 and not forge.quote(p,next).ok,"zero durability disables original attack plus both gems; cannot upgrade through broken")
	ck(act(svc,p,"remove",writer) and not svc.quote(p,"wear").ok,"zero weapon can remove but cannot wear")
	ck(repair(repairer,p,"buy","",writer) and repair(repairer,p,"special",next,writer) and act(svc,p,"wear",writer) and State.record(p,next).uid==uid and model(b,p,svc).units.hero1.socket_weapon_damage==500,"actual special repair preserves same original weapon + two gems")
	# The current native Shushan material only provides the first sword's verified look.
	var sh=role.candidate(g,1,0,"验剑","adventure").profile;sh.gold=10000;sh.wins=5;sh.level=30
	var iron=Iron.new();ck(iron.load_catalog(external,1) and iron.select_item(Iron.ID) and act(iron,sh,"buy",writer) and act(iron,sh,"wear",writer),"real Shushan initial mesh path still supports source")
	ck(transact(s,sh,"buy_blood3","",writer) and transact(s,sh,"open_blood3","",writer) and transact(s,sh,"open_weapon",Iron.ID,writer) and transact(s,sh,"buy_gem","",writer,"8001004") and transact(s,sh,"inlay",Iron.ID,writer,"8001004"),"actual mapped Shushan iron sword also uses original blood stones")
	var sh_model=model(b,sh,iron);ck(sh_model.units.hero1.socket_weapon_damage==250 and hit(sh_model,100)==350,"actual mapped sword has source damage; not only stat-only Shura")
	if iron.facts_for("420010").is_empty():
		ck(not forge.quote(sh,Iron.ID).ok,"missing real advanced sword mapping cannot consume genuine weapon")
	print("MAIN_HAND_GEMS_GUARD ",JSON.stringify({"checks":n,"errors":errors,"source_weapons":fs.weapon_items.size(),"direct_high":600,"weapon_routes":forge.weapon_routes.size()}));quit(0 if errors.is_empty() else 1)
