extends RefCounted
## The one 10% original pet basic proc (not a voluntary cast, not three hits).
const R=preload("res://game/role_creation.gd")
const SKU="2000060"
const ID="6100011"
const FLAG="learned_pet_double_strike"
const BASE="res://rules/pet_book_double_strike.json"
const LOCAL="user://pet_book_double_strike.local.json"
static func settings()->Dictionary:
	var d=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not d is Dictionary or d.size()!=3 or d.get("schema")!="kx.pet-double-strike/1":return {}
	d.erase("schema");var dir=DirAccess.open("user://")
	if dir==null or dir.is_link(LOCAL.get_file()) or dir.dir_exists(LOCAL.get_file()):return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ);if f==null or f.get_length()>2048:return {}
		var o=JSON.parse_string(f.get_as_text());if not o is Dictionary:return {}
		for k in o:
			if not d.has(k):return {}
			d[k]=o[k]
	return d if d.enabled is bool and R._exact_int(d.second_damage_pct,1,200) else {}
static func install(u:Dictionary,pet:Dictionary,learned:Dictionary,row:Dictionary):
	var cf=settings();var birth=pet.get("birth6",{});var uid=str(birth.get("uid",""))
	if not cf.get("enabled",false) or uid=="" or u.get("birth_source_uid")!=uid or not pet.get("deployed",false) or u.get("source_type")!=pet.get("type_id") or u.get("source_pet_id","")=="" or u.get("side")!="ally" or u.get("id") not in ["pet1","pet2"] or row.get("id")!=SKU or row.get("skill")!=ID or row.get("percent")!=10 or not learned.has(SKU):return
	var coupon=pet.get("local_learned_books_v1",{}).get(SKU,"")
	if not coupon is String or coupon.length()!=64 or not coupon.is_valid_hex_number():return
	u[FLAG]={"uid":uid,"source_pet_id":str(u.source_pet_id),"book":SKU,"skill":ID,"learning_coupon":coupon,"chance":10,"second_damage_pct":int(cf.second_damage_pct)}
static func eligible(sim,e:Array,u:Dictionary,v:Dictionary,first:int)->bool:
	var p=u.get(FLAG,{})
	if not p is Dictionary or p.get("skill")!=ID or p.get("book")!=SKU or p.get("chance")!=10 or not R._exact_int(p.get("second_damage_pct"),1,200) or p.get("uid","")=="" or p.get("uid")!=u.get("birth_source_uid") or p.get("source_pet_id","")=="" or p.get("source_pet_id")!=u.get("source_pet_id"):return false
	if u.get("id") not in ["pet1","pet2"] or u.get("side")!="ally" or v.get("side")!="enemy" or int(u.get("hp",0))<=0 or int(v.get("hp",0))<=0 or sim.actor!=u.id or not is_same(sim.units.get(u.id),u) or not is_same(sim.units.get(v.id),v) or first<0 or first>=e.size():return false
	var positive=false
	for ev in e.slice(first):
		if not ev is Dictionary:continue
		if ev.get("kind")=="pet_book_followup" and ev.get("actor")==u.id:return false
		if ev.get("kind") in ["defeat","revive"] and ev.get("target") in [u.id,v.id]:return false
		if ev.get("kind")=="damage" and ev.get("skill")=="attack" and ev.get("actor")==u.id and ev.get("target")==v.id and ev.get("amount",0)>0:positive=true
	return positive
static func after_basic(sim,e:Array,u:Dictionary,v:Dictionary,first:int):
	if not eligible(sim,e,u,v,first):return
	var p=u[FLAG];var roll=sim.rng.randi_range(1,100);var proc=roll<=10
	sim._ev(e,"pet_book_followup",u.id,v.id,ID,0)
	e[-1].merge({"uid":p.uid,"learning_coupon":p.learning_coupon,"book":SKU,"source_pet_id":p.source_pet_id,"original_chance":10,"local_second_damage_pct":p.second_damage_pct,"draw":roll,"triggered":proc,"phase":"paid_basic_roll","round":sim.round_no})
	if not proc:return
	var first_extra=e.size();var old=int(v.hp)
	var damage=sim._damage(u,v,.01*float(p.second_damage_pct))
	sim._apply(e,u,v,ID,damage) # Not act("attack"): no extra turn, basic mana/GP, counter generation or another roll.
	for j in range(first_extra,e.size()):
		if e[j].kind=="damage" and e[j].get("actor")==u.id and e[j].get("target")==v.id and e[j].get("skill")==ID:
			e[j].phase="pet_book_second_hit";e[j].native_manual=SKU;e[j].source_pet_uid=p.uid;e[j].pre_hit_hp=old
