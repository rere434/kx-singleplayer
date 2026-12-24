extends "res://game/martial_ranks.gd"
## Original school magic 300012. Its old status tooltip says Shura magic
## incoming damage, while original Explain and official guide independently
## describe actual ghost-family pet attacks. Do not generalize from appearance.
const ID="300012"
const STATE="school_support_status"
const ATTACKER="reviewed_ghost_attack_identity"
const Review=preload("res://game/school_family_review.gd")
const Aid=preload("res://game/school_assistance.gd")
const Branch=preload("res://game/trio_branch_lessons.gd")
const Table=preload("res://game/school_accuracy_ranks.gd")
const Util=preload("res://game/school_training.gd")
const Resist=preload("res://game/control_resistance_bridge.gd")
const PATH="res://rules/shura_ghost_curse.json"
const OVER="user://shura_ghost_curse.local.json"
const MP=[91,94,100,103,109,112,119,122,129,140,155,170]
const LV=[73,83,93,103,113,123,133,143,153,163,173,180]
const TARGETS=[2,2,2,3,3,4,4,5,5,5,5,5]
const BONUS=[10,12,15,17,20,25,25,30,35,36,38,40]
const GUIDE_TURNS=[2,2,2,2,2,2,3,3,3,3,3,4]
const RAW_TURNS=[2,2,2,3,3,4,4,5,5,5,5,5]
var frozen={}
var gap={}
var record={}
var status_path=""
var status_stamp=[]
static func settings()->Dictionary:
	var p=JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not p is Dictionary or p.get("schema")!="kx.shura-ghost-curse/1" or p.size()!=8:return {}
	if FileAccess.file_exists(OVER):
		var f=FileAccess.open(OVER,FileAccess.READ)
		if not f or f.get_length()>8192:return {}
		var q=JSON.parse_string(f.get_as_text())
		if not q is Dictionary:return {}
		for k in q:
			if k not in ["enabled","effect_mode","duration_mode","refresh","stacking","first_fee","pricing"]:return {}
			p[k]=q[k]
	if not p.get("enabled") is bool or not p.enabled or p.get("effect_mode") not in ["verified_ghost_only","strict"] or p.get("duration_mode") not in ["guide_text","client_table"] or not p.get("refresh") is bool or p.get("stacking") not in ["strongest","multiplicative"] or not Util.uint(p.get("first_fee"),1000000) or not p.get("pricing") is Array or p.pricing.size()!=2 or not p.pricing.all(func(v):return Util.uint(v,50000)):return {}
	return p
func unchanged(m)->bool:
	return not frozen.is_empty() and frozen==settings() and status_path==m.db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"]) and status_stamp==m.stamp(status_path)
func parse_curse(m)->Dictionary:
	frozen=settings();levels={};limit={};gap={};price={};record={}
	if m.sid!=3:return {}
	limit[ID]=0;gap[ID]="原资料、本机配置或魔血化骨前置未核。"
	if frozen.is_empty() or not m.rows.has("300067"):return {}
	if frozen.effect_mode=="strict":gap[ID]="原状态文字称修罗系法术、原说明及官网称野鬼系幻兽；严格模式不猜，暂停整个课程。";return {}
	var parser=Table.new();status_path=m.db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"]);status_stamp=m.stamp(status_path)
	var a=parser.table(m.files[2],[ID],false);var s=parser.table(status_path,[ID],true)
	var desc=m.sections(m.text(m.files[0]),[ID]).get(ID,{})
	var keys=[]
	for n in range(1,13):keys.append(ID+"%02d"%n)
	var tree=m.sections(m.text(m.files[1]),keys)
	var base=a.get(ID+"01",{});var bs=s.get(ID+"01",{})
	if base.is_empty() or bs.is_empty() or desc.get("Name")!="魔神咒":return {}
	var expect={"uTarget":"4","uArea":"0","strUsrOrPet":"U","nUsingType":"2","dwCostHp":"0","dwCostGp":"0","uBatTypeLimit":"1","uUseLimit":"0","uUseAmount":"0","uAtkAction":"611","uAtkDelay":"1000","bHasHit":"1","uHitCount":"1","uHitInterval":"500","uHitAction":"320","strAtkEffect":"conjure-xiuluo","strHitEffect":"magic512_1","strAtkSound":"NULL","strIntoneSound":"NULL","strHitSound":"NULL"}
	var status_expect={"strStatusName":"魔神咒","strStatusDesc":"范围增加受到修罗系法术攻击的伤害","strStatusEffect":"magic512_2","strEventEffect":"NULL","eIsGoodStatus":"0","dwCard":"10044","dwScreen":"0","strNameEffect":"NULL","strAddEffect":"NULL"}
	if not expect.keys().all(func(k):return base.raw.get(k)==expect[k]) or not status_expect.keys().all(func(k):return bs.raw.get(k)==status_expect[k]):return {}
	record=Review.read(m,"ghost")
	price[ID]=frozen.pricing.duplicate();levels[ID]={}
	for n in range(1,13):
		var i=n-1;var key=ID+"%02d"%n
		gap[ID]="第%d阶原表、前置或状态说明未唯一匹配。"%n
		var raw=a.get(key,{});var stat=s.get(key,{});var node=tree.get(key,{})
		if raw.is_empty() or stat.is_empty() or raw.route.is_empty():break
		var want={"Level":str(LV[i]),"ClanType":"3","Page":"2","NeedGod":"0","ClanProffer":"0","Precondition0":"30006701","Precondition1":ID+"%02d"%i if n>1 else "0","Precondition2":"0","Precondition3":"0","Precondition4":"0","Precondition5":"0","Crystal1":"0","Crystal2":"0","Crystal3":"0","EMoneyLearn":"0","GetType":"0"}
		if not want.keys().all(func(k):return node.get(k)==want[k]) or str(node.get("Pos"))!="04":break
		var words="消耗%d点法力，对%d个目标施放魔神之咒，使其受到野鬼系幻兽或婴儿攻击时伤害增加%d%%，持续%d回合。"%[MP[i],TARGETS[i],BONUS[i],GUIDE_TURNS[i]]
		if desc.get("Explain"+str(n))!=words:break
		var fees=[];var ok=true
		for k in ["Money","EMoney","NeedExp"]:
			if not str(node.get(k,"")).is_valid_int() or int(node[k])<0:ok=false;break
			fees.append(int(node[k]))
		var stage=mini(5,ceili(n/2.));var suffix="" if stage==1 else "_"+str(stage)
		for k in base.raw:
			var value=base.raw[k]
			if k=="uLevel":value=str(n)
			elif k=="dwCostMp":value=str(MP[i])
			elif k=="strAtkEffect":value+=suffix
			if raw.raw.get(k)!=value:ok=false
		for k in bs.raw:
			var value=key if k=="dwSkillID" else str(RAW_TURNS[i]) if k=="dwTurnAmount" else bs.raw[k]
			if stat.raw.get(k)!=value:ok=false
		if not ok:break
		var turns=GUIDE_TURNS[i] if frozen.duration_mode=="guide_text" else RAW_TURNS[i]
		var r={"id":ID,"name":"魔神咒","rank":n,"presentation_rank":n,"level":LV[i],"cost":MP[i],"page":2,"pos":4,"prerequisite":"300067","target_kind":"enemy","targets":TARGETS[i],"hits":1,"percent":BONUS[i],"turns":turns,"source_turns":RAW_TURNS[i],"guide_turns":GUIDE_TURNS[i],"scope":"reviewed_owned_ghost_direct","refresh":frozen.refresh,"stacking":frozen.stacking,"branch_fee":int(frozen.first_fee),"source_costs":fees,"route_proof":raw.route,"source_fx":[raw.raw.strAtkEffect,raw.raw.strHitEffect],"source_audio":[],"status_group":"magic512_2","tick_group":"NULL","description":"至多%d名存活敌人，受到已核原族类本人出征野鬼幻兽的直接攻击时增加%d%%伤害，持续%d个目标行动（原说明%d / 原状态%d）；未核族类、普通人物及未知婴儿不触发。与其他易伤合并按单机配置。"%[TARGETS[i],BONUS[i],turns,GUIDE_TURNS[i],RAW_TURNS[i]]}
		levels[ID][n]=r;limit[ID]=n
	if limit[ID]==12:gap[ID]=""
	return levels[ID].get(1,{})
func current(m,n:int)->Dictionary:
	if not unchanged(m):return {}
	var row=levels.get(ID,{}).get(n,{})
	if row.is_empty():return {}
	var r=row.duplicate(true);r.reviewed=Review.current(m,record);return r
static func mark_source(u:Dictionary,active:Dictionary,row:Dictionary):
	if row.is_empty() or active.get("deployed")!=true or u.get("side")!="ally" or active.get("id")!=u.get("source_pet_id") or active.get("id","")=="" or active.get("type_id")!=u.get("source_type") or active.get("avatar")!=u.get("source_appearance") or u.get("auto_template")=="unknown_pet" or not Review.matching(u,row.get("reviewed",{})):return
	var uid=Aid.record_uid(active)
	if uid=="" or uid!=str(u.get("assist_uid","")):return
	u[ATTACKER]={"uid":uid,"key":active.id,"type":active.type_id,"appearance":active.avatar}
static func actual_ghost(u:Dictionary)->Dictionary:
	var q=u.get(ATTACKER,{})
	return q if q is Dictionary and not q.is_empty() and str(q.get("uid",""))!="" and str(q.get("uid"))==str(u.get("assist_uid","")) and q.get("type")==u.get("source_type") and q.get("appearance")==u.get("source_appearance") and q.get("key")==u.get("source_pet_id") and u.get("side")=="ally" and u.get("hp",0)>0 else {}
static func state(u:Dictionary)->Dictionary:
	var states=u.get(STATE,{})
	var q=states.get(ID,{}) if states is Dictionary else {}
	return q if q is Dictionary and int(q.get("turns",0))>0 and q.get("scope")=="reviewed_owned_ghost_direct" and Branch.proof_for_receiver(q,u) else {}
static func clear(u:Dictionary):
	var q=u.get(STATE,{})
	if q is Dictionary:
		q.erase(ID)
		if q.is_empty():u.erase(STATE)
static func cast(sim,e:Array,u:Dictionary,target:String,legal:Array,row:Dictionary):
	var targets=[target];var n=int(row.rank)
	for id in legal:
		if id!=target and targets.size()<int(row.targets):targets.append(id)
	e[-1].merge(Branch.control_actor_proof(u,n),true)
	e[-1].merge({"ghost_curse_targets":targets.duplicate(),"target_count":targets.size(),"target_body":str(sim.units[target].source_appearance)},true)
	for id in targets:
		var v=sim.units[id];var prev=state(v);var change=prev.is_empty() or row.refresh
		if change and Resist.school_negative(sim,e,u,v,ID):
			e[-1].merge(Branch.control_actor_proof(u,n),true)
			e[-1].merge({"target_body":str(v.source_appearance),"attempt_rank":n},true)
			continue
		if change:
			var r=Branch.control_state_proof(u,v,ID,row)
			r.merge({"turns":int(row.turns),"percent":int(row.percent),"scope":row.scope,"stacking":row.stacking,"source_turns":int(row.source_turns),"guide_turns":int(row.guide_turns)},true)
			if not v.has(STATE):v[STATE]={}
			v[STATE][ID]=r
		var applied=state(v)
		sim._ev(e,"debuff",u.id,id,ID,int(applied.turns))
		e[-1].merge(applied,true)
		e[-1].merge({"stat":"ghost_incoming_damage","refreshed":change,"attempt_rank":n,"source_status_group":applied.get("status_group","NULL"),"source_event_group":applied.get("tick_group","NULL")},true)
static func incoming_proof(sim,u:Dictionary,v:Dictionary)->Dictionary:
	var ghost=actual_ghost(u);var r=state(v)
	if ghost.is_empty() or r.is_empty() or v.get("side")!="enemy" or not is_same(sim.units.get(u.id,{}),u) or not is_same(sim.units.get(v.id,{}),v):return {}
	return {"ghost_curse_rank":int(r.rank),"ghost_curse_pct":int(r.percent),"ghost_curse_source_id":str(r.source_id),"ghost_attacker_type":str(ghost.type),"ghost_attacker_uid":str(ghost.uid),"ghost_attacker_key":str(ghost.key),"ghost_attacker_body":str(ghost.appearance),"ghost_stacking":r.stacking}
