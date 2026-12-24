extends RefCounted
## Original 魔灯 divine art. Nine real passive grades. The client provides
## probability and proportion, not its damage pipeline or landing scope.
const ID="6101376"
const NAME="荆棘护甲"
const TYPE="100700"
const BODY="monster_442"
const KEY="local_magic_lamp_thorns_v1"
const V="kx.magic-lamp-thorns/1"
const POLICY="res://rules/pet_thorns_art.json"
const OVER="user://pet_thorns_art.local.json"
const CHANCE=[25,25,25,27,29,31,33,35,40]
const PCT=[10,12,14,15,17,19,21,23,25]
const Role=preload("res://game/role_creation.gd")
const Native=preload("res://game/native_divine_art.gd")
const N=preload("res://fx/native_pet_presentation.gd")
const Prog=preload("res://game/pet_art_ranks.gd")
const J=preload("res://game/pet_journal.gd")
# This is the same exact egg/UID/owner acquisition check as the native
# passive, with a separately attested species. No native rank is reused.
var identity=Native.new()
var grades={}
var policy={}
var progress={}
var species={}
static func fail(text:String)->Dictionary:return {"ok":false,"message":text}
static func settings()->Dictionary:
	var base=JSON.parse_string(FileAccess.get_file_as_string(POLICY))
	if not base is Dictionary or base.get("schema")!=V or base.size()!=6:return {}
	if FileAccess.file_exists(OVER):
		var file=FileAccess.open(OVER,FileAccess.READ)
		if file==null or file.get_length()>16384:return {}
		var patch=JSON.parse_string(file.get_as_text())
		if not patch is Dictionary:return {}
		for k in patch:
			if k not in ["basis","proc_scope","rounding","mitigation","allow_lethal_received"]:return {}
		base.merge(patch,true)
	if not base.get("basis") in ["settled_hp_loss","post_mitigation_before_hp_cap"] or not base.get("proc_scope") in ["application","each_settled_segment"] or not base.get("rounding") in ["nearest","floor"] or not base.get("mitigation") in ["raw","core_and_family"] or not base.get("allow_lethal_received") is bool:return {}
	return base
func index(root:String,h,petbytes:PackedByteArray,ex:Dictionary,magic:PackedStringArray,status:PackedStringArray):
	grades={};species={};identity=Native.new();identity.root_path=root;policy=settings();progress=Prog.policy_data()
	var utf=h.c._utf8_probe(petbytes);var pos=0;var count=0
	while pos<petbytes.size():
		var end=petbytes.find(10,pos)
		if end<0:end=petbytes.size()
		var raw=petbytes.slice(pos,end);pos=end+1
		if raw.get_string_from_ascii().get_slice("\t",0)!=TYPE:continue
		count+=1
		var a=h.c._decode(raw,utf).strip_edges().split("\t",true)
		if a.size()<81 or a[1]!="魔灯" or a[77]!=ID or a[79]!="442" or a[80]!="442":continue
		var ctx=HashingContext.new();ctx.start(HashingContext.HASH_SHA256);ctx.update(raw)
		species[TYPE]={"body":BODY,"name":"魔灯","fingerprint":ctx.finish().hex_encode()}
	if count!=1:species={}
	identity.species=species
	if ex.get("Name")!=NAME or magic.is_empty() or status.is_empty():return
	var sh=status[0].strip_edges().split("\t",true)
	if sh.count("dwSkillID")!=1:return
	for line in status:
		if line.get_slice("\t",sh.find("dwSkillID")).begins_with(ID):return # No original lasting/tick row for this art.
	var head=magic[0].strip_edges().split("\t",true)
	var fields={"uSort":"1001","uSchoolMagic":"0","uTarget":"0","uArea":"0","uBatTypeLimit":"1","strUsrOrPet":"E","nUsingType":"2","dwCostMp":"0","dwCostHp":"0","dwCostGp":"0","strNameEffect":"NULL","strEffectInFighter":"NULL","bHasIntone":"0","uIntoneAction":"0","uIntoneDelay":"0","bHasAtk":"1","uAtkAction":"0","uAtkDelay":"0","bHasHit":"1","uHitAction":"0","uHitCount":"1","uHitInterval":"0","bHasFly":"0","uFlyIndex":"0","bHasBack":"0","uBackAction":"0","uTimeDelayBeforeStart":"0","uNextDelay":"1000"}
	for k in N.E.keys()+N.S.keys()+["strCameraTrack_0","strCameraTrack_1","strCameraTrack_2","strCameraTrack_3"]:fields[k]="NULL"
	for k in fields.keys()+["idType","uLevel"]:
		if head.count(k)!=1:return
	var found={};var seen={}
	for line in magic:
		if line.get_slice("\t",head.find("idType"))!=ID:continue
		var g=line.get_slice("\t",head.find("uLevel"));var a=line.strip_edges().split("\t",true)
		if not g.is_valid_int() or str(int(g))!=g or int(g)<1 or int(g)>9:return
		if seen.has(g):found.erase(g);continue
		seen[g]=true
		if a.size()!=head.size():continue
		var d={}
		for i in head.size():d[head[i]]=a[i]
		found[g]=d
	var first:Dictionary=found.get("1",{})
	for i in CHANCE.size():
		var n=i+1;var g=str(n);var m:Dictionary=found.get(g,{})
		if m.is_empty() or not fields.keys().all(func(k):return m.get(k)==fields[k]) or not first.keys().all(func(k):return m.get(k)==(g if k=="uLevel" else first[k])):break
		if ex.get("Explain"+g)!="每当受到伤害时，有%d%%的几率反弹%d%%伤害。"%[CHANCE[i],PCT[i]]:break
		grades[n]={"id":ID,"rank":n,"name":NAME,"chance":CHANCE[i],"reflect_pct":PCT[i],"passive":true,"cost":0,"status_group":"NULL","tick_group":"NULL"}
func has_species(sid:String)->bool:return species.has(sid) and grades.has(1)
func rank_of(pet:Dictionary)->int:
	var s=pet.get(KEY)
	if not s is Dictionary or s.size()!=6 or s.get("schema")!=V or s.get("id")!=ID or s.get("type")!=TYPE or s.get("body")!=BODY or not species.has(TYPE) or pet.get("type_id")!=TYPE or pet.get("avatar")!=BODY or pet.get("origin")!="local_egg_hatch" or not pet.get("birth6") is Dictionary or s.get("uid")!=pet.birth6.get("uid") or not J.text_ok(s.get("uid")) or not Role._exact_int(s.get("rank"),1,9) or not grades.has(int(s.rank)):return 0
	return int(s.rank)
func offer(p:Dictionary,key:String,ledger,lesson:Dictionary)->Dictionary:
	if policy.is_empty() or lesson.is_empty() or not lesson.get("allow_local_lesson",false):return fail("本机神技教学未开启或配置无效。")
	var proof=identity.individual(p,key,ledger)
	if proof.is_empty() or proof.type!=TYPE or proof.body!=BODY or proof.acquisition.get("egg_item")!="10100700":return fail("须本人确切原魔灯、原蛋10100700的真实孵化、出生UID及行历。")
	var pet:Dictionary=p.pets[key];var prev=rank_of(pet)
	if pet.has(KEY) and prev==0:return fail("个体旧研习记录不一致；未收银。")
	if pet.has(Native.KEY) or pet.has("offline_pet_art_lesson") or pet.has(Prog.KEY):return fail("个体已有其它神技，不覆盖。")
	var n=prev+1
	if n>9:return fail("荆棘护甲已至九阶：40%几率反弹25%伤害（被动）。")
	if not grades.has(n):return fail("当前本机下一阶原表不完整或与宝典不符。")
	var fee=int(lesson.silver_fee);var wins=int(lesson.required_wins)
	if prev:
		if progress.is_empty() or not progress.enabled:return fail("本机进修未开启或配置无效。")
		fee=int(progress.second_fee)+(n-2)*int(progress.extra_fee);wins=(n-1)*int(progress.wins_per_step)
	var gold=p.get("gold")
	if not Role._exact_int(gold,0,100000000) or not Role._exact_int(p.get("wins"),0,100000000):return fail("银两或战绩无效。")
	var actual=int(proof.wins) if prev else int(p.wins)
	var detail="%d阶 · 实际正伤后%d%%几率反弹%d%%（被动，不主动施放）。"%[n,CHANCE[n-1],PCT[n-1]]
	var need="%s实战 %d/%d 胜，学费%d银；现有%d银。"%["本宠" if prev else "主人",actual,wins,fee,int(gold)]
	if actual<wins or int(gold)<fee:return fail(detail+" "+need)
	var q={"ok":true,"key":key,"skill":ID,"species":TYPE,"thorn_rank":n,"uid":proof.uid,"fee":fee,"wallet":int(gold),"individual":proof,"policy":policy.duplicate(),"lesson":lesson.duplicate(),"progress":progress.duplicate(),"message":detail+" "+need+" 本机进修，不赋原飞升阶、星级或动作。"}
	if prev:q.rank=n
	return q
func commit(p:Dictionary,now:Dictionary,writer:Callable)->Dictionary:
	var candidate=p.duplicate(true);candidate.gold=int(now.wallet)-int(now.fee)
	candidate.pets[now.key][KEY]={"schema":V,"id":ID,"type":TYPE,"uid":now.uid,"body":BODY,"rank":now.thorn_rank}
	var result=writer.call(candidate.duplicate(true))
	if not result is Dictionary or result.get("ok")!=true:return fail("未能保存，没扣银也没学技。")
	p.clear();p.merge(candidate,true)
	return {"ok":true,"persisted":true,"message":"该魔灯荆棘护甲%d阶，实际正伤后按已核几率反弹。"%now.thorn_rank}
func apply_start(u:Dictionary,p:Dictionary,key:String,pet:Dictionary,ledger)->bool:
	if policy.is_empty() or u.has(KEY) or u.get("id") not in ["pet1","pet2"] or u.get("side")!="ally" or u.get("auto_template")!="hatched_catalog" or u.get("source_pet_id")!=key or u.get("source_type")!=TYPE or u.get("source_appearance")!=BODY:return false
	var rank_=rank_of(pet)
	if rank_==0:return false
	var proof=identity.individual(p,key,ledger)
	if proof.is_empty() or proof.uid!=u.get("birth_source_uid") or proof.acquisition.get("egg_item")!="10100700" or p.pets[key].get(KEY)!=pet[KEY]:return false
	u[KEY]={"id":ID,"rank":rank_,"uid":proof.uid,"type":TYPE,"body":BODY,"key":key,"chance":CHANCE[rank_-1],"pct":PCT[rank_-1],"policy":policy.duplicate()}
	return true
static func state(u:Dictionary)->Dictionary:
	var p=u.get(KEY,{})
	if not p is Dictionary or p.get("id")!=ID or p.get("type")!=TYPE or p.get("body")!=BODY or u.get("source_type")!=TYPE or u.get("source_appearance")!=BODY or u.get("auto_template")!="hatched_catalog" or u.get("side")!="ally" or u.get("id") not in ["pet1","pet2"] or not J.text_ok(p.get("uid")) or p.get("uid")!=u.get("birth_source_uid") or p.get("key")!=u.get("source_pet_id") or not Role._exact_int(p.get("rank"),1,9):return {}
	var n=int(p.rank)-1
	if p.get("chance")!=CHANCE[n] or p.get("pct")!=PCT[n] or not p.get("policy") is Dictionary or p.policy.size()!=6 or p.policy.get("schema")!=V:return {}
	var opt=p.policy
	if not opt.get("basis") in ["settled_hp_loss","post_mitigation_before_hp_cap"] or not opt.get("proc_scope") in ["application","each_settled_segment"] or not opt.get("rounding") in ["nearest","floor"] or not opt.get("mitigation") in ["raw","core_and_family"] or not opt.get("allow_lethal_received") is bool:return {}
	return p
static func label(u:Dictionary)->String:
	var p=state(u)
	return "荆棘%d"%int(p.rank) if not p.is_empty() and int(u.get("hp",0))>0 else ""
# Receive one actual direct landing batch. This only queues proof. It must
# not append damage while a caller is still tagging the original receipts.
static func queue(sim,u:Dictionary,v:Dictionary,skill:String,segments:Array,lethal:bool):
	if segments.is_empty() or skill in [ID,"900003"] or u.get("id")==v.get("id") or u.get("side")==v.get("side") or int(u.get("hp",0))<=0:return
	var p=state(v)
	if p.is_empty() or lethal and not p.policy.allow_lethal_received:return
	if not sim.units.has(u.id) or not sim.units.has(v.id) or not is_same(sim.units[u.id],u) or not is_same(sim.units[v.id],v):return
	var picks=[]
	if p.policy.proc_scope=="each_settled_segment":picks=segments.duplicate(true)
	else:
		var total={"actual":0,"precap":0}
		for r in segments:total.actual+=int(r.actual);total.precap+=int(r.precap)
		picks=[total]
	for record in picks:
		if int(record.actual)>0:sim.thorns_pending.append({"defender":v,"attacker":u,"thorn":p.duplicate(true),"incoming_skill":skill,"actual":int(record.actual),"precap":int(record.precap),"lethal_received":lethal})
# Resolve after the committed normal action's actual direct receipts. No
# _apply recursion, no new source hit/MP/GP, no old caller annotation.
static func flush(sim,e:Array):
	var pending:Array=sim.thorns_pending
	sim.thorns_pending=[]
	for rec in pending:
		var v:Dictionary=rec.defender;var u:Dictionary=rec.attacker;var p:Dictionary=rec.thorn
		if not sim.units.has(u.id) or not sim.units.has(v.id) or not is_same(sim.units[u.id],u) or not is_same(sim.units[v.id],v) or state(v)!=p or u.hp<=0 or (v.hp<=0 or rec.lethal_received) and not p.policy.allow_lethal_received:continue
		var opt=p.policy;var roll=sim.rng.randi_range(1,100)
		if roll>int(p.chance):continue
		var basis=int(rec.actual) if opt.basis=="settled_hp_loss" else int(rec.precap)
		var z=float(basis)*int(p.pct)/100.
		var wanted=roundi(z) if opt.rounding=="nearest" else floori(z)
		if wanted<=0:continue
		var final=sim.core_reduce_damage(u,wanted) if opt.mitigation=="core_and_family" else wanted
		var hp=int(u.hp);var amount=mini(hp,maxi(0,final))
		if amount<=0:continue
		var proof={"rank":p.rank,"source_id":v.id,"source_body":BODY,"source_type":TYPE,"source_pet_uid":p.uid,"source_pet_key":p.key,"target_body":str(u.get("source_appearance","")),"target_id":u.id,"incoming_skill":rec.incoming_skill,"phase":"thorns_reflected","hp_before":hp,"hp_after":hp-amount,"received_actual_hp_loss":rec.actual,"received_precap":rec.precap,"basis":basis,"chance_pct":p.chance,"rolled":roll,"reflect_pct":p.pct,"requested_damage":wanted,"lethal_received":rec.lethal_received,"policy":opt.duplicate()}
		u.hp-=amount
		sim._ev(e,"damage",v.id,u.id,ID,amount);e[-1].merge(proof,true)
		if u.hp==0:sim._defeat(e,v.id,u,ID,proof)
