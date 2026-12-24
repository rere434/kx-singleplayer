extends RefCounted
## Exact ordinary body-specific speed and night walk. Original values,
## local entry-band/stacking interpretation. No active ability, state drug,
## forged day/night detection, repeated per-turn percentage or visual substitute.
const S=preload("res://game/pet_star_melee.gd")
const Role=preload("res://game/role_creation.gd")
const KEY="local_pet_star_environment_v1"
const CFG="res://rules/pet_star_environment.json"
const OVER="user://pet_star_environment.local.json"
const SCHEMA="kx.pet-star-environment/1"
const BAND_SCHEMA="kx.battle-day-band/1"
const GATES=S.NODE_GATES
const CHIEF="401800"
const MONKEY="211300"
const NIGHTS=["6199050","6299050","6399050"]
const DAY="6199051"
const SPEEDS=["6199087","6299087"]
const FACT={
	"6199050":["夜行","被动：夜晚战斗时,攻击增加1%,防御增加1%,敏捷增加1%",1],
	"6299050":["2级夜行","被动：夜晚战斗时,攻击增加2%,防御增加2%,敏捷增加2%",2],
	"6399050":["3级夜行","被动：夜晚战斗时,攻击增加3%,防御增加3%,敏捷增加3%",3],
	DAY:["1级日行","被动：白天战斗时,攻击降低1%,防御降低1%,敏捷降低1%",-1],
	"6199087":["1级疾速","幻兽或婴儿被动技能，使自身敏捷属性提高1%。",1],
	"6299087":["2级疾速","被动：敏捷属性增加2%",2],
}
const NIGHT_TRAITS={
	"1900":["1级夜行",["619905001","619905101"]],
	"1901":["2级夜行",["629905001","619905101"]],
	"1902":["3级夜行",["629905001"]],
	"1903":["4级夜行",["639905001"]],
}
var policy={}
var facts={}
var nodes={}
static func valid_policy(p)->bool:
	return p is Dictionary and p.size()==5 and p.get("schema")==SCHEMA and p.get("enabled") is bool and p.get("nightwalk_enabled") is bool and p.get("speed_enabled") is bool and p.get("rounding") in ["nearest","truncate"]
static func settings()->Dictionary:
	var p=JSON.parse_string(FileAccess.get_file_as_string(CFG))
	if not valid_policy(p):return {}
	if FileAccess.file_exists(OVER):
		var f=FileAccess.open(OVER,FileAccess.READ)
		if f==null or f.get_length()>8192:return {}
		var patch=JSON.parse_string(f.get_as_text())
		if not patch is Dictionary:return {}
		for k in patch:
			if k not in ["enabled","nightwalk_enabled","speed_enabled","rounding"]:return {}
		p.merge(patch,true)
	return p if valid_policy(p) else {}
static func band_ok(b)->bool:
	if not b is Dictionary or b.size()!=7 or b.get("schema")!=BAND_SCHEMA or not b.get("map") is String or str(b.map).is_empty() or not b.get("phase") in ["day","nightfall","night","dawn"] or b.get("band")!=("day" if b.phase in ["day","nightfall"] else "night") or b.get("clock") not in ["wall","session","fixed"] or not b.get("ids") is Array or b.ids.is_empty() or not b.get("domain") is String:return false
	if not b.ids.all(func(x):return x is String and x.is_valid_int()):return false
	return b.domain=="" or b.ids==[b.domain]
static func band_for_map(b:Dictionary,map_id:String)->Dictionary:
	return b.duplicate(true) if band_ok(b) and b.map==map_id else {}
static func gate_facts(sid:String,g:int)->Dictionary:
	if not sid in [CHIEF,MONKEY] or not g in GATES:return {}
	var r={"night_trait":"","night_id":"","day_id":"","speed_id":"","night":0,"day":0,"speed":0}
	if sid==CHIEF:
		r.night_trait="1900" if g==0 else "1901" if g==5 else "1902" if g==10 else "1903"
		r.night=1 if g==0 else 2 if g in [5,10] else 3
		r.night_id=NIGHTS[r.night-1]
		if g in [0,5]:r.day=-1;r.day_id=DAY
	if g>=10:r.speed=1 if g==10 else 2;r.speed_id=SPEEDS[r.speed-1]
	return r
func index(h,star):
	policy=settings();facts={};nodes={}
	if star.nodes.is_empty():return
	var asks={}
	for k in FACT:asks[k]=true
	var desc=h.sections(h.blob("ini/MagicExplain.ini"),asks)
	var m=h.blob("ini/sdb_tsv/MagicType.tsv").get_string_from_utf8().trim_prefix("\uFEFF").split("\n",false)
	if m.is_empty():return
	var head=m[0].strip_edges().split("\t",true)
	var wanted={"uSort":"1001","uSchoolMagic":"0","uTarget":"0","uArea":"0","uBatTypeLimit":"1","strUsrOrPet":"E","dwCostMp":"0","dwCostHp":"0","dwCostGp":"0","strNameEffect":"NULL","strEffectInFighter":"NULL","bHasIntone":"0","uIntoneAction":"0","bHasAtk":"0","uAtkAction":"901","uAtkDelay":"1800","bHasHit":"0","uHitAction":"0","uHitCount":"1","uHitInterval":"800","bHasFly":"0","uFlyIndex":"0","bHasBack":"0","uBackAction":"0","nUsingType":"2"}
	for key in S.MEDIA:wanted[key]="NULL"
	for k in wanted.keys()+["idType","uLevel"]:
		if head.count(k)!=1:return
	var seen={}
	for ln in m:
		var id=ln.get_slice("\t",head.find("idType"))
		if not FACT.has(id):continue
		if seen.has(id):facts.erase(id);continue
		seen[id]=true
		var a=ln.strip_edges().split("\t",true);var f=FACT[id]
		if a.size()!=head.size() or a[head.find("uLevel")]!="1" or not wanted.keys().all(func(k):return a[head.find(k)]==wanted[k]) or desc.get(id,{}).get("Name")!=f[0] or desc[id].get("Explain1")!=f[1]:continue
		facts[id]={"name":f[0],"desc":f[1],"pct":f[2],"event":"NULL","motion_enabled":false}
	# Exactly the low night+day share a zero-turn event record. This field
	# is source evidence only, not a proven visual anchor. Never play it.
	var ss=h.blob("ini/sdb_tsv/SkillStatus.tsv").get_string_from_utf8().trim_prefix("\uFEFF").split("\n",false)
	if ss.is_empty():facts.clear();return
	var sh=ss[0].strip_edges().split("\t",true)
	var counts={}
	var required={"strNameEffect":"NULL","strAddEffect":"NULL","strStatusEffect":"NULL","strEventEffect":"Eud_Skill_62101301_Start","dwScreen":"0","dwCard":"0","eIsGoodStatus":"2","bShow":"0","dwTurnAmount":"0"}
	for k in required.keys()+["dwSkillID","strStatusName","strStatusDesc"]:
		if sh.count(k)!=1:facts.clear();return
	for ln in ss:
		var id=ln.get_slice("\t",sh.find("dwSkillID")).left(-2)
		if not FACT.has(id):continue
		counts[id]=int(counts.get(id,0))+1
		var title="夜行" if id==NIGHTS[0] else "日行"
		var a=ln.strip_edges().split("\t",true)
		if not id in [NIGHTS[0],DAY] or counts[id]!=1 or a.size()!=sh.size() or not required.keys().all(func(k):return a[sh.find(k)]==required[k]) or a[sh.find("dwSkillID")]!=id+"01" or a[sh.find("strStatusName")]!=title or a[sh.find("strStatusDesc")]!=title:
			facts.erase(id);continue
		if facts.has(id):facts[id].event="eud_skill_62101301_start"
	for k in [NIGHTS[0],DAY]:
		if counts.get(k)!=1:facts.erase(k)
	asks={}
	for k in NIGHT_TRAITS:asks[k]=true
	var tr=h.sections(h.blob("ini/EudemonCharacterExplain.ini"),asks)
	var trait_ok={}
	for k in NIGHT_TRAITS:
		var f=NIGHT_TRAITS[k];var row=tr.get(k,{})
		if row.get("Name")==f[0] and row.get("SkillAmount")==str(f[1].size()):
			var correct=true
			for i in f[1].size():
				if row.get("Skill"+str(i+1))!=f[1][i]:correct=false
			if correct:trait_ok[k]=true
	var active=false;var slots={}
	for line in h.blob("ini/EudemonCharacter.ini").get_string_from_ascii().split("\n",false):
		var ln=line.strip_edges()
		if ln.begins_with("["):active=ln=="[Character]";continue
		if not active:continue
		var a=ln.replace("\t"," ").split(" ",false)
		if a.size()!=26 or not a[0] in [CHIEF,MONKEY] or not a[1].is_valid_int() or not int(a[1]) in GATES:continue
		var key=a[0]+":"+a[1]
		if slots.has(key):slots[key]=[]
		else:slots[key]=Array(a.slice(2,22))
	for sid in [CHIEF,MONKEY]:
		var rows={}
		for g in GATES:
			if not star.nodes.get(sid,{}).has(g):break
			var r=gate_facts(sid,g);var codes=slots.get(sid+":"+str(g),[])
			var expected=[] if sid==MONKEY else [r.night_trait]
			var verified=not codes.is_empty() and codes.filter(func(x):return NIGHT_TRAITS.has(x))==expected
			if sid==CHIEF:verified=verified and trait_ok.has(r.night_trait)
			for k in ["night_id","day_id","speed_id"]:
				if r[k]!="" and not facts.has(r[k]):verified=false
			# Speed root comes specifically from the already strictly reviewed
			# original 4002/4003 run block; no sum with repeated same root.
			if r.speed_id!="":
				var run=star.nodes[sid][g].trait_run
				if not star.source_traits.has(run) or star.source_traits[run][1].count(r.speed_id+"01")!=1:verified=false
			if not verified:break
			rows[g]=r
		if not rows.is_empty():nodes[sid]=rows
static func delta(base:int,pct:int,rounding:String)->int:
	var x=float(base)*float(pct)/100.
	return roundi(x) if rounding=="nearest" else int(x)
func apply_entry(u:Dictionary,environment:Dictionary)->void:
	if not valid_policy(policy) or not policy.enabled or u.has(KEY):return
	var s=S.state(u)
	if s.is_empty():return
	var sid=str(s.source_type);var g=int(s.gate)
	var r=nodes.get(sid,{}).get(g,{})
	if r.is_empty() or r!=gate_facts(sid,g):return
	var verified=band_ok(environment)
	var night=r[environment.band] if sid==CHIEF and policy.nightwalk_enabled and verified else 0
	var speed=r.speed if policy.speed_enabled else 0
	var ids=[]
	if night>0:ids.append(r.night_id)
	if night<0:ids.append(r.day_id)
	if speed>0:ids.append(r.speed_id)
	var rates={"atk":night,"def":night,"spd":night+speed}
	var base={};var changes={};var after={}
	for k in rates:
		if not Role._exact_int(u.get(k),0 if k=="def" else 1,1000000000):return
		base[k]=int(u[k]);var min_=0 if k=="def" else 1
		after[k]=maxi(min_,base[k]+delta(base[k],rates[k],policy.rounding))
		if after[k]>1000000000:return
		changes[k]=int(after[k])-base[k]
	for k in rates:u[k]=after[k]
	u[KEY]={"schema":SCHEMA,"source_uid":s.source_uid,"source_key":s.source_key,"source_body":s.source_body,"source_type":sid,"source_stars":s.stars,"gate":g,"fact":r.duplicate(true),"environment":environment.duplicate(true) if verified else {},"night_pct":night,"speed_pct":speed,"skill_ids":ids,"base":base,"delta":changes,"after":after,"policy":policy.duplicate(true),"local_speed_stacking":"add_before_vital"}
func description(sid:String,gate:int)->String:
	var r=nodes.get(sid,{}).get(gate,{})
	if r.is_empty() or not valid_policy(policy) or not policy.enabled:return ""
	var words=[]
	if sid==CHIEF and policy.nightwalk_enabled:words.append("夜行：原昼夜已核地图入战冻结，夜攻防敏 +%d%%，日 %d%%；缺昼夜证据不加减。"%[r.night,r.day])
	if r.speed>0 and policy.speed_enabled:words.append("疾奔：额外敏捷 +%d%%，同一原被动仅一次、不重复命中根。"%r.speed)
	return " ".join(words)
