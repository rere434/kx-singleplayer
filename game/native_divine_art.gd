extends RefCounted
## One shared nine-grade passive, not six different arts. Source numbers fixed;
## the original definition of "基础" and its rounding are local documented policy.
const ID="6101385"
const NAME="仙神附体"
const KEY="local_native_divine_art_v1"
const VERSION="kx.native-divine-art/1"
const POLICY="res://rules/native_divine_art.json"
const OVERRIDE="user://native_divine_art.local.json"
const STATUS="eud_skill_62101901_persist_3"
const STATUS_NAME="buffname_6101385"
const PCT=[2,4,6,8,10,12,14,17,20]
const TYPES={"312000":["忍者猫","251"],"402500":["罗汉熊","535"],"402600":["仙人球","536"],"402700":["雪猿","537"],"301800":["见习死神","534"],"201600":["飞天","533"]}
const Role=preload("res://game/role_creation.gd")
const J=preload("res://game/pet_journal.gd")
const Progress=preload("res://game/pet_art_ranks.gd")
const N=preload("res://fx/native_pet_presentation.gd")
const STATS=["hp","mp","atk","def","spd"]
var root_path=""
var species={}
var grades={}
var policy={}
var progress={}
static func fail(msg:String)->Dictionary:return {"ok":false,"message":msg}
static func policy_data()->Dictionary:
	var c=JSON.parse_string(FileAccess.get_file_as_string(POLICY))
	if not c is Dictionary or c.size()!=3 or c.get("schema")!=VERSION:return {}
	if FileAccess.file_exists(OVERRIDE):
		var f=FileAccess.open(OVERRIDE,FileAccess.READ)
		if f==null or f.get_length()>16384:return {}
		var patch=JSON.parse_string(f.get_as_text())
		if not patch is Dictionary:return {}
		for k in patch:
			if k not in ["rounding","include_fusion_mana"]:return {}
		c.merge(patch,true)
	return c if c.get("rounding") in ["nearest","floor"] and c.get("include_fusion_mana") is bool else {}
func index(root:String,helper,pet_bytes:PackedByteArray,expl:Dictionary,magic:PackedStringArray,status:PackedStringArray)->void:
	root_path=root;species={};grades={};policy=policy_data();progress=Progress.policy_data()
	var utf=helper.c._utf8_probe(pet_bytes);var pos=0;var seen={}
	while pos<pet_bytes.size():
		var end=pet_bytes.find(10,pos)
		if end<0:end=pet_bytes.size()
		var raw=pet_bytes.slice(pos,end);pos=end+1
		var sid=raw.get_string_from_ascii().get_slice("\t",0)
		if not TYPES.has(sid):continue
		if seen.has(sid):species.erase(sid);continue
		seen[sid]=true
		var a=helper.c._decode(raw,utf).strip_edges().split("\t",true);var v=TYPES[sid]
		if a.size()<81 or a[1]!=v[0] or a[77]!=ID or a[79]!=v[1] or a[80]!=v[1] or Role.NATIVE.get(sid)!=v[1]:continue
		var ctx=HashingContext.new();ctx.start(HashingContext.HASH_SHA256);ctx.update(raw)
		species[sid]={"body":"monster_"+v[1],"name":v[0],"fingerprint":ctx.finish().hex_encode()}
	if expl.get("Name")!=NAME or magic.is_empty() or status.is_empty():return
	var head=magic[0].strip_edges().split("\t",true);var sh=status[0].strip_edges().split("\t",true)
	var fields={"uSort":"1001","uSchoolMagic":"0","uTarget":"0","uArea":"0","uBatTypeLimit":"1","strUsrOrPet":"E","nUsingType":"2","dwCostMp":"0","dwCostHp":"0","dwCostGp":"0","strNameEffect":"NULL","strEffectInFighter":"NULL","bHasIntone":"0","uIntoneAction":"0","uIntoneDelay":"0","bHasAtk":"1","uAtkAction":"0","uAtkDelay":"0","bHasHit":"1","uHitAction":"0","uHitCount":"1","uHitInterval":"0","bHasFly":"0","uFlyIndex":"0","bHasBack":"0","uBackAction":"0","uTimeDelayBeforeStart":"0","uNextDelay":"1000"}
	for k in N.E.keys()+N.S.keys()+["strCameraTrack_0","strCameraTrack_1","strCameraTrack_2","strCameraTrack_3"]:fields[k]="NULL"
	for k in fields.keys()+["idType","uLevel"]:
		if head.count(k)!=1:return
	var sf={"strNameEffect":"BuffName_6101385","strAddEffect":"NULL","strStatusEffect":"Eud_Skill_62101901_persist_3","strEventEffect":"NULL","dwScreen":"0","dwCard":"0","eIsGoodStatus":"1","bShow":"1","dwTurnAmount":"0","strStatusName":NAME}
	for k in sf.keys()+["dwSkillID","strStatusDesc"]:
		if sh.count(k)!=1:return
	var mr={};var sr={};var mb={};var sb={}
	for row in magic:
		if row.get_slice("\t",head.find("idType"))!=ID:continue
		var g=row.get_slice("\t",head.find("uLevel"));var a=row.strip_edges().split("\t",true)
		if not g.is_valid_int() or str(int(g))!=g or int(g)<1 or int(g)>9:return
		if mb.has(g):mr.erase(g);continue
		mb[g]=true
		if a.size()!=head.size():continue
		var d={}
		for i in head.size():d[head[i]]=a[i]
		mr[g]=d
	for row in status:
		var code=row.get_slice("\t",sh.find("dwSkillID"))
		if not code.begins_with(ID):continue
		var g=code.trim_prefix(ID);var a=row.strip_edges().split("\t",true)
		if not g.is_valid_int() or str(int(g)).pad_zeros(2)!=g or g.length()!=2 or int(g)<1 or int(g)>9:return
		if sb.has(g):sr.erase(g);continue
		sb[g]=true
		if a.size()!=sh.size():continue
		var d={}
		for i in sh.size():d[sh[i]]=a[i]
		sr[g]=d
	var first:Dictionary=mr.get("1",{})
	for i in PCT.size():
		var n=i+1;var pct=PCT[i];var g=str(n)
		var m:Dictionary=mr.get(g,{});var s:Dictionary=sr.get(g.pad_zeros(2),{})
		if m.is_empty() or s.is_empty() or not fields.keys().all(func(k):return m.get(k)==fields[k]) or not first.keys().all(func(k):return m.get(k)==(g if k=="uLevel" else first[k])):break
		if not sf.keys().all(func(k):return s.get(k)==sf[k]) or s.get("strStatusDesc")!="自身五项基础属性增加%d%%。"%pct or expl.get("Explain"+g)!="被动：自身五项属性增加%d%%。"%pct:break
		grades[n]={"id":ID,"rank":n,"level":n,"percent":pct,"name":NAME,"cost":0,"passive":true,"status_group":STATUS,"status_name_group":STATUS_NAME,"status_turns":0,"tick_group":"NULL"}

func individual(p:Dictionary,key:String,ledger)->Dictionary:
	if not p.get("pets") is Dictionary or not p.pets.get(key) is Dictionary or Role.get_role(p).is_empty() or ledger==null or ledger.root_path!=root_path:return {}
	var pet:Dictionary=p.pets[key];var sid=pet.get("type_id");var fact:Dictionary=species.get(sid,{})
	if fact.is_empty() or pet.get("avatar")!=fact.body:return {}
	var b=ledger.inspect(pet)
	if not b.ok:return {}
	var uid:String=b.uid;var count=0
	for other in p.pets.values():
		if other is Dictionary and other.get("birth6") is Dictionary and other.birth6.get("uid")==uid:count+=1
	if count!=1:return {}
	var a=J.proof(pet)
	if pet.get("origin")=="local_native_starter":
		if key!="starter" or Role.unit_pet(pet).is_empty() or Role.get_role(p).starter_type!=sid or not a.is_empty():return {}
	elif pet.get("origin")=="local_egg_hatch":
		if a.get("route")!="local_egg_hatch" or key!="hatched_"+str(a.receipt).trim_prefix("egg:hatched_"):return {}
		var source=preload("res://game/egg_package.gd").source(root_path,ledger)
		var f:Dictionary=source.facts.get(source.egg_for_type(sid),{});var birth:Dictionary=pet.birth6.acquired
		if f.is_empty() or f.get("avatar")!=fact.body or f.get("type_id")!=sid or birth.get("egg_binding")!=f.get("fingerprint"):return {}
		if not source.receipt_valid(p,{"id":key,"pet":pet,"fingerprint":f.fingerprint}):return {}
	else:return {}
	var j=p.get(J.KEY)
	if not J.valid(j):return {}
	var r:Dictionary=j.individuals.get(uid,{})
	if not r.get("released",false) or (int(r.get("wins",0))>0 and not r.get("entered",false)) or r.get("key")!=key or r.get("type")!=sid or r.get("fp")!=pet.birth6.row_sha256 or r.get("acq")!=a or r.get("born")!=b.born:return {}
	return {"uid":uid,"type":sid,"body":fact.body,"fingerprint":fact.fingerprint,"birth_fingerprint":b.rule_fingerprint,"wins":int(r.wins),"acquisition":a.duplicate(true),"owner":Role.get_role(p).duplicate(true)}

func rank_of(pet:Dictionary)->int:
	var s=pet.get(KEY)
	var sid=pet.get("type_id")
	if not s is Dictionary or s.size()!=6 or s.get("schema")!=VERSION or s.get("id")!=ID or s.get("type")!=sid or not species.has(sid) or s.get("body")!=species[sid].body or pet.get("avatar")!=s.get("body") or not pet.get("birth6") is Dictionary or s.get("uid")!=pet.birth6.get("uid") or not J.text_ok(s.get("uid")) or not Role._exact_int(s.get("rank"),1,9) or not grades.has(int(s.rank)):return 0
	return int(s.rank)

func offer(p:Dictionary,key:String,ledger,lesson:Dictionary)->Dictionary:
	if policy.is_empty() or lesson.is_empty() or not lesson.get("allow_local_lesson",false):return fail("本机神技教学未开启或配置无效。")
	var proof=individual(p,key,ledger)
	if proof.is_empty():return fail("须本人的真实原生宠及出生、行历、原种资料；未验证或未记录出征。")
	var pet:Dictionary=p.pets[key];var prev=rank_of(pet)
	if pet.has(KEY) and prev==0:return fail("个体旧研习记录不一致，未收银。")
	if pet.has("offline_pet_art_lesson") or pet.has(Progress.KEY):return fail("个体已有其它神技记录，不覆盖。")
	var n=prev+1
	if n>9:return fail("仙神附体已至九阶：五项本机基础属性 +20%（被动）。")
	if not grades.has(n):return fail("当前本机下一阶原表不完整或与宝典不符。")
	var fee=int(lesson.silver_fee);var wins=int(lesson.required_wins)
	if prev:
		if progress.is_empty() or not progress.enabled:return fail("本机进修未开启或配置无效。")
		fee=int(progress.second_fee)+(n-2)*int(progress.extra_fee);wins=(n-1)*int(progress.wins_per_step)
	var wallet=p.get("gold")
	if not Role._exact_int(wallet,0,100000000) or not Role._exact_int(p.get("wins"),0,100000000):return fail("银两或战绩无效。")
	var actual=int(proof.wins) if prev else int(p.wins)
	var label="%d阶 · 五项本机基础属性 +%d%%（被动，不耗法力，不主动施放）。"%[n,PCT[n-1]]
	var need="%s实战 %d/%d 胜，学费%d银；现有%d银。"%["本宠" if prev else "主人",actual,wins,fee,int(wallet)]
	if actual<wins or int(wallet)<fee:return fail(label+" "+need)
	var q={"ok":true,"key":key,"skill":ID,"species":proof.type,"native_rank":n,"uid":proof.uid,"fee":fee,"wallet":int(wallet),"individual":proof,"policy":policy.duplicate(),"lesson":lesson.duplicate(),"progress":progress.duplicate(),"message":label+" "+need+" 本机教学，不赋飞升或星级，不改出生属性。"}
	if prev:q.rank=n
	return q

func commit(p:Dictionary,now:Dictionary,writer:Callable)->Dictionary:
	var candidate=p.duplicate(true);candidate.gold=int(now.wallet)-int(now.fee)
	candidate.pets[now.key][KEY]={"schema":VERSION,"id":ID,"type":now.species,"uid":now.uid,"body":now.individual.body,"rank":now.native_rank}
	var r=writer.call(candidate.duplicate(true))
	if not r is Dictionary or r.get("ok")!=true:return fail("未能保存，没扣银也没学技。")
	p.clear();p.merge(candidate,true)
	return {"ok":true,"persisted":true,"message":"该宠仙神附体已至%d阶 · 五项基础属性+%d%%，出征自动生效。"%[now.native_rank,PCT[now.native_rank-1]]}

func apply_start(u:Dictionary,p:Dictionary,key:String,pet:Dictionary,ledger)->bool:
	if policy.is_empty() or u.has(KEY) or u.get("side")!="ally" or u.get("id") not in ["pet1","pet2"] or u.get("source_pet_id")!=key:return false
	# Only a real original starter/verified hatch admitted by the roster builder.
	if u.get("auto_template") not in ["local_starter","hatched_catalog"]:return false
	var r=rank_of(pet)
	if r==0:return false
	var proof=individual(p,key,ledger)
	if proof.is_empty() or proof.uid!=pet.birth6.uid or proof.type!=u.get("source_type") or proof.body!=u.get("source_appearance") or u.get("birth_source_uid")!=proof.uid or p.pets[key].get(KEY)!=pet[KEY]:return false
	var base={};var delta={}
	for k in STATS:
		if not Role._exact_int(u.get(k),0,100000000):return false
		base[k]=int(u[k])
	if u.get("max_hp")!=base.hp or u.get("max_mp")!=base.mp:return false
	if not policy.include_fusion_mana and Role._exact_int(pet.get("birth_mana_gain",0),0,10000000):base.mp=maxi(0,int(base.mp)-int(pet.get("birth_mana_gain",0)))
	for k in STATS:
		var x=float(base[k])*PCT[r-1]/100.0
		delta[k]=roundi(x) if policy.rounding=="nearest" else floori(x)
		u[k]=int(u[k])+int(delta[k])
	u.max_hp=u.hp;u.max_mp=u.mp
	u[KEY]={"id":ID,"rank":r,"percent":PCT[r-1],"uid":proof.uid,"type":proof.type,"body":proof.body,"key":key,"base":base,"delta":delta,"status_group":STATUS,"source_status_turns":0,"tick_group":"NULL","policy":policy.duplicate()}
	return true

static func label(u:Dictionary)->String:
	var v=u.get(KEY,{})
	if not v is Dictionary or v.get("id")!=ID or not Role._exact_int(v.get("rank"),1,9) or v.get("percent")!=PCT[int(v.rank)-1] or v.get("uid")!=u.get("birth_source_uid") or v.get("type")!=u.get("source_type") or v.get("body")!=u.get("source_appearance") or v.get("key")!=u.get("source_pet_id") or v.get("status_group")!=STATUS or int(u.get("hp",0))<=0:return ""
	return "仙神%d +%d%%"%[int(v.rank),int(v.percent)]
