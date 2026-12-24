extends "res://game/martial_ranks.gd"
const Table=preload("res://game/school_accuracy_ranks.gd")
const Support=preload("res://game/school_support.gd")
const Poison=preload("res://game/school_poison.gd")
const T=preload("res://game/school_training.gd")
const PATH="res://rules/shura_curse_poison_ranks.json"
const OVER="user://shura_curse_poison_ranks.local.json"
const CURSE="300067"
const BLOOD="300042"
const SWARM="300072"
const IDS=[CURSE,BLOOD,SWARM]
const CAP=[2,2,2,3,3,4,4,5,5,5,5,5]
const CURSE_RAW_TURNS=[2,2,2,2,2,2,2,3,3,3,3,3]
const BLOOD_TURNS=[3,3,3,4,4,4,5,5,5,5,5,5]
const BLOOD_CAP=[7000,8000,9000,10000,11000,12000,14000,16000,18000,20000,22000,24000]
const GROUP_DOT=[5,5,6,6,7,7,8,9,10,11,12,13]
const COST={
	CURSE:[15,19,24,29,41,46,63,68,80,100,115,140],
	BLOOD:[32,45,50,67,73,85,96,105,114,130,145,160],
	SWARM:[16,22,30,44,64,72,92,104,120,135,150,170]
}
const PERCENT={
	CURSE:[10,11,12,12,14,16,18,18,20,22,24,25],
	BLOOD:[10,11,12,12,13,14,14,15,16,17,18,19],
	SWARM:[55,56,57,58,59,60,61,62,65,66,67,68]
}
const GROUP_LEVEL=[34,49,64,79,94,109,124,139,154,160,170,180]
const TEXT={
	CURSE:"消耗%d点法力，以魔血腐蚀对手，使%d个目标所受到的伤害增加%d%%。持续%d回合。",
	BLOOD:"消耗%d点法力，施放血毒，令单个目标中毒并造成其总生命%d%%的伤害（上限%d），并在后面的%d回合持续受到此伤害。",
	SWARM:"消耗%d点法力，召唤幻兽或婴儿协助自己，但攻击力只有原来的%d%%，并每回合造成初始伤害%d%%的伤害，持续3回合。出征幻兽或婴儿20星可以攻击3个。"
}
var gap={}
var frozen={}
var path=""
var status_stamp=[]
var support_rules={}
var poison_rules={}
static func cfg()->Dictionary:
	var p=JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not p is Dictionary or p.get("schema")!="kx.shura-curse-poison-ranks/1" or p.size()!=4 or not p.get("pricing") is Dictionary:return {}
	if FileAccess.file_exists(OVER):
		var f=FileAccess.open(OVER,FileAccess.READ)
		if not f or f.get_length()>8192:return {}
		var q=JSON.parse_string(f.get_as_text())
		if not q is Dictionary:return {}
		for k in q:
			if k in ["enabled","curse_duration"]:p[k]=q[k]
			elif k=="pricing" and q.pricing is Dictionary:
				for id in q.pricing:
					if id not in IDS:return {}
					p.pricing[id]=q.pricing[id]
			else:return {}
	if not p.get("enabled") is bool or not p.enabled or p.get("curse_duration") not in ["guide_text","client_state","strict"] or p.pricing.size()!=3:return {}
	for id in IDS:
		var a=p.pricing.get(id)
		if not a is Array or a.size()!=2 or not a.all(func(v):return T.uint(v,50000)):return {}
	return p
func unchanged(m,id:String)->bool:
	return not frozen.is_empty() and frozen==cfg() and m.db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"])==path and m.stamp(path)==status_stamp and (m.support.unchanged(m) and Support.settings()==support_rules if id==CURSE else m.poison.unchanged(m) and Poison.settings()==poison_rules)
func parse_ranks(m)->void:
	frozen=cfg();levels={};limit={};gap={};price={};support_rules=Support.settings();poison_rules=Poison.settings()
	if m.sid!=3 or frozen.is_empty():return
	path=m.db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"]);status_stamp=m.stamp(path)
	var parser=Table.new()
	# Blood has eleven separate raw 81–91 records, not grades 13–23 and
	# none are in this ordinary learning tree. Retain strict table identity
	# but never expose them as ordinary upgrades.
	var extra={BLOOD:Array(range(81,92))}
	var mag=parser.table(m.files[2],IDS,false,extra);var sts=parser.table(path,IDS,true,extra)
	if mag.is_empty() or sts.is_empty():return
	var keys=[]
	for id in IDS:
		for n in range(1,13):keys.append(id+"%02d"%n)
	var tree=m.sections(m.text(m.files[1]),keys);var desc=m.sections(m.text(m.files[0]),IDS)
	for id in IDS:
		if not m.rows.has(id):continue
		var original=m.rows[id];var base=mag.get(id+"01",{});var base_stat=sts.get(id+"01",{})
		levels[id]={};limit[id]=1;gap[id]="缺原术阶证据";price[id]=frozen.pricing[id].duplicate()
		if base.is_empty() or base_stat.is_empty() or base.route!=original.route_proof or desc.get(id,{}).get("Name")!=original.name:continue
		for n in range(2,13):
			var i=n-1;var key=id+"%02d"%n;var raw=mag.get(key,{});var st=sts.get(key,{});var nd=tree.get(key,{})
			gap[id]="原第%d阶术、说明、树或状态不符。"%n
			if raw.is_empty() or st.is_empty():break
			var lv=(33+i*10) if id==CURSE else (44+i*10) if id==BLOOD else GROUP_LEVEL[i]
			var mp=COST[id][i];var pct=PERCENT[id][i];var target=CAP[i] if id==CURSE else 1
			var official_turn=CAP[i] if id==CURSE else BLOOD_TURNS[i] if id==BLOOD else 3
			var source_turn=CURSE_RAW_TURNS[i] if id==CURSE else official_turn
			var exact=TEXT[id]%[mp,target,pct,official_turn] if id==CURSE else TEXT[id]%[mp,pct,BLOOD_CAP[i],official_turn] if id==BLOOD else TEXT[id]%[mp,pct,GROUP_DOT[i]]
			if desc[id].get("Explain"+str(n))!=exact:break
			if id==CURSE and source_turn!=official_turn and frozen.curse_duration=="strict":
				gap[id]="原状态%d回合，原解释及官网%d回合；严格模式在此止阶。"%[source_turn,official_turn];break
			var wanted={"Level":str(lv),"ClanType":"3","Page":str(original.page),"NeedGod":"0","ClanProffer":"0"}
			for j in 6:wanted["Precondition"+str(j)]=original.prerequisite+"01" if j==0 else id+"%02d"%i if j==1 else "0"
			for k in ["Crystal1","Crystal2","Crystal3","EMoneyLearn","GetType"]:wanted[k]="0"
			if not wanted.keys().all(func(k):return nd.get(k)==wanted[k]) or not str(nd.get("Pos","")).is_valid_int() or int(nd.Pos)!=original.pos:break
			var fees=[];var ok=true
			for k in ["Money","EMoney","NeedExp"]:
				if not str(nd.get(k,"")).is_valid_int() or int(nd[k])<0:ok=false;break
				fees.append(int(nd[k]))
			var stage=mini(5,ceili(n/2.));var suffix="" if stage==1 else "_"+str(stage)
			for k in base.raw:
				var val=base.raw[k]
				if k=="uLevel":val=str(n)
				elif k=="dwCostMp":val=str(mp)
				elif k=="strAtkEffect" and id!=SWARM:val+=suffix
				elif k in ["strGroundEffect","strHitEffect"] and id==BLOOD:val+=suffix
				if raw.raw.get(k)!=val:ok=false
			for k in base_stat.raw:
				var val=key if k=="dwSkillID" else str(source_turn) if k=="dwTurnAmount" else ("每回合造成初始伤害%d%%的伤害，持续3回合。"%GROUP_DOT[i]) if id==SWARM and k=="strStatusDesc" else base_stat.raw[k]
				if st.raw.get(k)!=val:ok=false
			if not ok or raw.route.is_empty():break
			var row=original.duplicate(true);var turns=source_turn if id==CURSE and frozen.curse_duration=="client_state" else official_turn
			row.merge({"rank":n,"level":lv,"cost":mp,"percent":pct,"targets":target,"turns":turns,"source_turns":source_turn,"guide_turns":official_turn,"source_costs":fees,"route_proof":raw.route,"presentation_rank":n,"source_fx":[raw.raw.strAtkEffect,raw.raw.strGroundEffect,raw.raw.strHitEffect],"source_audio":[raw.raw.strIntoneSound,raw.raw.strAtkSound],"status_group":st.raw.strStatusEffect,"tick_group":st.raw.strEventEffect,"description":exact},true)
			if id==CURSE:
				row.description="最多%d活敌易伤+%d%%，实际%d个人回合。原状态%d、官网及解释%d；%s。"%[target,pct,turns,source_turn,official_turn,"物理直接伤害" if row.scope=="physical" else "所有直接伤害"]
				row.description+=" 与原火云易伤取较高，不重复叠乘。"
			else:
				row.cap=BLOOD_CAP[i] if id==BLOOD else 0
				row.secondary_pct=pct if id==BLOOD else GROUP_DOT[i]
				row.description+=" 每次只在实际受体上按本机一次减伤原则结算，死亡/清除停止。"
				if id==SWARM:row.description+=" 本机真实主将，星数决定1–3名实际目标；原两拍不双算。"
			levels[id][n]=row;limit[id]=n
		if limit[id]==12:gap[id]=""
