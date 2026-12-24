extends SceneTree
const Office=preload("res://game/pet_offices.gd")
const Civil=preload("res://game/pet_office_civil_effects.gd")
const Birth=preload("res://game/pet_birth_stats.gd")
var failures=[]
var n=0
func ck(ok:bool,label:String):
	n+=1
	if not ok:failures.append(label)
func _initialize():
	var root_path=OS.get_cmdline_user_args()[0];var b=Birth.new();b.open(root_path)
	var m=Office.new();ck(m.load_original(root_path,b) and m.fresh(),"actual original three files")
	var cfg=Office.cfg()
	ck(not cfg.is_empty() and m.admitted.size()==21,"all ten civil and eleven general gates with real names and exact table anchors")
	ck(not cfg.is_empty() and ["1","2","3","4","5","6","7","8","9","10","112","114","115","116"].all(func(id):return m.admitted.has(id)),"all prior civil and verified general gates")
	var count=0
	for id in m.admitted:
		for species in m.admitted[id]:
			count+=1;var facts=Civil.DEFINITIONS[id]
			ck(b.rows[species].name==facts.species[species] and Civil.admitted_rank_table(id,m.rows[id][species]),"native body and table "+species)
	ck(count==35,"35 actual species links")
	var required_count=0
	for id in ["1","2","3","4","5","6","7","8","9","10","112","114","115","116"]:required_count+=m.admitted.get(id,{}).size()
	ck(required_count==25,"exact prior 24 plus native Feitian links; other integrated roles separate")
	var hp=m.effect("2",{"type":"100700","stars":97},cfg)
	ck(hp.hp_bp==1500 and hp.hp_flat==3000,"official progressive high star HP bands")
	var mp=m.effect("3",{"type":"200110","stars":91},cfg)
	ck(mp.mana_bp==1500 and mp.mana_flat==1250,"mana prior route preserved")
	var speed=m.effect("10",{"type":"413600","stars":100},cfg)
	ck(speed.spd_bp==1500 and speed.spd_flat==400,"original named agility bands")
	var total=m.effect("9",{"type":"211700","stars":40},cfg)
	ck(total.hp_flat==1400 and total.mana_flat==140 and total.atk==500 and total.def==250 and total.spd_flat==50,"original five named fields")
	var initial=m.effect("6",{"type":"211200","stars":1},cfg)
	var upper=m.effect("8",{"type":"211300","stars":100},cfg)
	ck(initial.power==1 and upper.power==13,"guide precedence over conflicting source")
	var extend=cfg.duplicate();extend.power_extended_source=true;extend.percent_extended_source=true
	ck(m.effect("6",{"type":"211200","stars":1},extend).power==0 and m.effect("8",{"type":"211300","stars":100},extend).power==21,"explicit raw extension")
	ck(m.effect("1",{"type":"402100","stars":100},cfg).xp_bp==5000 and m.effect("1",{"type":"402100","stars":100},extend).xp_bp==6500,"guide XP and explicit raw tail")
	ck(m.effect("4",{"type":"201100","stars":100},cfg).damage_out_bp==1500 and m.effect("5",{"type":"401600","stars":100},cfg).damage_in_bp==1500,"both default guide caps")
	var u={"id":"hero1","side":"ally","source_type":"owner","local_pet_office":{"damage_out_bp":1500,"damage_in_bp":1500,"rounding":"nearest"}}
	var v={"id":"enemy1","side":"enemy"};var pet={"id":"pet1","side":"ally","source_type":"200110","local_pet_office":u.local_pet_office}
	ck(Civil.direct_damage(u,v,100)==115 and Civil.direct_damage(v,u,100)==85 and Civil.direct_damage(pet,v,100)==100 and Civil.direct_damage(u,pet,100)==100,"owner only direct hit, no teammate/pet borrowing")
	u.source_type="yuan"
	ck(Civil.direct_damage(u,v,100)==100 and Civil.direct_damage(v,u,100)==100,"Yuan not owner")
	var off=m.effect("112",{"type":"402600","stars":70},cfg);ck(off.heal_flat==1050 and off.revive_flat==1100 and off.xp_bp==3500,"guide conflicting high healing precedence")
	extend.general_extended_source=true
	ck(m.effect("112",{"type":"402600","stars":70},extend).heal_flat==1400 and m.effect("112",{"type":"402600","stars":0},cfg).heal_flat==2,"actual exact source zero/high")
	ck(m.effect("114",{"type":"402500","stars":0},cfg).damage_out_bp==50,"native Zen damage zero star source")
	ck(m.effect("116",{"type":"312000","stars":20},cfg).opposite_bp==400,"actual source opposite damage and separate damage columns")
	var bodies={"hero1":{"id":"hero1","hp":1000,"side":"ally","source_type":"owner","local_pet_office":{"damage_out_bp":200,"opposite_bp":400,"rounding":"nearest","heal_flat":20,"revive_flat":100,"heal_above_cap":true}},"enemy1":{"id":"enemy1","hp":1000,"side":"enemy"},"enemy2":{"id":"enemy2","hp":1000,"side":"enemy"}}
	var opp=Civil.opposite(bodies,"hero1");ck(not opp.is_empty() and Civil.direct_damage(bodies.hero1,bodies[opp],100,bodies)==106 and Civil.direct_damage(bodies.hero1,bodies["enemy2" if opp=="enemy1" else "enemy1"],100,bodies)==102,"single local opposite seat and no copied bonus")
	var patient={"hp":500,"max_hp":1000}
	ck(Civil.heal_amount(bodies.hero1,patient,100,100)==120 and Civil.heal_amount(bodies.hero1,patient,1000,1000)==500 and Civil.heal_amount(bodies.hero1,patient,200,0,true)==300,"actual source flat heal cap and revive calculation")
	var r=m.reward({},{"battle_id":"x",Office.XP_RECEIPT:{"schema":"wrong"}},true,100,false)
	ck(not r.ok and m.reward({},{"battle_id":"x"},true,100,false).bonus==0,"forged victory receipt rejected, absent receipt gives nothing")
	print("CIVIL_OFFICE_PROBE ",JSON.stringify({"checks":n,"errors":failures,"source_roles":m.rows.size(),"civil":m.admitted.size(),"species":count,"actual_owned_scope":"source/controlled arithmetic; no granted test pet"}))
	quit(0 if failures.is_empty() else 1)
