extends RefCounted
## Actual Firecloud old man ordinary Hand/Human-family traits. They belong
## to this actor's verified ordinary source, not a target-category rule.
## One conservative ordinary direct hit only for the uncertain proc scope.
const S=preload("res://game/pet_star_melee.gd")
const Role=preload("res://game/role_creation.gd")
const Star=preload("res://game/local_star_assessment.gd")
const J=preload("res://game/pet_journal.gd")
const KEY="local_pet_star_firecloud_v1"
const SCHEMA="kx.pet-star-firecloud/1"
const CFG="res://rules/pet_star_firecloud.json"
const OVER="user://pet_star_firecloud.local.json"
const TYPE="200110"
const BODY="monster_101"
const A=S.A2
const L1="6299069"
const L2="6399069"
const M1="6199084"
const M2="6299084"
const FACT={
	A:["2级强化命中","被动：命中几率增加10%","2"],
	L1:["2级连袭","被动：攻击时有20%的几率附加20%的额外伤害。","1"],
	L2:["3级连袭","被动：攻击有20%的几率,额外造成20%的伤害。","1"],
	M1:["1级强化魔法","被动：法力上限增加10%","2"],
	M2:["2级强化灵气","被动：战斗中法力上限增加20%","2"]
}
const TRAITS={
	"3300":["手",["629905301"]],
	"700":["1级人族",["629906901"]],
	"701":["2级人族",["639906901"]],
	"702":["3级人族",["639906901","619908401"]],
	"703":["4级人族",["639906901","629908401"]]
}
var policy={}
var source_sha=""
var guide_mp_bridge=false
var facts={}
var nodes={}
static func valid_policy(p)->bool:
	return p is Dictionary and p.size()==9 and p.get("schema")==SCHEMA and p.get("enabled") is bool and p.get("star_basis") in ["effective_local","raw_only"] and p.get("probability_mode") in ["official_guide","client_5670","strict"] and p.get("mana_mode") in ["official_guide","client_5670","strict"] and p.get("accuracy_scope") in ["all_direct","basic_only"] and typeof(p.get("accuracy_scale")) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(p.accuracy_scale)) and 0.<=float(p.accuracy_scale) and p.accuracy_scale<=5. and p.get("rounding") in ["nearest","truncate"] and p.get("scope")=="primary_basic_only"
static func settings()->Dictionary:
	var p=JSON.parse_string(FileAccess.get_file_as_string(CFG))
	if not valid_policy(p):return {}
	if FileAccess.file_exists(OVER):
		var f=FileAccess.open(OVER,FileAccess.READ)
		if f==null or f.get_length()>8192:return {}
		var patch=JSON.parse_string(f.get_as_text())
		if not patch is Dictionary:return {}
		for k in patch:
			if k not in ["enabled","star_basis","probability_mode","mana_mode","accuracy_scope","accuracy_scale","rounding"]:return {}
		p.merge(patch,true)
	return p if valid_policy(p) else {}
static func gate(stars:int)->int:
	var g=-1
	for st in S.NODE_GATES:
		if stars>=st:g=st
	return g
static func at(g:int)->Dictionary:
	if not g in S.NODE_GATES:return {}
	var family="" if g<20 else "700" if g<40 else "701" if g<60 else "702"
	var proc="" if g<20 else L1 if g<40 else L2
	var mana="" if g<60 else M1
	return {"hand":"3300" if g>=10 else "","hand_id":A if g>=10 else "","accuracy":10 if g>=10 else 0,"family":family,"proc_id":proc,"guide_chance":0 if g<20 else 10 if g<40 else 20,"client_chance":20 if g>=20 else 0,"extra_pct":20 if g>=20 else 0,"client_mp_id":mana,"client_mp_pct":0 if g<60 else 10,"guide_mp_id":"" if g<60 else M1 if g<90 else M2,"guide_mp_pct":0 if g<60 else 10 if g<90 else 20,"guide_family":family if g<90 else "703"}
static func chance(r:Dictionary,mode:String)->int:
	if r.is_empty() or mode=="strict" and r.guide_chance!=r.client_chance:return 0
	return r.client_chance if mode=="client_5670" else r.guide_chance
static func mana_choice(r:Dictionary,mode:String,bridge:bool)->Dictionary:
	if r.is_empty():return {"id":"","pct":0,"source":"none"}
	var conflict=r.client_mp_pct!=r.guide_mp_pct
	if conflict and mode=="strict":return {"id":"","pct":0,"source":"strict_conflict"}
	if mode=="official_guide" and conflict:
		return {"id":r.guide_mp_id,"pct":r.guide_mp_pct,"source":"reviewed_guide_unlinked_client_trait"} if bridge else {"id":"","pct":0,"source":"missing_guide_bridge"}
	return {"id":r.client_mp_id,"pct":r.client_mp_pct,"source":"client_5670" if conflict else "source_agree"}
static func mana_plan(maximum:int,before:int,pct:int,rounding:String)->Dictionary:
	if maximum<1 or before<0 or before>maximum or pct not in [0,10,20] or rounding not in ["nearest","truncate"]:return {}
	var raw=float(maximum)*float(pct)/100.
	var bonus=roundi(raw) if rounding=="nearest" else int(raw)
	if maximum+bonus>1000000000:return {}
	return {"delta":bonus,"maximum":maximum+bonus,"current":before+bonus if before==maximum else before}
func index(h):
	policy=settings();source_sha="";guide_mp_bridge=false;facts={};nodes={}
	if h.blob("version.dat").get_string_from_ascii().strip_edges()!="5670":return
	var data=h.blob("ini/EudemonType.ini");var utf=h.c._utf8_probe(data);var offset=0;var seen=false
	while offset<data.size():
		var e=data.find(10,offset)
		if e<0:e=data.size()
		var raw=data.slice(offset,e);offset=e+1
		if raw.get_string_from_ascii().get_slice("\t",0)!=TYPE:continue
		if seen:source_sha="";break
		seen=true
		var r=h.c._decode(raw,utf).strip_edges().split("\t",true)
		if r.size()<81 or r[1]!="火云老道" or r[79]!="101" or r[80]!="101":continue
		var sha=HashingContext.new();sha.start(HashingContext.HASH_SHA256);sha.update(raw);source_sha=sha.finish().hex_encode()
	if source_sha=="":return
	var keys={}
	for k in FACT:keys[k]=true
	var explain=h.sections(h.blob("ini/MagicExplain.ini"),keys)
	var magic=h.blob("ini/sdb_tsv/MagicType.tsv").get_string_from_utf8().trim_prefix("\uFEFF").split("\n",false)
	if magic.is_empty():return
	var head=magic[0].strip_edges().split("\t",true)
	var want={"uSort":"1001","uSchoolMagic":"0","uTarget":"0","uArea":"0","uObjType":"0","uObjData":"0","uBatTypeLimit":"1","strUsrOrPet":"E","dwCostMp":"0","dwCostHp":"0","dwCostGp":"0","strNameEffect":"NULL","strEffectInFighter":"NULL","bHasIntone":"0","uIntoneAction":"0","bHasAtk":"0","uAtkAction":"901","uAtkDelay":"1800","bHasHit":"0","uHitAction":"0","uHitCount":"1","uHitInterval":"800","bHasFly":"0","uFlyIndex":"0","bHasBack":"0","uBackAction":"0"}
	for k in S.MEDIA:want[k]="NULL"
	for k in want.keys()+["idType","uLevel","nUsingType"]:
		if head.count(k)!=1:return
	var tracked={}
	for ln in magic:
		var id=ln.get_slice("\t",head.find("idType"))
		if not FACT.has(id):continue
		if tracked.has(id):facts.erase(id);continue
		tracked[id]=true
		var row=ln.strip_edges().split("\t",true);var f=FACT[id]
		if row.size()!=head.size() or row[head.find("uLevel")]!="1" or row[head.find("nUsingType")]!=f[2] or not want.keys().all(func(k):return row[head.find(k)]==want[k]) or explain.get(id,{}).get("Name")!=f[0] or explain[id].get("Explain1")!=f[1]:continue
		facts[id]={"name":f[0],"desc":f[1],"event_group":"NULL","motion_enabled":false,"target_family_field":0,"object_field":0}
	# Only the M1 root has a confirmed zero-turn shared event. No other
	# static status, no original VFX/sound contact from these passive roots.
	var ss=h.blob("ini/sdb_tsv/SkillStatus.tsv").get_string_from_utf8().trim_prefix("\uFEFF").split("\n",false)
	if ss.is_empty():facts.clear();return
	var sh=ss[0].strip_edges().split("\t",true)
	var exact={"dwSkillID":M1+"01","strNameEffect":"NULL","strAddEffect":"NULL","strStatusEffect":"NULL","strEventEffect":"Eud_Skill_62101301_Start","dwScreen":"0","dwCard":"0","eIsGoodStatus":"2","bShow":"0","dwTurnAmount":"0","strStatusName":"大头","strStatusDesc":"大头"}
	for k in exact:
		if sh.count(k)!=1:facts.clear();return
	var num=0
	for ln in ss:
		var id=ln.get_slice("\t",sh.find("dwSkillID")).left(-2)
		if not FACT.has(id):continue
		var row=ln.strip_edges().split("\t",true)
		if id!=M1:facts.erase(id);continue
		num+=1
		if num!=1 or row.size()!=sh.size() or not exact.keys().all(func(k):return row[sh.find(k)]==exact[k]):facts.erase(id);continue
		if facts.has(id):facts[id].event_group="eud_skill_62101301_start"
	if num!=1:facts.erase(M1)
	keys={}
	for k in TRAITS:keys[k]=true
	var tr=h.sections(h.blob("ini/EudemonCharacterExplain.ini"),keys)
	var good={}
	for k in TRAITS:
		var expected=TRAITS[k];var r=tr.get(k,{})
		if r.get("Name")!=expected[0] or r.get("SkillAmount")!=str(expected[1].size()):continue
		var ok=true
		for i in expected[1].size():
			if r.get("Skill"+str(i+1))!=expected[1][i]:ok=false
		if ok:good[k]=true
	# The original 90/92 rows remain 702: only an explicit reviewed
	# guide override may select independently verified existing 703.
	guide_mp_bridge=good.has("703") and facts.has(M2)
	var active=false;var slots={}
	for ln in h.blob("ini/EudemonCharacter.ini").get_string_from_ascii().split("\n",false):
		var line=ln.strip_edges()
		if line.begins_with("["):active=line=="[Character]";continue
		if not active:continue
		var a=line.replace("\t"," ").split(" ",false)
		if a.size()!=26 or a[0]!=TYPE or not a[1].is_valid_int() or not int(a[1]) in S.NODE_GATES:continue
		var n=int(a[1])
		if slots.has(n):slots[n]=[]
		else:slots[n]=Array(a.slice(2,22))
	for n in S.NODE_GATES:
		var f=at(n);var a=slots.get(n,[])
		var expected=[]
		for k in ["hand","family"]:
			if f[k]!="":expected.append(f[k])
		var actual=a.filter(func(k):return TRAITS.has(k))
		if a.is_empty() or actual.size()!=expected.size() or not expected.all(func(k):return actual.count(k)==1 and good.has(k)):break
		if not ["hand_id","proc_id","client_mp_id"].all(func(k):return f[k]=="" or facts.has(f[k])):break
		nodes[n]=f
static func exact_identity(u:Dictionary)->bool:
	return u.get("source_type")==TYPE and u.get("source_appearance")==BODY and u.get("side")=="ally" and u.get("id") in ["pet1","pet2"] and u.get("auto_template") in ["natural_firecloud","hatched_catalog"] and J.text_ok(u.get("birth_source_uid")) and J.text_ok(u.get("source_pet_id"))
func apply_entry(u:Dictionary,p:Dictionary,key:String,pet:Dictionary,ledger):
	if not valid_policy(policy) or not policy.enabled or u.has(KEY) or not exact_identity(u) or u.get("source_pet_id")!=key or ledger==null or source_sha=="":return
	var stored=p.get("pets",{}).get(key,{})
	if not stored is Dictionary or stored.is_empty() or not ["birth6","type_id","avatar","origin","total_stars",Star.RECORD].all(func(k):return stored.get(k)==pet.get(k)):return
	var x=J.individual(pet,key,ledger,true);var j=p.get(J.KEY,{})
	if x.is_empty() or x.uid!=u.birth_source_uid or not J.valid(j) or not j.individuals.has(x.uid):return
	var row=j.individuals[x.uid];var a=x.record
	if row.type!=TYPE or ledger.rows.get(TYPE,{}).get("base_fingerprint")!=source_sha or row.fp!=a.fp or row.acq!=a.acq or row.born!=a.born or not row.get("released",false) or row.acq.is_empty() or row.acq.route not in ["ordinary_local","bamboo_field_contract","local_egg_hatch"]:return
	if p.pets.values().filter(func(k):return k is Dictionary and k.get("birth6",{}).get("uid")==x.uid).size()!=1:return
	# The actual original body admission earlier in BattleSim already
	# validates the source for each distinct caught/hatch route.
	if (u.auto_template=="hatched_catalog")!=(row.acq.route=="local_egg_hatch"):return
	var stars=Star.effective(pet) if policy.star_basis=="effective_local" else Star.base_star(pet);var g=gate(stars)
	var r=nodes.get(g,{})
	if r.is_empty() or r!=at(g):return
	var maximum=int(u.get("max_mp",0));var before=int(u.get("mp",0))
	var chosen=mana_choice(r,policy.mana_mode,guide_mp_bridge)
	var plan=mana_plan(maximum,before,chosen.pct,policy.rounding)
	if plan.is_empty():return
	u.max_mp=plan.maximum;u.mp=plan.current
	u[KEY]={"schema":SCHEMA,"source_uid":x.uid,"source_key":key,"source_body":BODY,"source_type":TYPE,"source_seat":u.id,"source_stars":stars,"original_stars":Star.base_star(pet),"gate":g,"facts":r.duplicate(true),"chance":chance(r,policy.probability_mode),"mana_choice":chosen,"guide_mp_bridge":guide_mp_bridge,"mp_delta":plan.delta,"mp_base":maximum,"policy":policy.duplicate(true)}
static func state(u:Dictionary)->Dictionary:
	var q=u.get(KEY,{})
	if not exact_identity(u) or not q is Dictionary or q.get("schema")!=SCHEMA or not valid_policy(q.get("policy")) or not q.policy.enabled or q.get("source_uid")!=u.birth_source_uid or q.get("source_key")!=u.source_pet_id or q.get("source_seat")!=u.id or q.get("source_type")!=TYPE or q.get("source_body")!=BODY or not Role._exact_int(q.get("source_stars"),0,150) or not Role._exact_int(q.get("original_stars"),0,int(q.source_stars)) or q.policy.star_basis=="raw_only" and q.original_stars!=q.source_stars:return {}
	var g=gate(int(q.source_stars));var f=at(g)
	if q.get("gate")!=g or not preload("res://quests/bamboo_trial/trial.gd").same_data(q.get("facts"),f) or q.get("chance")!=chance(f,q.policy.probability_mode) or not q.get("guide_mp_bridge") is bool or not Role._exact_int(q.get("mp_base"),1,1000000000):return {}
	var chosen=mana_choice(f,q.policy.mana_mode,q.guide_mp_bridge)
	var plan=mana_plan(int(q.mp_base),int(q.mp_base),chosen.pct,q.policy.rounding)
	if plan.is_empty() or not preload("res://quests/bamboo_trial/trial.gd").same_data(q.get("mana_choice"),chosen) or q.get("mp_delta")!=plan.delta:return {}
	return q
static func accuracy(u:Dictionary,skill:String)->Dictionary:
	var q=state(u)
	if q.is_empty() or q.facts.hand_id=="" or q.policy.accuracy_scale<=0. or q.policy.accuracy_scope=="basic_only" and skill!="attack":return {}
	return {"id":A,"percent":10,"points":10.*float(q.policy.accuracy_scale),"uid":q.source_uid,"body":BODY,"stars":q.source_stars,"gate":q.gate,"scope":q.policy.accuracy_scope}
static func primary_bonus(sim,u:Dictionary,v:Dictionary,id:String,total:int,n:int,actual_basic:bool)->Dictionary:
	# Only the actual primary command branch opts in after the shared real
	# evade gate; no secondary book strike, proc recursion, DoT, counter,
	# ally confusion, or other direct active ability inherits it.
	if not actual_basic or id!="attack" or n!=1 or total<1 or v.get("side")!="enemy" or u.get("hp",0)<=0 or v.get("hp",0)<=0 or not is_same(sim.units.get(u.id,{}),u) or not is_same(sim.units.get(v.id,{}),v):return {}
	var q=state(u)
	if q.is_empty() or int(q.chance)<=0:return {}
	var roll=sim.rng.randi_range(1,100);var proc=roll<=int(q.chance)
	var raw=float(total)*float(q.facts.extra_pct)/100.
	var added=(roundi(raw) if q.policy.rounding=="nearest" else int(raw)) if proc else 0
	# One requested value in the same existing contact; not a new damage
	# event or second hit, ordinary reduction/guardian occurs later.
	return {"id":q.facts.proc_id,"source_uid":q.source_uid,"source_key":q.source_key,"source_type":TYPE,"source_body":BODY,"source_stars":q.source_stars,"target_id":v.id,"target_body":v.source_appearance,"guide_chance":q.facts.guide_chance,"client_chance":q.facts.client_chance,"chance":q.chance,"mode":q.policy.probability_mode,"scope":q.policy.scope,"roll":roll,"proc":proc,"pre_pipeline_base":total,"extra_pct":q.facts.extra_pct,"pre_pipeline_extra":added,"after":total+added}
func description(stars:int)->String:
	if not valid_policy(policy) or not policy.enabled:return ""
	var r=nodes.get(gate(stars),{})
	if r.is_empty():return ""
	var words=[]
	if r.accuracy>0:words.append("手：共用原命中根 +10%。")
	if r.proc_id!="":words.append("人族：原%s，宝典概率%d%% / 客户端%d%%，本机当前%d%%几率额外20%%单次普攻本金（不增加命中动作）。"%[r.proc_id,r.guide_chance,r.client_chance,chance(r,policy.probability_mode)])
	if r.client_mp_pct>0:
		var c=mana_choice(r,policy.mana_mode,guide_mp_bridge)
		words.append("法力上限 +%d%%（只入场）。原节点%d%%，宝典%d%%；当前来源%s。"%[c.pct,r.client_mp_pct,r.guide_mp_pct,c.source])
	return " ".join(words)
