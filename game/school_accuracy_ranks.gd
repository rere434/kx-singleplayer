extends "res://game/martial_ranks.gd"
## Six ordinary positive/negative attribute spell grade families; one
## independent real layer per skill, no immortality, copy of I or invented FX.
const Accuracy=preload("res://game/school_accuracy.gd")
const First=preload("res://game/school_accuracy_skills.gd")
const Util=preload("res://game/school_training.gd")
const BASE="res://rules/school_accuracy_ranks.json"
const LOCAL_RANK="user://school_accuracy_ranks.local.json"
const IDS=Accuracy.IDS
const CAP=[2,2,2,3,3,4,4,5,5,5,5,5]
const ACC=[20,25,30,30,35,35,40,40,50,55,60,65]
const SPD=[5,7,9,9,11,11,13,13,15,16,17,18]
const LV={
	"200011":[55,65,75,85,95,105,115,125,135,145,155,165],"200010":[72,82,92,102,112,122,132,142,152,162,172,180],"200009":[116,126,136,146,156,161,166,171,176,177,178,180],
	"300011":[55,65,75,85,95,105,115,125,135,145,155,165],"300010":[76,86,96,106,116,126,136,146,156,163,171,180],"300009":[88,98,108,118,128,138,148,158,168,172,176,180]
}
# The actual local magic cost of cloud-body VI is 10; its keyed original
# explanation and independent official guide both say 100. Only that exact
# conflict can be explicitly interpreted by the user's local rule.
const RAW_MP={
	"200011":[39,46,65,72,97,10,123,140,153,168,180,200],"200010":[50,69,77,102,111,129,146,159,173,190,210,235],"200009":[123,140,153,167,182,186,196,200,210,225,245,270],
	"300011":[26,30,43,48,65,70,82,93,102,120,135,160],"300010":[43,48,65,70,82,93,102,111,121,135,150,180],"300009":[48,65,71,83,94,103,112,122,132,142,152,162]
}
const ATTR_RX={
	"200011":"^消耗([0-9]+)点法力，发动风云玄法，使范围内([0-9]+)名队友闪躲增加([0-9]+)%，持续([0-9]+)回合。$",
	"200010":"^消耗([0-9]+)点法力，发动神目玄法，使范围内([0-9]+)名队友命中增加([0-9]+)%，持续([0-9]+)回合。$",
	"200009":"^消耗([0-9]+)点法力，默念之咒语犹如清风拂过，使范围内([0-9]+)名队友敏捷增加([0-9]+)%，持续([0-9]+)回合。$",
	"300011":"^消耗([0-9]+)点法力，施展迷魂之咒干扰对手，使([0-9]+)个目标的闪躲降低([0-9]+)%。持续([0-9]+)回合。$",
	"300010":"^消耗([0-9]+)点法力，念动咒语扰乱对手心智，使([0-9]+)个目标的命中降低([0-9]+)%，持续([0-9]+)回合。$",
	"300009":"^消耗([0-9]+)点法力，用邪恶的咒语让对手变得迟缓，使([0-9]+)个目标的敏捷降低([0-9]+)%。持续([0-9]+)回合。$"
}
var gap={}
var frozen={}
var stamps=[]
static func cfg()->Dictionary:
	var p=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not p is Dictionary or p.size()!=5 or p.get("schema")!="kx.school-accuracy-ranks/1" or not p.get("pricing") is Dictionary:return {}
	if FileAccess.file_exists(LOCAL_RANK):
		var f=FileAccess.open(LOCAL_RANK,FileAccess.READ)
		if not f or f.get_length()>8192:return {}
		var q=JSON.parse_string(f.get_as_text())
		if not q is Dictionary:return {}
		for k in q:
			if k=="pricing" and q.pricing is Dictionary:
				for id in q.pricing:
					if id not in IDS:return {}
					p.pricing[id]=q.pricing[id]
			elif k in ["enabled","cloud_vi_mp","dream_tail"]:p[k]=q[k]
			else:return {}
	if not p.get("enabled") is bool or not p.enabled or p.get("cloud_vi_mp") not in ["guide_text","client_table","strict"] or p.get("dream_tail") not in ["verified_guide_sequence","strict"] or p.pricing.size()!=IDS.size():return {}
	for id in IDS:
		var a=p.pricing.get(id)
		if not a is Array or a.size()!=2 or not a.all(func(v):return Util.uint(v,50000)):return {}
	return p
static func pct(id:String,n:int)->int:
	return SPD[n] if id in Accuracy.SPEED else [20,25,30,30,35,35,40,40,50,53,56,60][n] if id=="300010" else ACC[n]
static func text_matches(id:String,n:int,txt:String)->bool:
	var rx=RegEx.new();rx.compile(ATTR_RX[id]);var a=rx.search(txt)
	var described=100 if id=="200011" and n==5 else RAW_MP[id][n]
	return a!=null and int(a.get_string(1))==described and int(a.get_string(2))==CAP[n] and int(a.get_string(3))==pct(id,n) and int(a.get_string(4))==CAP[n]
static func texts(raw:String,id:String,mode:String)->Dictionary:
	# Strict to all other sections/keys. The only permitted special case is
	# the original 300011's *exactly* four Explain9 rows with unique recognised
	# numeric tuples in order as independently identified by original raw MP,
	# SkillTree and the official guide. No generic duplicate-key guessing.
	var active=false;var seen=0;var fields={};var tails=[]
	for line in raw.split("\n",false):
		var ln=line.strip_edges()
		if ln.begins_with("["):
			active=ln=="["+id+"]"
			if active:
				seen+=1
				if seen!=1:return {}
			continue
		if not active or not ln.contains("="):continue
		var k=ln.get_slice("=",0);var v=ln.substr(k.length()+1)
		if id=="300011" and k=="Explain9":tails.append(v);continue
		if fields.has(k):return {}
		fields[k]=v
	if seen!=1 or fields.get("Name")!=First.FACT[id].name:return {}
	if id=="300011":
		if tails.size()==1:fields.Explain9=tails[0]
		elif tails.size()==4 and not fields.has("Explain10") and not fields.has("Explain11") and not fields.has("Explain12"):
			for n in 4:
				if not text_matches(id,n+8,tails[n]):return {}
			if mode=="verified_guide_sequence":
				for n in 4:fields["Explain"+str(n+9)]=tails[n]
			fields.dream_duplicate_verified=true
		else:return {}
	return fields
func table(path:String,ids:Array,status:bool,extra_tiers:Dictionary={})->Dictionary:
	var f=FileAccess.open(path,FileAccess.READ) if path!="" else null
	if not f or f.get_length()>8*1024*1024:return {}
	var cols=f.get_line().trim_prefix("\uFEFF").strip_edges().split("\t")
	var required=["dwSkillID","dwTurnAmount","strStatusName","strStatusEffect","strNameEffect","strEventEffect","eIsGoodStatus","dwCard"] if status else ["idType","uLevel","dwCostMp","dwCostGp","dwCostHp","uTarget","uArea","strUsrOrPet","nUsingType","uBatTypeLimit","strAtkEffect","strGScreenEffect","strHitEffect","bHasHit","uHitCount"]
	for k in required:
		if cols.count(k)!=1:return {}
	var unique={}
	for k in cols:
		if unique.has(k):return {}
		unique[k]=true
	var out={}
	while f.get_position()<f.get_length():
		var line=f.get_line()
		if line.length()>32768:return {}
		var ident=line.get_slice("\t",0)
		if (ident.left(6) if status else ident) not in ids:continue
		var a=line.split("\t")
		if a.size()!=cols.size():return {}
		var raw={}
		for i in cols.size():raw[cols[i]]=a[i]
		var id=ident.left(6) if status else ident
		var tier=ident.right(2) if status else str(raw.uLevel)
		if not tier.is_valid_int() or (int(tier) not in range(1,13) and int(tier) not in extra_tiers.get(id,[])):return {}
		var key=id+"%02d"%int(tier)
		if out.has(key):return {}
		out[key]={"raw":raw,"route":{} if status else provenance(cols,a)}
	return out
func unchanged(m)->bool:
	var path=m.db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"])
	return not frozen.is_empty() and frozen==cfg() and stamps.size()==2 and stamps[0]==path and m.stamp(path)==stamps[1] and m.accuracy_skills.unchanged(m)
func parse_accuracy(m)->void:
	frozen=cfg();levels={};limit={};gap={};price={};stamps=[]
	var ids=First.COURSE_IDS.get(m.sid,[])
	if frozen.is_empty() or ids.is_empty():return
	var path=m.db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"])
	var mag=table(m.files[2],ids,false);var stat=table(path,ids,true)
	if mag.is_empty() or stat.is_empty():return
	var keys=[]
	for id in ids:
		for n in range(1,13):keys.append(id+"%02d"%n)
	var tree=m.sections(m.text(m.files[1]),keys);var all_text=m.text(m.files[0]);stamps=[path,m.stamp(path)]
	for id in ids:
		if not m.rows.has(id):continue
		var orig=m.rows[id];levels[id]={};limit[id]=1;price[id]=frozen.pricing[id].duplicate();gap[id]="缺原阶证据"
		var desc=texts(all_text,id,frozen.dream_tail)
		var base=mag.get(id+"01",{});var base_status=stat.get(id+"01",{})
		if desc.is_empty() or base.is_empty() or base_status.is_empty() or base.route!=orig.route_proof or not text_matches(id,0,str(desc.get("Explain1",""))):continue
		for i in range(1,12):
			var rank_=i+1;var key=id+"%02d"%rank_;var mrow=mag.get(key,{});var srow=stat.get(key,{});var nd=tree.get(key,{})
			var txt=str(desc.get("Explain"+str(rank_),""));gap[id]="第%d阶原行、前置、状态或说明未核。"%rank_
			if id=="200011" and i==5 and frozen.cloud_vi_mp=="strict":gap[id]="VI原法术表10MP与原解释/官网100MP冲突；可在开发参数选择。";break
			if id=="300011" and i==8 and desc.get("dream_duplicate_verified",false) and frozen.dream_tail=="strict":gap[id]="IX–XII原说明4个Explain9重复；严格模式止VIII，需显式选择已证官网顺序。";break
			if mrow.is_empty() or srow.is_empty() or not text_matches(id,i,txt):break
			var wd={"Level":str(LV[id][i]),"ClanType":str(m.sid),"Page":str(orig.page),"NeedGod":"0","ClanProffer":"0"}
			for k in 6:wd["Precondition"+str(k)]=str(orig.prerequisite)+"01" if k==0 else id+"%02d"%i if k==1 else "0"
			for k in ["Crystal1","Crystal2","Crystal3","EMoneyLearn","GetType"]:wd[k]="0"
			if not wd.keys().all(func(k):return nd.get(k)==wd[k]) or not str(nd.get("Pos","")).is_valid_int() or int(nd.Pos)!=int(orig.pos):break
			var source_costs=[];var ok=true
			for k in ["Money","EMoney","NeedExp"]:
				if not str(nd.get(k,"")).is_valid_int() or int(nd[k])<0:ok=false;break
				source_costs.append(int(nd[k]))
			var stage=mini(5,ceili(rank_/2.));var suffix="" if stage==1 else "_"+str(stage)
			for k in base.raw:
				var wanted=base.raw[k]
				match k:
					"uLevel":wanted=str(rank_)
					"dwCostMp":wanted=str(RAW_MP[id][i])
					"strAtkEffect","strGScreenEffect":wanted+=suffix
					"strHitEffect":wanted+=(str(stage) if id=="200009" and stage>1 else suffix)
				if mrow.raw.get(k)!=wanted:ok=false
			for k in base_status.raw:
				var want=key if k=="dwSkillID" else str(CAP[i]) if k=="dwTurnAmount" else base_status.raw[k]
				if srow.raw.get(k)!=want:ok=false
			if not ok or mrow.route.is_empty():break
			var cost=100 if id=="200011" and i==5 and frozen.cloud_vi_mp=="guide_text" else RAW_MP[id][i]
			var signed=-pct(id,i) if id in Accuracy.NEGATIVE else pct(id,i)
			var row=orig.duplicate(true)
			row.merge({"rank":rank_,"level":LV[id][i],"cost":cost,"source_mp":RAW_MP[id][i],"mp_mode":frozen.cloud_vi_mp if id=="200011" and i==5 else "source_equal","pct":signed,"percent":signed,"targets":CAP[i],"turns":CAP[i],"route_proof":mrow.route,"source_costs":source_costs,"source_fx":[mrow.raw.strAtkEffect,mrow.raw.strHitEffect],"source_audio":[mrow.raw.strIntoneSound,mrow.raw.strAtkSound],"status_group":srow.raw.strStatusEffect,"tick_group":srow.raw.strEventEffect,"presentation_rank":rank_,"description":"消耗%dMP；最多%d名实际存活目标%s%d%%，持续%d个个人行动回合。"%[cost,CAP[i],"降低" if signed<0 else "提高",absi(signed),CAP[i]]},true)
			if id=="200011" and i==5:row.description+=" 云体VI原Magic=10 / 原文及官网=100；实际采用 "+str(cost)+"。"
			if id=="300011" and i>=8 and desc.get("dream_duplicate_verified",false):row.description+=" 原重复说明键的数值顺序以原法术与官网逐阶核对。"
			if id in Accuracy.SPEED:row.description+=" 本机永久敏捷基数百分比，与绝对敏捷独立；下一轮重排。"
			else:row.description+=" 本机命中/闪躲折合概率百分点，单次抽检，0–100%封顶。"
			levels[id][rank_]=row;limit[id]=rank_
		if limit[id]==12:gap[id]=""
