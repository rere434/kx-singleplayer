extends "res://game/martial_ranks.gd"
## Source-specific choice is explicit: official guide and client both specify
## sixth earthly immortal grade, but differ on fees, seventh target count,
## and the last three TianGang percentages. Never mix versions silently.
const GP=preload("res://game/god_power.gd")
const Credit=preload("res://game/equipment_seal_credit.gd")
const Table=preload("res://game/school_accuracy_ranks.gd")
const Accuracy=preload("res://game/school_accuracy.gd")
const BASE="res://rules/penglai_immortal_compound.json"
const OVER="user://penglai_immortal_compound.local.json"
const IDS=["200113","200114"]
const FACT={
	"200113":{"name":"风雷御空法","pos":1,"base_mp":121,"first_mp":144,"first_gp":1000,"pct":[20,25,30,30,35,35,40,45,50,52,54,55],"stats":["accuracy_pct","dodge_pct"],"scope":"accuracy_evasion_pct","desc":"召来风神雷神暗中护法","words":"消耗121点法力和500点神力，召来风神雷神暗中护法，使范围内%d名队友的闪避和命中增加%d%%，持续3回合。","area":["10501","10501","10501","10801","10801","10801","10801","10901","10901","10901","10901","10901"]},
	"200114":{"name":"天罡玄元术","pos":11,"base_mp":72,"first_mp":121,"first_gp":500,"pct":[10,11,12,12,14,16,18,19,20,21,22,23],"stats":["atk_pct","def_pct"],"scope":"attack_defense_pct","desc":"使范围内队友攻击和防御增加","words":"消耗72点法力和500点神力，开启玄元妙法，使范围内%d名队友攻击和防御增加%d%%，持续3回合。","area":["0","0","0","0","0","0","0","0","0","0","0","0"]}
}
const TARGET=[3,3,3,4,4,4,5,5,5,5,5,5]
const EM=[29,58,116,203,319,465,639,871,871,871,871,0]
const EXP=[483,967,1935,3386,5322,7741,10645,14515,14515,14515,14515,0]
var gap={};var frozen={};var status_path="";var status_stamp=[]
static func settings()->Dictionary:
	var p=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not p is Dictionary or p.size()!=8 or p.get("schema")!="kx.penglai-immortal-compound/1":return {}
	if FileAccess.file_exists(OVER):
		var f=FileAccess.open(OVER,FileAccess.READ)
		if not f or f.get_length()>4096:return {}
		var q=JSON.parse_string(f.get_as_text())
		if not q is Dictionary:return {}
		for k in q:
			if k=="schema" or not p.has(k):return {}
			p[k]=q[k]
	if not p.get("enabled") is bool or not p.enabled or p.get("gate_mode") not in ["original_grade","first_ascension_local"] or p.get("source_mode") not in ["actual_5670","historical_guide","strict"] or not p.get("refresh") is bool or not Accuracy.number(p.get("hit_scale"),0,5) or p.get("hit_scope") not in ["all_direct","physical"] or p.get("rounding") not in ["nearest","truncate"]:return {}
	var policy=GP.settings()
	if policy.is_empty() or not policy.enabled:return {}
	policy.merge({"gate_mode":p.gate_mode,"source_mode":p.source_mode,"refresh":p.refresh,"hit_scale":float(p.hit_scale),"hit_scope":p.hit_scope,"rounding":p.rounding},true)
	return policy
func unchanged(m)->bool:
	return not frozen.is_empty() and settings()==frozen and m.db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"])==status_path and m.stamp(status_path)==status_stamp
func parse_all(m)->Array:
	levels={};limit={};gap={};price={};frozen=settings()
	if frozen.is_empty():return []
	status_path=m.db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"]);status_stamp=m.stamp(status_path)
	var raw=Table.new().table(m.files[2],IDS,false,{"200114":[89]});var statuses=Table.new().table(status_path,IDS,true,{"200114":[89]})
	var keys=[]
	for id in IDS:
		for n in range(1,13):keys.append(id+"%02d"%n)
	var tree=m.sections(m.text(m.files[1]),keys);var detail=m.sections(m.text(m.files[0]),IDS)
	var out=[]
	for id in IDS:
		var q=FACT[id];levels[id]={};limit[id]=0;gap[id]="原两仙术的课树、状态或资料缺失。";price[id]=frozen.upgrade.duplicate()
		var base=raw.get(id+"01",{});var state0=statuses.get(id+"01",{});var d=detail.get(id,{})
		if base.is_empty() or state0.is_empty() or d.get("Name")!=q.name:continue
		var facts={"uSort":"1002","uSchoolMagic":"0","uTarget":"5","uArea":q.area[0],"uBatTypeLimit":"1","strUsrOrPet":"U","nUsingType":"2","dwCostMp":str(q.first_mp),"dwCostHp":"0","dwCostGp":str(q.first_gp),"bHasIntone":"1","uIntoneAction":"902","uIntoneDelay":"0","bHasAtk":"1","uAtkAction":"612","uAtkDelay":"1800","bHasFly":"0","bHasHit":"1","uHitAction":"320","uHitCount":"1","uHitInterval":"0","strAtkEffect":"NULL","strGScreenEffect":"NULL","strHitEffect":"NULL","strAtkSound":("Sound"+String.chr(92)+"TSkill-magic.wav"),"strHitSound":"NULL","bHasBack":"0","uNextDelay":"1000"}
		var sf={"strStatusName":q.name,"strStatusDesc":q.desc,"strStatusEffect":"NULL","strEventEffect":"NULL","strNameEffect":"NULL","strAddEffect":"NULL","dwCard":"0","eIsGoodStatus":"1","dwTurnAmount":"3","bShow":"1"}
		if not facts.keys().all(func(k):return base.raw.get(k)==facts[k]) or not sf.keys().all(func(k):return state0.raw.get(k)==sf[k]):
			gap[id]="原一级配方或状态字段不符。";continue
		if frozen.source_mode=="strict":
			gap[id]="原I法力/神力与官网冲突，VII及部分高阶也有差异。严格锁全部级；切回明确5670或历史口径恢复，旧记录保留。";continue
		for n in range(1,13):
			var i=n-1;var key=id+"%02d"%n;var rec=raw.get(key,{});var stat=statuses.get(key,{});var nd=tree.get(key,{})
			var desc=q.words%[TARGET[i],q.pct[i]]
			if rec.is_empty() or stat.is_empty() or d.get("Explain"+str(n))!=desc:gap[id]="第%d阶唯一原行或本机说明不符"%n;break
			var want={"Level":"130","ClanType":"2","NeedGod":"6","ClanProffer":"180" if n==1 else "0","Page":"1","Pos":"%02d"%int(q.pos),"Money":"500" if n==1 else "0","EMoney":str(EM[i]),"NeedExp":str(EXP[i])}
			for j in 6:want["Precondition"+str(j)]=id+"%02d"%i if n>1 and j==0 else "0"
			for k in ["Crystal1","Crystal2","Crystal3","EMoneyLearn","GetType"]:want[k]="0"
			if not want.keys().all(func(k):return nd.get(k)==want[k]):gap[id]="第%d阶原学习树不符"%n;break
			var raw_mp=int(q.first_mp) if n==1 else int(q.base_mp);var raw_gp=int(q.first_gp) if n==1 else 500
			var overrides={"uLevel":str(n),"uArea":q.area[i],"dwCostMp":str(raw_mp),"dwCostGp":str(raw_gp)}
			if not base.raw.keys().all(func(k):return rec.raw.get(k)==overrides.get(k,base.raw[k])):gap[id]="第%d阶原配方不符"%n;break
			if not state0.raw.keys().all(func(k):return stat.raw.get(k)==(key if k=="dwSkillID" else state0.raw[k])):gap[id]="第%d阶原状态不符"%n;break
			var historical=frozen.source_mode=="historical_guide"
			var pct=int(q.pct[i]);var count=int(TARGET[i]);var mp=raw_mp;var gp=raw_gp
			if historical:
				mp=int(q.base_mp);gp=500
				if n==7:count=4
				if id=="200114" and n>=10:pct=[22,24,25][n-10]
			var gate=11 if frozen.gate_mode=="first_ascension_local" else 16
			var row={"id":id,"name":q.name,"rank":n,"level":130,"requires":[] if n==1 else [id+"%02d"%i],"page":1,"pos":q.pos,"target_kind":"ally","targets":count,"hits":1,"cost":mp,"gp_cost":gp,"percent":pct,"turns":3,"compound_stats":{q.stats[0]:pct,q.stats[1]:pct},"scope":q.scope,"status_group":"NULL","tick_group":"NULL","refresh":frozen.refresh,"scale":frozen.hit_scale,"hit_scope":frozen.hit_scope,"rounding":frozen.rounding,"learned_immortal":true,"source_needgod":6,"source_original_god_rank":16,"required_god_rank":gate,"gate_mode":frozen.gate_mode,"source_mode":frozen.source_mode,"source_contribution":180 if n==1 else 0,"source_costs":[500 if n==1 else 0,EM[i],EXP[i]],"source_mp":raw_mp,"source_gp":raw_gp,"source_percent":int(q.pct[i]),"source_targets":int(TARGET[i]),"branch_fee":int(frozen.first_fee),"route_proof":rec.route,"presentation_rank":n,"source_visual_beats":1,"description":"%s：%d名在场盟友，两属性提高%d%%，3回合；当前%d法力/%d神力。原地仙6阶。%s。%s"%[q.name,count,pct,mp,gp,"历史官网口径" if historical else "5670费用原表/比例人数按本机说明","明确本机提前至实际初飞" if gate==11 else "严格原仙阶门槛"]}
			if n==1:out.append(row)
			else:levels[id][n]=row
			limit[id]=n
		if limit[id]==12:gap[id]=""
	return out
static func eligible(p:Dictionary,source:String,row:Dictionary)->Dictionary:
	var policy=settings();var a=GP.authority(p,source)
	if policy.is_empty() or policy.source_mode=="strict" or row.is_empty() or a.is_empty() or int(a.owner.school)!=2 or row.get("gate_mode")!=policy.gate_mode or row.get("source_mode")!=policy.source_mode or int(a.rank)<int(row.required_god_rank):return {}
	return a
func learning_gate(p:Dictionary,source:String,row:Dictionary)->Dictionary:
	var a=eligible(p,source,row)
	if frozen!=settings() or a.is_empty():return {"ok":false,"message":"限真实蓬莱本人、实际地仙6阶及可用明确原版本。"}
	var n=int(row.source_contribution)
	if n==0:return {"ok":true,"authority":a}
	var cfg=Credit.config();var ledger=Credit.ledger(p)
	if cfg.is_empty() or not cfg.enabled or ledger.is_empty() or Credit.balance(ledger)<n:return {"ok":false,"message":"实际师门贡献180，不赠。"}
	return {"ok":true,"authority":a,"ledger":ledger,"credit_cfg":cfg,"n":n}
