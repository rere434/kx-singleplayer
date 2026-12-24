extends RefCounted
## Source-verified shared divine maximum-health spell. A paid individual
## lesson never creates an original body, stars, a heal, or an ascension.
const C=preload("res://game/pet_fortitude_contract.gd")
const Layer=preload("res://game/school_vital_layers.gd")
const ID=C.ID
const NAME=C.NAME
const KEY=C.KEY
const V=C.V
const POLICY="res://rules/pet_fortitude_art.json"
const OVER="user://pet_fortitude_art.local.json"
const SPEC=C.SPEC
const MP=C.MP
const PCT=C.PCT

const Role=preload("res://game/role_creation.gd")
const Native=preload("res://game/native_divine_art.gd")
const N=preload("res://fx/native_pet_presentation.gd")
const Prog=preload("res://game/pet_art_ranks.gd")
const J=preload("res://game/pet_journal.gd")
var identity=Native.new()
var species={}
var grades={}
var source_grades={}
var policy={}
var progress={}
static func fail(text:String)->Dictionary:return {"ok":false,"message":text}
static func policy_ok(c)->bool:return C.policy_ok(c)
static func settings()->Dictionary:
	var c=JSON.parse_string(FileAccess.get_file_as_string(POLICY))
	if not policy_ok(c):return {}
	if FileAccess.file_exists(OVER):
		var f=FileAccess.open(OVER,FileAccess.READ)
		if f==null or f.get_length()>16384:return {}
		var patch=JSON.parse_string(f.get_as_text())
		if not patch is Dictionary:return {}
		for k in patch:
			if k not in ["duration_mode","current_hp","refresh"]:return {}
		c.merge(patch,true)
	return c if policy_ok(c) else {}
func index(root:String,h,petbytes:PackedByteArray,ex:Dictionary,magic:PackedStringArray,status:PackedStringArray):
	identity=Native.new();identity.root_path=root;species={};grades={};source_grades={};policy=settings();progress=Prog.policy_data()
	var utf=h.c._utf8_probe(petbytes);var pos=0;var seen={}
	while pos<petbytes.size():
		var end=petbytes.find(10,pos)
		if end<0:end=petbytes.size()
		var raw=petbytes.slice(pos,end);pos=end+1
		var sid=raw.get_string_from_ascii().get_slice("\t",0)
		if not SPEC.has(sid):continue
		if seen.has(sid):species.erase(sid);continue
		seen[sid]=true
		var a=h.c._decode(raw,utf).strip_edges().split("\t",true);var v=SPEC[sid]
		if a.size()<81 or a[1]!=v[0] or a[77]!=ID or a[79]!=v[1] or a[80]!=v[1]:continue
		var ctx=HashingContext.new();ctx.start(HashingContext.HASH_SHA256);ctx.update(raw)
		species[sid]={"body":"monster_"+v[1],"name":v[0],"fingerprint":ctx.finish().hex_encode()}
	identity.species=species
	if ex.get("Name")!=NAME or magic.is_empty() or status.is_empty():return
	var sh=status[0].strip_edges().split("\t",true)
	var status_fields=["dwSkillID","strNameEffect","strAddEffect","strStatusEffect","strEventEffect","dwScreen","dwCard","eIsGoodStatus","bShow","dwTurnAmount","strStatusName","strStatusDesc"]
	if sh.size()!=status_fields.size() or not status_fields.all(func(k):return sh.count(k)==1):return
	var statuses={};var status_seen={}
	for l in status:
		var id=l.get_slice("\t",sh.find("dwSkillID"))
		if not id.begins_with(ID):continue
		if status_seen.has(id):statuses.erase(id);continue
		status_seen[id]=true
		var a=l.strip_edges().split("\t",true)
		if a.size()!=sh.size():continue
		var d={}
		for i in sh.size():d[sh[i]]=a[i]
		statuses[id]=d
	var head=magic[0].strip_edges().split("\t",true)
	var fields={"uSort":"1002","uSchoolMagic":"0","uTarget":"10","uArea":"0","uBatTypeLimit":"1","strUsrOrPet":"E","nUsingType":"1","dwCostHp":"0","dwCostGp":"0","strNameEffect":"MagicName_6101363","strEffectInFighter":"NULL","bDirEffectFlag":"1","uIntoneAtkType":"3"}
	fields.merge(C.ACTIONS)
	for k in N.E:
		fields[k]="BE_ReduceEstate" if k=="strAtkEffect" else "eccboppofft_4" if k=="strHitEffect" else "NULL"
	for k in N.S:fields[k]="NULL"
	for i in 4:fields["strCameraTrack_"+str(i)]="NULL"
	for k in fields.keys()+["idType","uLevel","dwCostMp"]:
		if head.count(k)!=1:return
	var found={};var dup={}
	for l in magic:
		if l.get_slice("\t",head.find("idType"))!=ID:continue
		var g=l.get_slice("\t",head.find("uLevel"));var a=l.strip_edges().split("\t",true)
		if not g.is_valid_int() or str(int(g))!=g or int(g)<1 or int(g)>9:return
		if dup.has(g):found.erase(g);continue
		dup[g]=true
		if a.size()!=head.size():continue
		var d={}
		for i in head.size():d[head[i]]=a[i]
		found[g]=d
	var first:Dictionary=found.get("1",{})
	for i in MP.size():
		var rank_=i+1;var g=str(rank_);var m:Dictionary=found.get(g,{})
		if m.is_empty() or not fields.keys().all(func(k):return m.get(k)==fields[k]) or m.get("dwCostMp")!=str(MP[i]) or not first.keys().all(func(k):return m.get(k)==(g if k=="uLevel" else str(MP[i]) if k=="dwCostMp" else first[k])):break
		var desc="消耗%d点法力，使自身生命上限提高%d%%，持续%d回合。"%[MP[i],PCT[i],C.GUIDE[i]]
		if ex.get("Explain"+g)!=desc:break
		var raw:Dictionary=statuses.get(ID+"%02d"%rank_,{})
		var expected={"dwSkillID":ID+"%02d"%rank_,"strNameEffect":"NULL","strAddEffect":"NULL","strStatusEffect":C.STATUS,"strEventEffect":"NULL","dwScreen":"0","dwCard":"0","eIsGoodStatus":"0","bShow":"0","dwTurnAmount":str(C.RAW[i]),"strStatusName":NAME,"strStatusDesc":"提升自身血上限,持续%d回合。"%C.RAW[i]}
		if raw!=expected:break
		var actions={};var groups=[]
		for k in N.A:actions[k]=m[k]
		for k in N.E:
			if m[k]!="NULL":groups.append({"field":k,"phase":N.E[k][0],"anchor":N.E[k][1],"name":str(m[k]).to_lower()})
		var route={"actions":actions,"groups":groups,"sounds":{}}
		if not C.route_ok(route):break
		var row={"id":ID,"rank":rank_,"level":rank_,"name":NAME,"description":desc,"cost":MP[i],"percent":PCT[i],"target_kind":"self","targets":1,"hits":1,"guide_duration":C.GUIDE[i],"source_duration":C.RAW[i],"source_status_good":0,"source_status_show":0,"status_group":C.STATUS,"tick_group":"NULL","kind":"owned_divine_fortitude","route_proof":route}
		source_grades[rank_]=row.duplicate(true)
		if policy.is_empty():continue
		var duration=C.duration(rank_,policy.duration_mode)
		if duration<=0:continue
		row.turns=duration;row.source_mode=policy.duration_mode
		row.description="自身生命上限 +%d%%，持续%d本人回合（宝典说明%d／原状态%d；本机%s）。不直接治疗。"%[PCT[i],duration,C.GUIDE[i],C.RAW[i],policy.duration_mode]
		grades[rank_]=row
func has_species(sid:String)->bool:return species.has(sid) and grades.has(1)
func rank_of(pet:Dictionary)->int:
	var sid=pet.get("type_id");var s=pet.get(KEY)
	if not s is Dictionary or s.size()!=6 or s.get("schema")!=V or s.get("id")!=ID or not species.has(sid) or s.get("type")!=sid or s.get("body")!=species[sid].body or pet.get("avatar")!=s.get("body") or pet.get("origin")!="local_egg_hatch" or not pet.get("birth6") is Dictionary or s.get("uid")!=pet.birth6.get("uid") or not J.text_ok(s.get("uid")) or not Role._exact_int(s.get("rank"),1,9) or not grades.has(int(s.rank)):return 0
	return int(s.rank)
func owned(p:Dictionary,key:String,ledger)->Dictionary:
	var proof=identity.individual(p,key,ledger)
	if proof.is_empty() or not SPEC.has(proof.type) or proof.acquisition.get("egg_item")!=SPEC[proof.type][2]:return {}
	return proof
func offer(p:Dictionary,key:String,ledger,lesson:Dictionary)->Dictionary:
	if policy.is_empty() or lesson.is_empty() or not lesson.get("allow_local_lesson",false):return fail("本机神技教学未开启或配置无效。")
	var proof=owned(p,key,ledger)
	if proof.is_empty():return fail("须本人原蒙玛或蒙玛公主、确切原蛋及真实出生/领取/行历。")
	var pet:Dictionary=p.pets[key];var prev=rank_of(pet)
	if pet.has(KEY) and prev==0:return fail("个体旧研习记录或所选版本不准入（严格模式V及后续锁定）；未收银，原已学记录保留。")
	if pet.has(Native.KEY) or pet.has("local_magic_lamp_thorns_v1") or pet.has("local_pet_spring_heal_v1") or pet.has("local_pet_venom_v1") or pet.has("offline_pet_art_lesson") or pet.has(Prog.KEY):return fail("该宠已有其他神技记录，不覆盖。")
	var n=prev+1
	if n>9:return fail("刚毅之躯已至九阶：1700法力，自身生命上限+60%，持续3本人回合。")
	if not grades.has(n):return fail("本机下一阶原表不完整或与宝典不符。")
	var fee=int(lesson.silver_fee);var wins=int(lesson.required_wins)
	if prev:
		if progress.is_empty() or not progress.enabled:return fail("本机进修未开启或配置无效。")
		fee=int(progress.second_fee)+(n-2)*int(progress.extra_fee);wins=(n-1)*int(progress.wins_per_step)
	var gold=p.get("gold")
	if not Role._exact_int(gold,0,100000000) or not Role._exact_int(p.get("wins"),0,100000000):return fail("银两或战绩无效。")
	var actual=int(proof.wins) if prev else int(p.wins)
	var tip="%d阶 · %d法力，自身生命上限+%d%%，持续%d本人回合。"%[n,MP[n-1],PCT[n-1],int(grades[n].turns)]
	var need="%s实战 %d/%d 胜，学费%d银；现有%d银。"%["本宠" if prev else "主人",actual,wins,fee,int(gold)]
	if actual<wins or int(gold)<fee:return fail(tip+" "+need)
	var q={"ok":true,"key":key,"skill":ID,"species":proof.type,"fortitude_rank":n,"uid":proof.uid,"fee":fee,"wallet":int(gold),"individual":proof,"policy":policy.duplicate(),"lesson":lesson.duplicate(),"progress":progress.duplicate(),"message":tip+" "+need+" 本机进修，不赋飞升阶、星级或法力上限。"}
	if prev:q.rank=n
	return q
func commit(p:Dictionary,now:Dictionary,writer:Callable)->Dictionary:
	var c=p.duplicate(true);c.gold=int(now.wallet)-int(now.fee)
	c.pets[now.key][KEY]={"schema":V,"id":ID,"type":now.species,"uid":now.uid,"body":now.individual.body,"rank":now.fortitude_rank}
	var result=writer.call(c.duplicate(true))
	if not result is Dictionary or result.get("ok")!=true:return fail("未能保存，没扣银也没学技。")
	p.clear();p.merge(c,true)
	return {"ok":true,"persisted":true,"message":"该宠刚毅之躯已至%d阶，出征后使用真实法力提高自身生命上限。"%now.fortitude_rank}
func combat_row(u:Dictionary,p:Dictionary,key:String,pet:Dictionary,ledger)->Dictionary:
	if policy.is_empty() or u.get("id") not in ["pet1","pet2"] or u.get("side")!="ally" or u.get("auto_template")!="hatched_catalog" or u.get("source_pet_id")!=key:return {}
	var rank_=rank_of(pet)
	if rank_==0:return {}
	var proof=owned(p,key,ledger)
	if proof.is_empty() or proof.uid!=u.get("birth_source_uid") or proof.type!=u.get("source_type") or proof.body!=u.get("source_appearance") or p.pets[key].get(KEY)!=pet[KEY]:return {}
	var row:Dictionary=grades[rank_].duplicate(true)
	row.merge({"appearance":proof.body,"species_id":proof.type,"policy":policy.duplicate(),"source_pet_uid":proof.uid,"source_pet_key":key},true)
	u[KEY]={"id":ID,"rank":rank_,"uid":proof.uid,"type":proof.type,"body":proof.body,"key":key,"policy":policy.duplicate(),"source_route":row.route_proof.duplicate(true)}
	return row
static func stamp_ok(u:Dictionary,r:Dictionary)->bool:
	var p=u.get(KEY,{})
	if not r.get("kind")=="owned_divine_fortitude" or not p is Dictionary or p.get("id")!=ID or u.get("side")!="ally" or u.get("id") not in ["pet1","pet2"] or u.get("auto_template")!="hatched_catalog" or p.get("type")!=u.get("source_type") or not SPEC.has(p.get("type")) or p.get("body")!=u.get("source_appearance") or "monster_"+SPEC[p.type][1]!=p.body or p.get("key")!=u.get("source_pet_id") or p.get("uid")!=u.get("birth_source_uid") or p.get("uid")!=r.get("source_pet_uid") or p.get("key")!=r.get("source_pet_key") or p.get("body")!=r.get("appearance") or p.get("type")!=r.get("species_id") or not Role._exact_int(p.get("rank"),1,9) or p.rank!=r.get("rank") or p.get("source_route")!=r.get("route_proof") or p.get("policy")!=r.get("policy"):return false
	var n=int(p.rank)-1;var opt=p.policy
	return r.get("cost")==MP[n] and r.get("percent")==PCT[n] and r.get("targets")==1 and r.get("target_kind")=="self" and policy_ok(opt) and r.get("source_mode")==opt.duration_mode and C.duration(n+1,opt.duration_mode)>0 and r.get("turns")==C.duration(n+1,opt.duration_mode) and r.get("guide_duration")==C.GUIDE[n] and r.get("source_duration")==C.RAW[n] and r.get("source_status_good")==0 and r.get("source_status_show")==0 and r.get("status_group")==C.STATUS and r.get("tick_group")=="NULL" and C.route_ok(r.route_proof)
static func status(v:Dictionary)->Dictionary:
	var r=Layer.states(v).get(ID,{})
	return r if r is Dictionary and C.state_ok(v,r) else {}
static func label(v:Dictionary)->String:
	var r=status(v)
	return "刚毅%d（本机）"%int(r.turns) if not r.is_empty() and int(v.get("hp",0))>0 else ""
static func identity_proof(u:Dictionary,sk:Dictionary)->Dictionary:
	return {"skill":ID,"rank":sk.rank,"source_id":u.id,"source_body":u.source_appearance,"source_appearance":u.source_appearance,"source_seat":u.id,"source_type":u.source_type,"source_pet_uid":u.birth_source_uid,"source_pet_key":u.source_pet_id,"target_body":u.source_appearance,"target_seat":u.id,"target_type":u.source_type,"target_pet_uid":u.birth_source_uid,"target_pet_key":u.source_pet_id,"source_mode":sk.source_mode,"hp_relation":sk.policy.current_hp,"guide_duration":sk.guide_duration,"source_duration":sk.source_duration,"source_status_good":0,"source_status_show":0,"status_group":C.STATUS,"tick_group":"NULL"}
static func cast(sim,e:Array,u:Dictionary,sk:Dictionary)->bool:
	var proof=identity_proof(u,sk)
	e[-1].merge(proof,true)
	e[-1].merge({"art_scope":"owned_divine_fortitude","fortitude_targets":[u.id],"target_count":1,"percent":sk.percent,"turns":sk.turns,"source_visual_beats":1,"policy":sk.policy.duplicate(),"mp_before":int(u.mp)+sk.cost,"mp_after":int(u.mp),"mp_cost":sk.cost},true)
	var result=Layer.set_status(u,ID,int(sk.turns),int(sk.percent),sk.policy.refresh=="replace",proof)
	if not result.get("ok",false):return false
	var r=result.plan;var st=result.state
	sim._ev(e,"buff",u.id,u.id,ID,int(st.turns))
	e[-1].merge(st,true)
	e[-1].merge({"art_scope":"owned_divine_fortitude","attempt_rank":sk.rank,"refreshed":result.refreshed,"stat":"max_hp","base_max":r.base,"absolute_max":r.absolute,"skill_delta":r.delta,"before_max":r.before_max,"after_max":r.after_max,"before_current":r.before_current,"after_current":r.after_current,"source_status_group":C.STATUS,"source_event_group":"NULL"},true)
	return bool(result.refreshed)
