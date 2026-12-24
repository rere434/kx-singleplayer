extends RefCounted
## Six source-backed divine-art roots. Grade values are the independently
## reviewed 5670 MagicExplain and official compendium rows; never infer a skill
## from an egg's name, filename, a similar model or merely a MagicType ID.
const Role=preload("res://game/role_creation.gd")
const J=preload("res://game/pet_journal.gd")
const N=preload("res://fx/native_pet_presentation.gd")
const V="kx.pet-batch-divine/1"
const KEY="local_pet_batch_divine_v1"
const STATUS="pet_batch_divine_status_v1"
const FLOWER="6101365"
const WAVE="6101361"
const SWEEP="6101354"
const SHIELD="6101359"
const CLEANSE="6101380"
const WOUND="6101358"
const IDS=[FLOWER,WAVE,SWEEP,SHIELD,CLEANSE,WOUND]
const DIRECT=[FLOWER,WAVE,SWEEP]
const SPEC={
	"200710":[FLOWER,"花剑客","109","10200710",31,2],
	"401700":[WAVE,"海贼羊","412","10401700",33,2],
	"201100":[SWEEP,"金刚","105","10201100",19,2],
	"201700":[SWEEP,"金角","500","10201700",21,3],
	"100800":[SHIELD,"红刀","465","10100800",20,3],
	"403000":[CLEANSE,"小啵猴","501","10403000",38,2],
	"300200":[WOUND,"小恶魔","446","10300200",45,3]
}
const FACT={
	FLOWER:{"name":"花剑之舞","mp":[500,600,700,800,900,1000,1100,1200,1300],"pct":[50,53,56,59,63,67,71,75,80],"cap":[3,3,3,3,3,3,3,3,3],"groups":{"strIntoneEffect":"pet_fire","strAtkEffect":"hfol_chrose","strHitEffect":"MagicPet_shot_ac2"}},
	WAVE:{"name":"翻江倒海","mp":[650,750,850,950,1050,1150,1250,1350,1500],"pct":[25,26,27,28,29,31,33,36,40],"cap":[10,10,10,10,10,10,10,10,10],"groups":{"strIntoneEffect":"pet_fire","strAtkEffect":"Birth411","strHitEffect":"jumpbody_water"}},
	SWEEP:{"name":"狂扫八方","mp":[650,750,850,950,1050,1150,1300,1450,1600],"pct":[30,32,34,36,38,40,43,46,50],"cap":[6,6,6,6,6,6,6,6,6],"groups":{"strAtkEffect":"monster104_401","strGScreenEffect":"ElementAbsorb_destroy","strHitEffect":"Eud_Skill_61101401_Start"}},
	SHIELD:{"name":"坚不可摧","mp":[500,600,700,800,1000,1200,1400,1600,1800],"pct":[25,27,29,31,34,37,41,45,50],"cap":[1,1,1,1,1,1,1,1,1],"groups":{"strAtkEffect":"TJ-LiJing","strGScreenEffect":"Magic_200084_screen","strHitEffect":"skill233"}},
	CLEANSE:{"name":"琼浆玉露","mp":[900,950,1000,1050,1100,1150,1250,1350,1450],"pct":[50,60,70,60,70,80,70,85,80],"cap":[2,2,2,3,3,3,4,4,5],"groups":{"strAtkEffect":"magic_FZ_Discharge","strHitEffect":"magic_200012"}},
	WOUND:{"name":"鬼迷心窍","mp":[500,600,700,800,900,1000,1100,1200,1300],"pct":[25,28,32,32,36,40,40,45,50],"cap":[2,2,2,3,3,3,4,4,5],"groups":{"strAtkEffect":"mouse_magic","strGScreenEffect":"Magic_300010_screen_5","strHitEffect":"MagicPet_shot_ac2"}}
}
static func policy_ok(c)->bool:
	return c is Dictionary and c.size()==7 and c.get("schema")==V and c.get("adjacency") in ["nearest_euclidean","nearest_manhattan"] and c.get("cleanse_chance") in ["per_target","shared"] and c.get("refresh") in ["replace","keep_stronger"] and c.get("damage_scope") in ["direct_and_periodic","direct_only"] and c.get("heal_scope") in ["skills_and_regen","all_living_recovery"] and c.get("rounding") in ["nearest","floor"]
static func description(id:String,n:int)->String:
	var f=FACT[id];var mp=int(f.mp[n-1]);var pct=int(f.pct[n-1]);var cap=int(f.cap[n-1])
	match id:
		SWEEP:return "消耗%d点法力，对目标及其周围5个单位造成%d%%伤害。"%[mp,pct]
		SHIELD:return "消耗%d点法力，使己方目标在2回合内受到伤害减免%d%%。"%[mp,pct]
		CLEANSE:return "消耗%d点法力，有%d%%几率使己方%d个目标解除不良状态。"%[mp,pct,cap]
		WOUND:return "消耗%d点法力，使敌方%d个目标受到治疗效果降低%d%%，持续2回合。"%[mp,cap,pct]
		_:return "消耗%d点法力，对敌方%d个目标造成%d%%伤害。"%[mp,cap,pct]
static func actions(id:String)->Dictionary:
	var offensive=id in DIRECT
	return {"bHasIntone":"0","uIntoneAction":"401","uIntoneDelay":"0","bHasAtk":"1","uAtkAction":"401" if offensive else "950","uAtkDelay":"1000" if offensive else "0","bHasFly":"0","uFlyIndex":"0","bHasHit":"1","uHitAction":"320" if offensive else "0","uHitCount":"1","uHitInterval":"0","bHasBack":"0","uBackAction":"0","uTimeDelayBeforeStart":"0","uNextDelay":"1000"}
static func route(id:String)->Dictionary:
	var groups=[]
	for field in N.E:
		if FACT[id].groups.has(field):groups.append({"field":field,"phase":N.E[field][0],"anchor":N.E[field][1],"name":str(FACT[id].groups[field]).to_lower()})
	return {"actions":actions(id),"groups":groups,"sounds":{}}
static func status_group(id:String)->String:
	return "beat_607s" if id==SHIELD else "eudskill_dead_cyc" if id==WOUND else "NULL"
static func row(id:String,n:int)->Dictionary:
	if id not in IDS or n<1 or n>9:return {}
	var f=FACT[id]
	return {"id":id,"name":f.name,"rank":n,"level":n,"description":description(id,n),"cost":int(f.mp[n-1]),"percent":int(f.pct[n-1]),"targets":int(f.cap[n-1]),"target_kind":"ally" if id in [SHIELD,CLEANSE] else "enemy","turns":2 if id in [SHIELD,WOUND] else 0,"hits":1,"kind":"owned_divine_batch","route_proof":route(id),"source_status_group":status_group(id),"source_event_group":"NULL","source_name_group":"MagicName_"+id}
static func source_fields(id:String)->Dictionary:
	var out=actions(id)
	out.merge({"uSort":"1002","uSchoolMagic":"0","uTarget":"2" if id==SHIELD else "17" if id==CLEANSE else "4","uArea":"10503" if id==SWEEP else "0","uBatTypeLimit":"1","strUsrOrPet":"E","nUsingType":"2" if id in [SHIELD,CLEANSE] else "1","dwCostHp":"0","dwCostGp":"0","strNameEffect":"MagicName_"+id,"strEffectInFighter":"NULL"},true)
	for k in N.E:out[k]=FACT[id].groups.get(k,"NULL")
	for k in N.S.keys()+["strCameraTrack_0","strCameraTrack_1","strCameraTrack_2","strCameraTrack_3"]:out[k]="NULL"
	return out
static func status_valid(id:String,n:int,s:Dictionary)->bool:
	if id not in [SHIELD,WOUND]:return s.is_empty()
	var desc="2回合内受到伤害减免%d%%。"%FACT[id].pct[n-1] if id==SHIELD else "治疗效果降低%d%%，持续2回合。"%FACT[id].pct[n-1]
	var fields={"dwSkillID":id+str(n).pad_zeros(2),"strNameEffect":"NULL","strAddEffect":"NULL","strStatusEffect":status_group(id),"strEventEffect":"NULL","dwScreen":"0","dwCard":"0","eIsGoodStatus":"1" if id==SHIELD else "0","bShow":"0","dwTurnAmount":"2","strStatusName":FACT[id].name,"strStatusDesc":desc}
	return fields.keys().all(func(k):return s.get(k)==fields[k])
static func actor_ok(u:Dictionary,r:Dictionary)->bool:
	var id=str(r.get("id",""));var n=r.get("rank")
	if id not in IDS or not Role._exact_int(n,1,9) or u.get("side")!="ally" or u.get("id") not in ["pet1","pet2"] or u.get("auto_template")!="hatched_catalog":return false
	var sid=u.get("source_type");var f=SPEC.get(sid,[])
	if f.is_empty() or f[0]!=id or u.get("source_appearance")!="monster_"+f[2] or not J.text_ok(u.get("birth_source_uid")) or not J.text_ok(u.get("source_pet_id")):return false
	return r.get("species_id")==sid and r.get("appearance")==u.source_appearance and r.get("source_pet_key")==u.source_pet_id and r.get("source_pet_uid")==u.birth_source_uid
static func row_ok(r:Dictionary)->bool:
	var id=str(r.get("id",""))
	if id not in IDS or not Role._exact_int(r.get("rank"),1,9) or not policy_ok(r.get("policy")):return false
	var q=row(id,int(r.rank))
	return q.keys().all(func(k):return r.get(k)==q[k])
static func identity(u:Dictionary)->Dictionary:
	return {"seat":str(u.get("id","")),"body":str(u.get("source_appearance","")),"type":str(u.get("source_type","")),"uid":str(u.get("birth_source_uid","")),"key":str(u.get("source_pet_id",""))}
