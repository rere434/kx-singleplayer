extends "res://game/martial_ranks.gd"
## Exact continuous ordinary Penglai lesson chains; a known source
## contradiction in Celestial Dew is explicit, and locked by default.
const POLICY="res://rules/school_healing_ranks_policy.json"
const LOCAL_RANK="user://school_healing_ranks.local.json"
const HEAL_IDS=["200020","200024","200007","200032","200083"]
const SPEC={
	"200020":{"levels":[27,37,47,57,67,77,87,97,107,117,127,137],"mp":[18,26,32,40,47,66,73,98,107,119,130,150],"pct":[35,40,45,50,55,60,65,70,75,75,75,75],"cap":[7000,8000,9000,10000,11000,12000,13000,14000,16000,18000,20000,23000],"groups":["strAtkEffect","strHitEffect"],"regex":"^消耗([0-9]+)点法力，施展灵血妙法，恢复单体目标([0-9]+)%的生命，上限([0-9]+)。门派武官大于等于75星时，有一定几率回复100%生命。$"},
	"200024":{"levels":[73,83,93,103,113,123,133,143,153,163,171,180],"mp":[62,69,94,102,121,137,150,164,179,190,200,210],"pct":[18,19,20,20,21,21,22,22,25,26,27,28],"cap":[1500,1600,1800,2000,2200,2400,2600,2800,3000,3200,3400,3600],"groups":["strAtkEffect","strHitEffect"],"regex":"^消耗([0-9]+)点法力，施展玉清妙法，使单体目标每回合恢复生命总值的([0-9]+)%，上限([0-9]+)，持续([0-9]+)回合。$"},
	"200007":{"levels":[33,43,53,63,73,83,93,103,113,123,133,143],"mp":[23,29,37,43,62,69,94,102,121,142,165,190],"pct":[10,11,12,12,14,16,18,18,20,22,24,25],"groups":["strAtkEffect","strGScreenEffect","strHitEffect"],"regex":"^消耗([0-9]+)点法力，法驭仙风护体，使范围内([0-9]+)名队友受到的伤害减少([0-9]+)%，持续([0-9]+)回合。$"},
	"200032":{"levels":[51,61,71,81,91,101,111,121,131,141,151,161],"mp":[34,42,49,68,75,101,109,128,144,155,160,175],"pct":[5,6,8,10,12,14,16,18,20,21,22,23],"groups":["strAtkEffect"],"regex":"^消耗([0-9]+)点法力，施展召魂灵术，复活单体目标，复活后的生命相当于生命总值的([0-9]+)%,携带高于20星的门派武官，星级越高，复活效果越好，80星以上效果一样。$"},
	"200083":{"levels":[94,99,104,109,114,119,124,129,134,139,144,149],"mp":[192,200,208,216,245,253,278,286,304,320,340,360],"pct":[10,11,12,12,13,13,14,14,15,16,17,18],"groups":["strAtkEffect","strHitEffect"],"regex":"^消耗([0-9]+)点法力，施展九天回春大法，致使天降甘露，使([0-9]+)名队友每回合恢复生命总值的([0-9]+)%，持续([0-9]+)回合。$"}
}
const DURATION=[2,2,2,3,3,4,4,5,5,5,5,5]
const TARGETS=[2,2,2,3,3,4,4,5,5,5,5,5]
var gaps={};var decision="strict";var status_path="";var status_stamp={}
func load_policy()->void:
	price={};decision="strict"
	var p=JSON.parse_string(FileAccess.get_file_as_string(POLICY))
	if not p is Dictionary or p.size()!=4 or p.get("schema")!="kx.school-healing-ranks/1" or not p.get("pricing") is Dictionary:return
	if FileAccess.file_exists(LOCAL_RANK):
		var f=FileAccess.open(LOCAL_RANK,FileAccess.READ)
		if not f or f.get_length()>8192:return
		var patch=JSON.parse_string(f.get_as_text())
		if not patch is Dictionary:return
		for k in patch:
			if k=="pricing" and patch.pricing is Dictionary:
				for id in patch.pricing:
					if not id in HEAL_IDS:return
					p.pricing[id]=patch.pricing[id]
			elif k in ["enabled","dew_conflict_mode"]:p[k]=patch[k]
			else:return
	if not p.get("enabled") is bool or p.get("dew_conflict_mode") not in ["strict","client_table","historical_guide"] or p.pricing.size()!=HEAL_IDS.size():return
	for id in HEAL_IDS:
		var charge=p.pricing.get(id)
		if not charge is Array or charge.size()!=2:return
		for x in charge:
			if not preload("res://game/school_training.gd").uint(x,50000):return
	decision=str(p.dew_conflict_mode)
	if p.enabled:price=p.pricing
func unchanged(m)->bool:
	return status_path!="" and m.stamp(status_path)==status_stamp
static func suffix(tier:int)->String:
	var visual=mini(5,(tier+1)/2)
	return "" if visual==1 else "_"+str(visual)
static func source_values(id:String,tier:int,mat:RegExMatch)->Dictionary:
	var d=SPEC[id];var n=tier-1;var pct=int(mat.get_string(3)) if id in ["200007","200083"] else int(mat.get_string(2))
	var count=int(mat.get_string(2)) if id in ["200007","200083"] else 1
	var duration=int(mat.get_string(4)) if id in ["200007","200024","200083"] else 0
	var cap=int(mat.get_string(3)) if id in ["200020","200024"] else 0
	var cost=int(mat.get_string(1));var text_cost=235 if id=="200083" and tier==6 else int(d.mp[n])
	if cost!=text_cost or pct!=int(d.pct[n]) or count!=(int(TARGETS[n]) if id in ["200007","200083"] else 1) or duration!=(int(DURATION[n]) if id in ["200007","200024","200083"] else 0) or cap!=(int(d.cap[n]) if d.has("cap") else 0):return {}
	return {"mp":int(d.mp[n]),"text_mp":cost,"percent":pct,"targets":count,"turns":duration,"cap":cap}
func parse_healing(m)->void:
	levels={};limit={};gaps={};status_path="";status_stamp={};load_policy()
	var desc=m.sections(m.text(m.files[0]),HEAL_IDS);var keys=[]
	for id in HEAL_IDS:
		for k in range(1,MAX+1):keys.append(id+"%02d"%k)
	var tree=preload("res://game/penglai_upper.gd").tracked_sections(m.text(m.files[1]),keys)
	var raw={};var f=FileAccess.open(m.files[2],FileAccess.READ)
	if not f or f.get_length()>8*1024*1024:return
	var cols=f.get_line().trim_prefix("\uFEFF").strip_edges().split("\t")
	for c in ["idType","uLevel","dwCostMp","dwCostGp","uArea"]:
		if cols.count(c)!=1:return
	while f.get_position()<f.get_length():
		var line=f.get_line();if line.length()>32768:return
		if line.get_slice("\t",0) not in HEAL_IDS:continue
		var a=line.split("\t");if a.size()<=cols.find("uLevel"):continue
		var id=a[cols.find("idType")];var grade=a[cols.find("uLevel")]
		if id not in HEAL_IDS or not grade.is_valid_int() or int(grade) not in range(1,MAX+1):continue
		var key=id+"/"+grade;raw[key]=a if not raw.has(key) and a.size()==cols.size() else []
	var path=m.db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"])
	var sf=FileAccess.open(path,FileAccess.READ) if path!="" else null
	if not sf or sf.get_length()>4*1024*1024:return
	var header=sf.get_line().trim_prefix("\uFEFF").strip_edges().split("\t");var statuses={}
	for c in ["dwSkillID","dwTurnAmount","strAddEffect","strEventEffect","strStatusEffect"]:
		if header.count(c)!=1:return
	while sf.get_position()<sf.get_length():
		var line=sf.get_line();if line.length()>32768:return
		var a=line.split("\t");if a.size()<=header.find("dwSkillID"):continue
		var key=a[header.find("dwSkillID")]
		if key in keys:statuses[key]=a if not statuses.has(key) and a.size()==header.size() else []
	for id in HEAL_IDS:
		if not m.rows.has(id):continue
		var ex=m.rows[id];var spec=SPEC[id];levels[id]={};limit[id]=1;gaps[id]=""
		var base=raw.get(id+"/1",[]);var original=statuses.get(id+"01",[]);var rx=RegEx.new();rx.compile(spec.regex)
		if base.size()!=cols.size() or original.size()!=header.size() or not desc.has(id) or provenance(cols,base)!=ex.route_proof:
			gaps[id]="原一级字段、状态或实际原路由缺失。";continue
		var first=rx.search(str(desc[id].get("Explain1","")));var vv=source_values(id,1,first) if first!=null else {}
		if vv.is_empty() or int(ex.percent)!=int(vv.percent) or int(ex.level)!=int(spec.levels[0]) or int(ex.cost)!=int(vv.mp) or int(ex.targets)!=int(vv.targets):
			gaps[id]="原一级说明与现行技能机制不符。";continue
		for tier in range(2,MAX+1):
			var r=raw.get(id+"/"+str(tier),[]);var skey=id+"%02d"%tier;var nd=tree.get(skey,{})
			var text_=str(desc[id].get("Explain"+str(tier),""));var mat=rx.search(text_)
			var value=source_values(id,tier,mat) if mat!=null else {}
			if r.size()!=cols.size() or value.is_empty():gaps[id]="第%d阶唯一原记录或说明冲突。"%tier;break
			var expect=[str(ex.prerequisite)+"01",id+"%02d"%(tier-1)];var pre=[];var ok=true
			for z in 6:
				var x=nd.get("Precondition"+str(z))
				if x==null:ok=false
				elif x!="0":pre.append(x)
			if not ok or pre!=expect or nd.get("ClanType")!="2" or nd.get("Level")!=str(spec.levels[tier-1]) or nd.get("Page")!=str(ex.page) or not str(nd.get("Pos","")).is_valid_int() or int(nd.Pos)!=int(ex.pos):
				gaps[id]="第%d阶原级/位置/连贯前置不符。"%tier;break
			for k in ["Crystal1","Crystal2","Crystal3","EMoneyLearn","ClanProffer","NeedGod","GetType"]:
				if nd.get(k)!="0":ok=false
			var fees=[]
			for k in ["Money","EMoney","NeedExp"]:
				if not str(nd.get(k,"")).is_valid_int() or int(nd.get(k,-1))<0:ok=false;break
				fees.append(int(nd[k]))
			if not ok:gaps[id]="第%d阶原额外门槛未核实。"%tier;break
			var tail=suffix(tier)
			for i in cols.size():
				var want=base[i];var col=cols[i]
				if col=="uLevel":want=str(tier)
				elif col=="dwCostMp":want=str(value.mp)
				elif col in spec.groups:want+=tail
				elif col=="uArea" and id=="200083":want={2:"10401",3:"10501",4:"10801",5:"10901"}[value.targets]
				if r[i]!=want:ok=false;break
			var proof=provenance(cols,r)
			if not ok or proof.is_empty():gaps[id]="第%d阶原路由、法力或其它字段有未解释差异。"%tier;break
			var rec=statuses.get(skey,[])
			var nonpersistent_missing=id=="200020" and tier>=10 and not statuses.has(skey)
			if not nonpersistent_missing:
				if rec.size()!=header.size():gaps[id]="第%d阶缺真实原状态。"%tier;break
				for j in header.size():
					var want=original[j];var col=header[j]
					if col=="dwSkillID":want=skey
					elif col=="dwTurnAmount":want=str(value.turns)
					elif id=="200083" and col=="strAddEffect":want+=tail
					if rec[j]!=want:ok=false;break
				if not ok:gaps[id]="第%d阶原状态或持续回合冲突。"%tier;break
			if id=="200083" and tier==6 and decision=="strict":
				gaps[id]="第VI阶本机原法术253MP与原指南/原文本235MP冲突；X–XII原指南另列3000上限、原文本未列。默认严格只至V，明确选择原法术表或历史官网才继续。";break
			var n=ex.duplicate(true);var cost=int(value.mp);var cap=int(value.cap)
			if id=="200083" and decision=="historical_guide":
				cost=int(value.text_mp)
				if tier>=10:cap=3000
			n.merge({"rank":tier,"level":int(spec.levels[tier-1]),"cost":cost,"percent":int(value.percent),"targets":int(value.targets),"turns":int(value.turns),"description":text_,"source_costs":fees,"route_proof":proof,"presentation_rank":tier,"requires":expect,"state_omitted":nonpersistent_missing},true)
			if id=="200020":
				n.heal_cap=cap;n.description+=" 原75星武官额外效果未证；仅按实际血量，上限不溢出。"
				if nonpersistent_missing:n.description+=" 本机原即刻治疗第%d阶无持久状态行；不伪造状态。"%tier
			if id in ["200024","200083"]:
				n.cap=cap;n.status_group="buff_624";n.tick_group="magic_200024"
				n.description+=" 个人回合，原同体两HoT叠加按本机规则。"
				if id=="200083":
					n.dew_conflict_mode=decision;n.source_mp=int(value.mp);n.guide_mp=int(value.text_mp)
					if tier==6:n.description+=" 本机明确选择原法术表253MP或历史指南235MP（当前%dMP）。"%cost
					if tier>=10:n.description+=" 官网与本机文字上限冲突；当前选择%d（0表示本机文字未列上限）。"%cap
			if id=="200032":n.description+=" 原武官额外复活幅度未证，基础百分比，保留同一真实尸体。"
			if id=="200007":n.description+=" 本机有效在场友方、选中邻近，真实直接承伤一次减损。"
			levels[id][tier]=n;limit[id]=tier
	status_path=path;status_stamp=m.stamp(path)
