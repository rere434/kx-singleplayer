extends "res://game/school_training.gd"
## Local source-driven school courses; the first skill and its actual prerequisite chain.
const Branches=preload("res://game/trio_branch_lessons.gd")
const Followup=preload("res://game/trio_followup_lessons.gd")
const Opening=preload("res://game/wangyue_opening.gd")
const Support=preload("res://game/school_support.gd")
const ControlFollowups=preload("res://game/school_control_followups.gd")
const Sword=preload("res://game/school_native_sword.gd")
const AccuracySkills=preload("res://game/school_accuracy_skills.gd")
const AccuracyRanks=preload("res://game/school_accuracy_ranks.gd")
const FamilyWind=preload("res://game/school_family_wind_ranks.gd")
const ShuraDotRanks=preload("res://game/shura_curse_poison_ranks.gd")
const ZenConditionRanks=preload("res://game/zen_conditional_ranks.gd")
const ControlRanks=preload("res://game/shura_control_ranks.gd")
const ThunderRanks=preload("res://game/zen_thunder_charge_ranks.gd")
const GhostCurse=preload("res://game/shura_ghost_curse.gd")
const Limits=preload("res://game/school_vital_skills.gd")
const Poison=preload("res://game/school_poison.gd")
const Family=preload("res://game/school_family_passives.gd")
const SchoolControl=preload("res://game/school_control.gd")
const Injury=preload("res://game/school_injury.gd")
const Assist=preload("res://game/school_assistance.gd")
const RewardTiger=preload("res://game/school_reward_tiger_ranks.gd")
const RowLessons=preload("res://game/school_row_reaction_lessons.gd")
const AdvancedLessons=preload("res://game/school_advanced_dot_lessons.gd")
const TrapLessons=preload("res://game/school_trap_lessons.gd")
const HiddenGuard=preload("res://game/local_hidden_defend.gd")
const CounterLessons=preload("res://game/school_counter_passives.gd")
const CoopRanks=preload("res://game/school_coop_ranks.gd")
const MoonRanks=preload("res://game/wangyue_ranks.gd")
const GhostStep=preload("res://game/ghoststep.gd")
const OriginalVitals=preload("res://game/original_vital_ranks.gd")
var vital_ranks=OriginalVitals.new()
const Spirit=preload("res://game/shura_ghost_revival.gd")
var spirit=Spirit.new()
const Immortal=preload("res://game/school_immortal_thunder.gd")
const ArrayRanks=preload("res://game/school_shushan_arrays.gd")
const HeavenCut=preload("res://game/school_heaven_cut.gd")
const ImmortalArrays=preload("res://game/school_immortal_arrays.gd")
const ImmortalCompound=preload("res://game/school_immortal_compound.gd")
const ImmortalDemon=preload("res://game/school_immortal_demon.gd")
const ImmortalDamage=preload("res://game/school_immortal_damage.gd")
const ImmortalStrikes=preload("res://game/school_immortal_strikes.gd")
const GodPower=preload("res://game/god_power.gd")
const Credit=preload("res://game/equipment_seal_credit.gd")
const PassiveRanks=preload("res://game/wangyue_passive_ranks.gd")
const LOCAL_MARTIAL="user://martial_school.local.json"
const LOCAL_TRIO="user://three_schools.local.json"
const SCHOOL_NAMES={1:"蜀山",3:"修罗",4:"禅宗",5:"望月",6:"罗刹"}
const TRIO_FEES=["300005","400028","501001"]
const COURSES={1:["100001","100701","100708","100007","100003","100709","100705","100706","100740","100741","100022","100023","100024","100025","100027"],3:["300005","300526","300054","300067","300012","300027","300028","300053","300072","300042","300000","300001","300011","300010","300009","300026","300076","300075","300043","300078","300101","300102","300103"],4:["400028","400027","400020","400001","400306","400304","400033","400039","400032","400040","400041","400050"],5:["501001","501003","500011","500052","501224","501225","500006","500021","500055","500056"],6:["600008","600005","600001","600007","600003","600002","400043","600006","600004"]}
const BASE_COURSES={1:["100001","100701"],3:["300005"],4:["400028"],5:["501001"],6:["600008","600005"]}
const SKILL={
	"300005":{"name":"化兵咒","level":5,"mp":3,"page":2,"pos":16,"pre":"","t":"enemy","tokens":["2个目标的伤害降低10%","持续2回合"],"description":"让两名敌人造成的直接伤害减少10%，各持续两个行动回合。重复施放只刷新，不叠加。"},
	"400028":{"name":"横扫千军","level":2,"mp":1,"pos":26,"pre":"","t":"enemy","tokens":["横扫2个敌人","55%"],"description":"选定首要敌人并横扫一名仍存活的其他敌人；每名受到普通攻击55%的伤害。"},
	"501001":{"name":"六合箭","level":2,"mp":1,"pos":26,"pre":"","t":"enemy","tokens":["攻击2个敌人","50%"],"description":"两名敌人各受普通攻击50%的伤害。原演出分三拍，不将总伤害再乘三。"},
	"100001":{"name":"飞仙剑阵","level":2,"mp":1,"pos":16,"pre":"","t":"allies","tokens":["伤害提高2%，但所受伤害增加2%"],"description":"全体存活队友造成及承受的伤害均提高2%；阵法持续时间用本机规则。"},
	"100701":{"name":"万剑诀","level":3,"mp":1,"pos":36,"pre":"100001","t":"enemy","tokens":["攻击2个敌人","50%"],"description":"须在己方剑阵中施放。至多两个敌人各受一次相当于普通攻击50%的伤害。"},
	"600008":{"name":"绝命之刃","level":3,"mp":10,"pos":13,"pre":"","t":"enemy","tokens":["10%生命","连续攻击三次","单次最高造成67%","下一回合内将无法行动"],"description":"消耗10%生命，向一敌最多连击三次；每击至多普通攻击的67%。下次行动跳过，休整期间更易受伤。"},
	"600005":{"name":"幻雷之刃","level":13,"mp":15,"pos":12,"pre":"600008","t":"enemy","tokens":["2个敌人造成50%"],"description":"点选首要目标，若另一敌人仍存活也会命中；每名目标各受一次普通攻击50%的伤害。"}
}
var rank_catalog=preload("res://game/martial_ranks.gd").new()
var branches=Branches.new()
var followup=Followup.new()
var opening=Opening.new()
var support=Support.new()
var assistance=Assist.new()
var injury=Injury.new()
var control=SchoolControl.new()
var family=Family.new()
var poison=Poison.new()
var sword= Sword.new()
var control_followups=ControlFollowups.new()
var accuracy_skills=AccuracySkills.new()
var accuracy_ranks=AccuracyRanks.new()
var family_wind=FamilyWind.new()
var shura_dot_ranks=ShuraDotRanks.new()
var zen_condition_ranks=ZenConditionRanks.new()
var control_ranks=ControlRanks.new()
var thunder_ranks=ThunderRanks.new()
var ghost_curse=GhostCurse.new()
var limits=Limits.new()
var ghoststep=GhostStep.new()
var passive_ranks=PassiveRanks.new()
var reward_tiger=RewardTiger.new()
var row_lessons=RowLessons.new()
var advanced_lessons=AdvancedLessons.new()
var trap_lessons=TrapLessons.new()
var counter_passives=CounterLessons.new()
var coop_ranks=CoopRanks.new()
var immortal=Immortal.new()
var immortal_strikes=ImmortalStrikes.new()
var immortal_demon=ImmortalDemon.new()
var immortal_damage=ImmortalDamage.new()
var immortal_compound=ImmortalCompound.new()
var array_ranks=ArrayRanks.new()
var hidden_guard=HiddenGuard.new()
var heaven_cut=HeavenCut.new()
var immortal_arrays=ImmortalArrays.new()
var sid:int
func setup_school(i:int):
	sid=i;return self
func store_key()->String:return "martial_lessons"
func course_ids()->Array:return COURSES.get(sid,[])
func visible_ids()->Array:return course_ids().filter(func(id):return rows.has(id))
func prerequisite(id:String)->String:
	if id==HiddenGuard.ID or id==HeavenCut.ID or id in ImmortalArrays.IDS:return ""
	if id in ArrayRanks.IDS:return ArrayRanks.FACT[id].pre
	if id==GhostCurse.ID:return "300067"
	if id==Spirit.ID:return ""
	if id in ImmortalStrikes.IDS or id in ImmortalCompound.IDS or id in ImmortalDamage.IDS:return ""
	if id in [Immortal.ID,ImmortalDemon.ID]:return "600007"
	if id in RowLessons.IDS:return RowLessons.FACT[id].pre
	if AdvancedLessons.FACT.has(id):return str(AdvancedLessons.FACT[id].pre)
	if TrapLessons.FACT.has(id):return str(TrapLessons.FACT[id].pre)
	if CounterLessons.FACT.has(id):return str(CounterLessons.FACT[id].pre)
	if ControlFollowups.FACT.has(id):return str(ControlFollowups.FACT[id].pre)
	if id==Sword.ID:return "100701"
	if AccuracySkills.FACT.has(id):return str(AccuracySkills.FACT[id].pre)
	if Limits.FACT.has(id):return str(Limits.FACT[id].pre)
	if Poison.FACT.has(id):return str(Poison.FACT[id].pre)
	if Family.FACT.has(id):return str(Family.FACT[id].pre)
	if id==GhostStep.ID:return str(GhostStep.FACT.pre)
	if SchoolControl.FACT.has(id):return str(SchoolControl.FACT[id].pre)
	if Injury.FACT.has(id):return str(Injury.FACT[id].pre)
	if Assist.FACT.has(id):return str(Assist.FACT[id].pre)
	if Support.FACT.has(id):return str(Support.FACT[id].pre)
	if id==Opening.ID:return str(Opening.FACT.pre)
	if Followup.FollowData.has(id):return str(Followup.FollowData[id].pre)
	return str(Branches.DATA[id].pre) if Branches.DATA.has(id) else str(SKILL[id].pre)
func skill_name(id:String)->String:
	if id==HiddenGuard.ID:return HiddenGuard.NAME
	if id==HeavenCut.ID:return "破仙斩"
	if id in ImmortalArrays.IDS:return ImmortalArrays.FACT[id].name
	if id in ArrayRanks.IDS:return ArrayRanks.FACT[id].name
	if id==GhostCurse.ID:return "魔神咒"
	if id==Spirit.ID:return "回魂术"
	if id in ImmortalStrikes.IDS:return ImmortalStrikes.FACT[id].name
	if id==ImmortalDemon.ID:return "天魔附体"
	if id in ImmortalDamage.IDS:return ImmortalDamage.FACT[id].name
	if id in ImmortalCompound.IDS:return ImmortalCompound.FACT[id].name
	if id==Immortal.ID:return "雷霆之刃"
	if id in RowLessons.IDS:return RowLessons.FACT[id].name
	if AdvancedLessons.FACT.has(id):return str(AdvancedLessons.FACT[id].name)
	if TrapLessons.FACT.has(id):return str(TrapLessons.FACT[id].name)
	if CounterLessons.FACT.has(id):return str(CounterLessons.FACT[id].name)
	if ControlFollowups.FACT.has(id):return str(ControlFollowups.FACT[id].name)
	if id==Sword.ID:return "御剑术"
	if AccuracySkills.FACT.has(id):return str(AccuracySkills.FACT[id].name)
	if Limits.FACT.has(id):return str(Limits.FACT[id].name)
	if Poison.FACT.has(id):return str(Poison.FACT[id].name)
	if Family.FACT.has(id):return str(Family.FACT[id].name)
	if id==GhostStep.ID:return str(GhostStep.FACT.name)
	if SchoolControl.FACT.has(id):return str(SchoolControl.FACT[id].name)
	if Injury.FACT.has(id):return str(Injury.FACT[id].name)
	if Assist.FACT.has(id):return str(Assist.FACT[id].name)
	if Support.FACT.has(id):return str(Support.FACT[id].name)
	if id==Opening.ID:return str(Opening.FACT.name)
	if Followup.FollowData.has(id):return str(Followup.FollowData[id].name)
	return str(Branches.DATA[id].name) if Branches.DATA.has(id) else str(SKILL[id].name)
func identity(p:Dictionary)->String:
	var a=Role.get_role(p)
	return "school_"+str(sid) if not a.is_empty() and int(a.school_id)==sid else "other"
func _trio_policy(path:String)->bool:
	var c=JSON.parse_string(FileAccess.get_file_as_string("res://rules/three_schools_policy.json"))
	if not c is Dictionary or c.get("schema")!="kx.three-schools/1":return false
	if path!="" and FileAccess.file_exists(path):
		var f=FileAccess.open(path,FileAccess.READ)
		if not f or f.get_length()>8192:return false
		var j=JSON.new()
		if j.parse(f.get_as_text())!=OK or not j.data is Dictionary:return false
		for k in j.data:
			if k not in ["enabled","fees","refresh_curse"]:return false
			c[k]=j.data[k]
	if not c.get("refresh_curse") is bool or not c.get("enabled") is bool or not c.enabled or not c.get("fees") is Dictionary or c.fees.size()!=TRIO_FEES.size():return false
	for i in TRIO_FEES:
		if not uint(c.fees.get(i),1000000):return false
	cfg=c;return true
func _policy(more:String)->bool:
	var c=JSON.parse_string(FileAccess.get_file_as_string("res://rules/martial_school_policy.json"))
	if not c is Dictionary or c.get("schema")!="kx.martial-schools/1":return false
	if more!="" and FileAccess.file_exists(more):
		var f=FileAccess.open(more,FileAccess.READ);if not f or f.get_length()>8192:return false
		var parser=JSON.new()
		if parser.parse(f.get_as_text())!=OK or not parser.data is Dictionary:return false
		var patch=parser.data
		for k in patch:
			if k not in ["enabled","fees","life_basis","fatigue_extra_pct"]:return false
			c[k]=patch[k]
	if not c.get("enabled") is bool or not c.enabled or c.get("life_basis") not in ["current","maximum"] or not uint(c.get("fatigue_extra_pct"),100) or not c.get("fees") is Dictionary or c.fees.size()!=4:return false
	for i in (BASE_COURSES[1]+BASE_COURSES[6]):
		if not uint(c.fees.get(i),1000000):return false
	cfg=c;return true
func load_source(path:String,override_path:String=":auto:")->Dictionary:
	rank_catalog=MoonRanks.new() if sid==5 else preload("res://game/trio_ranks.gd").new() if sid in [3,4] else preload("res://game/martial_ranks.gd").new();cfg={};rows={};files=[];stamps=[];pending={};root_dir=path;db.root_path=path
	var trio= sid in [3,4,5]
	var policy_path=override_path if override_path!=":auto:" else (LOCAL_TRIO if trio else LOCAL_MARTIAL)
	if sid not in COURSES or not (_trio_policy(policy_path) if trio else _policy(policy_path)):return invalid("本机职业或调参文件无效，不收学费。")
	if not path.is_absolute_path() or not DirAccess.dir_exists_absolute(path):return invalid("需要真实本机技能目录。")
	db._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	vital_ranks=OriginalVitals.new();branches=Branches.new();followup=Followup.new();opening=Opening.new();support=Support.new();assistance=Assist.new();injury=Injury.new();control=SchoolControl.new();family=Family.new();poison=Poison.new();limits=Limits.new();accuracy_skills=AccuracySkills.new();accuracy_ranks=AccuracyRanks.new();family_wind=FamilyWind.new();shura_dot_ranks=ShuraDotRanks.new();zen_condition_ranks=ZenConditionRanks.new();control_ranks=ControlRanks.new();thunder_ranks=ThunderRanks.new();ghost_curse=GhostCurse.new();sword=Sword.new();control_followups=ControlFollowups.new();passive_ranks=PassiveRanks.new();coop_ranks=CoopRanks.new();immortal=Immortal.new();immortal_strikes=ImmortalStrikes.new();immortal_damage=ImmortalDamage.new();immortal_demon=ImmortalDemon.new();immortal_compound=ImmortalCompound.new();array_ranks=ArrayRanks.new();immortal_arrays=ImmortalArrays.new();heaven_cut=HeavenCut.new();hidden_guard=HiddenGuard.new();counter_passives=CounterLessons.new();trap_lessons=TrapLessons.new();advanced_lessons=AdvancedLessons.new();row_lessons=RowLessons.new();reward_tiger=RewardTiger.new()
	var ids=BASE_COURSES.get(sid,[]);var tree_keys=[];for i in ids:tree_keys.append(i+"01")
	for f in SOURCE_FILES:
		var bits=["ini"];bits.append_array(f.split("/"));var absolute=db._safe_file(bits)
		if absolute=="":return invalid("缺真实原表："+f)
		files.append(absolute);stamps.append(stamp(absolute))
	var descs=sections(text(files[0]),ids);var tree_data=text(files[1]);var trees={}
	var high={};var high_keys=[]
	if sid in [1,3,4,6]:
		for id in ids:
			for rk in range(2,13):high_keys.append(id+"%02d"%rk)
	var all_nodes=preload("res://game/penglai_upper.gd").tracked_sections(tree_data,tree_keys+high_keys)
	for key in tree_keys:
		if all_nodes.has(key):trees[key]=all_nodes[key]
	var tab=FileAccess.open(files[2],FileAccess.READ);if not tab or tab.get_length()>8388608 or descs.size()!=ids.size() or trees.size()!=ids.size():return invalid("缺门派原表、重复记录或术名。")
	var cols=tab.get_line().trim_prefix("\uFEFF").strip_edges().split("\t");var ix={}
	for k in ["idType","uLevel","dwCostMp","strUsrOrPet","strAtkSound","strIntoneSound","strAtkEffect","strHitEffect"]:
		if cols.count(k)!=1:return invalid("原技能表列不符。")
		ix[k]=cols.find(k)
	var raw={}
	while tab.get_position()<tab.get_length():
		var line=tab.get_line()
		if line.length()>32000:return invalid("原表行过长。")
		if ix.idType==0 and line.get_slice("\t",0) not in ids:continue
		var r=line.split("\t")
		if r.size()<=maxi(ix.idType,ix.uLevel) or r[ix.idType] not in ids:continue
		if r[ix.uLevel]!="1":
			if sid in [1,3,4,6] and r[ix.uLevel].is_valid_int() and int(r[ix.uLevel]) in range(2,13):
				var k=r[ix.idType]+"/"+r[ix.uLevel];high[k]=[] if high.has(k) else r
			continue
		if raw.has(r[ix.idType]) or r.size()!=cols.size():return invalid("有重复或不齐的一级记录。")
		raw[r[ix.idType]]=r
	for i in ids:
		if not raw.has(i):return invalid("缺真实人物一级技能："+i)
		var f=SKILL[i];var r=raw[i];var m=descs[i];var n=trees[i+"01"]
		var pre=f.pre+"01" if f.pre!="" else "0"
		if m.get("Name")!=f.name or n.get("ClanType")!=str(sid) or n.get("Level")!=str(f.level) or n.get("Page")!=str(f.get("page",1)) or n.get("Pos")!=str(f.pos) or n.get("Precondition0")!=pre or r[ix.dwCostMp]!=str(f.mp) or r[ix.strUsrOrPet]!="U":return invalid("原表：门派、学习等级、前置或耗蓝未匹配。")
		for j in range(1,6):
			if n.get("Precondition"+str(j))!="0":return invalid("出现未兼容的其他前置。")
		for sample in f.tokens:
			if not sample in str(m.get("Explain1","")):return invalid("原一级效果文本未核对。")
		var prices=[]
		for k in ["Money","EMoney","NeedExp"]:
			if not str(n.get(k,"")).is_valid_int() or int(n[k])<0:return invalid("原成本字段不可读。")
			prices.append(int(n[k]))
		rows[i]={"id":i,"name":f.name,"level":f.level,"cost":f.mp,"target_kind":f.t,"hits":1,"description":f.description,"page":int(n.Page),"pos":int(n.Pos),"source_costs":prices,"prerequisite":f.pre,"source_fx":[r[ix.strAtkEffect],r[ix.strHitEffect]],"source_audio":[r[ix.strIntoneSound],r[ix.strAtkSound]]}
		if i=="300005":
			rows[i].refresh_curse=cfg.refresh_curse
			if not cfg.refresh_curse:rows[i].description="让两名敌人的直接伤害降低10%，各持续两个个人行动回合。已有诅咒保留剩余回合，不刷新。"
		if i=="600008":
			rows[i].life_basis=cfg.life_basis;rows[i].fatigue_extra_pct=int(cfg.fatigue_extra_pct)
	if sid==3:
		var path_status=db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"])
		var fs=FileAccess.open(path_status,FileAccess.READ) if path_status!="" else null
		if not fs or fs.get_length()>4*1024*1024:return invalid("缺原法术状态表。")
		var hdr=fs.get_line().trim_prefix("\uFEFF").strip_edges().split("\t");var keys={}
		for k in ["dwSkillID","dwTurnAmount","strStatusName","strStatusEffect","strEventEffect","strNameEffect","eIsGoodStatus"]:
			if hdr.count(k)!=1:return invalid("原法术状态表列不符。")
			keys[k]=hdr.find(k)
		var count=0
		while fs.get_position()<fs.get_length():
			var ln=fs.get_line()
			if ln.length()>32768:return invalid("无效的原状态表行。")
			var entry=ln.split("\t")
			if entry.size()<=keys.dwSkillID:continue
			var key=entry[keys.dwSkillID]
			if key.begins_with("300005") and key!="30000501":
				var known=rank_catalog.status_turns.has(key)
				if known or entry.size()!=hdr.size() or entry[keys.strStatusName]!="化兵咒" or entry[keys.strStatusEffect]!="magic505_2" or entry[keys.strEventEffect]!="NULL" or entry[keys.strNameEffect]!="bufftip_505" or entry[keys.eIsGoodStatus]!="0" or not entry[keys.dwTurnAmount].is_valid_int():rank_catalog.status_turns[key]=-1
				else:rank_catalog.status_turns[key]=int(entry[keys.dwTurnAmount])
				continue
			if key!="30000501":continue
			if entry.size()!=hdr.size() or entry[keys.dwTurnAmount]!="2" or entry[keys.strStatusName]!="化兵咒" or entry[keys.strStatusEffect]!="magic505_2" or entry[keys.strEventEffect]!="NULL" or entry[keys.strNameEffect]!="bufftip_505" or entry[keys.eIsGoodStatus]!="0":return invalid("原化兵咒状态不符。")
			rank_catalog.status_turns[key]=2
			count+=1
		if count!=1:return invalid("失去唯一的化兵咒状态行。")
		files.append(path_status);stamps.append(stamp(path_status))
	if sid in [1,3,4,6]:rank_catalog.parse(self,descs,all_nodes,high,cols,raw)
	if trio:
		var extra=branches.load_branch(self)
		if not extra.is_empty():rows[extra.id]=extra;cfg.fees[extra.id]=extra.branch_fee
		var next=followup.load_followup(self)
		if not next.is_empty():rows[next.id]=next;cfg.fees[next.id]=next.branch_fee
		var free=opening.load_opening(self)
		if not free.is_empty():rows[free.id]=free;cfg.fees[free.id]=free.branch_fee
		if sid==5:
			rank_catalog.parse_wangyue(self);passive_ranks.parse_passive(self)
		for addon in support.load_support(self):rows[addon.id]=addon;cfg.fees[addon.id]=addon.branch_fee
	for addon in assistance.load_assistance(self):rows[addon.id]=addon;cfg.fees[addon.id]=addon.branch_fee
	for addon in injury.load_injury(self):rows[addon.id]=addon;cfg.fees[addon.id]=addon.branch_fee
	for addon in control.load_control(self):rows[addon.id]=addon;cfg.fees[addon.id]=addon.branch_fee
	for addon in family.load_family(self):rows[addon.id]=addon;cfg.fees[addon.id]=addon.branch_fee
	for addon in poison.load_poison(self):rows[addon.id]=addon;cfg.fees[addon.id]=addon.branch_fee
	for addon in limits.load_limits(self):rows[addon.id]=addon;cfg.fees[addon.id]=addon.branch_fee
	for addon in accuracy_skills.load_accuracy(self):rows[addon.id]=addon;cfg.fees[addon.id]=addon.branch_fee
	accuracy_ranks.parse_accuracy(self)
	family_wind.parse_ranks(self)
	shura_dot_ranks.parse_ranks(self)
	for addon in control_followups.load_followups(self):rows[addon.id]=addon;cfg.fees[addon.id]=addon.branch_fee
	zen_condition_ranks.parse_ranks(self)
	control_ranks.parse_ranks(self)
	thunder_ranks.parse_ranks(self)
	var ghost=ghost_curse.parse_curse(self)
	if not ghost.is_empty():rows[ghost.id]=ghost;cfg.fees[ghost.id]=ghost.branch_fee
	var learned_sword=sword.parse_sword(self)
	if not learned_sword.is_empty():rows[learned_sword.id]=learned_sword;cfg.fees[learned_sword.id]=learned_sword.branch_fee
	for addon in advanced_lessons.parse_advanced(self):rows[addon.id]=addon;cfg.fees[addon.id]=addon.branch_fee
	for addon in trap_lessons.parse_traps(self):rows[addon.id]=addon;cfg.fees[addon.id]=addon.branch_fee
	for addon in counter_passives.parse_passives(self):rows[addon.id]=addon;cfg.fees[addon.id]=addon.branch_fee
	var hidden=hidden_guard.parse_hidden(self)
	if not hidden.is_empty():rows[hidden.id]=hidden;cfg.fees[hidden.id]=hidden.branch_fee
	for addon in row_lessons.parse_all(self):rows[addon.id]=addon;cfg.fees[addon.id]=addon.branch_fee
	reward_tiger.parse_ranks(self)
	coop_ranks.parse_coop(self)
	for original in vital_ranks.parse_all(self):rows[original.id]=original;cfg.fees[original.id]=original.branch_fee
	spirit=Spirit.new();var rev=spirit.parse_course(self)
	if not rev.is_empty():rows[rev.id]=rev;cfg.fees[rev.id]=rev.branch_fee
	var thunder=immortal.parse_thunder(self)
	if not thunder.is_empty():rows[thunder.id]=thunder;cfg.fees[thunder.id]=thunder.branch_fee
	var direct=immortal_strikes.parse_root(self)
	if not direct.is_empty():rows[direct.id]=direct;cfg.fees[direct.id]=direct.branch_fee
	for array in array_ranks.parse_all(self):rows[array.id]=array;cfg.fees[array.id]=array.branch_fee
	for array in immortal_arrays.parse_all(self):rows[array.id]=array;cfg.fees[array.id]=array.branch_fee
	var cut=heaven_cut.parse_root(self)
	if not cut.is_empty():rows[cut.id]=cut;cfg.fees[cut.id]=cut.branch_fee
	for damage in immortal_damage.parse_all(self):rows[damage.id]=damage;cfg.fees[damage.id]=damage.branch_fee
	for demon in immortal_demon.parse_all(self):rows[demon.id]=demon;cfg.fees[demon.id]=demon.branch_fee
	for compound in immortal_compound.parse_all(self):rows[compound.id]=compound;cfg.fees[compound.id]=compound.branch_fee
	ghoststep=GhostStep.new()
	var step=ghoststep.load_ghoststep(self)
	if not step.is_empty():rows[step.id]=step;cfg.fees[step.id]=step.branch_fee
	status="%s的%d项一级法术与实际本机资料相符。"%[SCHOOL_NAMES[sid],rows.size()];return {"ok":true,"count":rows.size(),"message":status}
func ready()->bool:
	if rows.is_empty() or BASE_COURSES.get(sid,[]).any(func(id):return not rows.has(id)) or files.size()!=(4 if sid==3 else 3) or files.size()!=stamps.size() or not branches.unchanged(self):return false
	# The optional later skill status source is independent: if it changes
	# only that new action becomes unavailable, already proven courses remain.

	for j in files.size():
		if stamp(files[j])!=stamps[j]:return false
	return true
func supports_rank(id:String)->bool:
	if id==ImmortalDemon.ID:return sid==6
	if id in ImmortalDamage.IDS:return sid==ImmortalDamage.FACT[id].sid
	if id==HeavenCut.ID or id in ArrayRanks.IDS or id in ImmortalArrays.IDS:return sid==1
	if sid==3 and id==GhostCurse.ID:return true
	if sid==4 and id==ThunderRanks.ID:return true
	if sid==3 and id in ControlRanks.IDS:return true
	if sid==4 and id in ZenConditionRanks.IDS:return true
	if sid==3 and id in ShuraDotRanks.IDS:return true
	if id in FamilyWind.SCHOOLS.get(sid,[]):return true
	if id in AccuracySkills.COURSE_IDS.get(sid,[]):return true
	if id in RewardTiger.IDS:return RewardTiger.FACT[id].sid==sid
	if id==Spirit.ID:return sid==3
	if id in OriginalVitals.CURSES:return sid==3
	if id in ImmortalStrikes.IDS:return sid==ImmortalStrikes.FACT[id].sid
	if id in ImmortalCompound.IDS:return sid==3
	if id==Immortal.ID:return sid==6
	if id in RowLessons.IDS:return RowLessons.FACT[id].sid==sid
	if id in AdvancedLessons.IDS:return AdvancedLessons.FACT[id].sid==sid
	if id in TrapLessons.IDS:return sid==5
	if id==CounterLessons.GUARD:return sid==4
	if id==Sword.ID:return sid==1
	if id in CoopRanks.SCHOOL.get(sid,[]):return true
	return (id in MoonRanks.IDS or id==Opening.ID) if sid==5 else sid in [1,3,4,6] and id in BASE_COURSES.get(sid,[])
func rank_for(id:String):return heaven_cut if id==HeavenCut.ID else immortal_arrays if id in ImmortalArrays.IDS else immortal_demon if id==ImmortalDemon.ID else immortal_damage if id in ImmortalDamage.IDS else array_ranks if id in ArrayRanks.IDS else immortal_compound if id in ImmortalCompound.IDS else immortal_strikes if id in ImmortalStrikes.IDS else ghost_curse if sid==3 and id==GhostCurse.ID else thunder_ranks if sid==4 and id==ThunderRanks.ID else control_ranks if sid==3 and id in ControlRanks.IDS else zen_condition_ranks if sid==4 and id in ZenConditionRanks.IDS else shura_dot_ranks if sid==3 and id in ShuraDotRanks.IDS else family_wind if id in FamilyWind.SCHOOLS.get(sid,[]) else accuracy_ranks if id in AccuracySkills.COURSE_IDS.get(sid,[]) else spirit if id==Spirit.ID else vital_ranks if id in OriginalVitals.CURSES else immortal if id==Immortal.ID else reward_tiger if id in RewardTiger.IDS else row_lessons if id in RowLessons.IDS else advanced_lessons if id in AdvancedLessons.IDS else trap_lessons if id in TrapLessons.IDS else counter_passives if id==CounterLessons.GUARD else sword if id==Sword.ID else coop_ranks if id in CoopRanks.SCHOOL.get(sid,[]) else passive_ranks if id==Opening.ID and sid==5 else rank_catalog
func read(p:Dictionary)->Dictionary:
	var known={}
	var sample=p
	if p.get(store_key()) is Dictionary and p[store_key()].get("known") is Dictionary:
		known=p[store_key()].known
		sample=p.duplicate(false);sample[store_key()]=p[store_key()].duplicate(false);sample[store_key()].known={}
		for id in known:
			if not uint(known[id],9 if id in TrapLessons.IDS or id==Spirit.ID else 12 if supports_rank(id) else 1) or int(known[id])<1:return fail("未知等级或门派，不改档。")
			sample[store_key()].known[id]=1
	var v=super.read(sample)
	if not v.ok:return v
	for i in v.known:
		var pre=prerequisite(i)
		if pre!="" and not v.known.has(pre):return fail("存档含有未学前置的术法，原档保留。")
	v.known=known.duplicate();return v
func rank_row(id:String,rk:int)->Dictionary:
	if id==HiddenGuard.ID:return rows.get(id,{}) if rk==1 and hidden_guard.available(self) else {}
	if id==HeavenCut.ID and not heaven_cut.unchanged(self):return {}
	if id in ImmortalArrays.IDS and not immortal_arrays.unchanged(self):return {}
	if id==ImmortalDemon.ID and not immortal_demon.unchanged(self):return {}
	if id in ImmortalDamage.IDS and not immortal_damage.unchanged(self):return {}
	if id in ArrayRanks.IDS and not array_ranks.unchanged(self):return {}
	if sid==3 and id==GhostCurse.ID:return ghost_curse.current(self,rk)
	if id==Spirit.ID:return spirit.levels.get(id,{}).get(rk,{}) if spirit.unchanged(self) else {}
	if id in OriginalVitals.CURSES and (not vital_ranks.unchanged(self) or not vital_ranks.levels.get(id,{}).has(rk)):
		# A previously learned guide-mode I remains readable if upper-rank admission is unavailable.
		return rows.get(id,{}) if rk==1 and limits.unchanged(self) and rows.get(id,{}).get("mp_mode")=="guide_ordinary" else {}
	if id in RewardTiger.IDS and rk>1 and not reward_tiger.unchanged(self):return {}
	if id==Immortal.ID and not immortal.unchanged(self):return {}
	if id in ImmortalStrikes.IDS and not immortal_strikes.unchanged(self):return {}
	if id in ImmortalCompound.IDS and not immortal_compound.unchanged(self):return {}
	if id in RowLessons.IDS and not row_lessons.unchanged(self):return {}
	if id in AdvancedLessons.IDS and not advanced_lessons.unchanged(self,id):return {}
	if id in TrapLessons.IDS and not trap_lessons.unchanged(self):return {}
	if id==CounterLessons.GUARD and not counter_passives.unchanged(self):return {}
	if ControlFollowups.FACT.has(id) and not control_followups.unchanged(self):return {}
	if sid==4 and id==ThunderRanks.ID and rk>1:return thunder_ranks.levels.get(id,{}).get(rk,{}) if thunder_ranks.unchanged(self) else {}
	if sid==3 and id=="300005" and rk>3 and not rank_catalog.current():return {}
	if sid==3 and id in ControlRanks.IDS and rk>1:return control_ranks.levels.get(id,{}).get(rk,{}) if control_ranks.unchanged(self,id) else {}
	if sid==4 and id in ZenConditionRanks.IDS and rk>1:return zen_condition_ranks.levels.get(id,{}).get(rk,{}) if zen_condition_ranks.unchanged(self) else {}
	if AccuracySkills.FACT.has(id):
		if not accuracy_skills.unchanged(self):return {}
		if rk>1:return accuracy_ranks.levels.get(id,{}).get(rk,{}) if accuracy_ranks.unchanged(self) else {}
	if Limits.FACT.has(id) and not limits.unchanged(self):return {}
	if Poison.FACT.has(id) and not poison.unchanged(self):return {}
	if id in ShuraDotRanks.IDS and rk>1:return shura_dot_ranks.levels.get(id,{}).get(rk,{}) if shura_dot_ranks.unchanged(self,id) else {}
	if id==Family.GHOST:
		if rk==1:return family.current_row(self,rows.get(id,{}))
		return family.current_row(self,family_wind.levels.get(id,{}).get(rk,{})) if family_wind.unchanged(self,id) else {}
	if id==FamilyWind.WIND and rk>1:return family_wind.levels.get(id,{}).get(rk,{}) if family_wind.unchanged(self,id) else {}
	if id==GhostStep.ID and (rk!=1 or not ghoststep.unchanged(self)):return {}
	if SchoolControl.FACT.has(id) and not control.unchanged(self):return {}
	if Injury.FACT.has(id) and not injury.unchanged(self):return {}
	if Support.FACT.has(id) and not support.unchanged(self):return {}
	if id==Opening.ID and (not opening.unchanged(self) or (rk>1 and not passive_ranks.unchanged(self))):return {}
	if Followup.FollowData.has(id) and not followup.unchanged(self):return {}
	return rows.get(id,{}) if rk==1 else rank_for(id).levels.get(id,{}).get(rk,{})
func current_row(p:Dictionary,id:String)->Dictionary:
	var s=read(p)
	if not s.ok or not ready() or identity(p)=="other":return {}
	var row=rank_row(id,int(s.known.get(id,0)))
	if id==Immortal.ID and not GodPower.needgod(p,root_dir):return {}
	if id in ImmortalStrikes.IDS and ImmortalStrikes.eligible(p,root_dir,row).is_empty():return {}
	if id==HeavenCut.ID and HeavenCut.eligible(p,root_dir,row).is_empty():return {}
	if id in ImmortalArrays.IDS and ImmortalArrays.eligible(p,root_dir,row).is_empty():return {}
	if id==ImmortalDemon.ID and ImmortalDemon.eligible(p,root_dir,row).is_empty():return {}
	if id in ImmortalDamage.IDS and ImmortalDamage.eligible(p,root_dir,row).is_empty():return {}
	if id in ImmortalCompound.IDS and ImmortalCompound.eligible(p,root_dir,row).is_empty():return {}
	return row.duplicate(true) if not row.is_empty() and int(p.level)>=int(row.level) else {}
func granted(p:Dictionary)->Array:
	var out=[]
	for id in course_ids():
		if not current_row(p,id).is_empty():out.append(id)
	return out
func check(p:Dictionary,id:String)->Dictionary:
	if id==HiddenGuard.ID and (sid!=4 or Role.opening_mode(p)!="adventure" or not hidden_guard.available(self)):return fail("原隐藏防御破坏未准入；明确本机模式才可付费。"+hidden_guard.gap)
	if id==HeavenCut.ID and (not heaven_cut.unchanged(self) or sid!=1):return fail("原破仙斩资料或本机规则未放行："+str(heaven_cut.gap.get(id,"")))
	if id in ImmortalArrays.IDS and (not immortal_arrays.unchanged(self) or (id=="100023" and immortal_arrays.frozen.get("lingxiao_mode")=="strict")):return fail("原仙阵来源或规则未放行。"+str(immortal_arrays.gap.get(id,"")))
	if id==ImmortalDemon.ID and (not immortal_demon.unchanged(self) or immortal_demon.frozen.get("source_mode")=="strict"):return fail("原天魔冲突或来源未放行。"+str(immortal_demon.gap.get(id,"")))
	if id in ImmortalDamage.IDS and (not immortal_damage.unchanged(self) or (id==ImmortalDamage.RAINBOW and immortal_damage.frozen.get("rainbow_mode")=="strict")):return fail("原仙术来源或规则未放行。"+str(immortal_damage.gap.get(id,"")))
	if id in ArrayRanks.IDS and not array_ranks.unchanged(self):return fail("原剑阵/状态/配置已变化，未扣费用。")
	if id==GhostCurse.ID and (sid!=3 or not ghost_curse.unchanged(self)):return fail("原魔神咒、资料版本或本机规则不符。"+str(ghost_curse.gap.get(id,"")))
	if id==Spirit.ID and (Role.opening_mode(p)!="adventure" or not spirit.unchanged(self)):return fail("限修罗本人普通冒险且原资料一致的本机增设操练；不扣费。")
	if id in [Immortal.ID,ImmortalDemon.ID,HeavenCut.ID] or id in ImmortalStrikes.IDS or id in ImmortalCompound.IDS or id in ImmortalDamage.IDS or id in ImmortalArrays.IDS:
		var model=rank_for(id)
		var st=read(p)
		if not st.ok:return st
		if not ready() or identity(p)=="other":return fail("此门派原法术不适用当前本人。")
		if id in [Immortal.ID,ImmortalDemon.ID] and not st.known.has("600007"):return fail("须先学会百影之刃 I。")
		var tier=int(st.known.get(id,0))+1;var row=rank_row(id,tier)
		if row.is_empty():return fail("原阶资料缺失或已到本机核实最高阶。")
		if int(p.level)<int(row.level):return fail("升至%d阶须人物%d级，当前%d级。"%[tier,row.level,p.level])
		var gate=model.learning_gate(p,root_dir,row)
		if not gate.ok:return gate
		var fee=int(cfg.fees[id]) if tier==1 else model.fee(id,tier)
		if fee<0 or p.gold<fee:return fail("需本机传习银 %d 两。"%fee)
		return {"ok":true,"message":"确认支付%d本机银两修习%s%d阶。%s"%[fee,row.name,tier,("实际本机师门贡献%d（%s）"%[row.source_contribution,"将扣除" if model.frozen.consume_contribution else "只验门槛"]) if row.source_contribution>0 else "此阶原贡献要求0。"]}
	if id==GhostStep.ID and not ghoststep.unchanged(self):return fail("鬼影步原资料/本机参数发生变化，未扣费。")
	var r=read(p);if not r.ok:return r
	if id in OriginalVitals.CURSES:
		var tier=int(r.known.get(id,0))+1;var raw=rank_row(id,tier)
		if raw.is_empty():return fail("此阶原资料未核实或已经到顶。")
		if id=="300000" and tier==1 and int(raw.get("gp_cost",0))==500 and GodPower.authority(p,root_dir).is_empty():return fail("原树NeedGod=0；一级实耗500神力。本机仅真实飞升后开放购习，或可显式选历史无神力口径。")
	if id in RowLessons.IDS and not row_lessons.unchanged(self):return fail("原同排/先发状态表已变化。")
	if id in AdvancedLessons.IDS and not advanced_lessons.unchanged(self,id):return fail("本机原持续术状态表已变化。")
	if id in TrapLessons.IDS and not trap_lessons.unchanged(self):return fail("本机原陷阱状态/资源列表已变化。")
	if id==CounterLessons.GUARD and not counter_passives.unchanged(self):return fail("本机金刚原状态表已变化。")
	if ControlFollowups.FACT.has(id) and not control_followups.unchanged(self):return fail("原单控状态表变化，须重新核验。")
	if AccuracySkills.FACT.has(id) and not accuracy_skills.unchanged(self):return fail("原属性术状态变化，须重新核验。")
	if Limits.FACT.has(id) and not limits.unchanged(self):return fail("原上限术状态变化，须重新核验。")
	if Poison.FACT.has(id) and not poison.unchanged(self):return fail("群魔/血毒原状态变化，须重新核验。")
	if Family.FACT.has(id) and not family.unchanged(self):return fail("种族被动原状态变化，须重新核验。")
	if SchoolControl.FACT.has(id) and not control.unchanged(self):return fail("控制术原状态发生变化，须重新核验。")
	if Injury.FACT.has(id) and not injury.unchanged(self):return fail("内伤原状态资料已变，须重新核验。")
	if Support.FACT.has(id) and not support.unchanged(self):return fail("新辅助术原状态表已变化，须重新核验。")
	if id==Opening.ID and not opening.unchanged(self):return fail("开场被动原状态表已变化，须重新核验。")
	if Followup.FollowData.has(id) and not followup.unchanged(self):return fail("后续分支原状态表已变化，须重新核验。")
	if not r.known.has(id) or not supports_rank(id):
		var result=super.check(p,id)
		if not result.ok:return result
		var pre=prerequisite(id)
		if pre!="" and not r.known.has(pre):return fail("须先学会"+skill_name(pre)+" I。")
		return result
	if identity(p)=="other" or not ready():return fail("门派或源资料不符。")
	var tier=int(r.known[id])+1;var row=rank_row(id,tier);var fee=rank_for(id).fee(id,tier)
	if row.is_empty():
		var reason=str(rank_for(id).gap.get(id,"")) if sid in [3,4,5] or id in CoopRanks.SCHOOL.get(sid,[]) or id==Sword.ID or id in RewardTiger.IDS else ""
		return fail("已到本机可核实的最高阶，没有扣银。"+reason)
	if fee<0:return fail("升阶费用未启用。")
	if int(p.level)<row.level:return fail("升至%d阶需人物%d级，当前%d级。"%[tier,row.level,p.level])
	if int(p.gold)<fee:return fail("升阶需%d两，现有%d两。"%[fee,p.gold])
	return {"ok":true,"message":"花%d两，将%s升至%d阶？"%[fee,row.name,tier]}
func quote(p:Dictionary,id:String)->Dictionary:
	var out=super.quote(p,id)
	if out.ok and id==HiddenGuard.ID and not hidden_guard.deep_current(self):pending={};return fail("本机隐藏课程实际源内容变化，重新读取，不扣费。")
	if out.ok and (id in [Immortal.ID,ImmortalDemon.ID,HeavenCut.ID] or id in ImmortalStrikes.IDS or id in ImmortalCompound.IDS or id in ImmortalDamage.IDS or id in ImmortalArrays.IDS):
		var model=rank_for(id)
		var tier=int(pending.known.get(id,0))+1
		var row=rank_row(id,tier);var gate=model.learning_gate(p,root_dir,row)
		if not gate.ok:pending={};return gate
		pending.immortal_gate=gate;pending.immortal_policy=model.frozen.duplicate(true)
	return out
func commit(p:Dictionary,token:int,writer:Callable)->Dictionary:
	if not pending.is_empty() and pending.id==HiddenGuard.ID and not hidden_guard.deep_current(self):pending={};return fail("隐藏课程确认期间实际来源改变，未扣费。")
	if not pending.is_empty() and (pending.id in [Immortal.ID,ImmortalDemon.ID,HeavenCut.ID] or pending.id in ImmortalStrikes.IDS or pending.id in ImmortalCompound.IDS or pending.id in ImmortalDamage.IDS or pending.id in ImmortalArrays.IDS):
		if pending.token!=token:return fail("仙术确认已失效。")
		var q=pending;pending={};var id=str(q.id);var model=rank_for(id);var checked=check(p,id)
		if not checked.ok:return checked
		var st=read(p);var tier=int(q.known.get(id,0))+1;var row=rank_row(id,tier);var gate=model.learning_gate(p,root_dir,row)
		if not gate.ok or not q.has("immortal_gate") or q.immortal_gate!=gate or q.immortal_policy!=model.frozen or p.gold!=q.gold or p.level!=q.level or q.known!=st.known or q.identity!=identity(p):return fail("人物/贡献/仙术资料已变化，请重新确认。")
		var after=p.duplicate(true);var fee=int(cfg.fees[id]) if tier==1 else model.fee(id,tier)
		after.gold=int(p.gold)-fee;var known=q.known.duplicate();known[id]=tier
		after[store_key()]={"v":1,"kind":q.identity,"known":known}
		if int(row.source_contribution)>0 and model.frozen.consume_contribution:
			var balance=gate.ledger.duplicate(true);balance.spent=int(balance.spent)+int(row.source_contribution);after[Credit.KEY]=balance
			if Credit.ledger(after).is_empty():return fail("师门贡献候选无效，未扣。")
		var ack=writer.call(after) if writer.is_valid() else null
		if not ack is Dictionary or ack.get("ok")!=true:return fail("未能原子保存仙术/银/贡献，原档不变。")
		p.gold=after.gold;p[store_key()]=after[store_key()]
		if after.has(Credit.KEY):p[Credit.KEY]=after[Credit.KEY]
		return {"ok":true,"message":"已实际修习%s%d阶；下一场正式普通斗法按真实神力施放。"%[row.name,tier]}
	if pending.is_empty() or pending.token!=token:return fail("确认已失效。")
	if not pending.known.has(pending.id):
		var passive=pending.id==Opening.ID
		var map_passive=pending.id==GhostStep.ID
		var reward_passive=pending.id in Assist.PASSIVE or pending.id==AdvancedLessons.MONEY
		var counter_passive=pending.id in CounterLessons.IDS or pending.id==RowLessons.INITIATIVE
		var local_hidden=pending.id==HiddenGuard.ID
		var q=super.commit(p,token,writer)
		if passive and q.ok:q.message="已学会含沙射影；实际开战时自动触发，不需选择法术。目标数按本机原生宠星级参数。"
		if map_passive and q.ok:q.message="已学会鬼影步；本人返回原图后常驻步行被动生效，不需施法。"
		if local_hidden and q.ok:q.message="已真实支付本机隐藏课程。仅本人普通攻击的基础防御动作倍率可受此本机规则影响；不作为原服明证或主动法术。"
		if counter_passive and q.ok:q.message="已学会本人被动；下一战按实际本机规则生效，不在主动技能栏。"
		if reward_passive and q.ok:q.message="已学会被动；仅实际普通胜利满足技能条件时生效，不在主动法术栏。"
		return q
	var q=pending;pending={};var r=check(p,q.id)
	if not r.ok:return r
	if p.gold!=q.gold or p.level!=q.level or q.known!=read(p).known or q.identity!=identity(p):return fail("状态已变化，请重新预览。")
	var tier=int(q.known[q.id])+1;var after=p.duplicate(true);after.gold=int(p.gold)-rank_for(q.id).fee(q.id,tier);after[store_key()].known[q.id]=tier
	var saved=writer.call(after) if writer.is_valid() else null
	if not saved is Dictionary or saved.get("ok")!=true:return fail("未存好，原等级及银两不变。")
	p.gold=after.gold;p[store_key()]=after[store_key()];return {"ok":true,"message":"%s已升%d阶，下一战生效。"%[rows[q.id].name,tier]}
