extends SceneTree
## Isolated arithmetic/guard fixtures; not a claim that these pet levels came from a player.
const Book=preload("res://rules/rule_book.gd")
const Growth=preload("res://game/progression.gd")
const Role=preload("res://game/role_creation.gd")
const Cap=preload("res://game/capture_system.gd")
const Relief=preload("res://game/pet_relief.gd")
var passes=0;var failed=[]
func ck(v,message):
	if v:passes+=1
	else:failed.append(message);printerr(message)
func _initialize():call_deferred("run")
func pet(level:int,field:String="")->Dictionary:
	var o={"name":"试验","type_id":"200110","avatar":"monster_101","level":level,"xp":0,"loyalty":75,"total_stars":0,"attrs":{"hp":100,"atk":10,"def":2,"spd":3},"deployed":field!=""}
	if field!="":o.field_slot=field
	return o
func profile(g,level:int)->Dictionary:
	var p=g.new_profile("guide","adventure");p.level=level;p.created_role={"version":1,"name":"练宠","leader":0,"avatar":"player_0001","school_id":1,"starter_type":"402700","opening_mode":"adventure"};return p
func receipt(n:String,p:Dictionary,ids:Array)->Dictionary:
	var units=[]
	for key in ids:
		var d=p.pets[key];units.append({"id":d.field_slot,"side":"ally","source_pet_id":key,"source_type":d.type_id,"source_appearance":d.avatar})
	return {"result":"win","battle_id":n,"units":units}
func run():
	var b=Book.new();ck(b.setup().ok and b.values.adventure_pet_xp_stop_lead==5,"default stop at five");var g=Growth.new().setup(b)
	var p=profile(g,20)
	for gap in [4,5,10,11]:
		var q=pet(20+gap)
		var st=g.adventure_pet_xp_status(p,q)
		ck(st.valid and st.lead==gap and st.eligible==(gap==4),"XP boundary "+str(gap))
		var save=p.duplicate(true);save.pets.test=q
		var capture=Cap.new();capture.attach_profile(save)
		ck(capture.deploy_preview(save,"test").ok==(gap<=10),"separate deployment boundary "+str(gap))
	p.pets={"a":pet(24,"pet1"),"b":pet(25,"pet2"),"reserve":pet(19)}
	p.xp=55
	var z=g.claim_reward(p,receipt("threshold-before",p,["a","b"]))
	ck(z.ok and p.level==21 and p.pets.a.xp==40 and p.pets.b.xp==0 and p.pets.reserve.xp==0 and z.pet_xp_blocked.b.lead==5 and z.pet_xp_blocked.b.owner_needed==21,"exactly five before reward stops even when owner advances this settlement")
	z=g.claim_reward(p,receipt("threshold-after",p,["a","b"]))
	ck(z.ok and p.pets.a.level==25 and p.pets.a.xp==0 and p.pets.b.xp==40,"subsequent eligible battle really resumes XP")
	z=g.claim_reward(p,receipt("missing-entry",p,["a"]))
	ck(z.ok and p.pets.b.xp==40,"deployed but missing actual battle participant receives no XP")
	var previous=p.duplicate(true);ck(not g.claim_reward(p,receipt("missing-entry",p,["a"])).ok and previous==p,"ordinary receipt cannot duplicate XP")
	# The other genuinely entered field seat retains its full pool during a first-seat relief.
	p=profile(g,20);p.pets={"a":pet(24,"pet1"),"b":pet(23,"pet2"),"r1":pet(24),"r2":pet(25)}
	p.pets.r1[Relief.KEY]=1;p.pets.r2[Relief.KEY]=2
	var shared=Relief.experience(p,["a","r1","r2"],40)
	ck(shared=={"a":20,"r1":20,"r2":0},"relief share excludes exact five")
	z=receipt("relief-threshold",p,["a","b"]);z.relief_participants=["a","r1","r2"]
	var result=g.claim_reward(p,z)
	ck(result.ok and p.pets.a.xp==20 and p.pets.b.xp==40 and p.pets.r1.xp==20 and p.pets.r2.xp==0 and result.pet_xp_blocked.has("r2"),"relief split and independent second seat use same cutoff")
	var custom=Book.new();ck(custom.setup({"adventure_pet_xp_stop_lead":6}).ok,"normal validated tuning key")
	var adjusted=Growth.new().setup(custom);var c=profile(adjusted,20);c.pets={"a":pet(25,"pet1")}
	ck(adjusted.claim_reward(c,receipt("custom",c,["a"])).ok and c.pets.a.xp==40,"explicit override applied, differs from default")
	for value in [0,11,4.5,true,"5"]:
		ck(not Book.new().setup({"adventure_pet_xp_stop_lead":value}).ok,"invalid cutoff "+str(value))
	# Previous named and anonymous teaching profiles keep their historical ordinary XP (even high levels).
	var old=profile(g,20);old.created_role.erase("opening_mode");old.pets={"a":pet(40,"pet1")}
	ck(g.claim_reward(old,{"result":"win","battle_id":"legacy-no-proof"}).ok and old.pets.a.xp==40 and old.pets.a.level==40,"legacy ordinary teaching XP behavior unchanged")
	p=profile(g,20);p.pets={"a":pet(31,"pet1")}
	ck(g.claim_reward(p,receipt("overlevel",p,["a"])).ok and p.pets.a.level==31 and p.pets.a.xp==0,"no existing pet level decreased")
	print("ADVENTURE_XP_POLICY "+JSON.stringify({"passed":passes,"failed":failed}))
	quit(0 if failed.is_empty() else 1)
