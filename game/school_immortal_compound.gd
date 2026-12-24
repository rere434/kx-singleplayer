extends "res://game/martial_ranks.gd"
## Source-pinned three Shura immortal dual-status spells. Original grade,
## MP/GP, contribution, target count, percentages and duration are exact.
## The local hit probability conversion, stat rounding and refresh are explicit.
const GP=preload("res://game/god_power.gd")
const Credit=preload("res://game/equipment_seal_credit.gd")
const Table=preload("res://game/school_accuracy_ranks.gd")
const Support=preload("res://game/school_support.gd")
const Accuracy=preload("res://game/school_accuracy.gd")
const Combat=preload("res://game/school_combat_dual_attributes.gd")
const Caps=preload("res://game/school_vital_layers.gd")
const Resist=preload("res://game/control_resistance_bridge.gd")
const BASE="res://rules/immortal_compound.json"
const OVER="user://immortal_compound.local.json"
const IDS=["300101","300102","300103"]
const FACT={
	"300101":{"name":"扰心迷魂咒","pos":31,"need":3,"rank":13,"mp":121,"target":[3,3,3,4,4,4,5,5,5,5,5,5],"pct":[20,25,30,30,35,35,40,45,50,55,60,65],"stats":["accuracy_pct","dodge_pct"],"scope":"accuracy_evasion_pct","desc":"施展移魂摄魄之秘法干扰敌人","words":"消耗121点法力和500点神力，施展移魂摄魄之秘法干扰敌人，使%d个目标的的命中和闪避降低%d%%，持续3回合。"},
	"300102":{"name":"化兵破甲咒","pos":11,"need":9,"rank":19,"mp":72,"target":[3,3,3,4,4,4,4,5,5,5,5,5],"pct":[10,11,12,12,14,16,18,18,20,22,24,25],"stats":["atk_pct","def_pct"],"scope":"attack_defense_pct","desc":"调动修罗神魔之力向敌人释放诅咒","words":"消耗72点法力和500点神力，调动修罗神魔之力向敌人释放诅咒，使%d个目标的的攻击和防御降低%d%%，持续3回合。"},
	"300103":{"name":"血煞化魔咒","pos":12,"need":3,"rank":13,"mp":140,"target":[3,3,3,3,3,3,5,5,5,5,5,5],"pct":[10,11,12,13,14,15,16,18,20,22,24,25],"stats":["max_hp_pct","max_mp_pct"],"scope":"both","desc":"以玄冥阴煞之力化蚀敌方","words":"消耗140点法力和500点神力，以玄冥阴煞之力化蚀敌方%d个目标，使其生命总值和法力总值降低%d%%，持续3回合。"}
}
const EM=[29,58,116,203,319,465,639,871,871,871,871,0]
const EXP=[483,967,1935,3386,5322,7741,10645,14515,14515,14515,14515,0]
const EM_LATE=[44,87,174,305,479,697,958,1306,1306,1306,1306,0]
const EXP_LATE=[725,1451,2902,5080,7983,11612,15967,21773,21773,21773,21773,0]
var gap={}
var frozen={}
var status_path=""
var status_stamp=[]
static func settings()->Dictionary:
	var p=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not p is Dictionary or p.size()!=7 or p.get("schema")!="kx.immortal-compound/1":return {}
	if FileAccess.file_exists(OVER):
		var h=FileAccess.open(OVER,FileAccess.READ)
		if not h or h.get_length()>4096:return {}
		var v=JSON.parse_string(h.get_as_text())
		if not v is Dictionary:return {}
		for k in v:
			if k=="schema" or not p.has(k):return {}
			p[k]=v[k]
	if not p.get("enabled") is bool or not p.enabled or p.get("gate_mode") not in ["original_grade","first_ascension_local"] or not p.get("refresh") is bool or not Accuracy.number(p.get("hit_scale"),0,5) or p.get("hit_scope") not in ["all_direct","physical"] or p.get("rounding") not in ["nearest","truncate"]:return {}
	var policy=GP.settings()
	if policy.is_empty() or not policy.enabled:return {}
	policy.merge({"gate_mode":p.gate_mode,"refresh":p.refresh,"hit_scale":float(p.hit_scale),"hit_scope":p.hit_scope,"rounding":p.rounding},true)
	return policy
func unchanged(m)->bool:
	return not frozen.is_empty() and settings()==frozen and m.db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"])==status_path and m.stamp(status_path)==status_stamp
func parse_all(m)->Array:
	levels={};limit={};gap={};price={};frozen=settings()
	if m.sid!=3 or frozen.is_empty():return []
	status_path=m.db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"]);status_stamp=m.stamp(status_path)
	var raw=Table.new().table(m.files[2],IDS,false);var status_rows=Table.new().table(status_path,IDS,true)
	var keys=[]
	for id in IDS:
		for n in range(1,13):keys.append(id+"%02d"%n)
	var tree=m.sections(m.text(m.files[1]),keys);var detail=m.sections(m.text(m.files[0]),IDS)
	var out=[]
	for id in IDS:
		var q=FACT[id];levels[id]={};limit[id]=0;gap[id]="原复合仙术阶、原状态或本机政策未核。";price[id]=frozen.upgrade.duplicate()
		var base=raw.get(id+"01",{});var status_base=status_rows.get(id+"01",{});var d=detail.get(id,{})
		if base.is_empty() or status_base.is_empty() or d.get("Name")!=q.name:
			gap[id]="原始表缺行或名称不符：Magic=%d Status=%d Explain=%s"%[base.size(),status_base.size(),str(d.get("Name",""))];continue
		var facts={"uSort":"1002","uSchoolMagic":"0","uTarget":"3","uArea":"0","uBatTypeLimit":"1","strUsrOrPet":"U","nUsingType":"2","dwCostMp":str(q.mp),"dwCostHp":"0","dwCostGp":"500","bHasIntone":"0","bHasAtk":"1","uAtkAction":"612","uAtkDelay":"1800","bHasFly":"0","bHasHit":"1","uHitAction":"320","uHitCount":"1","uHitInterval":"0","strAtkEffect":"conjure-xiuluo","strGScreenEffect":"magic_300007_screen","strHitEffect":"magic_300007","strAtkSound":("Sound"+String.chr(92)+"TSkill-magic.wav"),"strHitSound":"NULL","bHasBack":"0","uNextDelay":"1000"}
		var sf={"strStatusName":q.name,"strStatusDesc":q.desc,"strStatusEffect":"buff507","strEventEffect":"NULL","strNameEffect":"NULL","strAddEffect":"NULL","dwCard":"0","eIsGoodStatus":"0","dwTurnAmount":"3","bShow":"1"}
		var bad=facts.keys().filter(func(k):return base.raw.get(k)!=facts[k]);var sbad=sf.keys().filter(func(k):return status_base.raw.get(k)!=sf[k])
		if not bad.is_empty() or not sbad.is_empty():
			gap[id]="原始配方/状态字段不符：%s / %s"%[str(bad.map(func(k):return [k,base.raw.get(k),facts[k]])),str(sbad)];continue
		for n in range(1,13):
			var i=n-1;var key=id+"%02d"%n;var rec=raw.get(key,{});var stat=status_rows.get(key,{});var nd=tree.get(key,{})
			var desc=q.words%[q.target[i],q.pct[i]]
			if rec.is_empty() or stat.is_empty() or d.get("Explain"+str(n))!=desc:
				gap[id]="第%d阶原行或说明不符"%n;break
			var em=(EM_LATE if id=="300102" else EM)[i];var xp=(EXP_LATE if id=="300102" else EXP)[i]
			var want={"Level":"130","ClanType":"3","NeedGod":str(q.need),"ClanProffer":"180" if n==1 else "0","Page":"2","Pos":str(q.pos),"Money":"500" if n==1 else "0","EMoney":str(em),"NeedExp":str(xp)}
			for j in 6:want["Precondition"+str(j)]=id+"%02d"%i if n>1 and j==0 else "0"
			for k in ["Crystal1","Crystal2","Crystal3","EMoneyLearn","GetType"]:want[k]="0"
			if not want.keys().all(func(k):return nd.get(k)==want[k]):
				gap[id]="第%d阶树字段不符：%s"%[n,str(want.keys().filter(func(k):return nd.get(k)!=want[k]))];break
			var stage=mini(5,ceili(n/2.));var suffix="" if stage==1 else "_"+str(stage)
			if not base.raw.keys().all(func(k):return rec.raw.get(k)==(str(n) if k=="uLevel" else "conjure-xiuluo"+suffix if k=="strAtkEffect" else base.raw[k])):
				gap[id]="第%d阶原法术配方不符"%n;break
			if not status_base.raw.keys().all(func(k):return stat.raw.get(k)==(key if k=="dwSkillID" else status_base.raw[k])):
				gap[id]="第%d阶状态配方不符"%n;break
			var gate=11 if frozen.gate_mode=="first_ascension_local" else q.rank
			var row={"id":id,"name":q.name,"rank":n,"level":130,"prerequisite":"","requires":[] if n==1 else [id+"%02d"%i],"page":2,"pos":q.pos,"target_kind":"enemy","targets":q.target[i],"hits":1,"cost":q.mp,"gp_cost":500,"percent":-q.pct[i],"turns":3,"compound_stats":{q.stats[0]:-q.pct[i],q.stats[1]:-q.pct[i]},"scope":q.scope,"status_group":"buff507","tick_group":"NULL","refresh":frozen.refresh,"scale":frozen.hit_scale,"hit_scope":frozen.hit_scope,"rounding":frozen.rounding,"learned_immortal":true,"source_needgod":q.need,"source_original_god_rank":q.rank,"required_god_rank":gate,"gate_mode":frozen.gate_mode,"source_contribution":180 if n==1 else 0,"source_costs":[500 if n==1 else 0,em,xp],"branch_fee":int(frozen.first_fee),"route_proof":rec.route,"presentation_rank":n,"source_visual_beats":1,"description":desc+" 原地仙%d阶（内部%d）。%s 每目标单一双属性状态；并非直接伤害。"%[q.need,q.rank,"明确本机提前开放，仍需实际贡献/神力。" if gate==11 else "严格原仙阶前置。"]}
			if n==1:out.append(row)
			else:levels[id][n]=row
			limit[id]=n
		if limit[id]==12:gap[id]=""
	return out
static func eligible(p:Dictionary,source:String,row:Dictionary)->Dictionary:
	var policy=settings();var a=GP.authority(p,source)
	if policy.is_empty() or row.is_empty() or a.is_empty() or row.get("gate_mode")!=policy.gate_mode or int(a.rank)<int(row.required_god_rank):return {}
	return a
func learning_gate(p:Dictionary,source:String,row:Dictionary)->Dictionary:
	var a=eligible(p,source,row)
	if frozen!=settings() or a.is_empty():return {"ok":false,"message":"需实际飞升及原地仙%d阶（当前本机门槛%d），不提前冒开。"%[int(row.get("source_needgod",0)),int(row.get("required_god_rank",0))]}
	var n=int(row.source_contribution)
	if n==0:return {"ok":true,"authority":a}
	var cfg=Credit.config();var ledger=Credit.ledger(p)
	if cfg.is_empty() or not cfg.enabled or ledger.is_empty() or Credit.balance(ledger)<n:return {"ok":false,"message":"实际师门贡献须180，不赠。"}
	return {"ok":true,"authority":a,"ledger":ledger,"credit_cfg":cfg,"n":n}
static func cast(sim,e:Array,u:Dictionary,target:String,legal:Array,sk:Dictionary)->bool:
	var id:String=sk.id
	var rank_=int(sk.rank);var proof=Support.actor_proof(u,rank_)
	var picks=[target];var ordered=legal.duplicate();var positive=id in ["200113","200114"]
	if positive:
		var lineup=sim.units.keys().filter(func(k):return sim.units[k].side==u.side);var center=lineup.find(target)
		ordered.sort_custom(func(a,b):
			var ia=lineup.find(a);var ib=lineup.find(b)
			return absi(ia-center)<absi(ib-center) if absi(ia-center)!=absi(ib-center) else ia<ib)
	for uid in ordered:
		if uid!=target and picks.size()<int(sk.targets):picks.append(uid)
	e[-1].merge(proof,true);e[-1].merge({"learned_immortal":true,"immortal_compound_targets":picks.duplicate(),"target_count":picks.size(),"target_body":str(sim.units[target].source_appearance),"source_visual_beats":1},true)
	if positive:e[-1].source_mode=str(sk.source_mode)
	var fresh=false
	for uid in picks:
		var v=sim.units[uid]
		var current=Support.state(v,id)
		var body=str(v.source_appearance)
		var next={"skill":id,"turns":int(sk.turns),"percent":int(sk.percent),"compound_stats":sk.compound_stats.duplicate(),"scope":str(sk.scope),"scale":float(sk.scale),"hit_scope":sk.hit_scope,"rounding":sk.rounding,"status_group":str(sk.status_group),"tick_group":str(sk.tick_group),"target_body":body,"target_seat":uid,"source_seat":str(u.id)}
		next.merge(proof,true)
		if positive:next.source_mode=str(sk.source_mode)
		if not positive and (current.is_empty() or sk.refresh) and Resist.school_negative(sim,e,u,v,id):
			e[-1].merge(proof,true);e[-1].merge({"target_body":body,"attempt_rank":rank_},true)
			continue
		var r={}
		match id:
			"300101","200113":r=Accuracy.set_status(v,id,next,sk.refresh)
			"300102","200114":r=Combat.set_status(v,next,sk.refresh,id)
			"300103":r=Caps.set_status(v,id,int(sk.turns),int(sk.percent),sk.refresh,next)
		if not r.get("ok",false):continue
		var actual=r.state
		sim._ev(e,"buff" if positive else "debuff",u.id,uid,id,int(actual.turns))
		e[-1].merge(Support.stored_proof(actual),true)
		e[-1].merge({"compound_stats":actual.compound_stats.duplicate(),"stat":actual.scope,"percent":int(actual.percent),"refreshed":r.refreshed,"attempt_rank":rank_,"target_body":str(actual.target_body),"target_seat":str(actual.target_seat),"source_status_group":str(actual.status_group),"source_event_group":str(actual.tick_group)},true)
		if positive:e[-1].source_mode=str(actual.source_mode)
		if r.has("plans"):e[-1].attribute_changes=r.plans.duplicate(true)
		if uid==u.id and r.refreshed:fresh=true
	return fresh
