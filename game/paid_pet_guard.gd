extends RefCounted
## Explicit 5670 paid guardian stance. Per-battle only, never a learned innate or Alt+T order.
const ID="6100021"
const SKU="2000001"
const FLAG="learned_paid_guardian"
const BASE="res://rules/paid_pet_guard.json"
const OVER="user://paid_pet_guard.local.json"
const SINGLE=["attack","6101360","6100003","6102319","6100320","6101173","100003"]
const GROUP="100008" # only this callsite supplies a complete current action's victim list
static func parse(base,o)->Dictionary:
	if not base is Dictionary or base.size()!=4 or base.get("schema")!="kx.paid-guardian/1" or not o is Dictionary:return {}
	var d=base.duplicate();d.erase("schema")
	for k in o:
		if not d.has(k):return {}
		d[k]=o[k]
	if not d.get("enabled") is bool or d.get("cost") not in ["consume_turn","one_toggle_free"] or d.get("scope") not in ["reviewed_direct","basic_only"]:return {}
	return d
static func settings()->Dictionary:
	var dir=DirAccess.open("user://");if dir==null or dir.is_link(OVER.get_file()) or dir.dir_exists(OVER.get_file()):return {}
	var patch={}
	if FileAccess.file_exists(OVER):
		var f=FileAccess.open(OVER,FileAccess.READ);if f==null or f.get_length()>2048:return {}
		patch=JSON.parse_string(f.get_as_text())
	return parse(JSON.parse_string(FileAccess.get_file_as_string(BASE)),patch)
static func load_paid(u:Dictionary,p:Dictionary,row:Dictionary,coupon:String)->void:
	var cf=settings();var uid=p.get("birth6",{}).get("uid","")
	if not cf.get("enabled",false) or row.get("id")!=SKU or row.get("skill")!=ID or row.get("percent")!=100 or uid=="" or uid!=u.get("birth_source_uid") or u.get("source_pet_id","")=="" or u.get("side")!="ally" or u.get("id") not in ["pet1","pet2"] or coupon.length()!=64 or not coupon.is_valid_hex_number():return
	u[FLAG]={"uid":uid,"coupon":coupon,"pet":u.source_pet_id,"active":false,"last":-1,"scope":cf.scope,"cost":cf.cost}
	if not ID in u.skills:u.skills.append(ID)
static func known(s,u:Dictionary)->bool:
	var z=u.get(FLAG,{})
	return z is Dictionary and z.get("uid","")!="" and z.uid==u.get("birth_source_uid") and z.get("pet","")!="" and z.pet==u.get("source_pet_id") and u.get("id") in ["pet1","pet2"] and u.get("side")=="ally" and int(u.get("hp",0))>0 and is_same(s.units.get(u.id),u)
static func owner(s)->bool:
	var h=s.units.get("hero1",{})
	return s.yuan_active=="hero" and h.get("id")=="hero1" and h.get("side")=="ally" and int(h.get("hp",0))>0
static func row(s)->Dictionary:
	var u=s.units.get(s.actor,{})
	if not known(s,u):return {}
	return {"id":ID,"name":("停止忠心护主" if u[FLAG].active else "忠心护主"),"description":"原书主动：保护自己的主人。一级承担100%直接伤害；宠物生命不足的部分由主人承担。状态、毒伤不转。","target_kind":"self","cost":0,"kind":"paid_guardian"}
static func targets(s)->Array:
	var u=s.units.get(s.actor,{})
	return [s.actor] if s.result=="" and known(s,u) and owner(s) and u[FLAG].last!=s.round_no else []
static func command(s,target:String)->Dictionary:
	if not target in targets(s):return s._err("需在这只已学书幻兽的回合选择法术；无需选择其他主人，本轮最多切换一次。")
	var u=s.units[target];var z=u[FLAG];z.active=not z.active;z.last=s.round_no
	var events=[{"kind":"paid_guard_stance","actor":u.id,"target":"hero1","skill":ID,"amount":0,"on":z.active,"book":SKU,"uid":z.uid,"coupon":z.coupon,"mp_cost":0,"local_turn_cost":z.cost,"scope":z.scope}]
	var msg="%s%s忠心护主（本人）"%[u.name,"发动" if z.active else "停止"]
	if z.cost=="consume_turn":return s.finish_ground_action(events,u,msg)
	s.last_message=msg;return {"ok":true,"events":events,"result":s.result,"message":msg}
static func leave(u:Dictionary)->void:
	if u.has(FLAG):u[FLAG].active=false
static func clear_owner(s)->void:
	for k in ["pet1","pet2"]:leave(s.units.get(k,{}))
static func pick(s,att:Dictionary,source:String)->Dictionary:
	if not owner(s) or att.get("side")!="enemy":return {}
	var opts=[]
	for k in ["pet1","pet2"]:
		var u=s.units.get(k,{})
		if known(s,u) and u[FLAG].active and (source=="attack" or (u[FLAG].scope=="reviewed_direct" and (source in SINGLE or source==GROUP))):opts.append(u)
	if opts.is_empty():return {}
	# Historical PK randomly picks one; applying that policy to several pets in PvE is a local interpretation.
	return opts[0] if opts.size()==1 else opts[s.rng.randi_range(0,opts.size()-1)]
static func plan(s,att:Dictionary,to:Dictionary,id:String,group:Dictionary)->Dictionary:
	if to.get("id")!="hero1" or not is_same(s.units.get("hero1"),to):return {}
	if id==GROUP:return group.get("pet",{})
	if id not in SINGLE:return {}
	return pick(s,att,id)
static func area(s,att:Dictionary,targets_:Array)->Dictionary:
	if not "hero1" in targets_:return {}
	var pet=pick(s,att,GROUP)
	if pet.is_empty():return {}
	return {"pet":pet,"also_targeted":pet.id in targets_,"covered":false,"uid":pet[FLAG].uid}
static func protected_area_instance(s,u:Dictionary,area_:Dictionary)->bool:
	return not area_.is_empty() and area_.get("also_targeted",false) and area_.get("covered",false) and is_same(u,area_.pet) and u.get("birth_source_uid","")==area_.uid and is_same(s.units.get(u.id),u)
static func transfer(s,e:Array,att:Dictionary,to:Dictionary,pet:Dictionary,id:String,amount:int,area_:Dictionary)->int:
	if amount<=0 or pet.is_empty() or not owner(s) or to.id!="hero1" or not known(s,pet) or not pet[FLAG].active:return 0
	var claimed=mini(amount,int(pet.hp));var taken=load("res://game/pet_batch_art_effects.gd").reduce(pet,claimed,"direct");var hp=int(pet.hp);pet.hp-=taken
	if not area_.is_empty():area_.covered=true
	s._ev(e,"book_guard_transfer",pet.id,to.id,ID,taken)
	e[-1].merge({"owner":"hero1","uid":pet[FLAG].uid,"coupon":pet[FLAG].coupon,"original_share":100,"original_reduction":0,"owner_overflow":amount-claimed,"source_skill":id,"pet_before":hp,"pet_after":int(pet.hp)})
	s._ev(e,"damage",att.id,pet.id,id,taken);e[-1].phase="paid_book_guard";e[-1].guard_skill=ID;e[-1].source_pet_uid=pet[FLAG].uid
	if taken<claimed:e[-1].divine_shield_reduction=claimed-taken
	if pet.hp==0:s._defeat(e,att.id,pet,id,{"phase":"paid_book_guard"})
	return claimed
