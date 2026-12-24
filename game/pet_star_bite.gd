extends RefCounted
## Ordinary (not divine or learned-book) Chief 撕咬 trait. Two *different*
## original skill roots each have uLevel1. Higher trait name ranks 3/4
## reference identical grade-II root; the other proposed slot is raw zero.
const StarMelee=preload("res://game/pet_star_melee.gd")
const Role=preload("res://game/role_creation.gd")
const Journal=preload("res://game/pet_journal.gd")
const N=preload("res://fx/native_pet_presentation.gd")
const I="6100178"
const II="6200178"
const IDS=[I,II]
const SID="401800"
const BODY="monster_480"
const KEY="local_star_rend_v1"
const DOT="pet_star_rend_dot_v1"
const V="kx.pet-star-rend/1"
const POLICY="res://rules/pet_star_bite.json"
const OVER="user://pet_star_bite.local.json"
const DATA={
	I:{"name":"1级撕裂","rank":1,"minstar":5,"guide_mp":700,"raw_mp":800,"damage":50,"bleed":5},
	II:{"name":"2级撕裂","rank":2,"minstar":10,"guide_mp":1000,"raw_mp":800,"damage":75,"bleed":10}}
const ROUTE={"actions":{"bHasIntone":"0","uIntoneAction":"0","uIntoneDelay":"0","bHasAtk":"1","uAtkAction":"901","uAtkDelay":"1800","bHasFly":"0","uFlyIndex":"0","bHasHit":"1","uHitAction":"0","uHitCount":"1","uHitInterval":"800","bHasBack":"0","uBackAction":"0","uTimeDelayBeforeStart":"0","uNextDelay":"1000"},"groups":[],"sounds":{}}
var policy={}
var source_rows={}
var admitted={}
var trait_nodes={}
static func policy_ok(p)->bool:
	return p is Dictionary and p.size()==8 and p.get("schema")==V and p.get("cost_mode") in ["official_guide","client_5670","strict"] and p.get("hp_basis") in ["current_maximum","cast_maximum"] and p.get("tick_timing") in ["next_personal_turn","immediate_then_next"] and p.get("refresh") in ["replace","keep_existing"] and p.get("mitigation") in ["core_and_family","raw"] and p.get("legacy_overlap") in ["latest_same_family","independent"] and p.get("rounding") in ["nearest","floor"]
static func settings()->Dictionary:
	var p=JSON.parse_string(FileAccess.get_file_as_string(POLICY))
	if not policy_ok(p):return {}
	if FileAccess.file_exists(OVER):
		var f=FileAccess.open(OVER,FileAccess.READ)
		if f==null or f.get_length()>8192:return {}
		var patch=JSON.parse_string(f.get_as_text())
		if not patch is Dictionary:return {}
		for k in patch:
			if k not in ["cost_mode","hp_basis","tick_timing","refresh","mitigation","legacy_overlap","rounding"]:return {}
		p.merge(patch,true)
	return p if policy_ok(p) else {}
static func root_for(stars:int)->String:
	return "" if stars<5 else I if stars<10 else II
static func trait_for(stars:int)->String:
	return "" if stars<5 else "2400" if stars<10 else "2401" if stars<20 else "2402" if stars<40 else "2403"
static func cost_for(root:String,mode:String)->int:
	return 0 if not DATA.has(root) or mode=="strict" else DATA[root].raw_mp if mode=="client_5670" else DATA[root].guide_mp if mode=="official_guide" else 0
func index(h,star_model):
	policy=settings();source_rows={};admitted={};trait_nodes={}
	if not star_model.nodes.has(SID):return
	var asks={"2400":true,"2401":true,"2402":true,"2403":true}
	var trs=h.sections(h.blob("ini/EudemonCharacterExplain.ini"),asks)
	var verified={}
	for i in 4:
		var t=str(2400+i);var q=trs.get(t,{})
		if q.get("Name")!="%d级撕咬"%(i+1) or q.get("SkillAmount")!=("1" if i<2 else "2") or q.get("Skill1")!=(I if i==0 else II)+"01" or i>=2 and q.get("Skill2")!="0":continue
		verified[t]=true
	var active=false;var slots={}
	for l in h.blob("ini/EudemonCharacter.ini").get_string_from_ascii().split("\n",false):
		var line=l.strip_edges()
		if line.begins_with("["):active=line=="[Character]";continue
		if not active:continue
		var a=line.replace("\t"," ").split(" ",false)
		if a.size()<2 or a[0]!=SID or not a[1].is_valid_int():continue
		var n=int(a[1])
		if not StarMelee.NODE_GATES.has(n):continue
		if slots.has(n):slots[n]=[];continue
		slots[n]=Array(a.slice(2,22)) if a.size()==26 else []
	for n in StarMelee.NODE_GATES:
		var t=trait_for(n);var raw=slots.get(n,[])
		if raw.is_empty() or raw.filter(func(s):return s in asks)!=([] if t=="" else [t]) or t!="" and not verified.has(t) or not star_model.nodes[SID].has(n):break
		trait_nodes[n]=t
	var text=h.sections(h.blob("ini/MagicExplain.ini"),{I:true,II:true})
	var m=h.blob("ini/sdb_tsv/MagicType.tsv").get_string_from_utf8().trim_prefix("\uFEFF").split("\n",false)
	if m.is_empty():return
	var head=m[0].strip_edges().split("\t",true)
	var wanted={"uSort":"1002","uSchoolMagic":"0","uTarget":"1","uArea":"0","uBatTypeLimit":"1","strUsrOrPet":"E","dwCostMp":"800","dwCostHp":"0","dwCostGp":"0","nUsingType":"1","strNameEffect":"NULL","strEffectInFighter":"NULL","uIntoneAtkType":"11","uHitScreen":"2","bDirEffectFlag":"1"}
	wanted.merge(ROUTE.actions)
	for k in N.E:wanted[k]="NULL"
	for k in N.S:wanted[k]="NULL"
	for n in 4:wanted["strCameraTrack_"+str(n)]="NULL"
	for k in wanted.keys()+["idType","uLevel"]:
		if head.count(k)!=1:return
	var seen={}
	for l in m:
		var id=l.get_slice("\t",head.find("idType"))
		if not DATA.has(id):continue
		if seen.has(id):source_rows.erase(id);continue
		seen[id]=true
		var a=l.strip_edges().split("\t",true);var d=DATA[id]
		var desc="攻击敌方单体目标，伤害只有原来的%d%%,有100%%几率附加流血状态,持续3回合，每回合造成生命上限%d%%的伤害"%[d.damage,d.bleed]
		if a.size()!=head.size() or a[head.find("uLevel")]!="1" or not wanted.keys().all(func(k):return a[head.find(k)]==wanted[k]) or text.get(id,{}).get("Name")!=d.name or text[id].get("Explain1")!=desc:continue
		source_rows[id]={"id":id,"rank":1,"level":1,"name":"撕咬%d级（%s）"%[d.rank,d.name],"description":desc,"kind":"owned_star_rend","source_mp":800,"guide_mp":d.guide_mp,"trait_tier":d.rank,"damage_pct":d.damage,"bleed_pct":d.bleed,"turns":3,"chance_pct":100,"target_kind":"enemy","targets":1,"hits":1,"route_proof":ROUTE.duplicate(true),"source_status_group":"NULL","source_event_group":"NULL"}
	var st=h.blob("ini/sdb_tsv/SkillStatus.tsv").get_string_from_utf8().trim_prefix("\uFEFF").split("\n",false)
	if st.is_empty():source_rows.clear();return
	var sh=st[0].strip_edges().split("\t",true)
	if sh.count("dwSkillID")!=1:source_rows.clear();return
	for l in st:
		var id=l.get_slice("\t",sh.find("dwSkillID")).left(-2)
		if DATA.has(id):source_rows.erase(id)
	if policy.is_empty() or policy.cost_mode=="strict":return
	for id in IDS:
		if not source_rows.has(id):break
		var r=source_rows[id].duplicate(true);r.cost=cost_for(id,policy.cost_mode);r.source_mode=policy.cost_mode
		r.description="原普通特性；%d法力（宝典%d、客户端800）；单体普通伤害%d%%，流血3个人回合、每轮最大生命%d%%。"%[r.cost,r.guide_mp,r.damage_pct,r.bleed_pct]
		admitted[id]=r
func row_for(u:Dictionary)->Dictionary:
	var star=StarMelee.state(u)
	if star.is_empty() or star.source_type!=SID:return {}
	var root=root_for(int(star.stars))
	if not admitted.has(root) or trait_nodes.get(star.gate)!=trait_for(int(star.stars)):return {}
	var r=admitted[root].duplicate(true);r.merge({"appearance":BODY,"source_type":SID,"source_uid":star.source_uid,"source_key":star.source_key,"stars":star.stars,"gate":star.gate,"trait":trait_nodes[star.gate],"policy":policy.duplicate(true)})
	u[KEY]=r.duplicate(true)
	return r
static func stamp_ok(u:Dictionary,r:Dictionary)->bool:
	var s=StarMelee.state(u)
	if s.is_empty() or s.source_type!=SID or s.source_body!=BODY or not u.get(KEY) is Dictionary or u[KEY]!=r or r.get("id")!=root_for(int(s.stars)) or not DATA.has(r.get("id")) or r.get("trait")!=trait_for(int(s.stars)) or r.get("source_uid")!=s.source_uid or r.get("source_key")!=s.source_key or r.get("appearance")!=BODY or r.get("source_type")!=SID or r.get("stars")!=s.stars or r.get("gate")!=s.gate or not policy_ok(r.get("policy")):return false
	var fact=DATA[r.id]
	return r.get("kind")=="owned_star_rend" and r.get("rank")==1 and r.get("trait_tier")==fact.rank and r.get("target_kind")=="enemy" and r.get("targets")==1 and r.get("hits")==1 and r.get("damage_pct")==fact.damage and r.get("bleed_pct")==fact.bleed and r.get("cost")==cost_for(r.id,r.policy.cost_mode) and r.cost>0 and r.get("source_mode")==r.policy.cost_mode and r.get("source_mp")==800 and r.get("guide_mp")==fact.guide_mp and r.get("turns")==3 and r.get("chance_pct")==100 and r.get("route_proof")==ROUTE and r.get("source_status_group")=="NULL" and r.get("source_event_group")=="NULL"
static func target_proof(v:Dictionary)->Dictionary:
	return {"target":v.id,"target_body":str(v.source_appearance),"target_type":str(v.source_type),"target_uid":str(v.get("birth_source_uid","")),"target_key":str(v.get("source_pet_id",""))}
static func state(v:Dictionary)->Dictionary:
	var r=v.get(DOT,{})
	if not r is Dictionary or not DATA.has(r.get("skill")) or not Role._exact_int(r.get("turns"),1,3) or not policy_ok(r.get("policy")) or r.get("root_rank")!=1 or r.get("trait_tier")!=DATA[r.skill].rank or r.get("bleed_pct")!=DATA[r.skill].bleed or r.get("source_body")!=BODY or r.get("source_type")!=SID or r.get("source_seat") not in ["pet1","pet2"] or not Journal.text_ok(r.get("source_uid")) or not Journal.text_ok(r.get("source_key")) or not Role._exact_int(r.get("source_stars"),5,150) or root_for(int(r.source_stars))!=r.skill or r.get("source_status_group")!="NULL" or r.get("source_event_group")!="NULL" or not Role._exact_int(r.get("cast_maximum"),1,1000000000) or int(v.get("hp",0))<=0:return {}
	var identity=target_proof(v)
	return r if identity.keys().all(func(k):return r.get(k)==identity[k]) else {}
static func clear(v:Dictionary):v.erase(DOT)
static func label(v:Dictionary)->String:
	var r=state(v)
	return "撕裂%d"%int(r.turns) if not r.is_empty() else ""
static func clear_if_legacy(v:Dictionary):
	var r=state(v)
	if not r.is_empty() and r.policy.legacy_overlap=="latest_same_family":clear(v)
static func cast(sim,e:Array,u:Dictionary,v:Dictionary,r:Dictionary):
	var base=int(sim._damage(u,v,1.));var requested=maxi(1,roundi(float(base)*float(r.damage_pct)/100.));var old=int(v.hp)
	var proof={"art_scope":"owned_star_rend","rank":1,"trait_tier":r.trait_tier,"source_id":u.id,"source_seat":u.id,"source_body":BODY,"source_type":SID,"source_uid":r.source_uid,"source_key":r.source_key,"source_stars":r.stars,"source_gate":r.gate,"source_trait":r.trait,"source_mode":r.source_mode,"damage_pct":r.damage_pct,"bleed_pct":r.bleed_pct,"chance_pct":100,"policy":r.policy.duplicate(true),"source_status_group":"NULL","source_event_group":"NULL","requested_damage":requested,"normal_hit_baseline":base,"source_visual_beats":1}
	proof.merge(target_proof(v),true)
	e[-1].merge(proof,true);e[-1].merge({"mp_before":int(u.mp)+r.cost,"mp_after":u.mp,"mp_cost":r.cost,"target_count":1},true)
	var start=e.size();var landed=sim._apply(e,u,v,r.id,requested)
	for hit in e.slice(start):
		if hit.get("actor")==u.id and hit.get("target")==v.id and (hit.get("skill")==r.id and hit.kind in ["damage","defeat"] or hit.kind=="evade" and hit.get("incoming_skill")==r.id):
			hit.merge(proof,true);hit.phase="rend_initial";hit.hp_before=old;hit.hp_after=old if hit.kind=="evade" else 0 if hit.kind=="defeat" else old-int(hit.amount)
	if not landed or v.hp<=0 or not e.slice(start).any(func(x):return x.kind=="damage" and x.get("actor")==u.id and x.get("target")==v.id and x.get("skill")==r.id and int(x.amount)>0) or e.slice(start).any(func(x):return x.kind=="revive" and x.target==v.id):return
	if preload("res://game/control_resistance_bridge.gd").school_negative(sim,e,u,v,r.id):
		e[-1].merge(proof,true);e[-1].application_result="resisted";return
	var previous=state(v);var updated=previous.is_empty() or r.policy.refresh=="replace"
	if updated:
		var effect=proof.duplicate(true);effect.merge({"skill":r.id,"root_rank":1,"turns":3,"cast_maximum":int(v.max_hp)},true)
		v[DOT]=effect
		if r.policy.legacy_overlap=="latest_same_family":
			v.bleed=0;v.bleed_power=0;v.erase("bleed_from")
	var current=state(v)
	sim._ev(e,"bleed_apply",u.id,v.id,r.id,int(current.turns))
	e[-1].merge(current,true);e[-1].skill=r.id;e[-1].active_skill=current.skill;e[-1].attempt_root=r.id;e[-1].refreshed=updated
	if updated and r.policy.tick_timing=="immediate_then_next":tick(sim,e,v,"immediate")
static func tick(sim,e:Array,v:Dictionary,timing:String="personal_turn")->bool:
	if not v.has(DOT):return false
	var r=state(v)
	if r.is_empty():clear(v);return false
	var base=int(v.max_hp) if r.policy.hp_basis=="current_maximum" else int(r.cast_maximum)
	var requested=roundi(float(base)*int(r.bleed_pct)/100.) if r.policy.rounding=="nearest" else floori(float(base)*int(r.bleed_pct)/100.)
	var pending=sim.core_reduce_damage(v,requested) if r.policy.mitigation=="core_and_family" else requested
	pending=load("res://game/pet_batch_art_effects.gd").reduce(v,pending,"periodic")
	var old=int(v.hp);var actual=clampi(pending,0,old);v.hp-=actual
	var meta=r.duplicate(true);meta.merge({"phase":"rend_tick","tick_timing":timing,"hp_basis":base,"hp_before":old,"hp_after":v.hp,"requested_damage":requested,"remaining_after":int(r.turns)-1},true)
	sim._ev(e,"damage",r.source_seat,v.id,r.skill,actual);e[-1].merge(meta,true)
	r.turns=int(r.turns)-1
	if v.hp<=0:
		clear(v);sim._defeat(e,r.source_seat,v,r.skill,meta);return true
	if r.turns<=0:clear(v)
	return false
