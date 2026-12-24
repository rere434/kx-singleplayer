extends "res://game/martial_ranks.gd"
const Table=preload("res://game/school_accuracy_ranks.gd")
const Follow=preload("res://game/school_control_followups.gd")
const T=preload("res://game/school_training.gd")
const PATH="res://rules/zen_conditional_ranks.json"
const OVER="user://zen_conditional_ranks.local.json"
const IDS=["400306","400304"]
const COST={"400306":[45,50,67,73,85,96,105,114,124,135,150,165],"400304":[63,68,80,91,100,109,119,129,138,150,165,175]}
const BONUS={"400306":[15,20,20,25,25,25,30,30,40,42,44,45],"400304":[15,16,17,18,19,20,21,22,23,24,25,26]}
const LV={"400306":[81,91,101,111,121,131,141,151,161,168,175,180],"400304":[93,103,113,123,133,143,153,163,173,175,177,180]}
const PCT=[110,115,120,125,130,135,140,145,145,145,145,145]
const WORDS={
	"400306":"消耗%d点法力，借佛光之力攻击单个敌人，造成%d%%伤害，对睡眠目标再附加%d%%的伤害。",
	"400304":"消耗%d点法力，禅宗巨力裂星穿石，攻击单个敌人，造成%d%%点伤害，对石化目标再附加%d%%的伤害。"
}
var frozen={}
var gap={}
var status_path=""
var stamps=[]
var condition_rules={}
static func cfg()->Dictionary:
	var p=JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not p is Dictionary or p.size()!=3 or p.get("schema")!="kx.zen-conditional-ranks/1" or not p.get("pricing") is Dictionary:return {}
	if FileAccess.file_exists(OVER):
		var f=FileAccess.open(OVER,FileAccess.READ)
		if not f or f.get_length()>8192:return {}
		var x=JSON.parse_string(f.get_as_text())
		if not x is Dictionary:return {}
		for k in x:
			if k=="enabled":p.enabled=x[k]
			elif k=="pricing" and x.pricing is Dictionary:
				for id in x.pricing:
					if id not in IDS:return {}
					p.pricing[id]=x.pricing[id]
			else:return {}
	if not p.get("enabled") is bool or not p.enabled or p.pricing.size()!=2:return {}
	for id in IDS:
		var a=p.pricing.get(id)
		if not a is Array or a.size()!=2 or not a.all(func(v):return T.uint(v,50000)):return {}
	return p
func unchanged(m)->bool:
	return not frozen.is_empty() and frozen==cfg() and condition_rules==Follow.settings() and m.control_followups.unchanged(m) and m.db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"])==status_path and m.stamp(status_path)==stamps
static func no_new_status(path:String)->bool:
	var f=FileAccess.open(path,FileAccess.READ) if path!="" else null
	if not f or f.get_length()>4*1024*1024:return false
	var header=f.get_line().trim_prefix("\uFEFF").strip_edges().split("\t")
	if header.count("dwSkillID")!=1 or header.find("dwSkillID")!=0:return false
	while f.get_position()<f.get_length():
		var line=f.get_line();if line.length()>32768:return false
		if line.get_slice("\t",0).left(6) in IDS:return false
	return true
func parse_ranks(m)->void:
	frozen=cfg();condition_rules=Follow.settings();gap={};levels={};limit={};price={}
	if m.sid!=4 or frozen.is_empty():return
	status_path=m.db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"]);stamps=m.stamp(status_path)
	if not no_new_status(status_path):return
	# 400304 has a separate 81 raw row without a tree node, never admitted.
	var mag=Table.new().table(m.files[2],IDS,false,{"400304":[81]})
	if mag.is_empty():return
	var keys=[]
	for id in IDS:
		for n in range(1,13):keys.append(id+"%02d"%n)
	var tree=m.sections(m.text(m.files[1]),keys);var desc=m.sections(m.text(m.files[0]),IDS)
	for id in IDS:
		if not m.rows.has(id):continue
		var original=m.rows[id];var base=mag.get(id+"01",{})
		price[id]=frozen.pricing[id].duplicate();levels[id]={};limit[id]=1;gap[id]="原术阶记录未证"
		if base.is_empty() or base.route!=original.route_proof or desc.get(id,{}).get("Name")!=original.name:continue
		for n in range(2,13):
			var i=n-1;var key=id+"%02d"%n;var rec=mag.get(key,{});var nd=tree.get(key,{})
			gap[id]="第%d阶原树、说明或命中源不符。"%n
			if rec.is_empty():break
			var mp=COST[id][i];var pct=PCT[i];var bonus=BONUS[id][i];var lv=LV[id][i]
			if desc[id].get("Explain"+str(n))!=WORDS[id]%[mp,pct,bonus]:break
			var want={"Level":str(lv),"ClanType":"4","Page":str(original.page),"NeedGod":"0","ClanProffer":"0"}
			for j in 6:want["Precondition"+str(j)]=original.prerequisite+"01" if j==0 else id+"%02d"%i if j==1 else "0"
			for k in ["Crystal1","Crystal2","Crystal3","EMoneyLearn","GetType"]:want[k]="0"
			if not want.keys().all(func(k):return nd.get(k)==want[k]) or not str(nd.get("Pos","")).is_valid_int() or int(nd.Pos)!=original.pos:break
			var fees=[];var ok=true
			for k in ["Money","EMoney","NeedExp"]:
				if not str(nd.get(k,"")).is_valid_int() or int(nd[k])<0:ok=false;break
				fees.append(int(nd[k]))
			var stage=mini(5,ceili(n/2.));var suffix="" if stage==1 else "_"+str(stage)
			for k in base.raw:
				var expected=base.raw[k]
				if k=="uLevel":expected=str(n)
				elif k=="dwCostMp":expected=str(mp)
				elif k=="strHitEffect" or (k=="strAtkEffect" and id=="400304"):expected+=suffix
				if rec.raw.get(k)!=expected:ok=false
			if not ok or rec.route.is_empty():break
			var row=original.duplicate(true)
			var effective=pct+bonus if row.bonus_mode=="base_add" else float(pct)*(1.+.01*bonus)
			row.merge({"rank":n,"level":lv,"cost":mp,"percent":pct,"bonus_pct":bonus,"source_costs":fees,"route_proof":rec.route,"presentation_rank":n,"source_fx":[rec.raw.strAtkEffect,rec.raw.strHitEffect],"source_audio":[rec.raw.strIntoneSound,rec.raw.strAtkSound],"description":"消耗%dMP，对一个活敌造成%d%%普通伤。仅当前实际%s状态附加%d%%（本机%s后合计%.2f%%）；未命中不造伤，原术无持续状态。"%[mp,pct,"睡眠" if row.condition=="sleep" else "石化",bonus,"基数相加" if row.bonus_mode=="base_add" else "乘算",float(effective)]},true)
			levels[id][n]=row;limit[id]=n
		if limit[id]==12:gap[id]=""
