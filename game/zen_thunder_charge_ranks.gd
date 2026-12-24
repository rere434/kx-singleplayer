extends "res://game/martial_ranks.gd"
## Only the twelve native learning rows, each has a charge (not a release) media route.
const ID="400020"
const Table=preload("res://game/school_accuracy_ranks.gd")
const First=preload("res://game/trio_followup_lessons.gd")
const Util=preload("res://game/school_training.gd")
const PATH="res://rules/zen_thunder_charge_ranks.json"
const OVER="user://zen_thunder_charge_ranks.local.json"
const MP=[23,29,37,43,62,69,94,102,121,130,140,150]
const SPD=[30,35,40,45,50,60,70,80,100,110,120,130]
const VALUE=[130,160,190,220,180,190,200,210,220,222,224,225]
var frozen={}
var old_policy={}
var gap={}
var status_path=""
var status_stamp=[]
static func cfg()->Dictionary:
	var p=JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not p is Dictionary or p.size()!=3 or p.get("schema")!="kx.zen-thunder-ranks/1":return {}
	if FileAccess.file_exists(OVER):
		var f=FileAccess.open(OVER,FileAccess.READ)
		if not f or f.get_length()>8192:return {}
		var q=JSON.parse_string(f.get_as_text())
		if not q is Dictionary:return {}
		for k in q:
			if k not in ["enabled","pricing"]:return {}
			p[k]=q[k]
	if not p.get("enabled") is bool or not p.enabled or not p.get("pricing") is Array or p.pricing.size()!=2 or not p.pricing.all(func(v):return Util.uint(v,50000)):return {}
	return p
func unchanged(m)->bool:
	return not frozen.is_empty() and frozen==cfg() and old_policy==First.settings() and m.followup.unchanged(m) and status_path==m.db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"]) and status_stamp==m.stamp(status_path)
func parse_ranks(m):
	frozen=cfg();old_policy=First.settings();levels={};limit={};price={};gap={}
	if m.sid!=4 or not m.rows.has(ID):return
	limit[ID]=1;gap[ID]="上阶本机配置未开放或原资料不同。"
	if frozen.is_empty():return
	var orig=m.rows[ID];var parser=Table.new();status_path=m.db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"]);status_stamp=m.stamp(status_path)
	var mag=parser.table(m.files[2],[ID],false,{ID:[89]});var st=parser.table(status_path,[ID],true,{ID:[89]})
	var keys=[]
	for n in range(1,13):keys.append(ID+"%02d"%n)
	var desc=m.sections(m.text(m.files[0]),[ID]).get(ID,{});var tr=m.sections(m.text(m.files[1]),keys)
	var b=mag.get(ID+"01",{});var bs=st.get(ID+"01",{})
	if b.is_empty() or bs.is_empty() or b.route!=orig.route_proof or bs.raw.strStatusEffect!="Magic400020_StatusLast" or bs.raw.strEventEffect!="NULL" or bs.raw.dwTurnAmount!="0" or desc.get("Name")!=orig.name:return
	price[ID]=frozen.pricing.duplicate();levels[ID]={}
	for n in range(2,13):
		var i=n-1;var key=ID+"%02d"%n
		gap[ID]="第%d阶原树、法术、文本或状态未唯一匹配。"%n
		var mx=mag.get(key,{});var sx=st.get(key,{});var nd=tr.get(key,{})
		if mx.is_empty() or sx.is_empty():break
		var word="消耗%d点法力，雷霆般迅猛的攻击单个敌人，需要蓄气1回合，下一回合攻击时增加自己%d%%的敏捷并造成%d%s伤害。"%[MP[i],SPD[i],VALUE[i],"点" if n<=4 else "%的"]
		if desc.get("Explain"+str(n))!=word:break
		var wanted={"Level":str(33+i*10),"ClanType":"4","Page":"1","Pos":"15","Precondition0":"40002701","Precondition1":ID+"%02d"%i,"Precondition2":"0","Precondition3":"0","Precondition4":"0","Precondition5":"0","NeedGod":"0","ClanProffer":"0","Crystal1":"0","Crystal2":"0","Crystal3":"0","EMoneyLearn":"0","GetType":"0"}
		if not wanted.keys().all(func(k):return nd.get(k)==wanted[k]):break
		var fees=[];var ok=true
		for k in ["Money","EMoney","NeedExp"]:
			if not str(nd.get(k,"")).is_valid_int() or int(nd[k])<0:ok=false;break
			fees.append(int(nd[k]))
		var stage=mini(5,ceili(n/2.));var suffix="" if stage==1 else "_"+str(stage)
		for k in b.raw:
			var w=b.raw[k]
			if k=="uLevel":w=str(n)
			elif k=="dwCostMp":w=str(MP[i])
			elif k=="strHitEffect":w+=suffix
			if mx.raw.get(k)!=w:ok=false
		for k in bs.raw:
			if sx.raw.get(k)!=(key if k=="dwSkillID" else bs.raw[k]):ok=false
		if not ok or mx.route.is_empty():break
		var row=orig.duplicate(true)
		row.merge({"rank":n,"presentation_rank":n,"level":33+i*10,"cost":MP[i],"charge_speed_pct":SPD[i],"charge_flat":VALUE[i] if n<=4 else 0,"charge_total_pct":VALUE[i] if n>=5 else 0,"charge_mode":old_policy.thunder_damage_mode if n<=4 else "percent_total","source_costs":fees,"route_proof":mx.route,"source_fx":[mx.raw.strAtkEffect,mx.raw.strHitEffect],"source_audio":[mx.raw.strIntoneSound,mx.raw.strAtkSound],"status_group":sx.raw.strStatusEffect,"tick_group":sx.raw.strEventEffect,"source_turns":0,"description":"消耗%dMP蓄气1回合；下一实际本人行动敏捷+%d%%，单体释放%s（原释放媒体未证）。"%[MP[i],SPD[i],("额外%d点"%VALUE[i] if old_policy.thunder_damage_mode=="extra" else "合计%d点"%VALUE[i]) if n<=4 else "合计%d%%"%VALUE[i]]},true)
		levels[ID][n]=row;limit[ID]=n
	if limit[ID]==12:gap[ID]=""
