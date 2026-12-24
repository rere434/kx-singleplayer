extends RefCounted
## Exact ordinary star traits for two real source bodies. No divine lesson,
## no hidden star grant and no extra RNG for the accuracy contribution.
const SPEC={"401800":["酋长","monster_480"],"211300":["孙悟空","monster_443"]}
const KEY="local_pet_star_melee_v1"
const POLICY="res://rules/pet_star_melee.json"
const OVER="user://pet_star_melee.local.json"
const V="kx.pet-star-melee/1"
const Role=preload("res://game/role_creation.gd")
const Star=preload("res://game/local_star_assessment.gd")
const J=preload("res://game/pet_journal.gd")
const MEDIA=["strIntoneEffect","strIntoneScreenEffect","strAtkEffect","strAtkScreenEffect","strGroundEffect","strGScreenEffect","strDirEffect","strHitEffect","strHitScreenEffect","strBackEffect","strBackScreenEffect","strIntoneSound","strAtkSound","strHitSound","strBackSound"]
const A1="6199053"
const A2="6299053"
const C1="6199014"
const C2="6299014"
const SOURCE={
	A1:["1级强化命中","被动：命中属性增加5%",5,"2"],
	A2:["2级强化命中","被动：命中几率增加10%",10,"2"],
	C1:["1级不懈追击","被动：被近身攻击时,有5%的几率追击对方,造成普通攻击伤害",5,"1"],
	C2:["2级不懈追击","被动：受到近身攻击时,有10%的几率追击对方,造成普通攻击伤害",10,"1"]}
const BLOCKS={
	"4000":["1级疾奔",["619905301"]],
	"4001":["2级疾奔",["629905301","619901401"]],
	"4002":["3级疾奔",["619908701","629905301","619901401"]],
	"4003":["4级疾奔",["629908701","629905301","629901401"]],
	"2900":["1级嗅觉灵敏",["619901401"]],
	"2901":["2级嗅觉灵敏",["629901401"]],
	"2902":["3级嗅觉灵敏",["629901401","619908101"]],
	"2903":["4级嗅觉灵敏",["629901401","629908101"]]}
const NODE_GATES=[0,5,10,20,30,40,50,60,70,80,90,92]
var config={}
var species={}
var nodes={}
var source_traits={}
var source_spells={}
static func valid_policy(p)->bool:
	return p is Dictionary and p.size()==7 and p.get("schema")==V and p.get("enabled") is bool and p.get("star_basis") in ["effective_local","raw_only"] and p.get("accuracy_scope") in ["all_direct","basic_only"] and typeof(p.get("accuracy_scale")) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(p.accuracy_scale)) and p.accuracy_scale>=0. and p.accuracy_scale<=5. and Role._exact_int(p.get("counter_damage_pct"),1,200) and Role._exact_int(p.get("counter_per_round"),1,3)
static func settings()->Dictionary:
	var p=JSON.parse_string(FileAccess.get_file_as_string(POLICY))
	if not valid_policy(p):return {}
	if FileAccess.file_exists(OVER):
		var f=FileAccess.open(OVER,FileAccess.READ)
		if f==null or f.get_length()>8192:return {}
		var patch=JSON.parse_string(f.get_as_text())
		if not patch is Dictionary:return {}
		for k in patch:
			if k not in ["enabled","star_basis","accuracy_scope","accuracy_scale","counter_damage_pct","counter_per_round"]:return {}
		p.merge(patch,true)
	return p if valid_policy(p) else {}
func index(root:String,h):
	config=settings();species={};nodes={};source_traits={};source_spells={}
	if config.is_empty() or h.blob("version.dat").get_string_from_ascii().strip_edges()!="5670":return
	var petbytes=h.blob("ini/EudemonType.ini");var utf=h.c._utf8_probe(petbytes);var at=0;var seen={}
	while at<petbytes.size():
		var end=petbytes.find(10,at)
		if end<0:end=petbytes.size()
		var raw=petbytes.slice(at,end);at=end+1
		var sid=raw.get_string_from_ascii().get_slice("\t",0)
		if not SPEC.has(sid):continue
		if seen.has(sid):species.erase(sid);continue
		seen[sid]=true
		var a=h.c._decode(raw,utf).strip_edges().split("\t",true)
		if a.size()<81 or a[1]!=SPEC[sid][0] or "monster_"+a[79]!=SPEC[sid][1] or a[79]!=a[80]:continue
		var sha=HashingContext.new();sha.start(HashingContext.HASH_SHA256);sha.update(raw)
		species[sid]={"name":a[1],"body":SPEC[sid][1],"sha":sha.finish().hex_encode()}
	var asks={}
	for k in BLOCKS:asks[k]=true
	var context=h.sections(h.blob("ini/EudemonCharacterExplain.ini"),asks)
	for id in BLOCKS:
		var expected=BLOCKS[id];var q=context.get(id,{})
		if q.get("Name")!=expected[0] or q.get("SkillAmount")!=str(expected[1].size()):continue
		var ok=true
		for i in expected[1].size():
			if q.get("Skill"+str(i+1))!=expected[1][i]:ok=false
		if ok:source_traits[id]=expected.duplicate(true)
	asks.clear()
	for k in SOURCE:asks[k]=true
	var text=h.sections(h.blob("ini/MagicExplain.ini"),asks)
	var m=h.blob("ini/sdb_tsv/MagicType.tsv").get_string_from_utf8().trim_prefix("\uFEFF").split("\n",false)
	if m.is_empty():return
	var head=m[0].strip_edges().split("\t",true)
	var wanted={"uSort":"1001","uSchoolMagic":"0","uTarget":"0","uArea":"0","uBatTypeLimit":"1","strUsrOrPet":"E","dwCostMp":"0","dwCostHp":"0","dwCostGp":"0","strNameEffect":"NULL","strEffectInFighter":"NULL","bHasIntone":"0","uIntoneAction":"0","bHasAtk":"0","uAtkAction":"901","uAtkDelay":"1800","bHasHit":"0","uHitAction":"0","uHitCount":"1","uHitInterval":"800","bHasFly":"0","uFlyIndex":"0","bHasBack":"0","uBackAction":"0"}
	for k in MEDIA:wanted[k]="NULL"
	for k in wanted.keys()+["idType","uLevel","nUsingType"]:
		if head.count(k)!=1:return
	var marks={}
	for l in m:
		var id=l.get_slice("\t",head.find("idType"))
		if not SOURCE.has(id):continue
		if marks.has(id):source_spells.erase(id);continue
		marks[id]=true
		var a=l.strip_edges().split("\t",true);var f=SOURCE[id]
		if a.size()!=head.size() or a[head.find("uLevel")]!="1" or a[head.find("nUsingType")]!=f[3] or not wanted.keys().all(func(k):return a[head.find(k)]==wanted[k]) or text.get(id,{}).get("Name")!=f[0] or text[id].get("Explain1")!=f[1]:continue
		source_spells[id]={"name":f[0],"description":f[1],"percent":f[2],"original_passive_sort":1001,"original_using_type":int(f[3]),"original_motion_enabled":false}
	# 619901401 has one exact zero-duration generic event row (not a
	# lasting buff or a proven event placement). Preserve the raw evidence
	# without replaying its shared Start group at a guessed point.
	var st=h.blob("ini/sdb_tsv/SkillStatus.tsv").get_string_from_utf8().trim_prefix("\uFEFF").split("\n",false)
	if st.is_empty():source_spells.clear();return
	var sh=st[0].strip_edges().split("\t",true)
	if sh.count("dwSkillID")!=1:source_spells.clear();return
	var exact={"dwSkillID":"619901401","strNameEffect":"NULL","strAddEffect":"NULL","strStatusEffect":"NULL","strEventEffect":"Eud_Skill_62101301_Start","dwScreen":"0","dwCard":"0","eIsGoodStatus":"2","bShow":"0","dwTurnAmount":"0","strStatusName":"嗅觉灵敏","strStatusDesc":"嗅觉灵敏"}
	var first_seen=0;var first_valid=false
	for l in st:
		var id=l.get_slice("\t",sh.find("dwSkillID")).left(-2)
		if not SOURCE.has(id):continue
		if id!=C1:source_spells.erase(id);continue
		first_seen+=1
		var a=l.strip_edges().split("\t",true)
		if a.size()==sh.size() and exact.keys().all(func(k):return sh.count(k)==1 and a[sh.find(k)]==exact[k]):first_valid=true
	if first_seen!=1 or not first_valid:source_spells.erase(C1)
	elif source_spells.has(C1):source_spells[C1].source_event_group="eud_skill_62101301_start"
	var active=false;var slots={}
	for l in h.blob("ini/EudemonCharacter.ini").get_string_from_ascii().split("\n",false):
		var line=l.strip_edges()
		if line.begins_with("["):active=line=="[Character]";continue
		if not active:continue
		var a=line.replace("\t"," ").split(" ",false)
		if a.size()<2 or not species.has(a[0]) or not a[1].is_valid_int():continue
		var sid=a[0];var n=int(a[1]);var key=sid+":"+str(n)
		if not NODE_GATES.has(n):continue
		if slots.has(key):slots[key]=[];continue
		slots[key]=Array(a.slice(2,22)) if a.size()==26 else []
	for sid in species:
		var rows={}
		for n in NODE_GATES:
			var a=slots.get(sid+":"+str(n),[])
			var run="4000" if n==0 else "4001" if n==5 else "4002" if n==10 else "4003"
			var scent="" if sid=="211300" else "2900" if n==0 else "2901" if n==5 else "2902" if n==10 else "2903"
			# The two families are unique at a given node, not stacks.
			if a.is_empty() or a.filter(func(k):return k in ["4000","4001","4002","4003"])!=[run] or a.filter(func(k):return k in ["2900","2901","2902","2903"])!=([] if scent=="" else [scent]) or not source_traits.has(run) or scent!="" and not source_traits.has(scent):break
			var acc=A1 if n==0 else A2
			var counter=C1 if sid=="401800" and n==0 or sid=="211300" and n in [5,10] else C2 if sid=="401800" or n>=20 else ""
			if not source_spells.has(acc) or counter!="" and not source_spells.has(counter):break
			rows[n]={"accuracy":source_spells[acc].percent,"accuracy_id":acc,"counter":0 if counter=="" else source_spells[counter].percent,"counter_id":counter,"trait_run":run,"trait_scent":scent}
		if not rows.is_empty():nodes[sid]=rows
func at_star(sid:String,stars:int)->Dictionary:
	if config.is_empty() or not config.enabled or not nodes.has(sid) or stars<0 or stars>150:return {}
	var n=-1
	for gate in NODE_GATES:
		if stars>=gate:n=gate
	if n<0 or not nodes[sid].has(n):return {}
	var row=nodes[sid][n].duplicate(true);row.gate=n;row.original_counter_event_group="eud_skill_62101301_start" if row.counter_id==C1 else "NULL"
	return row
func apply_start(u:Dictionary,p:Dictionary,key:String,pet:Dictionary,ledger):
	var sid=str(pet.get("type_id",""))
	if not species.has(sid) or ledger==null or u.get("source_type")!=sid or u.get("source_appearance")!=species[sid].body or u.get("source_pet_id")!=key or u.get("id") not in ["pet1","pet2"] or u.get("side")!="ally" or ledger.root_path.is_empty():return
	var recorded=p.get("pets",{}).get(key,{})
	if not recorded is Dictionary or recorded.is_empty() or not ["birth6","type_id","avatar","origin","total_stars",Star.RECORD].all(func(k):return recorded.get(k)==pet.get(k)):return # CAP.field_party adds presentation id/seat keys
	if sid=="211300" and (u.get("auto_template")!="ascension_monkey" or not preload("res://game/ascension_monkey_reward.gd").record_matches(p,pet,ledger.root_path)):return
	if sid=="401800" and u.get("auto_template") not in ["hatched_catalog","tamed_local_401800"]:return
	var x=J.individual(pet,key,ledger,true);var j=p.get(J.KEY,{})
	if x.is_empty() or x.uid!=u.get("birth_source_uid") or not J.valid(j) or not j.individuals.has(x.uid):return
	var r:Dictionary=j.individuals[x.uid];var a=x.record
	if r.type!=sid or ledger.rows.get(sid,{}).get("base_fingerprint")!=species[sid].sha or r.fp!=a.fp or r.acq!=a.acq or r.born!=a.born or not r.get("released",false) or r.acq.is_empty() or r.acq.route not in ["ordinary_local","contract","local_egg_hatch","local_ascension_monkey"]:return
	var count=0
	for v in p.pets.values():
		if v is Dictionary and v.get("birth6",{}).get("uid")==x.uid:count+=1
	if count!=1:return
	var stars=Star.effective(pet) if config.star_basis=="effective_local" else Star.base_star(pet)
	var row=at_star(sid,stars)
	if row.is_empty():return
	u[KEY]=row
	u[KEY].merge({"schema":V,"source_type":sid,"source_body":u.source_appearance,"source_key":key,"source_uid":x.uid,"source_seat":u.id,"stars":stars,"original_star":Star.base_star(pet),"policy":config.duplicate(true)})
static func state(u:Dictionary)->Dictionary:
	var s=u.get(KEY,{})
	if not s is Dictionary or s.get("schema")!=V or not valid_policy(s.get("policy")) or not s.policy.enabled or u.get("id") not in ["pet1","pet2"] or u.get("side")!="ally" or not SPEC.has(s.get("source_type")) or s.source_type!=u.get("source_type") or SPEC[s.source_type][1]!=s.get("source_body") or s.source_body!=u.get("source_appearance") or s.get("source_seat")!=u.id or s.get("source_uid")!=u.get("birth_source_uid") or s.get("source_key")!=u.get("source_pet_id") or not J.text_ok(s.source_uid) or not J.text_ok(s.source_key) or not Role._exact_int(s.get("stars"),0,150) or not Role._exact_int(s.get("original_star"),0,int(s.stars)):return {}
	if s.source_type=="211300" and u.get("auto_template")!="ascension_monkey" or s.source_type=="401800" and u.get("auto_template") not in ["hatched_catalog","tamed_local_401800"]:return {}
	if s.policy.star_basis=="raw_only" and s.stars!=s.original_star:return {}
	var gate=-1
	for n in NODE_GATES:
		if s.stars>=n:gate=n
	var run="4000" if gate==0 else "4001" if gate==5 else "4002" if gate==10 else "4003"
	var scent="" if s.source_type=="211300" else "2900" if gate==0 else "2901" if gate==5 else "2902" if gate==10 else "2903"
	var aid=A1 if gate==0 else A2
	var cid=C1 if s.source_type=="401800" and gate==0 or s.source_type=="211300" and gate in [5,10] else C2 if s.source_type=="401800" or gate>=20 else ""
	return s if s.get("gate")==gate and s.get("trait_run")==run and s.get("trait_scent")==scent and s.get("accuracy_id")==aid and s.get("accuracy")==SOURCE[aid][2] and s.get("counter_id")==cid and s.get("counter")== (0 if cid=="" else SOURCE[cid][2]) and s.get("original_counter_event_group")==("eud_skill_62101301_start" if cid==C1 else "NULL") else {}
static func accuracy(u:Dictionary,skill:String)->Dictionary:
	var s=state(u)
	if s.is_empty() or s.policy.accuracy_scale<=0. or (s.policy.accuracy_scope=="basic_only" and skill not in ["attack","900003",C1,C2]):return {}
	return {"id":s.accuracy_id,"percent":s.accuracy,"points":float(s.accuracy)*float(s.policy.accuracy_scale),"uid":s.source_uid,"body":s.source_body,"stars":s.stars,"gate":s.gate,"scope":s.policy.accuracy_scope}
static func counter(u:Dictionary)->Dictionary:
	var s=state(u)
	return s if not s.is_empty() and s.counter>0 else {}
static func label(u:Dictionary)->String:
	var s=state(u)
	return "" if s.is_empty() or int(u.get("hp",0))<=0 else "疾奔 命中+%d%%"%int(s.accuracy)+("／追击%d%%"%int(s.counter) if s.counter>0 else "")
