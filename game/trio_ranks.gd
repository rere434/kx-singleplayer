extends "res://game/martial_ranks.gd"
## Two researched lessons; Wangyue intentionally keeps its separate first-grade behavior.
const POLICY="res://rules/trio_rank_policy.json"
const OVERRIDE="user://trio_ranks.local.json"
const IDS=["300005","400028"]
var status_turns={};var gap={}
func load_policy()->void:
	price={};var p=JSON.parse_string(FileAccess.get_file_as_string(POLICY))
	if not p is Dictionary or p.get("schema")!="kx.trio-ranks/1":return
	if FileAccess.file_exists(OVERRIDE):
		var f=FileAccess.open(OVERRIDE,FileAccess.READ)
		if not f or f.get_length()>4096:return
		var add=JSON.parse_string(f.get_as_text());if not add is Dictionary:return
		for k in add:
			if k not in ["enabled","pricing"]:return
			p[k]=add[k]
	if not p.get("enabled") is bool or not p.enabled or not p.get("pricing") is Dictionary or p.pricing.size()!=2:return
	for id in IDS:
		var a=p.pricing.get(id);if not a is Array or a.size()!=2:return
		for n in a:
			if not preload("res://game/school_training.gd").uint(n,50000):return
	price=p.pricing
func parse(m,desc,tree,raw,cols,first)->void:
	levels={};limit={};gap={};load_policy()
	var keys=["idType","uLevel","uArea","dwCostMp","strAtkEffect","strGScreenEffect","strHitEffect","strUsrOrPet"]
	for k in keys:
		if cols.count(k)!=1:return
	var id=m.course_ids()[0];if not id in IDS:return
	var curse=id=="300005";var ex=m.rows[id];var base=first[id];var re=RegEx.new()
	re.compile("^消耗([0-9]+)点法力，以邪恶诅咒化解对手攻势，使([0-9]+)个目标的伤害降低([0-9]+)%。持续([0-9]+)回合[，。]$" if curse else "^消耗([0-9]+)点法力，用武器横扫([0-9]+)个敌人，但伤害只有原来的([0-9]+)%。$")
	levels[id]={};limit[id]=1;gap[id]=""
	for rk in range(2,MAX+1):
		var key=id+"%02d"%rk;var t=tree.get(key,{});var row=raw.get(id+"/"+str(rk),[])
		var required=(5 if curse else 1)+(rk-1)*10
		var ok=t.get("Level")==str(required) and t.get("ClanType")==str(m.sid) and t.get("Page")==str(ex.page) and t.get("Pos")==str(ex.pos) and t.get("Precondition0")==id+"%02d"%(rk-1)
		for k in ["Precondition1","Precondition2","Precondition3","Precondition4","Precondition5","Crystal1","Crystal2","Crystal3","EMoneyLearn","ClanProffer","NeedGod","GetType"]:
			if t.get(k)!="0":ok=false
		for k in ["Money","EMoney","NeedExp"]:
			if not str(t.get(k,"")).is_valid_int() or int(t.get(k,-1))<0:ok=false
		var desc_text=desc[id].get("Explain"+str(rk),"");var mat=re.search(desc_text)
		if not ok or row.size()!=cols.size() or mat==null:gap[id]="本阶前置、门派或原始技能说明不完整";break
		var cost=int(mat.get_string(1));var count=int(mat.get_string(2));var pct=int(mat.get_string(3));var turns=int(mat.get_string(4)) if curse else 0
		if cost<1 or cost>1000 or count<1 or count>5 or pct<1 or pct>100 or row[cols.find("dwCostMp")]!=str(cost):gap[id]="不同原表的法力或计算范围不符";break
		if curse:
			if not status_turns.has(key) or int(status_turns[key])<1:gap[id]="缺少唯一可信的同阶状态行";break
			if turns!=int(status_turns[key]):gap[id]="%d阶：技能说明写%d回合，客户端状态表写%d回合；暂不开该阶。"%[rk,turns,status_turns[key]];break
		# Only source fields with individually understood differences may change.
		var groups=["strAtkEffect","strGScreenEffect","strHitEffect"] if curse else ["strAtkEffect","strHitEffect"]
		var suffix="" if rk<=2 else "_"+str(mini(5,ceili(rk/2.)))
		for i in cols.size():
			if cols[i] in ["uLevel","dwCostMp"]:continue
			if (not curse) and cols[i]=="uArea" and count==3:
				if row[i]!="10501":ok=false
			elif cols[i] in groups:
				if base[i] in ["","NULL","0"] or row[i]!=str(base[i])+suffix:ok=false
			elif row[i]!=base[i]:ok=false
		var proof=provenance(cols,row)
		if not ok or proof.is_empty():gap[id]="本阶轨迹、动作或额外字段与审查不符";break
		var r=ex.duplicate(true);r.rank=rk;r.cost=cost;r.targets=count;r.percent=pct;r.turns=turns;r.level=required;r.route_proof=proof;r.presentation_rank=rk;r.description=desc_text;r.source_costs=[int(t.Money),int(t.EMoney),int(t.NeedExp)]
		levels[id][rk]=r;limit[id]=rk
