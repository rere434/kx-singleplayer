extends "res://game/school_training.gd"
## Strictly two original Penglai ranks, with separate optional local upgrade tuition.
const OriginalVitals=preload("res://game/original_vital_ranks.gd")
const Positive=preload("res://game/penglai_positive_caps.gd")
var positive=Positive.new()
const Compound=preload("res://game/school_penglai_immortal_compound.gd")
var compound=Compound.new()
const GP=preload("res://game/god_power.gd")
const Credit=preload("res://game/equipment_seal_credit.gd")
var vital_ranks=OriginalVitals.new()
const Healing=preload("res://game/school_healing_ranks.gd")
const Upper=preload("res://game/penglai_upper.gd")
const Support=preload("res://game/school_support.gd")
const AccuracySkills=preload("res://game/school_accuracy_skills.gd")
const AccuracyRanks=preload("res://game/school_accuracy_ranks.gd")
const FamilyWind=preload("res://game/school_family_wind_ranks.gd")
const Limits=preload("res://game/school_vital_skills.gd")
const Family=preload("res://game/school_family_passives.gd")
const RewardTiger=preload("res://game/school_reward_tiger_ranks.gd")
const RowLessons=preload("res://game/school_row_reaction_lessons.gd")
const Offense=preload("res://game/school_penglai_offense.gd")
const Recovery=preload("res://game/school_recovery.gd")
var recovery=Recovery.new()
var offense=Offense.new()
var row_lessons=RowLessons.new()
var reward_tiger=RewardTiger.new()
var family=Family.new()
var accuracy_skills=AccuracySkills.new()
var accuracy_ranks=AccuracyRanks.new()
var family_wind=FamilyWind.new()
var limits=Limits.new()
var support=Support.new()
var sid=2
var upper=Upper.new()
var healing=Healing.new()
const UPGRADE_RULE="res://rules/penglai_rank_policy.json"
const UPGRADE_OVERRIDE="user://penglai_rank.local.json"
const SECOND={"200022":[12,14,15,"消耗14点法力，范围治疗术，恢复范围内3名队友15%的生命。"],"200005":[15,10,11,"消耗10点法力，召唤天兵暗中相助，使范围内2名队友的伤害增加11%，持续2回合。"]}
var second:Dictionary={}
var second_status=""
var fees2:Dictionary={}
func _upgrade_policy()->Dictionary:
	var c=JSON.parse_string(FileAccess.get_file_as_string(UPGRADE_RULE))
	if not c is Dictionary or c.get("schema")!="kx.penglai-ranks/1":return {}
	if FileAccess.file_exists(UPGRADE_OVERRIDE):
		var f=FileAccess.open(UPGRADE_OVERRIDE,FileAccess.READ)
		if not f or f.get_length()>4096:return {}
		var o=JSON.parse_string(f.get_as_text())
		if not o is Dictionary:return {}
		for k in o:
			if k not in ["enabled","fees"]:return {}
			c[k]=o[k]
	if not c.get("enabled") is bool or not c.enabled or not c.get("fees") is Dictionary or c.fees.size()!=2:return {}
	for id in IDS:
		if not uint(c.fees.get(id),1000000):return {}
	return c.fees
# Share original text with parent batch and avoid decoding both massive INIs twice on the lesson page.
var read_once=null
func text(path:String)->String:
	if read_once is Dictionary and read_once.has(path):return read_once[path]
	var decoded=super.text(path)
	if read_once is Dictionary:read_once[path]=decoded
	return decoded
func load_source(path:String,override_path:String=LOCAL)->Dictionary:
	read_once={};var result=_load_ranks(path,override_path);read_once=null;return result
func _load_ranks(path:String,override_path:String)->Dictionary:
	positive=Positive.new();vital_ranks=OriginalVitals.new();compound=Compound.new();upper=Upper.new();healing=Healing.new();support=Support.new();recovery=Recovery.new();offense=Offense.new();row_lessons=RowLessons.new();reward_tiger=RewardTiger.new();family=Family.new();limits=Limits.new();accuracy_skills=AccuracySkills.new();accuracy_ranks=AccuracyRanks.new();family_wind=FamilyWind.new();second={};second_status="未核实二阶资料。";fees2={}
	var r=super.load_source(path,override_path)
	if not r.ok:return r
	for id in IDS:
		rows[id].rank=1;rows[id].turns=2 if id=="200005" else 0;rows[id].presentation_rank=1
	fees2=_upgrade_policy()
	var keys=[]
	for id in IDS:
		for rk in range(2,Upper.MAX_RANK+1):keys.append(id+("%02d"%rk))
	var explain=sections(text(files[0]),IDS);var tree=Upper.tracked_sections(text(files[1]),keys)
	var tf=FileAccess.open(files[2],FileAccess.READ)
	if not tf or tf.get_length()>8388608:return r
	var header=tf.get_line().trim_prefix("\uFEFF").strip_edges().split("\t")
	var ix_u=header.find("uLevel");var ix_i=header.find("idType");var ix_c=header.find("dwCostMp")
	if mini(ix_c,mini(ix_i,ix_u))<0:return r
	var pairs={}
	while tf.get_position()<tf.get_length():
		var line=tf.get_line()
		if line.length()>32000:return r
		if ix_i==0 and line.get_slice("\t",0) not in IDS:continue
		var row=line.strip_edges().split("\t")
		if row.size()<=maxi(ix_i,ix_u) or row[ix_i] not in IDS or not row[ix_u].is_valid_int() or int(row[ix_u])<1 or int(row[ix_u])>Upper.MAX_RANK:continue
		var key=row[ix_i]+"/"+row[ix_u]
		if row.size()!=header.size():pairs[key]=[];continue
		if pairs.has(key):pairs[key]=[];continue
		pairs[key]=row
	for id in IDS:
		var proof=SECOND[id];var t=tree.get(id+"02",{})
		if t.get("ClanType")!="2" or t.get("Level")!=str(proof[0]) or t.get("Page")!=str(rows[id].page) or t.get("Pos")!=str(FACT[id][4]) or t.get("Precondition0")!=id+"01":continue
		var valid=true
		for k in ["Precondition1","Precondition2","Precondition3","Precondition4","Precondition5","Crystal1","Crystal2","Crystal3","EMoneyLearn","ClanProffer","NeedGod","GetType"]:
			if t.get(k)!="0":valid=false
		for k in ["Money","EMoney","NeedExp"]:
			if not str(t.get(k,"")).is_valid_int() or int(t.get(k,-1))<0:valid=false
		var lo=pairs.get(id+"/1",[]);var hi=pairs.get(id+"/2",[])
		if not valid or lo.size()!=header.size() or hi.size()!=header.size() or hi[ix_c]!=str(proof[1]) or explain.get(id,{}).get("Explain2")!=proof[3]:continue
		# Only offer the proven presentation when ALL remaining source fields match, not just the effect names.
		for i in header.size():
			if i!=ix_u and i!=ix_c and hi[i]!=lo[i]:valid=false;break
		if not valid:continue
		var rec:Dictionary=rows[id].duplicate(true);rec.rank=2;rec.level=proof[0];rec.cost=proof[1];rec.percent=proof[2];rec.description=proof[3];rec.source_costs=[int(t.Money),int(t.EMoney),int(t.NeedExp)];rec.prerequisite=id+"01"
		second[id]=rec
	second_status="已核对两术各二阶；三级起尚未接入。" if second.size()==2 else "部分二阶的原表或演出未核实，不开放。"
	upper.parse(self,explain,tree,pairs,header)
	second_status="本机连续可核实上限：治疗%d阶／护法%d阶。"%[upper.limit.get("200022",1),upper.limit.get("200005",1)]
	for extra in support.load_support(self):rows[extra.id]=extra;cfg.fees[extra.id]=extra.branch_fee
	for extra in recovery.load_recovery(self):rows[extra.id]=extra;cfg.fees[extra.id]=extra.branch_fee
	for extra in offense.load_offense(self):rows[extra.id]=extra;cfg.fees[extra.id]=extra.branch_fee
	for extra in family.load_family(self):rows[extra.id]=extra;cfg.fees[extra.id]=extra.branch_fee
	for extra in limits.load_limits(self):rows[extra.id]=extra;cfg.fees[extra.id]=extra.branch_fee
	for extra in accuracy_skills.load_accuracy(self):rows[extra.id]=extra;cfg.fees[extra.id]=extra.branch_fee
	accuracy_ranks.parse_accuracy(self)
	family_wind.parse_ranks(self)
	for extra in positive.parse_all(self):rows[extra.id]=extra;cfg.fees[extra.id]=extra.branch_fee
	for extra in vital_ranks.parse_all(self):rows[extra.id]=extra;cfg.fees[extra.id]=extra.branch_fee
	for extra in compound.parse_all(self):rows[extra.id]=extra;cfg.fees[extra.id]=extra.branch_fee
	healing.parse_healing(self)
	for extra in row_lessons.parse_all(self,rows.get(Offense.FLAME,{})):rows[extra.id]=extra
	reward_tiger.parse_ranks(self)
	r.count=rows.size();r.ranked=second.size();r.ranks_verified=upper.limit.duplicate();r.ranks_verified.merge(healing.limit);r.ranks_verified.merge(accuracy_ranks.limit);r.ranks_verified.merge(family_wind.limit);r.ranks_verified.merge(compound.limit);return r
func course_ids()->Array:return IDS+[OriginalVitals.SPRING]+Compound.IDS+Support.PENGLAI+Recovery.RECOVERY_IDS+Offense.LESSONS+[Family.SEA]+Limits.COURSE_IDS[2]+AccuracySkills.COURSE_IDS[2]
func visible_ids()->Array:return course_ids().filter(func(id):return rows.has(id))
func ready()->bool:
	if files.size()!=3 or stamps.size()!=3 or not rows.has("200022") or not rows.has("200005"):return false
	for i in 3:
		if stamp(files[i])!=stamps[i]:return false
	return true
func read(p:Dictionary)->Dictionary:
	if not p.has(KEY):return super.read(p)
	var s=p[KEY]
	if not s is Dictionary or not s.get("known") is Dictionary:return fail("术修存档损坏，原档不变。")
	var safe=p.duplicate(false);var sc=s.duplicate(false);sc.known={};safe[KEY]=sc
	for id in s.known:
		if id not in course_ids() or not uint(s.known[id],Upper.MAX_RANK if id in IDS or id in Healing.HEAL_IDS or id in [Offense.FLAME,Offense.XP,OriginalVitals.SPRING] or id in Positive.POSITIVE or id in AccuracySkills.COURSE_IDS[2] or id in Compound.IDS or id==Family.SEA else 1) or int(s.known[id])<1:return fail("未知技能等级，原档不变。")
		if (int(s.known[id])>=2 or id==OriginalVitals.SPRING or id in Compound.IDS or id in Support.PENGLAI or id in Recovery.RECOVERY_IDS or id in Offense.LESSONS or id==Family.SEA or id in Limits.COURSE_IDS[2] or id in AccuracySkills.COURSE_IDS[2]) and identity(p)!="penglai":return fail("非蓬莱二阶记录，原档不变。")
		sc.known[id]=1
	var r=super.read(safe)
	if r.ok:
		for id in Support.PENGLAI+Recovery.RECOVERY_IDS+Offense.LESSONS+[Family.SEA]+Limits.COURSE_IDS[2]+AccuracySkills.COURSE_IDS[2]:
			var prior=Support.FACT[id].pre if id in Support.PENGLAI else Recovery.FACT[id].pre if id in Recovery.RECOVERY_IDS else Offense.FACT[id].pre if id in Offense.LESSONS else Limits.FACT[id].pre if id in Limits.COURSE_IDS[2] else AccuracySkills.FACT[id].pre if id in AccuracySkills.COURSE_IDS[2] else Family.FACT[id].pre
			if s.known.has(id) and not s.known.has(prior):return fail("新术修存档缺原课程前置，保留原档。")
		r.known=s.known.duplicate()
	return r
func rank_row(id:String,rk:int)->Dictionary:
	if id in Compound.IDS:
		if not compound.unchanged(self):return {}
		return rows.get(id,{}) if rk==1 else compound.levels.get(id,{}).get(rk,{})
	if id in Positive.POSITIVE:
		if positive.unchanged(self):return positive.levels.get(id,{}).get(rk,{})
		# The pre-existing verified I remains usable if only upper-tier policy is off.
		return rows.get(id,{}) if rk==1 and limits.unchanged(self) and positive.frozen.is_empty() else {}
	if id==OriginalVitals.SPRING:return vital_ranks.levels.get(id,{}).get(rk,{}) if vital_ranks.unchanged(self) else {}
	if id in Limits.COURSE_IDS[2] and not limits.unchanged(self):return {}
	if id in AccuracySkills.COURSE_IDS[2]:
		if not accuracy_skills.unchanged(self):return {}
		if rk>1:return accuracy_ranks.levels.get(id,{}).get(rk,{}) if accuracy_ranks.unchanged(self) else {}
	if id==Family.SEA:
		if rk==1:return family.current_row(self,rows.get(id,{}))
		return family.current_row(self,family_wind.levels.get(id,{}).get(rk,{})) if family_wind.unchanged(self,id) else {}
	if id==Offense.XP:
		if not offense.unchanged(self):return {}
		if rk>1:return reward_tiger.levels.get(id,{}).get(rk,{}) if reward_tiger.unchanged(self) else {}
	if id==Offense.FLAME:
		var r=rows.get(id,{}).duplicate(true) if rk==1 else row_lessons.levels.get(id,{}).get(rk,{}).duplicate(true) if row_lessons.unchanged(self) else {}
		if not r.is_empty():r.ghost_reviewed=offense.current_ghosts(self)
		return r
	if id in Recovery.RECOVERY_IDS and not recovery.unchanged(self):return {}
	if id in Support.PENGLAI and not support.unchanged(self):return {}
	if rk==1:return rows.get(id,{})
	if id in Healing.HEAL_IDS:return healing.levels.get(id,{}).get(rk,{}) if healing.unchanged(self) else {}
	if rk==2:return second.get(id,{})
	return upper.levels.get(id,{}).get(rk,{})
func rank_limit(id:String)->int:
	if id in Compound.IDS:return int(compound.limit.get(id,0)) if compound.unchanged(self) else 0
	if id==Family.SEA:return int(family_wind.limit.get(id,1)) if family_wind.unchanged(self,id) else 1 if family.unchanged(self) else 0
	if id in AccuracySkills.COURSE_IDS[2]:return int(accuracy_ranks.limit.get(id,1)) if accuracy_ranks.unchanged(self) else 1 if accuracy_skills.unchanged(self) else 0
	if id in Positive.POSITIVE:return int(positive.limit.get(id,0)) if positive.unchanged(self) else 1 if limits.unchanged(self) else 0
	return int(vital_ranks.limit.get(id,0)) if id==OriginalVitals.SPRING and vital_ranks.unchanged(self) else int(reward_tiger.limit.get(id,1) if reward_tiger.unchanged(self) else 1) if id==Offense.XP else int(row_lessons.limit.get(id,1) if row_lessons.unchanged(self) else 1) if id==Offense.FLAME else int(healing.limit.get(id,1) if id in Healing.HEAL_IDS else upper.limit.get(id,1))
func rank_problem(id:String)->String:
	if id in Compound.IDS:return str(compound.gap.get(id,"原复合仙术或源模式不符"))
	if id==Family.SEA:return str(family_wind.gap.get(id,"海纳升阶关闭或原表变化"))
	if id in AccuracySkills.COURSE_IDS[2]:return str(accuracy_ranks.gap.get(id,"原属性术升阶未启用或资料未核"))
	if id in Positive.POSITIVE:return str(positive.gap.get(id,"两术升阶未开放或原表已变更"))
	return str(reward_tiger.gap.get(id,"缺资料")) if id==Offense.XP else str(row_lessons.gap.get(id,"缺资料")) if id==Offense.FLAME else str(healing.gaps.get(id,"缺资料") if id in Healing.HEAL_IDS else upper.problems.get(id,"缺资料"))
func tuition(id:String,rk:int)->int:
	if rk>1 and id in Compound.IDS:return compound.fee(id,rk) if compound.unchanged(self) else -1
	if rk>1 and id==Family.SEA:return family_wind.fee(id,rk) if family_wind.unchanged(self,id) else -1
	if rk>1 and id in AccuracySkills.COURSE_IDS[2]:return accuracy_ranks.fee(id,rk) if accuracy_ranks.unchanged(self) else -1
	if rk>1 and id in Positive.POSITIVE:return positive.fee(id,rk) if positive.unchanged(self) else -1
	if rk>1 and id==OriginalVitals.SPRING:return vital_ranks.fee(id,rk)
	if rk>1 and id==Offense.XP:return reward_tiger.fee(id,rk)
	if rk>1 and id==Offense.FLAME:return row_lessons.fee(id,rk)
	if rk>1 and id in Healing.HEAL_IDS:return healing.fee(id,rk)
	return int(cfg.fees.get(id,-1)) if rk==1 else (int(fees2.get(id,-1)) if rk==2 else upper.fee(id,rk))
func current_row(p:Dictionary,id:String)->Dictionary:
	var s=read(p)
	if not ready() or not s.ok or identity(p)=="other":return {}
	if id==OriginalVitals.SPRING and (identity(p)!="penglai" or GP.authority(p,root_dir).is_empty()):return {}
	var n=int(s.known.get(id,0));var row=rank_row(id,n)
	if id in Compound.IDS and (identity(p)!="penglai" or Compound.eligible(p,root_dir,row).is_empty()):return {}
	return row.duplicate(true) if not row.is_empty() and p.level>=row.level else {}
func granted(p:Dictionary)->Array:
	var a=[]
	for id in course_ids():
		if not current_row(p,id).is_empty():a.append(id)
	return a
func check(p:Dictionary,id:String)->Dictionary:
	if id in Compound.IDS and (not rows.has(id) or rank_limit(id)==0):return fail(rank_problem(id))
	if not ready() or not rows.has(id):return fail("原资料变更，未扣费。")
	var s=read(p)
	if not s.ok:return s
	if id in Compound.IDS:
		if identity(p)!="penglai":return fail("须实际蓬莱本人。")
		var tier=int(s.known.get(id,0))+1;var row=rank_row(id,tier)
		if row.is_empty():return fail(rank_problem(id))
		var gate=compound.learning_gate(p,root_dir,row)
		if not gate.ok:return gate
		var fee=tuition(id,tier)
		if int(p.level)<130 or fee<0 or int(p.gold)<fee:return fail("须人物130级及本机传习银%d。"%fee)
		return {"ok":true,"message":"确认实际支付%d银、原贡献%d，修习%s%d阶；施放原版本神力%d。"%[fee,row.source_contribution,row.name,tier,row.gp_cost]}
	if id==OriginalVitals.SPRING:
		if identity(p)!="penglai" or GP.authority(p,root_dir).is_empty():return fail("须本人蓬莱、真实飞升地仙一阶，人物和元婴均达到130级。")
		var tier=int(s.known.get(id,0))+1;var row=rank_row(id,tier)
		if row.is_empty():return fail("此阶源未核实，或已经到顶。")
		var fc=tuition(id,tier);var credit=Credit.ledger(p)
		if fc<0 or int(p.gold)<fc:return fail("需本机银%d。"%fc)
		if int(row.source_contribution)>0 and (Credit.config().is_empty() or not Credit.config().enabled or credit.is_empty() or Credit.balance(credit)<int(row.source_contribution)):return fail("一级原需180师门贡献，只认实际普通胜场所得。")
		return {"ok":true,"message":"春风回阳术%d阶：本机银%d，原师门贡献%d（%s），施放另需神力500。"%[tier,fc,row.source_contribution,"消耗" if vital_ranks.gp_cfg.consume_contribution else "只校验"]}
	if id in Support.PENGLAI+Recovery.RECOVERY_IDS+Offense.LESSONS+[Family.SEA]+Limits.COURSE_IDS[2]+AccuracySkills.COURSE_IDS[2]:
		if identity(p)!="penglai" or (id!=Offense.FLAME and not (support.unchanged(self) if id in Support.PENGLAI else recovery.unchanged(self) if id in Recovery.RECOVERY_IDS else offense.unchanged(self) if id in Offense.LESSONS else limits.unchanged(self) if id in Limits.COURSE_IDS[2] else accuracy_skills.unchanged(self) if id in AccuracySkills.COURSE_IDS[2] else family.unchanged(self))):return fail("仅真实蓬莱门人且原状态表当前核实，才能修习。")
		if s.known.has(id) and id not in Healing.HEAL_IDS and id not in [Offense.FLAME,Offense.XP] and id not in Positive.POSITIVE and id not in AccuracySkills.COURSE_IDS[2] and id!=Family.SEA:return fail("已达当前原表核实一级；不重复收费。")
		var prior=Support.FACT[id].pre if id in Support.PENGLAI else Recovery.FACT[id].pre if id in Recovery.RECOVERY_IDS else Offense.FACT[id].pre if id in Offense.LESSONS else Limits.FACT[id].pre if id in Limits.COURSE_IDS[2] else AccuracySkills.FACT[id].pre if id in AccuracySkills.COURSE_IDS[2] else Family.FACT[id].pre
		if not s.known.has(prior):return fail("须先学习"+str(rows[prior].name)+" I。")
	if not s.known.has(id):return super.check(p,id)
	var old=int(s.known[id]);var rk=old+1
	if identity(p)!="penglai":return fail("旧档旁听只开放一级；高阶须是蓬莱门人。")
	if rk>Upper.MAX_RANK:return fail("已达官网记载的十二阶，无需再付费。")
	var r=rank_row(id,rk)
	if r.is_empty():return fail("尚不能核实%d阶：%s。没有扣银，原技能不变。"%[rk,rank_problem(id)])
	var fee=tuition(id,rk)
	if fee<0:return fail("本机升阶已关闭或费用无效，不扣费。")
	if p.level<r.level:return fail("升至%d阶需要人物%d级，当前%d级。"%[rk,r.level,p.level])
	if p.gold<fee:return fail("%d阶需本机传习银%d两，现有%d两。"%[rk,fee,p.gold])
	return {"ok":true,"message":"花%d两，将%s从%d阶升至%d阶？"%[fee,r.name,old,rk]}

func quote(p:Dictionary,id:String)->Dictionary:
	var q=super.quote(p,id)
	if q.ok and id in Compound.IDS:
		var row=rank_row(id,int(pending.known.get(id,0))+1);var gate=compound.learning_gate(p,root_dir,row)
		if not gate.ok:pending={};return gate
		pending.compound_gate=gate;pending.compound_policy=compound.frozen.duplicate(true)
	if q.ok and id==OriginalVitals.SPRING:
		pending.credit=Credit.ledger(p);pending.rule=vital_ranks.gp_cfg.duplicate(true);pending.vital=vital_ranks.frozen.duplicate(true);pending.cc=Credit.config()
	return q
func commit(p:Dictionary,token:int,write:Callable)->Dictionary:
	if not pending.is_empty() and pending.id in Compound.IDS:
		if pending.token!=token:return fail("确认已失效。")
		var q=pending;pending={};var id=str(q.id);var checked=check(p,id)
		if not checked.ok:return checked
		var st=read(p);var tier=int(q.known.get(id,0))+1;var row=rank_row(id,tier);var gate=compound.learning_gate(p,root_dir,row)
		if not gate.ok or q.get("compound_gate")!=gate or q.get("compound_policy")!=compound.frozen or p.gold!=q.gold or p.level!=q.level or q.known!=st.known or q.identity!=identity(p):return fail("人物、贡献、原仙术政策已变化，未扣费。")
		var after=p.duplicate(true);var known=q.known.duplicate();known[id]=tier
		after[KEY]={"v":1,"kind":q.identity,"known":known};after.gold=int(p.gold)-tuition(id,tier)
		if int(row.source_contribution)>0 and compound.frozen.consume_contribution:
			var l=gate.ledger.duplicate(true);l.spent=int(l.spent)+int(row.source_contribution);after[Credit.KEY]=l
			if Credit.ledger(after).is_empty():return fail("实际贡献账不符，未扣费。")
		var ack=write.call(after) if write.is_valid() else null
		if not ack is Dictionary or ack.get("ok")!=true:return fail("候选未原子保存，银/贡献/技能未改变。")
		p.gold=after.gold;p[KEY]=after[KEY]
		if after.has(Credit.KEY):p[Credit.KEY]=after[Credit.KEY]
		return {"ok":true,"message":"已实际习得%s%d阶，下一场正式斗法按明确版本施放。"%[row.name,tier]}
	if not pending.is_empty() and pending.id==OriginalVitals.SPRING:
		if pending.token!=token:return fail("确认已失效。")
		var q=pending;pending={};var check_=check(p,OriginalVitals.SPRING)
		if not check_.ok:return check_
		var was=read(p);var rank_=int(was.known.get(OriginalVitals.SPRING,0))+1
		if q.credit!=Credit.ledger(p) or q.rule!=GP.settings() or q.vital!=OriginalVitals.config() or q.cc!=Credit.config() or q.known!=was.known or q.identity!=identity(p) or p.gold!=q.gold or p.level!=q.level:return fail("本人状态、贡献或规则改变，未扣。")
		var after=p.duplicate(true);var known=q.known.duplicate();known[OriginalVitals.SPRING]=rank_
		after[KEY]={"v":1,"kind":q.identity,"known":known};after.gold=int(p.gold)-tuition(OriginalVitals.SPRING,rank_)
		if rank_==1 and q.rule.consume_contribution:
			var ledger=q.credit.duplicate(true);ledger.spent=int(ledger.spent)+int(rank_row(OriginalVitals.SPRING,rank_).source_contribution);after[Credit.KEY]=ledger
			if Credit.ledger(after).is_empty():return fail("贡献账无效，未扣。")
		var ack=write.call(after) if write.is_valid() else null
		if not ack is Dictionary or ack.get("ok")!=true:return fail("保存失败，未扣银和贡献。")
		p.gold=after.gold;p[KEY]=after[KEY]
		if after.has(Credit.KEY):p[Credit.KEY]=after[Credit.KEY]
		return {"ok":true,"message":"春风回阳术%d阶已习得，正式战场按原500神力施放。"%rank_}
	if pending.is_empty() or pending.token!=token:return fail("确认失效，未扣费。")
	if not pending.known.has(pending.id):return super.commit(p,token,write)
	var q=pending;pending={};var c=check(p,q.id)
	if not c.ok:return c
	if p.gold!=q.gold or p.level!=q.level or q.identity!=identity(p) or q.known!=read(p).known:return fail("人物状态变化，请重新预览。")
	var rk=int(q.known[q.id])+1;var after=p.duplicate(true);after.gold=int(p.gold)-tuition(q.id,rk);after[KEY].known[q.id]=rk
	var ack=write.call(after) if write.is_valid() else null
	if not ack is Dictionary or ack.get("ok")!=true:return fail("保存失败，保持原阶，不扣银。")
	p.gold=after.gold;p[KEY]=after[KEY];return {"ok":true,"message":"%s已升%d阶，下一战生效。"%[rows[q.id].name,rk]}
