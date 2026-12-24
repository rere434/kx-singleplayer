extends RefCounted
## Shared original divine poison. Identity/education does not grant an original body,
## and this state has no original SkillStatus media row.
const ID="6101362"
const NAME="万毒攻心"
const KEY="local_pet_venom_v1"
const V="kx.pet-venom/1"
const POLICY="res://rules/pet_venom_art.json"
const OVER="user://pet_venom_art.local.json"
const SPEC={"101000":["鲶鱼卫","478","10101000"],"200300":["蛇女","117","10200300"]}
const MP=[900,1000,1100,1200,1300,1400,1500,1600,1700]
const PCT=[10,10,11,11,12,12,13,14,15]
const CAP=[2,3,4,5,6,7,8,9,10]
const STATE="pet_venom_dot_v1"
const Bridge=preload("res://game/control_resistance_bridge.gd")
const Role=preload("res://game/role_creation.gd")
const Native=preload("res://game/native_divine_art.gd")
const N=preload("res://fx/native_pet_presentation.gd")
const Prog=preload("res://game/pet_art_ranks.gd")
const J=preload("res://game/pet_journal.gd")
var identity=Native.new()
var species={}
var grades={}
var policy={}
var progress={}
static func fail(text:String)->Dictionary:return {"ok":false,"message":text}
static func policy_ok(c)->bool:
	return c is Dictionary and c.get("schema")==V and c.size()==8 and c.get("hp_basis") in ["current_maximum","cast_maximum"] and c.get("chance_scope") in ["per_target","shared"] and c.get("initial_tick") in ["next_personal_turn","immediate_then_next"] and c.get("refresh") in ["replace","keep_existing"] and c.get("mitigation") in ["core_and_family","raw"] and c.get("target_order") in ["seat_order","lowest_hp_ratio"] and c.get("rounding") in ["nearest","floor"]
static func settings()->Dictionary:
	var c=JSON.parse_string(FileAccess.get_file_as_string(POLICY))
	if not policy_ok(c):return {}
	if FileAccess.file_exists(OVER):
		var f=FileAccess.open(OVER,FileAccess.READ)
		if f==null or f.get_length()>16384:return {}
		var patch=JSON.parse_string(f.get_as_text())
		if not patch is Dictionary:return {}
		for k in patch:
			if k not in ["hp_basis","chance_scope","initial_tick","refresh","mitigation","target_order","rounding"]:return {}
		c.merge(patch,true)
	return c if policy_ok(c) else {}
func index(root:String,h,petbytes:PackedByteArray,ex:Dictionary,magic:PackedStringArray,status:PackedStringArray):
	identity=Native.new();identity.root_path=root;species={};grades={};policy=settings();progress=Prog.policy_data()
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
	if sh.count("dwSkillID")!=1:return
	for l in status:
		if l.get_slice("\t",sh.find("dwSkillID")).begins_with(ID):return
	var head=magic[0].strip_edges().split("\t",true)
	var fields={"uSort":"1002","uSchoolMagic":"0","uTarget":"4","uArea":"0","uBatTypeLimit":"1","strUsrOrPet":"E","nUsingType":"1","dwCostHp":"0","dwCostGp":"0","strNameEffect":"MagicName_6101362","strEffectInFighter":"NULL","bHasIntone":"0","uIntoneAction":"401","uIntoneDelay":"0","bHasAtk":"1","uAtkAction":"901","uAtkDelay":"1000","bHasHit":"1","uHitAction":"401","uHitCount":"1","uHitInterval":"500","bHasFly":"0","uFlyIndex":"0","bHasBack":"0","uBackAction":"0","uTimeDelayBeforeStart":"0","uNextDelay":"1000"}
	for k in N.E:
		fields[k]="qingm_airb" if k=="strAtkEffect" else "magic_300_2_5" if k=="strHitEffect" else "Magic_300093_role" if k=="strGScreenEffect" else "Magic_300043" if k=="strGroundEffect" else "NULL"
	for k in N.S:fields[k]="Sound\\Skill-xds.wav" if k=="strAtkSound" else "NULL"
	fields.merge({"strCameraTrack_0":"Camera22","strCameraTrack_1":"NULL","strCameraTrack_2":"Camera5","strCameraTrack_3":"EnterBattle"},true)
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
		var desc="消耗%d点法力，有50%%几率使敌方%d个目标中毒2回合，每回合造成其生命总值%d%%的伤害。"%[MP[i],CAP[i],PCT[i]]
		if ex.get("Explain"+g)!=desc:break
		var actions={};var groups=[]
		for k in N.A:actions[k]=m[k]
		for k in N.E:
			if m[k]!="NULL":groups.append({"field":k,"phase":N.E[k][0],"anchor":N.E[k][1],"name":str(m[k]).to_lower()})
		grades[rank_]={"id":ID,"rank":rank_,"level":rank_,"name":NAME,"description":desc,"cost":MP[i],"percent":PCT[i],"target_kind":"enemy","targets":CAP[i],"hits":1,"turns":2,"chance_pct":50,"kind":"owned_divine_venom","camera_source":{"0":"Camera22","1":"NULL","2":"Camera5","3":"EnterBattle"},"route_proof":{"actions":actions,"groups":groups,"sounds":{"attack":"sound/skill-xds.wav"}}}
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
	if proof.is_empty():return fail("须本人原鲶鱼卫或蛇女、确切原蛋及真实出生/领取/行历。")
	var pet:Dictionary=p.pets[key];var prev=rank_of(pet)
	if pet.has(KEY) and prev==0:return fail("个体旧研习记录不一致，未收银。")
	if pet.has(Native.KEY) or pet.has("local_magic_lamp_thorns_v1") or pet.has("local_pet_spring_heal_v1") or pet.has("offline_pet_art_lesson") or pet.has(Prog.KEY):return fail("该宠已有其他神技记录，不覆盖。")
	var n=prev+1
	if n>9:return fail("万毒攻心已至九阶：1700法力，10敌，各50%几率中毒2轮、每轮总生命15%。")
	if not grades.has(n):return fail("本机下一阶原表不完整或与宝典不符。")
	var fee=int(lesson.silver_fee);var wins=int(lesson.required_wins)
	if prev:
		if progress.is_empty() or not progress.enabled:return fail("本机进修未开启或配置无效。")
		fee=int(progress.second_fee)+(n-2)*int(progress.extra_fee);wins=(n-1)*int(progress.wins_per_step)
	var gold=p.get("gold")
	if not Role._exact_int(gold,0,100000000) or not Role._exact_int(p.get("wins"),0,100000000):return fail("银两或战绩无效。")
	var actual=int(proof.wins) if prev else int(p.wins)
	var tip="%d阶 · %d法力，最多%d敌，各50%%几率中毒2回合，每回合总生命%d%%。"%[n,MP[n-1],CAP[n-1],PCT[n-1]]
	var need="%s实战 %d/%d 胜，学费%d银；现有%d银。"%["本宠" if prev else "主人",actual,wins,fee,int(gold)]
	if actual<wins or int(gold)<fee:return fail(tip+" "+need)
	var q={"ok":true,"key":key,"skill":ID,"species":proof.type,"venom_rank":n,"uid":proof.uid,"fee":fee,"wallet":int(gold),"individual":proof,"policy":policy.duplicate(),"lesson":lesson.duplicate(),"progress":progress.duplicate(),"message":tip+" "+need+" 本机进修，不赋飞升阶、星级或法力上限。"}
	if prev:q.rank=n
	return q
func commit(p:Dictionary,now:Dictionary,writer:Callable)->Dictionary:
	var c=p.duplicate(true);c.gold=int(now.wallet)-int(now.fee)
	c.pets[now.key][KEY]={"schema":V,"id":ID,"type":now.species,"uid":now.uid,"body":now.individual.body,"rank":now.venom_rank}
	var result=writer.call(c.duplicate(true))
	if not result is Dictionary or result.get("ok")!=true:return fail("未能保存，没扣银也没学技。")
	p.clear();p.merge(c,true)
	return {"ok":true,"persisted":true,"message":"该宠万毒攻心已至%d阶，出征后使用实际法力施加原中毒。"%now.venom_rank}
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
	if not r.get("kind")=="owned_divine_venom" or not p is Dictionary or p.get("id")!=ID or u.get("side")!="ally" or u.get("id") not in ["pet1","pet2"] or u.get("auto_template")!="hatched_catalog" or p.get("type")!=u.get("source_type") or not SPEC.has(p.get("type")) or p.get("body")!=u.get("source_appearance") or "monster_"+SPEC[p.type][1]!=p.body or p.get("key")!=u.get("source_pet_id") or p.get("uid")!=u.get("birth_source_uid") or p.get("uid")!=r.get("source_pet_uid") or p.get("key")!=r.get("source_pet_key") or p.get("body")!=r.get("appearance") or p.get("type")!=r.get("species_id") or not Role._exact_int(p.get("rank"),1,9) or p.rank!=r.get("rank") or p.get("source_route")!=r.get("route_proof") or p.get("policy")!=r.get("policy"):return false
	var n=int(p.rank)-1;var opt=p.policy
	return r.get("cost")==MP[n] and r.get("percent")==PCT[n] and r.get("targets")==CAP[n] and r.get("turns")==2 and r.get("chance_pct")==50 and policy_ok(opt)
static func eligible(sim,u:Dictionary,r:Dictionary)->Array:
	if not stamp_ok(u,r) or u.get("hp",0)<=0:return []
	return sim.units.keys().filter(func(k):return sim.units[k].hp>0 and sim.units[k].side!=u.side)
static func seat_less(a,b)->bool:
	var x=str(a);var y=str(b)
	if x.begins_with("enemy") and y.begins_with("enemy") and x.trim_prefix("enemy").is_valid_int() and y.trim_prefix("enemy").is_valid_int():return int(x.trim_prefix("enemy"))<int(y.trim_prefix("enemy"))
	return x<y
static func chosen(sim,u:Dictionary,target:String,r:Dictionary)->Array:
	var all=eligible(sim,u,r)
	if not target in all:return []
	all.erase(target)
	if r.policy.target_order=="lowest_hp_ratio":
		all.sort_custom(func(a,b):
			var x=sim.units[a];var y=sim.units[b];var l=int(x.hp)*int(y.max_hp);var q=int(y.hp)*int(x.max_hp)
			return l<q if l!=q else seat_less(a,b))
	else:all.sort_custom(seat_less)
	return [target]+all.slice(0,mini(all.size(),int(r.targets)-1))
static func target_proof(v:Dictionary)->Dictionary:
	return {"target_id":str(v.id),"target_body":str(v.get("source_appearance","")),"target_type":str(v.get("source_type","")),"target_pet_uid":str(v.get("birth_source_uid","")),"target_pet_key":str(v.get("source_pet_id",""))}
static func state(v:Dictionary)->Dictionary:
	var s=v.get(STATE,{})
	if not s is Dictionary or s.get("skill")!=ID or s.get("source_status_group")!="NULL" or s.get("source_event_group")!="NULL" or not Role._exact_int(s.get("rank"),1,9) or not Role._exact_int(s.get("turns"),1,2) or int(v.get("hp",0))<=0:return {}
	var identity_=target_proof(v)
	if not identity_.keys().all(func(k):return s.get(k)==identity_[k]):return {}
	var n=int(s.rank)-1
	if s.get("art_scope")!="owned_divine_venom" or s.get("source_id") not in ["pet1","pet2"] or not Role._exact_int(s.get("proc_roll"),1,50) or not SPEC.has(s.get("source_type")) or "monster_"+SPEC[s.source_type][1]!=s.get("source_body") or not J.text_ok(s.get("source_pet_uid")) or not J.text_ok(s.get("source_pet_key")) or s.get("percent")!=PCT[n] or s.get("chance_pct")!=50 or not policy_ok(s.get("policy")) or not Role._exact_int(s.get("cast_maximum"),1,100000000):return {}
	return s
static func clear(v:Dictionary):v.erase(STATE)
static func label(v:Dictionary)->String:
	var s=state(v)
	return "万毒%d"%int(s.turns) if not s.is_empty() else ""
static func cast(sim,e:Array,u:Dictionary,target:String,sk:Dictionary)->void:
	var picks=chosen(sim,u,target,sk)
	if picks.is_empty():return
	var proof={"art_scope":"owned_divine_venom","rank":sk.rank,"source_id":u.id,"source_body":u.source_appearance,"source_type":u.source_type,"source_pet_uid":u.birth_source_uid,"source_pet_key":u.source_pet_id,"percent":sk.percent,"chance_pct":50,"policy":sk.policy.duplicate(true),"target_count":picks.size(),"poison_targets":picks,"source_visual_beats":1,"source_status_group":"NULL","source_event_group":"NULL"}
	e[-1].merge(proof,true);e[-1].merge({"mp_before":int(u.mp)+sk.cost,"mp_after":int(u.mp),"mp_cost":sk.cost,"target_body":sim.units[target].source_appearance,"source_camera":sk.camera_source.duplicate(true)},true)
	var shared=sim.rng.randi_range(1,100) if sk.policy.chance_scope=="shared" else 0
	for key in picks:
		var v:Dictionary=sim.units[key];var roll=shared if shared>0 else sim.rng.randi_range(1,100);var attempt=proof.duplicate(true)
		attempt.merge(target_proof(v),true);attempt.merge({"proc_roll":roll,"attempt_rank":sk.rank},true)
		if roll>50:
			sim._ev(e,"resist",u.id,key,ID,0);e[-1].merge(attempt,true);e[-1].reason="中毒概率未命中";e[-1].application_result="proc_failed";continue
		if Bridge.resists_poison(sim,e,u,v,ID):
			e[-1].merge(attempt,true);e[-1].application_result="poison_resisted";continue
		var prev=state(v);var updated=prev.is_empty() or sk.policy.refresh=="replace"
		if updated:
			var s=attempt.duplicate(true);s.skill=ID;s.turns=2;s.cast_maximum=int(v.max_hp)
			v[STATE]=s
		var current=state(v)
		sim._ev(e,"debuff",u.id,key,ID,int(current.turns))
		e[-1].merge(current,true);e[-1].merge({"attempt_rank":sk.rank,"attempt_source_id":u.id,"attempt_source_body":u.source_appearance,"attempt_source_pet_uid":u.birth_source_uid,"proc_roll":roll,"refreshed":updated,"application_result":"applied" if updated else "kept_existing","stat":"pet_divine_poison"},true)
		if updated and current.policy.initial_tick=="immediate_then_next":tick(sim,e,v,"immediate")
static func tick(sim,e:Array,v:Dictionary,phase:String="personal_turn")->bool:
	if not v.has(STATE):return false
	var r=state(v)
	if r.is_empty():
		clear(v);return false
	var base=int(v.max_hp) if r.policy.hp_basis=="current_maximum" else int(r.cast_maximum)
	var raw=float(base)*int(r.percent)/100.
	var requested=roundi(raw) if r.policy.rounding=="nearest" else floori(raw)
	var mitigated=sim.core_reduce_damage(v,requested) if r.policy.mitigation=="core_and_family" else requested
	mitigated=load("res://game/pet_batch_art_effects.gd").reduce(v,mitigated,"periodic")
	var before=int(v.hp);var loss=clampi(mitigated,0,before);v.hp-=loss
	var meta=r.duplicate(true);meta.merge({"phase":"venom_tick","tick_timing":phase,"hp_basis":base,"hp_before":before,"hp_after":int(v.hp),"requested_damage":requested,"remaining_after":int(r.turns)-1},true)
	sim._ev(e,"damage",str(r.source_id),v.id,ID,loss);e[-1].merge(meta,true)
	r.turns=int(r.turns)-1
	if v.hp==0:
		clear(v);sim._defeat(e,str(r.source_id),v,ID,meta);return true
	if r.turns<=0:clear(v)
	return false
