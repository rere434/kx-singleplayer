extends RefCounted
## Two designated deputies for the first pet field seat. All tactical state dies with the battle.
const Role=preload("res://game/role_creation.gd")
const Party=preload("res://game/capture_system.gd")
const KEY="relief_deputy"
const CFG="res://rules/pet_relief.json"
const OVERRIDE="user://pet_relief.local.json"
var policy={};var bank={};var keys=[];var affiliation={};var origin="";var last_manual=-1
var entered=[];var change_round=-1;var owner_level=0;var error=""
static func bad(message:String)->Dictionary:return {"ok":false,"message":message}
static func policy_data()->Dictionary:
	var p=JSON.parse_string(FileAccess.get_file_as_string(CFG))
	if not p is Dictionary:return {}
	if FileAccess.file_exists(OVERRIDE):
		var f=FileAccess.open(OVERRIDE,FileAccess.READ);if f==null or f.get_length()>16384:return {}
		var o=JSON.parse_string(f.get_as_text());if not o is Dictionary:return {}
		for k in o:
			if k not in ["manual","auto_on_ko","consume_owner_turn"] or not o[k] is bool:return {}
		p.merge(o,true)
	if p.size()!=4 or p.get("schema")!="kx.pet-relief/1":return {}
	for k in ["manual","auto_on_ko","consume_owner_turn"]:
		if not p.get(k) is bool:return {}
	return p
static func ranked(p:Dictionary)->Array:
	var a=["",""]
	for k in p.get("pets",{}):
		var pet=p.pets[k]
		if not pet is Dictionary or not pet.has(KEY):continue
		if not k is String or not Role._exact_int(pet[KEY],1,2):return []
		var at=int(pet[KEY])-1;if a[at]!="":return []
		a[at]=k
	return a
static func eligible(p:Dictionary,pet:Dictionary)->bool:
	var lv=p.get("level");var pl=pet.get("level");var loy=pet.get("loyalty",70)
	return Role._exact_int(lv,1,100000) and Role._exact_int(pl,1,100000) and int(pl)<=int(lv)+10 and Role._exact_int(loy,60,100)
static func checked_avatar(p:Dictionary,pet:Dictionary,registry,egg_catalog=null)->String:
	if pet.get("origin")=="local_egg_hatch":
		return "" if egg_catalog==null else str(egg_catalog.combat_pet(pet,"pet1").get("source_appearance",""))
	if registry==null:return ""
	var type=pet.get("type_id");var avatar=""
	var native=Role.unit_pet(pet)
	if not native.is_empty() and Role.get_role(p).get("starter_type")==type:
		avatar=str(native.avatar)
	elif registry.rows.has(type) and (type in ["200110","311700"] or not preload("res://game/taming_contracts.gd").battle_pet(pet,"pet1").is_empty()):
		avatar=str(registry.rows[type].avatar)
	if not avatar.begins_with("monster_") or pet.get("avatar",avatar)!=avatar or not registry._check_model(avatar.trim_prefix("monster_")).ok:return ""
	return avatar
static func register(p:Dictionary,key:String,writer:Callable)->Dictionary:
	var pet=p.get("pets",{}).get(key);var a=ranked(p)
	if not pet is Dictionary or not writer.is_valid() or a.size()!=2:return bad("名册异常或不可写；没有更改。")
	var copy=p.duplicate(true);var msg=""
	if pet.has(KEY):
		copy.pets[key].erase(KEY);msg="已撤下这只候补；常驻出阵不变。"
	else:
		if pet.get("deployed")!=false or not eligible(p,pet):return bad("须为储备活宠；等级不高于主人10级、忠诚至少60。")
		var first=a.find("");if first<0:return bad("两个候补已满，请先撤下一只。")
		copy.pets[key][KEY]=first+1;msg="已登记第%d副将：%s。"%[first+1,pet.get("name",key)]
	var r=writer.call(copy.duplicate(true));if not r is Dictionary or not r.get("ok",false):return bad("未能保存候补设置，没有改动。")
	p.clear();p.merge(copy,true);return {"ok":true,"message":msg,"persisted":true}
func prepare(sim,p:Dictionary,registry)->bool:
	policy=policy_data();bank={};keys=[];entered=[];affiliation={};error="";last_manual=-1;change_round=-1
	if policy.is_empty() or not p.get("pets") is Dictionary or not sim.units.has("pet1") or registry==null or not sim.units.has("hero1"):return false
	var ranked_keys=ranked(p);if ranked_keys.is_empty():return false
	origin=sim.units.pet1.source_pet_id;if not p.pets.has(origin):return false
	owner_level=int(p.get("level",0));entered.append(origin);affiliation[origin]=eligible(p,p.pets[origin])
	for k in ranked_keys:
		if k=="" or k==origin or not p.pets.has(k) or p.pets[k].get("deployed")!=false or not eligible(p,p.pets[k]):continue
		var pet:Dictionary=p.pets[k];var type=pet.get("type_id");var avatar=checked_avatar(p,pet,registry,sim.book.egg_catalog)
		if avatar=="":continue
		# Same source-backed pet construction as the main battle; no copied base-slot skills.
		var copy=p.duplicate(true)
		for cid in copy.pets:copy.pets[cid].deployed=false
		copy.pets[k].deployed=true;copy.pets[k].field_slot="pet1"
		var dummy=sim.get_script().new().setup(sim.book);dummy.start(copy,1)
		var built=dummy.units.get("pet1",{});if built.get("source_pet_id")!=k or built.get("source_appearance")!=avatar or built.get("source_type")!=type:continue
		for sid in dummy._pet_rows:sim._pet_rows[sid]=dummy._pet_rows[sid]
		keys.append(k);affiliation[k]=true;bank[k]=built.duplicate(true)
	return not keys.is_empty()
func options(sim)->Array:
	var out=[];var pool=keys.duplicate()
	if not origin in pool:pool.append(origin)
	for k in pool:
		if bank.has(k) and bank[k].hp>0 and affiliation.get(k,false):out.append({"key":k,"name":bank[k].name,"hp":int(bank[k].hp),"max_hp":int(bank[k].max_hp),"mp":int(bank[k].mp),"active":false})
	return out
func ready(sim)->bool:
	return not policy.is_empty() and policy.manual and sim.result=="" and sim.actor=="hero1" and sim.units.hero1.hp>0 and int(sim.round_no)!=last_manual and not options(sim).is_empty()
func _replace(sim,key:String,reason:String)->Dictionary:
	var from:Dictionary=sim.units.pet1;var next:Dictionary=bank[key]
	bank.erase(key);bank[str(from.source_pet_id)]=from;sim.units.pet1=next;change_round=sim.round_no
	if not key in entered:entered.append(key)
	return {"kind":"pet_swap","actor":"hero1","target":"pet1","amount":0,"skill":"relief","previous_id":from.source_pet_id,"new_id":key,"previous_appearance":from.source_appearance,"new_appearance":next.source_appearance,"reason":reason}
func manual(sim,id:String,token:String)->Dictionary:
	if not ready(sim) or token!=ticket(sim) or not bank.has(id) or not affiliation.get(id,false) or bank[id].hp<=0:return bad("本回合不能这样召唤；没有消耗行动。")
	var event=_replace(sim,id,"manual");last_manual=sim.round_no;var e=[event]
	sim.last_message="召唤 · "+str(sim.units.pet1.name)+"接替主战位。"
	if policy.consume_owner_turn:
		sim._age(sim.units.hero1);sim._advance(e)
	if sim.result!="":sim._ev(e,"end","","","")
	return {"ok":true,"events":e,"result":sim.result,"message":sim.last_message}
func ticket(sim)->String:return "%s/%s/%s/%s"%[sim.battle_id,sim.round_no,sim.actor,sim.units.pet1.source_pet_id]
func promote(sim,e:Array)->void:
	if not policy.get("auto_on_ko",false) or sim.units.pet1.hp>0 or sim.units.hero1.hp<=0:return
	var anyfoe=false
	for u in sim.units.values():
		if u.side=="enemy" and u.hp>0:anyfoe=true;break
	if not anyfoe:return
	# Only numbered deputies auto-promote; a removed main can be manually recalled when alive.
	for k in keys:
		if bank.has(k) and bank[k].hp>0 and affiliation.get(k,false):
			e.append(_replace(sim,k,"defeat"));return
func xp_keys(sim)->Array:
	var out=[]
	for k in entered:
		if not k in out:out.append(k)
	return out

## Ordinary reward still has one pool per original slot; only the switched main pool is shared.
## A forged or stale participant list must not cause a duplicated award.
static func experience(p:Dictionary,participants:Array,pool:int,stop_lead:int=5)->Dictionary:
	if stop_lead<1 or stop_lead>10:return {}
	var field=Party.formation(p);var ranks=ranked(p)
	if participants.size()<2 or participants.size()>3 or not field.has("pet1") or ranks.size()!=2 or participants[0]!=field.pet1.id:return {}
	var seen={};var receivers=[]
	for i in participants.size():
		var k=participants[i]
		if not k is String or seen.has(k) or not p.pets.has(k) or (i>0 and not k in ranks):return {}
		seen[k]=true
		var pet:Dictionary=p.pets[k]
		if int(pet.level)-int(p.level)<stop_lead:receivers.append(k)
	var result={}
	for k in participants:result[k]=0
	if not receivers.is_empty():
		var share=pool/receivers.size();var rem=pool%receivers.size()
		for i in receivers.size():result[receivers[i]]=share+(1 if i<rem else 0)
	return result
