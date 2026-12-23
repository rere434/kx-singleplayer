extends "res://game/martial_ranks.gd"
## Original dual complete 5670 chains. Source visual tiers are 3/4/5
## (not the skill grade number); never use a different group's cache.
const POLICY="res://rules/wangyue_ranks_policy.json"
const LOCAL_RANK="user://wangyue_ranks.local.json"
const IDS=["501001","501003"]
const SPEC={
	"501001":{"levels":[2,11,21,31,41,51,61,71,81,91,101,111],"costs":[1,6,13,20,28,34,42,49,68,75,90,100],"percents":[50,51,52,53,54,55,56,57,60,61,62,63],
		"area":"10401","target":"4","hits":"3","interval":"150","groups":{"strAtkEffect":"magic_501001_3","strHitEffect":"magic_lhj_hit_3"}},
	"501003":{"levels":[15,25,35,45,55,65,75,85,95,105,115,125],"costs":[7,11,16,21,26,30,43,48,65,75,90,110],"percents":[105,108,111,114,118,122,126,130,135,136,137,138],
		"area":"0","target":"1","hits":"5","interval":"150","groups":{"strAtkEffect":"magic_wjcx_arrow_3"}}
}
var gap={}
func load_policy()->void:
	price={}
	var p=JSON.parse_string(FileAccess.get_file_as_string(POLICY))
	if not p is Dictionary or p.size()!=3 or p.get("schema")!="kx.wangyue-ranks/1" or not p.get("pricing") is Dictionary:return
	if FileAccess.file_exists(LOCAL_RANK):
		var f=FileAccess.open(LOCAL_RANK,FileAccess.READ)
		if not f or f.get_length()>4096:return
		var q=JSON.parse_string(f.get_as_text())
		if not q is Dictionary:return
		for k in q:
			if k=="enabled":p.enabled=q.enabled
			elif k=="pricing" and q.pricing is Dictionary:
				for id in q.pricing:
					if not id in IDS:return
					p.pricing[id]=q.pricing[id]
			else:return
	if not p.get("enabled") is bool or not p.enabled or p.pricing.size()!=IDS.size():return
	for id in IDS:
		var a=p.pricing.get(id)
		if not a is Array or a.size()!=2:return
		for n in a:
			if not preload("res://game/school_training.gd").uint(n,50000):return
	price=p.pricing
func parse_wangyue(m)->void:
	levels={};limit={};gap={};load_policy()
	var desc=m.sections(m.text(m.files[0]),IDS)
	var k=[]
	for id in IDS:
		for n in range(1,MAX+1):k.append(id+"%02d"%n)
	var tree=preload("res://game/penglai_upper.gd").tracked_sections(m.text(m.files[1]),k)
	var raw={};var f=FileAccess.open(m.files[2],FileAccess.READ)
	if not f or f.get_length()>8388608:return
	var cols=f.get_line().trim_prefix("\uFEFF").strip_edges().split("\t")
	for c in ["idType","uLevel","uArea","uTarget","dwCostMp","strUsrOrPet","uAtkAction","bHasHit","uHitCount","uHitInterval","strAtkEffect","strHitEffect"]:
		if cols.count(c)!=1:return
	while f.get_position()<f.get_length():
		var line=f.get_line()
		if line.length()>32768:return
		var a=line.split("\t")
		if a.size()<=maxi(cols.find("idType"),cols.find("uLevel")):continue
		var id=a[cols.find("idType")];var grade=a[cols.find("uLevel")]
		if not id in IDS or not grade.is_valid_int() or int(grade) not in range(1,MAX+1):continue
		var key=id+"/"+grade
		raw[key]=a if not raw.has(key) and a.size()==cols.size() else []
	for id in IDS:
		if not m.rows.has(id):continue
		var ex=m.rows[id];var spec=SPEC[id]
		levels[id]={};limit[id]=1;gap[id]=""
		var base=raw.get(id+"/1",[])
		if base.size()!=cols.size() or not desc.has(id):
			gap[id]="缺唯一完整一级原法术与说明";continue
		var ok=true
		for key in {"uTarget":spec.target,"uArea":spec.area,"strUsrOrPet":"U","uAtkAction":"751","bHasHit":"1","uHitCount":spec.hits,"uHitInterval":spec.interval,"dwCostMp":str(spec.costs[0])}:
			var want={"uTarget":spec.target,"uArea":spec.area,"strUsrOrPet":"U","uAtkAction":"751","bHasHit":"1","uHitCount":spec.hits,"uHitInterval":spec.interval,"dwCostMp":str(spec.costs[0])}
			if base[cols.find(key)]!=want[key]:ok=false
		for field in spec.groups:
			if base[cols.find(field)]!=spec.groups[field]:ok=false
		var proof=provenance(cols,base)
		if not ok or proof.is_empty():gap[id]="一级原法术动作或原组不符";continue
		ex.merge({"rank":1,"cost":spec.costs[0],"targets":2 if id=="501001" else 1,"percent":spec.percents[0],"route_proof":proof,"presentation_rank":1},true)
		var re=RegEx.new();re.compile("^消耗([0-9]+)点法力，以六合之力发出箭群攻击([0-9]+)个敌人，但伤害只有原来的([0-9]+)%。$" if id=="501001" else "^消耗([0-9]+)点法力，以纯熟的箭技向单个敌人发出数枚箭矢，造成([0-9]+)%伤害。$")
		for tier in range(2,MAX+1):
			var r=raw.get(id+"/"+str(tier),[]);var nd=tree.get(id+"%02d"%tier,{})
			var target_count=3 if id=="501001" and tier>=4 else 2 if id=="501001" else 1
			var text_=str(desc[id].get("Explain"+str(tier),""));var mat=re.search(text_)
			if r.size()!=cols.size() or mat==null:gap[id]="第%d阶缺原说明或唯一法术记录。"%tier;break
			var expect=[id+"%02d"%(tier-1)] if id=="501001" else ["50100101",id+"%02d"%(tier-1)]
			var pre=[];ok=true
			for j in 6:
				var v=nd.get("Precondition"+str(j))
				if v==null:ok=false
				elif v!="0":pre.append(v)
			if pre!=expect or nd.get("ClanType")!="5" or nd.get("Level")!=str(spec.levels[tier-1]) or nd.get("Page")!=str(ex.page) or nd.get("Pos")!=str(ex.pos) or not ok:gap[id]="第%d阶真实等级或前置链不符。"%tier;break
			for field in ["Crystal1","Crystal2","Crystal3","EMoneyLearn","ClanProffer","NeedGod","GetType"]:
				if nd.get(field)!="0":ok=false
			var fees=[]
			for field in ["Money","EMoney","NeedExp"]:
				if not str(nd.get(field,"")).is_valid_int() or int(nd.get(field,-1))<0:ok=false;break
				fees.append(int(nd[field]))
			var cost=int(mat.get_string(1));var percent=int(mat.get_string(3 if id=="501001" else 2))
			if cost!=spec.costs[tier-1] or percent!=spec.percents[tier-1] or (id=="501001" and int(mat.get_string(2))!=target_count) or not ok:
				gap[id]="第%d阶原说明数值或未实现学费字段不符。"%tier;break
			var visual=3 if tier<=4 else 4 if tier<=8 else 5
			for i in cols.size():
				var key=cols[i];var wanted=base[i]
				if key=="uLevel":wanted=str(tier)
				elif key=="dwCostMp":wanted=str(cost)
				elif id=="501001" and key=="uArea" and tier>=4:wanted="10501"
				elif spec.groups.has(key):wanted=str(spec.groups[key]).trim_suffix("_3")+"_"+str(visual)
				if r[i]!=wanted:ok=false;break
			proof=provenance(cols,r)
			if not ok or proof.is_empty():gap[id]="第%d阶原路由、时序或其他字段有未解释差异。"%tier;break
			var n=ex.duplicate(true)
			n.merge({"rank":tier,"level":spec.levels[tier-1],"cost":cost,"targets":target_count,"percent":percent,"description":text_,"source_costs":fees,"route_proof":proof,"presentation_rank":tier,"requires":expect},true)
			if id=="501001" and tier==10:n.description+=" 本机5670原技能树91级；官网指南列81级，按本机版。"
			levels[id][tier]=n;limit[id]=tier
