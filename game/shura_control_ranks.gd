extends "res://game/martial_ranks.gd"
const Table=preload("res://game/school_accuracy_ranks.gd")
const Branch=preload("res://game/trio_branch_lessons.gd")
const Seals=preload("res://game/school_control.gd")
const Extra=preload("res://game/school_control_followups.gd")
const T=preload("res://game/school_training.gd")
const PATH="res://rules/shura_control_ranks.json"
const OVER="user://shura_control_ranks.local.json"
const MANY=["300526","300027","300028"]
const ONE=["300026","300076","300075"]
const IDS=MANY+ONE
const MANY_CAP=[2,2,3,3,3,4,4,4,5,5,5,5]
const MANY_PERSON=[20,25,30,30,35,40,40,45,45,46,47,48]
const MANY_WILD=[70,75,80,80,85,90,90,95,100,100,100,100]
const MANY_TURNS=[2,2,2,3,3,3,4,4,4,4,4,4]
const ONE_TURNS=[3,3,3,4,4,4,5,5,5,5,5,5]
const SLEEP_RAW_TURNS=[2,2,2,3,3,4,4,5,5,5,5,5]
const SLEEP_PERSON=[60,65,70,70,75,80,80,85,90,92,94,95]
const ONE_PERSON=[50,55,60,60,65,70,70,75,80,82,84,85]
const RAW_MP={
	"300526":[5,15,45,80,115,150,250,350,450,500,550,600],
	"300027":[50,100,150,200,250,300,400,500,600,650,700,750],
	"300028":[150,200,250,300,350,400,500,600,700,800,850,900],
	"300026":[43,48,65,70,82,93,102,111,121,131,141,151],
	"300076":[44,49,66,72,84,95,104,113,123,133,143,153],
	"300075":[46,63,68,80,91,100,109,119,129,139,149,159]
}
const LV={
	"300526":[2,11,21,31,41,51,61,71,81,91,101,111],
	"300027":[27,37,47,57,67,77,87,97,107,117,127,137],
	"300028":[48,58,68,78,88,98,108,118,128,138,148,158],
	"300026":[75,85,95,105,115,125,135,145,155,165,175,180],
	"300076":[79,89,99,109,119,129,139,149,159,165,173,180],
	"300075":[83,93,103,113,123,133,143,153,163,169,175,180]
}
const WORDS={
	"300526":"消耗%d点法力，用密法抽取敌人魂魄，有%d%%几率令%d个人（幻兽或婴儿）昏睡，对怪%d%%，持续%d回合，每回合都有一定几率被挣脱。",
	"300027":"消耗%d点法力，以封印之力，有%d%%几率令%d个人（幻兽或婴儿）石化，对怪%d%%，持续%d回合，每回合都有一定几率被挣脱。",
	"300028":"消耗%d点法力，施展狂啸，有%d%%几率令%d个人（幻兽或婴儿）混乱，对怪%d%%，持续%d回合，每回合都有一定几率被挣脱。",
	"300026":"消耗%d点法力，操控单体目标意识，有%d%%的几率使人（幻兽或婴儿）昏睡，对怪100%%，持续%d回合，每回合都有一定几率被挣脱",
	"300076":"消耗%d法力，释放幽冥之力攻击单体目标，有%d%%的几率令人（幻兽或婴儿）石化，对怪100%%，持续%d回合，每回合都有一定几率被挣脱",
	"300075":"消耗%d点法力，御天魔之力，打击单体目标意志，有%d%%的几率令人（幻兽或婴儿）混乱，对怪100%%，持续%d回合，每回合都有一定几率被挣脱"
}
var frozen={}
var gap={}
var stat_path=""
var stamps=[]
var branch_rules={}
var seal_rules={}
var extra_rules={}
static func cfg()->Dictionary:
	var p=JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not p is Dictionary or p.get("schema")!="kx.shura-control-ranks/1" or p.size()!=4 or not p.get("pricing") is Dictionary:return {}
	if FileAccess.file_exists(OVER):
		var f=FileAccess.open(OVER,FileAccess.READ)
		if not f or f.get_length()>8192:return {}
		var q=JSON.parse_string(f.get_as_text())
		if not q is Dictionary:return {}
		for k in q:
			if k in ["enabled","upper_conflict"]:p[k]=q[k]
			elif k=="pricing" and q.pricing is Dictionary:
				for id in q.pricing:
					if id not in IDS:return {}
					p.pricing[id]=q.pricing[id]
			else:return {}
	if not p.get("enabled") is bool or not p.enabled or p.get("upper_conflict") not in ["inherit_existing","strict"] or p.pricing.size()!=6:return {}
	for id in IDS:
		var a=p.pricing.get(id)
		if not a is Array or a.size()!=2 or not a.all(func(x):return T.uint(x,50000)):return {}
	return p
func unchanged(m,id:String)->bool:
	if frozen.is_empty() or frozen!=cfg() or m.db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"])!=stat_path or m.stamp(stat_path)!=stamps:return false
	return (m.branches.unchanged(m) and Branch.policy()==branch_rules) if id=="300526" else (m.control.unchanged(m) and Seals.settings()==seal_rules) if id in MANY else (m.control_followups.unchanged(m) and Extra.settings()==extra_rules)
func parse_ranks(m)->void:
	frozen=cfg();gap={};levels={};limit={};price={};branch_rules=Branch.policy();seal_rules=Seals.settings();extra_rules=Extra.settings()
	if m.sid!=3 or frozen.is_empty():return
	stat_path=m.db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"]);stamps=m.stamp(stat_path)
	var parser=Table.new();var mag=parser.table(m.files[2],IDS,false);var stat=parser.table(stat_path,IDS,true)
	if mag.is_empty() or stat.is_empty():return
	var keys=[]
	for id in IDS:
		for n in range(1,13):keys.append(id+"%02d"%n)
	var tree=m.sections(m.text(m.files[1]),keys);var desc=m.sections(m.text(m.files[0]),IDS)
	for id in IDS:
		if not m.rows.has(id):continue
		var orig=m.rows[id];var base=mag.get(id+"01",{});var base_stat=stat.get(id+"01",{})
		levels[id]={};limit[id]=1;price[id]=frozen.pricing[id].duplicate();gap[id]="未核原控制等级"
		if base.is_empty() or base_stat.is_empty() or base.route!=orig.route_proof or desc.get(id,{}).get("Name")!=orig.name:continue
		for n in range(2,13):
			var i=n-1;var key=id+"%02d"%n;var raw=mag.get(key,{});var st=stat.get(key,{});var nd=tree.get(key,{})
			gap[id]="原第%d阶教习、法术、说明或状态不符。"%n
			if raw.is_empty() or st.is_empty():break
			var many=id in MANY;var lv=LV[id][i];var raw_mp=RAW_MP[id][i];var guide_mp=(51 if i==0 else 56) if id=="300076" and i<=1 else raw_mp
			var person=MANY_PERSON[i] if many else SLEEP_PERSON[i] if id=="300026" else ONE_PERSON[i]
			var wild=MANY_WILD[i] if many else 100;var targets=MANY_CAP[i] if many else 1
			var guide_turn=MANY_TURNS[i] if many else ONE_TURNS[i];var source_turn=SLEEP_RAW_TURNS[i] if id=="300026" else guide_turn
			var exact=WORDS[id]%[guide_mp,person,targets,wild,guide_turn] if many else WORDS[id]%[guide_mp,person,guide_turn]
			if desc[id].get("Explain"+str(n))!=exact:break
			if frozen.upper_conflict=="strict" and (raw_mp!=guide_mp or source_turn!=guide_turn):
				gap[id]="此阶实际原表与原解释/官网不符；严格上阶模式止前一阶，保留已存等级。";break
			var want={"Level":str(lv),"ClanType":"3","Page":str(orig.page),"NeedGod":"0","ClanProffer":"0"}
			for j in 6:want["Precondition"+str(j)]=id+"%02d"%i if id=="300526" and j==0 else orig.prerequisite+"01" if j==0 else id+"%02d"%i if j==1 and id!="300526" else "0"
			for k in ["Crystal1","Crystal2","Crystal3","EMoneyLearn","GetType"]:want[k]="0"
			if not want.keys().all(func(k):return nd.get(k)==want[k]) or not str(nd.get("Pos","")).is_valid_int() or int(nd.Pos)!=orig.pos:break
			var fees=[];var ok=true
			for k in ["Money","EMoney","NeedExp"]:
				if not str(nd.get(k,"")).is_valid_int() or int(nd[k])<0:ok=false;break
				fees.append(int(nd[k]))
			var stage=mini(5,ceili(n/2.));var suffix="" if stage==1 else "_"+str(stage)
			for k in base.raw:
				var val=base.raw[k]
				if k=="uLevel":val=str(n)
				elif k=="dwCostMp":val=str(raw_mp)
				elif k=="strAtkEffect" or (id=="300526" and k in ["strGroundEffect","strHitEffect"]) or (id not in ["300526","300026"] and k in ["strGScreenEffect","strHitEffect"]):val+=suffix
				if raw.raw.get(k)!=val:ok=false
			for k in base_stat.raw:
				if st.raw.get(k)!=(key if k=="dwSkillID" else str(source_turn) if k=="dwTurnAmount" else base_stat.raw[k]):ok=false
			if not ok or raw.route.is_empty():break
			var cost=guide_mp if id=="300076" and extra_rules.stone_mana_mode=="guide_text" else raw_mp
			var duration=guide_turn if id=="300026" and extra_rules.sleep_duration_mode=="guide_text" else source_turn
			var row=orig.duplicate(true)
			row.merge({"rank":n,"level":lv,"cost":cost,"source_mp":raw_mp,"guide_mp":guide_mp,"person_pct":person,"monster_pct":wild,"targets":targets,"turns":duration,"source_turns":source_turn,"guide_turns":guide_turn,"route_proof":raw.route,"presentation_rank":n,"source_costs":fees,"source_fx":[raw.raw.strAtkEffect,raw.raw.strGroundEffect,raw.raw.strGScreenEffect,raw.raw.strHitEffect],"source_audio":[raw.raw.strIntoneSound,raw.raw.strAtkSound],"status_group":st.raw.strStatusEffect,"tick_group":st.raw.strEventEffect,"description":"本阶%dMP，最多%d实际活敌；人物/拥有宠%d%%，唯一原怪表非拥有敌%d%%，当前%d个个人行动机会。原挣脱概率未证，延用本机独立参数，不产生伤害。"%[cost,targets,person,wild,duration]},true)
			if raw_mp!=guide_mp or source_turn!=guide_turn:row.description+=" 当前采用原有版本选择（原法力%d／文字%d；原状态%d／文字%d）。"%[raw_mp,guide_mp,source_turn,guide_turn]
			levels[id][n]=row;limit[id]=n
		if limit[id]==12:gap[id]=""
