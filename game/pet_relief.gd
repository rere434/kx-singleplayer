extends RefCounted
## Numbered deputies auto-relieve; first-echelon reserves are summon-only. Battle state stays per individual.
const Role=preload("res://game/role_creation.gd")
const Party=preload("res://game/capture_system.gd")
const KEY="relief_deputy"
const FIRST="relief_first_echelon"
const FIRST_CAP=9
const CFG="res://rules/pet_relief.json"
const OVERRIDE="user://pet_relief.local.json"
var policy={};var bank={};var keys=[];var auto_keys=[];var labels={};var affiliation={};var origin="";var last_manual=-1
var last_manual_receipt:Dictionary={}
var entered=[];var change_round=-1;var owner_level=0;var error=""
static func bad(message:String)->Dictionary:return {"ok":false,"message":message}
static func parse_policy(defaults,over)->Dictionary:
	if not defaults is Dictionary or not over is Dictionary:return {}
	var p=defaults.duplicate()
	if p.size()!=7 or p.get("schema")!="kx.pet-relief/2":return {}
	for k in over:
		if k=="schema" or not p.has(k):return {}
		p[k]=over[k]
	# Old explicit unified policy is a user choice; do not reinterpret its true/false.
	if over.has("consume_owner_turn") and not over.has("cost_mode"):p.cost_mode="uniform"
	if p.get("cost_mode") not in ["historical_2009","uniform"]:return {}
	for k in ["manual","auto_on_ko","consume_owner_turn","first_echelon_manual","recall_consumes_turn"]:
		if not p.get(k) is bool:return {}
	return p
static func policy_data()->Dictionary:
	var over={}
	if FileAccess.file_exists(OVERRIDE):
		var f=FileAccess.open(OVERRIDE,FileAccess.READ);if f==null or f.get_length()>16384:return {}
		over=JSON.parse_string(f.get_as_text())
	return parse_policy(JSON.parse_string(FileAccess.get_file_as_string(CFG)),over)
static func ranked(p:Dictionary)->Array:
	if not p.get("pets") is Dictionary:return []
	var a=["",""]
	for k in p.get("pets",{}):
		var pet=p.pets[k]
		if not pet is Dictionary or not pet.has(KEY):continue
		if not k is String or k.is_empty() or not Role._exact_int(pet[KEY],1,2):return []
		var at=int(pet[KEY])-1;if a[at]!="":return []
		a[at]=k
	return a
static func first(p:Dictionary)->Array:
	var out=[];out.resize(FIRST_CAP);out.fill("")
	if not p.get("pets") is Dictionary or ranked(p).size()!=2:return []
	for k in p.pets:
		var pet=p.pets[k]
		if not pet is Dictionary or not pet.has(FIRST):continue
		if not k is String or k.is_empty() or pet.has(KEY) or pet.get("deployed")!=false or not Role._exact_int(pet[FIRST],1,FIRST_CAP):return []
		var at=int(pet[FIRST])-1
		if out[at]!="":return []
		out[at]=k
	return out
static func has_reserves(p:Dictionary)->bool:
	var a=ranked(p);var b=first(p);var cfg=policy_data()
	if a.size()!=2 or b.size()!=FIRST_CAP or cfg.is_empty():return false
	return a.any(func(k):return k!="") or (cfg.first_echelon_manual and b.any(func(k):return k!=""))
static func eligible(p:Dictionary,pet:Dictionary)->bool:
	var lv=p.get("level");var pl=pet.get("level");var loy=pet.get("loyalty",70)
	return Role._exact_int(lv,1,100000) and Role._exact_int(pl,1,100000) and int(pl)<=int(lv)+10 and Role._exact_int(loy,60,100)
static func checked_avatar(p:Dictionary,pet:Dictionary,registry,egg_catalog=null)->String:
	if pet.get("origin")=="original_quest_6133":
		if egg_catalog==null or registry==null:return ""
		var own=load("res://game/cultivation_fox_reward.gd").combat_pet(p,pet,egg_catalog.ledger)
		return str(own.get("source_appearance","")) if not own.is_empty() else ""
	if pet.get("origin")=="local_ascension_monkey":
		if egg_catalog==null or registry==null:return ""
		var own=preload("res://game/ascension_monkey_reward.gd").combat_pet(p,pet,egg_catalog.ledger)
		return str(own.get("source_appearance","")) if not own.is_empty() and registry._check_model("443").ok else ""
	if pet.get("origin")=="local_egg_hatch":
		if egg_catalog==null:return ""
		var body=egg_catalog.combat_pet(pet,"pet1")
		if body.is_empty() or not egg_catalog.source_current(str(pet.get("type_id","")),pet.get("birth6",{}).get("acquired",{}).get("native_held",false)==true):return ""
		return str(body.get("source_appearance",""))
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
	if not p.get("pets") is Dictionary:return bad("名册异常或不可写；没有更改。")
	var pet=p.get("pets",{}).get(key);var a=ranked(p)
	if not pet is Dictionary or not writer.is_valid() or a.size()!=2 or first(p).size()!=FIRST_CAP:return bad("名册异常或不可写；没有更改。")
	var copy=p.duplicate(true);var msg=""
	if pet.has(KEY):
		copy.pets[key].erase(KEY);msg="已撤下这只候补；常驻出阵不变。"
	else:
		if pet.has(FIRST):return bad("先撤下第一梯队，再登记副将。")
		if pet.get("deployed")!=false or not eligible(p,pet):return bad("须为储备活宠；等级不高于主人10级、忠诚至少60。")
		var free_slot=a.find("");if free_slot<0:return bad("两个候补已满，请先撤下一只。")
		copy.pets[key][KEY]=free_slot+1;msg="已登记第%d副将：%s。"%[free_slot+1,pet.get("name",key)]
	var r=writer.call(copy.duplicate(true));if not r is Dictionary or not r.get("ok",false):return bad("未能保存候补设置，没有改动。")
	p.clear();p.merge(copy,true);return {"ok":true,"message":msg,"persisted":true}
static func register_first(p:Dictionary,key:String,writer:Callable,seat:int=0)->Dictionary:
	# seat=0 toggles removal or the first vacant slot. Explicit vacant slot moves an already registered pet.
	if not p.get("pets") is Dictionary:return bad("第一梯队名册异常或不可写；没有改动。")
	var pet=p.get("pets",{}).get(key);var order=first(p);var cfg=policy_data()
	if not pet is Dictionary or order.size()!=FIRST_CAP or not writer.is_valid() or seat<0 or seat>FIRST_CAP:return bad("第一梯队名册异常或不可写；没有改动。")
	var copy=p.duplicate(true);var msg=""
	if pet.has(FIRST) and seat==0:
		copy.pets[key].erase(FIRST);msg="已撤下第一梯队幻兽；个体仍在储备。"
	else:
		if not cfg.get("first_echelon_manual",false):return bad("本机已关闭第一梯队召唤。")
		if pet.has(KEY) or pet.get("deployed")!=false or not eligible(p,pet):return bad("仅本人合格储备宠；先撤下副将或常驻出阵。")
		var at=order.find("") if seat==0 else seat-1
		if at<0 or order[at]!="":return bad("该格非空或九格已满，不能覆盖其他个体。")
		copy.pets[key][FIRST]=at+1;msg="已登记第一梯队第%d格：%s。"%[at+1,pet.get("name",key)]
	var r=writer.call(copy.duplicate(true))
	if not r is Dictionary or not r.get("ok",false):return bad("未能保存第一梯队设置，没有改动。")
	p.clear();p.merge(copy,true);return {"ok":true,"message":msg,"persisted":true}
func prepare(sim,p:Dictionary,registry)->bool:
	policy=policy_data();last_manual_receipt={};bank={};keys=[];auto_keys=[];labels={};entered=[];affiliation={};error="";last_manual=-1;change_round=-1
	if policy.is_empty() or not p.get("pets") is Dictionary or not sim.units.has("pet1") or registry==null or not sim.units.has("hero1"):return false
	var ranked_keys=ranked(p);var first_keys=first(p)
	if ranked_keys.size()!=2 or first_keys.size()!=FIRST_CAP:return false
	origin=sim.units.pet1.source_pet_id;if not p.pets.has(origin):return false
	owner_level=int(p.get("level",0));entered.append(origin);affiliation[origin]=eligible(p,p.pets[origin]);labels[origin]="原主将"
	var all_keys=ranked_keys+first_keys if policy.first_echelon_manual else ranked_keys
	for k in all_keys:
		if k=="" or k==origin or not p.pets.has(k) or p.pets[k].get("deployed")!=false or not eligible(p,p.pets[k]):continue
		var pet:Dictionary=p.pets[k];var type=pet.get("type_id");var avatar=checked_avatar(p,pet,registry,sim.book.egg_catalog)
		if avatar=="":continue
		# Same source-backed pet construction as the main battle; no copied base-slot skills.
		var copy=p.duplicate(true)
		for cid in copy.pets:copy.pets[cid].deployed=false
		copy.pets[k].deployed=true;copy.pets[k].field_slot="pet1"
		var dummy=sim.get_script().new().setup(sim.book);dummy.start(copy,1,0,true,sim.battle_environment)
		var built=dummy.units.get("pet1",{});if built.get("source_pet_id")!=k or built.get("source_appearance")!=avatar or built.get("source_type")!=type:continue
		for sid in dummy._pet_rows:sim._pet_rows[sid]=dummy._pet_rows[sid]
		keys.append(k);affiliation[k]=true;bank[k]=built.duplicate(true)
		var deputy=ranked_keys.find(k)
		if deputy>=0:auto_keys.append(k);labels[k]="第%d副将"%(deputy+1)
		else:labels[k]="第一梯队 %d"%(first_keys.find(k)+1)
	return not keys.is_empty()
func turn_quote(id:String)->Dictionary:
	if policy.is_empty() or id.is_empty():return {}
	var category="origin" if id==origin else ("deputy" if id in auto_keys else ("first" if id in keys else ""))
	if category=="":return {}
	var spent=policy.consume_owner_turn if policy.cost_mode=="uniform" else (policy.recall_consumes_turn if category=="origin" else category=="first")
	return {"group":category,"owner_turn_spent":bool(spent),"cost_mode":str(policy.cost_mode),"evidence":"explicit_uniform_local" if policy.cost_mode=="uniform" else ("recall_local" if category=="origin" else "historical_2009")}
func options(sim)->Array:
	var out=[];var pool=keys.duplicate()
	if not origin in pool:pool.append(origin)
	for k in pool:
		if bank.has(k) and bank[k].hp>0 and affiliation.get(k,false):out.append({"key":k,"name":bank[k].name,"hp":int(bank[k].hp),"max_hp":int(bank[k].max_hp),"mp":int(bank[k].mp),"active":false,"group":labels.get(k,"原主将")})
	return out
func ready(sim)->bool:
	return not policy.is_empty() and policy.manual and sim.result=="" and sim.actor=="hero1" and sim.units.hero1.hp>0 and int(sim.round_no)!=last_manual and not options(sim).is_empty()
func _replace(sim,key:String,reason:String)->Dictionary:
	var from:Dictionary=sim.units.pet1;var next:Dictionary=bank[key]
	preload("res://game/paid_pet_guard.gd").leave(from)
	if from.has(preload("res://game/pet_book_counter.gd").FLAG):preload("res://game/pet_book_counter.gd").leave(sim,from)
	preload("res://game/frontback.gd").inherit_position(from,next)
	bank.erase(key);bank[str(from.source_pet_id)]=from;sim.units.pet1=next;change_round=sim.round_no
	if not key in entered:entered.append(key)
	return {"kind":"pet_swap","actor":"hero1","target":"pet1","amount":0,"skill":"relief","previous_id":from.source_pet_id,"new_id":key,"previous_appearance":from.source_appearance,"new_appearance":next.source_appearance,"previous_uid":str(from.get("birth_source_uid",from.get("assist_uid",""))),"new_uid":str(next.get("birth_source_uid",next.get("assist_uid",""))),"physical_slot":preload("res://game/frontback.gd").slot(next),"reason":reason}
func manual(sim,id:String,token:String)->Dictionary:
	if not ready(sim) or token!=ticket(sim) or not bank.has(id) or not affiliation.get(id,false) or bank[id].hp<=0:return bad("本回合不能这样召唤；没有消耗行动。")
	var cost=turn_quote(id)
	if cost.is_empty():return bad("未确认这只个体的召唤梯队，本回合未动。")
	var event=_replace(sim,id,"manual");event.merge(cost,true);last_manual=sim.round_no;event.round=last_manual;last_manual_receipt=event.duplicate(true);var e=[event]
	sim.last_message="召唤 · "+str(sim.units.pet1.name)+"接替主战位。"+("本次占用主人行动。" if cost.owner_turn_spent else "主人仍可行动。")
	if cost.owner_turn_spent:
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
	for k in auto_keys:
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
	var field=Party.formation(p);var ranks=ranked(p);var first_keys=first(p)
	if participants.size()<2 or participants.size()>FIRST_CAP+3 or not field.has("pet1") or ranks.size()!=2 or first_keys.size()!=FIRST_CAP or participants[0]!=field.pet1.id:return {}
	var legal=ranks+first_keys
	var seen={};var receivers=[]
	for i in participants.size():
		var k=participants[i]
		if not k is String or seen.has(k) or not p.pets.has(k) or (i>0 and (not k in legal or p.pets[k].get("deployed")!=false or not eligible(p,p.pets[k]))):return {}
		seen[k]=true
		var pet:Dictionary=p.pets[k]
		if int(pet.level)-int(p.level)<stop_lead:receivers.append(k)
	var result={}
	for k in participants:result[k]=0
	if not receivers.is_empty():
		@warning_ignore("integer_division")
		var share=pool/receivers.size();var rem=pool%receivers.size()
		for i in receivers.size():result[receivers[i]]=share+(1 if i<rem else 0)
	return result
