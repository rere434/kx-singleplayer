extends RefCounted
## Only source-verified grade chains and their own exact presentation proof.
const MAX=12
const PRICING="res://rules/martial_rank_policy.json"
const LOCAL="user://martial_ranks.local.json"
const COURSE=["100001","100701","600008","600005"]
const RX={
"100001":"^消耗([0-9]+)点法力，布下仙法剑阵，使已方所有人伤害提高([0-9]+)%，但所受伤害增加([0-9]+)%。无克制关系！$",
"100701":"^消耗([0-9]+)点法力，祭起飞剑攻击([0-9]+)个敌人，但伤害只有原来的([0-9]+)%。$",
"600008":"^消耗([0-9]+)点法力、10%生命，竭尽全身之力对敌人连续攻击三次，单次最高造成([0-9]+)%伤害。攻击后下一回合内将无法行动，受到的伤害会增加。$",
"600005":"^消耗([0-9]+)点法力，召唤幻雷从天而降，对([0-9]+)个敌人造成([0-9]+)%的伤害。$"
}
const GROUP={"strIntoneEffect":["intone","caster"],"strIntoneScreenEffect":["intone","screen"],"strAtkEffect":["attack","caster"],"strAtkScreenEffect":["attack","screen"],"strGroundEffect":["hit","ground"],"strGScreenEffect":["hit","screen"],"strDirEffect":["hit","target"],"strHitEffect":["hit","target"],"strHitScreenEffect":["hit","screen"],"strBackEffect":["back","caster"],"strBackScreenEffect":["back","screen"]}
const AUDIO={"strIntoneSound":"intone","strAtkSound":"attack","strHitSound":"hit","strBackSound":"back"}
const ACT=["bHasIntone","uIntoneAction","uIntoneDelay","bHasAtk","uAtkAction","uAtkDelay","bHasFly","uFlyIndex","bHasHit","uHitAction","uHitCount","uHitInterval","bHasBack","uBackAction","uTimeDelayBeforeStart","uNextDelay"]
var levels={};var limit={};var price={}
static func provenance(cols,row)->Dictionary:
	var ix={}
	for k in GROUP.keys()+AUDIO.keys()+ACT:
		if cols.count(k)!=1:return {}
		ix[k]=cols.find(k)
	var act={};var sounds={};var groups=[]
	for k in ACT:act[k]=row[ix[k]]
	for k in GROUP:
		var name=row[ix[k]]
		if name not in ["","NULL","0"]:groups.append({"field":k,"phase":GROUP[k][0],"anchor":GROUP[k][1],"name":name.to_lower()})
	for k in AUDIO:
		var f=row[ix[k]]
		if f not in ["","NULL","0"]:sounds[AUDIO[k]]=f.to_lower().replace("\\","/")
	return {"groups":groups,"actions":act,"sounds":sounds}
static func exact_route(proof:Dictionary,cache:Dictionary)->bool:
	return proof.size()==3 and cache.get("actions")==proof.get("actions") and cache.get("sounds")==proof.get("sounds") and cache.get("groups")==proof.get("groups")
func load_policy()->void:
	price={};var obj=JSON.parse_string(FileAccess.get_file_as_string(PRICING))
	if not obj is Dictionary or obj.get("schema")!="kx.martial-ranks/1":return
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if not f or f.get_length()>4096:return
		var patch=JSON.parse_string(f.get_as_text())
		if not patch is Dictionary:return
		for k in patch:
			if k not in ["enabled","pricing"]:return
			obj[k]=patch[k]
	if not obj.get("enabled") is bool or not obj.enabled or not obj.get("pricing") is Dictionary or obj.pricing.size()!=4:return
	for id in COURSE:
		var a=obj.pricing.get(id)
		if not a is Array or a.size()!=2:return
		for n in a:
			if not preload("res://game/school_training.gd").uint(n,50000):return
	price=obj.pricing
func fee(id:String,tier:int)->int:
	if not price.has(id) or tier<2 or tier>MAX:return -1
	return int(price[id][0])+(tier-2)*int(price[id][1])
func parse(m,desc,tree,raw,cols,first)->void:
	levels={};limit={};load_policy()
	for id in m.course_ids().filter(func(x):return x in COURSE):
		levels[id]={};limit[id]=1
		var base=first[id];var re=RegEx.new();re.compile(RX[id]);var ex=m.rows[id]
		for rk in range(2,MAX+1):
			var t=tree.get(id+"%02d"%rk,{});var row=raw.get(id+"/"+str(rk),[])
			var level=t.get("Level","");var last=ex if rk==2 else levels[id][rk-1]
			if not str(level).is_valid_int() or int(level)<=int(last.level) or int(level)>200 or t.get("ClanType")!=str(m.sid) or t.get("Pos")!=str(ex.pos) or t.get("Page")!=str(ex.page) or row.size()!=cols.size():break
			var pre=[];var expected=[]
			if ex.prerequisite!="":expected.append(ex.prerequisite+"01")
			expected.append(id+"%02d"%(rk-1))
			for j in 6:
				var v=t.get("Precondition"+str(j));if v!="0":pre.append(v)
			if pre!=expected:break
			var ok=true
			for k in ["Crystal1","Crystal2","Crystal3","EMoneyLearn","ClanProffer","NeedGod","GetType"]:
				if t.get(k)!="0":ok=false
			for k in ["Money","EMoney","NeedExp"]:
				if not str(t.get(k,"")).is_valid_int() or int(t.get(k,-1))<0:ok=false
			var line=desc[id].get("Explain"+str(rk),"");var mat=re.search(line)
			if not ok or mat==null:break
			var cost=int(mat.get_string(1));var pct=int(mat.get_string(2));var count=1 if id=="600008" else 4
			if id in ["600005","100701"]:count=pct;pct=int(mat.get_string(3))
			if id=="100001" and pct!=int(mat.get_string(3)):break
			if count<1 or count>4 or pct<1 or pct>100 or cost<1 or cost>1000 or row[cols.find("dwCostMp")]!=str(cost):break
			# In 5670 every non-resource field except area for three-target sword is unchanged.
			# Any unexpected gameplay/animation field blocks ONLY this and higher ranks.
			for i in cols.size():
				if cols[i] in ["uLevel","dwCostMp"]:continue
				if cols[i]=="uArea" and id=="100701" and count==3:
					if row[i]!="10501":ok=false
				elif row[i]!=base[i]:ok=false
			if not ok:break
			var proof=provenance(cols,row);if proof.is_empty():break
			var a=ex.duplicate(true);a.rank=rk;a.presentation_rank=1;a.route_proof=proof;a.description=line;a.level=int(level);a.cost=cost;a.percent=pct;a.targets=count;a.source_costs=[int(t.Money),int(t.EMoney),int(t.NeedExp)];a.requires=expected
			levels[id][rk]=a;limit[id]=rk
