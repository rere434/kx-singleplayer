extends "res://game/martial_ranks.gd"
## Original white tiger max-HP wound. Rainbow is separately version-conflicted:
## current original text + official guide agree on 3 direct targets, stale
## SkillStatus instead describes 5 rows + burn; default strict leaves it locked.
const GP=preload("res://game/god_power.gd")
const Credit=preload("res://game/equipment_seal_credit.gd")
const Table=preload("res://game/school_accuracy_ranks.gd")
const Util=preload("res://game/school_training.gd")
const Support=preload("res://game/school_support.gd")
const Resist=preload("res://game/control_resistance_bridge.gd")
const BASE="res://rules/immortal_damage.json"
const OVER="user://immortal_damage.local.json"
const TIGER="400041"
const RAINBOW="500056"
const IDS=[TIGER,RAINBOW]
const FACT={
	TIGER:{"name":"白虎星煞","sid":4,"pos":22,"need":3,"rank":13,"mp":121,"targets":1,"beats":1,"pct":[150,151,152,153,154,155,156,158,160,160,160,160],"dot":[5,6,7,8,9,10,11,13,15,16,17,18],"words":"消耗121点法力和300点神力，聚合星辰煞力攻敌，使单个敌人内伤，造成%d%%伤害，同时给敌人造成血上限%d%%的伤害，持续3回合。"},
	RAINBOW:{"name":"长虹贯日","sid":5,"pos":20,"need":6,"rank":16,"mp":68,"targets":3,"beats":3,"pct":[61,62,63,65,67,69,71,73,75,76,77,78],"words":"六合箭强化版，消耗68点法力，300点神力,随机攻击三个单位，每个单位造成百分之%d的伤害。"}
}
const EM=[29,58,116,203,319,465,639,871,871,871,871,0]
const XP=[483,967,1935,3386,5322,7741,10645,14515,14515,14515,14515,0]
const EM_R=[44,87,174,305,479,697,958,1306,1306,1306,1306,0]
const XP_R=[725,1451,2902,5080,7983,11612,15967,21773,21773,21773,21773,0]
var gap={}
var frozen={}
var status_path=""
var status_stamp=[]
static func settings()->Dictionary:
	var c=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not c is Dictionary or c.size()!=7 or c.get("schema")!="kx.immortal-damage/1":return {}
	var d=DirAccess.open("user://")
	if d==null or d.is_link(OVER.get_file()) or d.dir_exists(OVER.get_file()):return {}
	if FileAccess.file_exists(OVER):
		var h=FileAccess.open(OVER,FileAccess.READ)
		if not h or h.get_length()>4096:return {}
		var q=JSON.parse_string(h.get_as_text())
		if not q is Dictionary:return {}
		for k in q:
			if k=="schema" or not c.has(k):return {}
			c[k]=q[k]
	if not c.get("enabled") is bool or not c.enabled or c.get("gate_mode") not in ["original_grade","first_ascension_local"] or c.get("rainbow_mode") not in ["strict","official_direct"] or c.get("wound_basis") not in ["live_max","cast_max"] or not c.get("wound_refresh") is bool or c.get("rounding") not in ["nearest","floor","ceil"]:return {}
	var cfg=GP.settings()
	if cfg.is_empty() or not cfg.enabled:return {}
	cfg.merge(c,true);return cfg
func unchanged(m)->bool:
	return not frozen.is_empty() and frozen==settings() and status_path!="" and status_path==m.db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"]) and status_stamp==m.stamp(status_path)
func parse_all(m)->Array:
	levels={};limit={};gap={};price={};frozen=settings()
	var id=TIGER if m.sid==4 else RAINBOW if m.sid==5 else ""
	if id=="":return []
	levels[id]={};limit[id]=0;gap[id]="原仙术行、状态或本机规则缺失。"
	if frozen.is_empty():return []
	price[id]=frozen.upgrade.duplicate();var q=FACT[id]
	status_path=m.db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"]);status_stamp=m.stamp(status_path)
	var raw=Table.new().table(m.files[2],[id],false,{id:[92]});var status=Table.new().table(status_path,[id],true)
	if raw.size()!=13 or status.size()!=(12 if id==TIGER else 9):return []
	var extra=raw.get(id+"92",{});var base=raw.get(id+"01",{})
	if base.is_empty() or extra.is_empty() or extra.raw.get("dwCostGp")!="0":return []
	var facts={"uSort":"1002","uSchoolMagic":"0","uTarget":"1" if id==TIGER else "4","uArea":"0","uBatTypeLimit":"1","strUsrOrPet":"U","nUsingType":"1","dwCostMp":str(q.mp),"dwCostHp":"0","dwCostGp":"300","bHasIntone":"0" if id==TIGER else "1","uIntoneAction":"0" if id==TIGER else "901","uIntoneDelay":"0","bHasAtk":"1","uAtkAction":"607" if id==TIGER else "751","uAtkDelay":"1000" if id==TIGER else "0","bHasFly":"0","uFlyIndex":"0","bHasHit":"1","uHitAction":"320","uHitCount":str(q.beats),"uHitInterval":"0" if id==TIGER else "150","uHitScreen":"2" if id==TIGER else "0","bHasBack":"0" if id==TIGER else "1","uBackAction":"0","uNextDelay":"1000","strAtkEffect":"NULL" if id==TIGER else "magic_406","strHitEffect":"NULL" if id==TIGER else "beat_shot","strAtkSound":"NULL" if id==TIGER else ("Sound"+String.chr(92)+"Skill-wjcx.wav")}
	if not facts.keys().all(func(k):return base.raw.get(k)==facts[k]):return []
	if id==TIGER and (not base.route.groups.is_empty() or not base.route.sounds.is_empty()):return []
	if id==RAINBOW and (base.route.groups.size()!=2 or base.route.sounds.size()!=1 or base.raw.get("strNameEffect")!="Magic_wy5_word"):return []
	var keys=[]
	for n in range(1,13):keys.append(id+"%02d"%n)
	var trees=m.sections(m.text(m.files[1]),keys);var detail=m.sections(m.text(m.files[0]),[id]).get(id,{})
	if detail.get("Name")!=q.name:return []
	# Never interpret the contradicted historical status as part of modern direct
	# arrows. Verify the actual conflict itself precisely before optional admission.
	for n in range(1,13 if id==TIGER else 10):
		var key=id+"%02d"%n;var s=status.get(key,{}).get("raw",{})
		var desc="同时给敌人造成血上限的伤害" if id==TIGER else "主动：攻击一排5个单位，中间%d%%伤害，其他4个单位20%%伤害，同时给每个目标附加一个每回合最高%d伤害的燃烧状态3回合"%[90+5*n,350+50*n]
		var fields={"dwSkillID":key,"strNameEffect":"NULL","strAddEffect":"NULL","strStatusEffect":"NULL","strEventEffect":"NULL","dwScreen":"0","dwCard":"0","eIsGoodStatus":"0","bShow":"1","dwTurnAmount":"3","strStatusName":q.name,"strStatusDesc":desc}
		if s.size()!=fields.size() or not fields.keys().all(func(k):return s.get(k)==fields[k]):gap[id]="原状态证据与审核版本不符";return []
	var rows=[];var checked=0
	var strict=id==RAINBOW and frozen.rainbow_mode=="strict"
	for n in range(1,13):
		var i=n-1;var key=keys[i];var rec=raw.get(key,{});var nd=trees.get(key,{})
		var desc=q.words%[q.pct[i],q.dot[i]] if id==TIGER else q.words%q.pct[i]
		if rec.is_empty() or detail.get("Explain"+str(n))!=desc:gap[id]="第%d阶原说明或配方不符"%n;break
		var em=(EM if id==TIGER else EM_R)[i];var xp=(XP if id==TIGER else XP_R)[i]
		var want={"Level":"130","ClanType":str(q.sid),"NeedGod":str(q.need),"ClanProffer":"180" if n==1 else "0","Page":"1","Pos":str(q.pos),"Money":"500" if n==1 else "0","EMoney":str(em),"NeedExp":str(xp)}
		for j in 6:want["Precondition"+str(j)]=keys[i-1] if n>1 and j==0 else "0"
		for k in ["Crystal1","Crystal2","Crystal3","EMoneyLearn","GetType"]:want[k]="0"
		if not want.keys().all(func(k):return nd.get(k)==want[k]):gap[id]="第%d阶原树字段不符"%n;break
		var stage=mini(5,ceili(n/2.));var name="magic_406"+("" if stage==1 else "_"+str(stage))
		if not base.raw.keys().all(func(k):return rec.raw.get(k)==(str(n) if k=="uLevel" else name if id==RAINBOW and k=="strAtkEffect" else base.raw[k])):gap[id]="第%d阶原法术参数不符"%n;break
		var gate=11 if frozen.gate_mode=="first_ascension_local" else q.rank
		var mode="actual_5670" if id==TIGER else ("strict" if strict else "official_direct")
		var row={"id":id,"name":q.name,"rank":n,"level":130,"prerequisite":"","page":1,"pos":q.pos,"target_kind":"enemy" if id==TIGER else "self","targets":q.targets,"hits":1,"cost":q.mp,"gp_cost":300,"percent":q.pct[i],"learned_immortal":true,"source_needgod":q.need,"source_original_god_rank":q.rank,"required_god_rank":gate,"gate_mode":frozen.gate_mode,"source_contribution":180 if n==1 else 0,"source_costs":[500 if n==1 else 0,em,xp],"branch_fee":int(frozen.first_fee),"route_proof":rec.route,"presentation_rank":n,"source_visual_beats":q.beats,"source_mode":mode,"description":desc+" 原地仙%d阶（内部%d）。%s"%[q.need,q.rank,"本机明确初飞提前，仍需真实贡献和神力。" if gate==11 else "原仙阶门槛。"]}
		if id==TIGER:
			row.merge({"turns":3,"max_hp_pct":q.dot[i],"wound_basis":frozen.wound_basis,"refresh":frozen.wound_refresh,"rounding":frozen.rounding,"status_group":"NULL","tick_group":"NULL"},true)
			row.description+=" 原百分比三次目标行动；最大生命计算时点/受抗/取整为本机解释，绝不借原虎煞持续特效。"
		else:
			row.description+=" 官网与原说明同为随机三个，原独立状态I–IX却另一套五位燃烧、X–XII无。严格默认锁；official_direct独立选用三个存活敌不放回，选择本人发动，不足三不补伤、不继承燃烧。"
		checked+=1
		if strict:continue
		if n==1:rows.append(row)
		else:levels[id][n]=row
		limit[id]=n
	if strict and checked==12:
		gap[id]="官网及原技能说明随机三个直接攻击，但原SkillStatus I–IX写不同的五位/燃烧，X–XII缺行：strict不开放；可明确选择official_direct验证版本。"
	elif limit[id]==12:gap[id]=""
	return rows
static func eligible(p:Dictionary,source:String,row:Dictionary)->Dictionary:
	var cfg=settings();var au=GP.authority(p,source)
	if cfg.is_empty() or row.is_empty() or au.is_empty() or row.get("gate_mode")!=cfg.gate_mode or int(au.rank)<int(row.required_god_rank):return {}
	if row.id==RAINBOW and (cfg.rainbow_mode!="official_direct" or row.get("source_mode")!="official_direct"):return {}
	return au
func learning_gate(p:Dictionary,source:String,row:Dictionary)->Dictionary:
	var a=eligible(p,source,row)
	if frozen!=settings() or a.is_empty():return {"ok":false,"message":"须实际飞升且达原地仙%d阶（当前本机门槛%d）；不提前赠予。"%[int(row.get("source_needgod",0)),int(row.get("required_god_rank",0))]}
	var n=int(row.source_contribution)
	if n==0:return {"ok":true,"authority":a}
	var cfg=Credit.config();var ledger=Credit.ledger(p)
	if cfg.is_empty() or not cfg.enabled or ledger.is_empty() or Credit.balance(ledger)<n:return {"ok":false,"message":"需实际师门贡献180，不赠。"}
	return {"ok":true,"authority":a,"ledger":ledger,"credit_cfg":cfg,"n":n}
static func random_targets(sim,u:Dictionary)->Array:
	var pool=sim.units.keys().filter(func(k):return sim.units[k].side!=u.side and int(sim.units[k].hp)>0)
	var out=[]
	while not pool.is_empty() and out.size()<3:
		var ix=sim.rng.randi_range(0,pool.size()-1)
		out.append(pool[ix]);pool.remove_at(ix)
	return out
static func proof(u:Dictionary,v:Dictionary,sk:Dictionary,index:int=1)->Dictionary:
	var a=Support.actor_proof(u,int(sk.rank))
	a.merge({"learned_immortal":true,"active_skill":sk.id,"target_body":str(v.source_appearance),"target_id":str(v.id),"target_seat":str(v.id),"target_pet_key":str(v.get("source_pet_id","")),"target_pet_uid":str(v.get("assist_uid","")),"source_mode":sk.source_mode,"percent":int(sk.percent),"source_visual_beats":int(sk.source_visual_beats),"target_index":index},true)
	return a
static func cast(sim,e:Array,u:Dictionary,v:Dictionary,sk:Dictionary)->void:
	var id:String=sk.id;var picks=[v.id] if id==TIGER else random_targets(sim,u)
	e[-1].merge(proof(u,v,sk),true)
	e[-1].merge({"target_count":picks.size(),"mp_cost":int(sk.cost),"mp_before":int(u.mp)+int(sk.cost),"mp_after":int(u.mp),"source_route":sk.route_proof.duplicate(true)},true)
	if id==TIGER:
		e[-1].immortal_direct_targets=picks.duplicate()
		e[-1].max_hp_pct=int(sk.max_hp_pct);e[-1].source_status_group="NULL";e[-1].source_event_group="NULL"
	else:e[-1].random_enemy_targets=picks.duplicate()
	for i in picks.size():
		var target=sim.units[picks[i]]
		if target.hp<=0:continue # collateral/native diversion may have killed a later selected target
		var a=proof(u,target,sk,i+1);var first=e.size()
		var raw=sim._damage(u,target,1.)
		sim._apply(e,u,target,id,maxi(1,roundi(float(raw)*float(sk.percent)*.01)))
		var loss=0;var dead=false
		for j in range(first,e.size()):
			var z=e[j]
			if z.get("actor")!=u.id or z.get("target")!=target.id:continue
			if z.get("kind")=="evade" and z.get("incoming_skill")==id:z.merge(a,true);z.phase="initial";continue
			if z.get("skill")!=id or z.get("kind") not in ["damage","defeat"]:continue
			z.merge(a,true);z.phase="initial"
			if z.kind=="damage":loss+=int(z.amount)
			elif z.kind=="defeat":dead=true
		if id!=TIGER:continue
		if dead or target.hp<=0:clear(target);continue
		if loss<=0:continue
		var old=state(target);var refresh=old.is_empty() or sk.refresh
		if refresh and Resist.school_negative(sim,e,u,target,id):
			e[-1].merge(a,true);e[-1].attempt_rank=int(sk.rank);continue
		if refresh:
			if not target.has(Support.SKEY):target[Support.SKEY]={}
			var st=a.duplicate(true)
			st.merge({"skill":id,"turns":3,"scope":"immortal_max_hp_wound","max_hp_pct":int(sk.max_hp_pct),"max_hp_at_cast":int(target.max_hp),"basis":str(sk.wound_basis),"rounding":str(sk.rounding),"status_group":"NULL","tick_group":"NULL","initial_loss":loss},true)
			target[Support.SKEY][id]=st
		var s=state(target)
		if s.is_empty():continue
		sim._ev(e,"debuff",u.id,target.id,id,int(s.turns));e[-1].merge(s.duplicate(true),true)
		e[-1].merge({"stat":"immortal_max_hp_wound","attempt_rank":int(sk.rank),"refreshed":refresh,"source_status_group":"NULL","source_event_group":"NULL","damage_per_turn":wound_raw(target,s)},true)
static func state(v:Dictionary)->Dictionary:
	var r=Support.state(v,TIGER)
	if r.is_empty() or r.get("scope")!="immortal_max_hp_wound" or r.get("skill")!=TIGER or r.get("active_skill")!=TIGER or r.get("source_id")!="hero1" or str(r.get("source_body","")).is_empty() or r.get("source_body")!=r.get("source_appearance") or r.get("learned_immortal")!=true or r.get("source_mode")!="actual_5670" or r.get("target_index")!=1 or r.get("source_visual_beats")!=1 or not Util.uint(r.get("initial_loss"),1000000000) or int(r.initial_loss)<1 or not Util.uint(r.get("rank"),12) or int(r.rank)<1 or r.get("percent")!=FACT[TIGER].pct[int(r.rank)-1] or not Util.uint(r.get("turns"),3) or r.turns<1 or r.get("max_hp_pct")!=FACT[TIGER].dot[int(r.rank)-1] or r.get("target_body")!=v.get("source_appearance") or r.get("target_seat")!=v.get("id") or r.get("target_pet_key")!=str(v.get("source_pet_id","")) or r.get("target_pet_uid")!=str(v.get("assist_uid","")) or r.get("basis") not in ["live_max","cast_max"] or not Util.uint(r.get("max_hp_at_cast"),1000000000) or r.max_hp_at_cast<1 or r.get("rounding") not in ["nearest","floor","ceil"] or r.get("status_group")!="NULL" or r.get("tick_group")!="NULL":return {}
	return r
static func clear(v:Dictionary)->void:
	var q=v.get(Support.SKEY,{})
	if q is Dictionary and q.erase(TIGER) and q.is_empty():v.erase(Support.SKEY)
static func wound_raw(v:Dictionary,r:Dictionary)->int:
	var basis=int(v.max_hp) if r.basis=="live_max" else int(r.max_hp_at_cast)
	var value=float(basis)*int(r.max_hp_pct)*.01
	return floori(value) if r.rounding=="floor" else ceili(value) if r.rounding=="ceil" else roundi(value)
static func tick(sim,e:Array,v:Dictionary)->bool:
	if v.hp<=0:return false
	var s=state(v)
	if s.is_empty():clear(v);return false
	var r=s.duplicate(true);var requested=wound_raw(v,r)
	var loss=mini(int(v.hp),load("res://game/pet_batch_art_effects.gd").reduce(v,sim.core_reduce_damage(v,requested),"periodic"));v.hp-=loss
	sim._ev(e,"damage",str(r.source_id),str(v.id),TIGER,loss)
	e[-1].merge(r,true);e[-1].merge({"phase":"tick","source_status_group":"NULL","source_event_group":"NULL","raw_max_hp_damage":requested,"max_hp_basis":int(v.max_hp) if r.basis=="live_max" else int(r.max_hp_at_cast)},true)
	s.turns=int(s.turns)-1
	if v.hp<=0:
		var meta=r.duplicate(true);meta.merge({"phase":"tick","source_status_group":"NULL","source_event_group":"NULL"},true)
		sim._defeat(e,str(r.source_id),v,TIGER,meta)
		return true
	if s.turns<=0:clear(v)
	return false
