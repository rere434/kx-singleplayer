extends "res://game/martial_ranks.gd"
## Four source-complete continuous active skill families. Every upper
## grade is checked against tree, text, actual mana value and all original
## magic columns. An unexplained change only truncates that source chain.
const POLICY="res://rules/school_coop_ranks_policy.json"
const LOCAL_RANK="user://school_coop_ranks.local.json"
const RANK_IDS=["100007","600007","600003","500052"]
const SCHOOL={1:["100007"],5:["500052"],6:["600007","600003"]}
const SPEC={
	"500052":{"levels":[34,49,64,79,94,109,124,139,154,169,184,199],"mp":[18,25,39,51,64,72,92,104,120,140,160,180],"damage":[30,31,32,33,34,35,36,37,40,41,42,43],"regex":"^消耗([0-9]+)点法力，幻兽或婴儿发动迅猛影袭协助攻击2个敌人，但攻击力只有原来的([0-9]+)%。出征幻兽或婴儿10星可以攻击3个单位，20星4个，40星5个，60星6个，80星7个。$"},
	"100007":{"levels":[34,49,64,79,94,109,124,139,154,160,170,180],"mp":[18,25,39,51,64,72,92,104,120,140,160,180],"damage":[30,31,32,33,34,35,36,37,40,41,42,43],"regex":"^消耗([0-9]+)点法力，施展玄妙奇异的驭兽术，召唤幻兽或婴儿一起进攻，但攻击力只有原来的([0-9]+)%。出征幻兽或婴儿10星可以攻击3个单位，20星4个，40星5个，60星6个，80星7个。$"},
	"600007":{"levels":[38,48,58,68,78,88,98,108,118,128,138,148],"mp":[18,25,39,51,64,72,92,104,120,140,160,180],"damage":[25,27,29,31,33,35,37,39,41,43,45,47],"regex":"^消耗([0-9]+)点法力，召唤无数影刃刺穿敌人，造成([0-9]+)%伤害。攻击数量根据主将星级而定：出征幻兽10星可以攻击3个单位，20星4个，40星5个，60星6个，80星7个。$"},
	"600003":{"levels":[76,86,96,106,116,126,136,146,156,166,176,186],"mp":[85,100,115,130,145,160,175,190,205,220,235,250],"damage":[100,105,105,110,110,115,115,120,120,125,125,130],"drain":[5,5,7,7,9,9,11,11,13,13,15,15],"regex":"^消耗([0-9]+)点法力，对单个敌人造成([0-9]+)%的伤害，并恢复所造成伤害([0-9]+)%的生命。$"}
}
var gap={}
func load_policy()->void:
	price={};var p=JSON.parse_string(FileAccess.get_file_as_string(POLICY))
	if not p is Dictionary or p.size()!=3 or p.get("schema")!="kx.school-coop-ranks/1" or not p.get("pricing") is Dictionary:return
	if FileAccess.file_exists(LOCAL_RANK):
		var f=FileAccess.open(LOCAL_RANK,FileAccess.READ)
		if not f or f.get_length()>8192:return
		var q=JSON.parse_string(f.get_as_text())
		if not q is Dictionary:return
		for k in q:
			if k=="enabled":p.enabled=q.enabled
			elif k=="pricing" and q.pricing is Dictionary:
				for id in q.pricing:
					if id not in RANK_IDS:return
					p.pricing[id]=q.pricing[id]
			else:return
	if not p.get("enabled") is bool or not p.enabled or p.pricing.size()!=RANK_IDS.size():return
	for id in RANK_IDS:
		var a=p.pricing.get(id)
		if not a is Array or a.size()!=2:return
		for v in a:
			if not preload("res://game/school_training.gd").uint(v,50000):return
	price=p.pricing
func parse_coop(m)->void:
	levels={};limit={};gap={};load_policy()
	var ids=SCHOOL.get(m.sid,[])
	if ids.is_empty():return
	var desc=m.sections(m.text(m.files[0]),ids);var keys=[]
	for id in ids:
		for i in range(1,MAX+1):keys.append(id+"%02d"%i)
	var tree=preload("res://game/penglai_upper.gd").tracked_sections(m.text(m.files[1]),keys)
	var raw={};var f=FileAccess.open(m.files[2],FileAccess.READ)
	if not f or f.get_length()>8*1024*1024:return
	var cols=f.get_line().trim_prefix("\uFEFF").strip_edges().split("\t")
	for c in ["idType","uLevel","dwCostMp"]:
		if cols.count(c)!=1:return
	while f.get_position()<f.get_length():
		var line=f.get_line();if line.length()>32768:return
		if line.get_slice("\t",0) not in ids:continue
		var a=line.split("\t");if a.size()<=cols.find("uLevel"):continue
		var id=a[cols.find("idType")];var tier=a[cols.find("uLevel")]
		if id not in ids or not tier.is_valid_int() or int(tier) not in range(1,MAX+1):continue
		var k=id+"/"+tier
		raw[k]=a if not raw.has(k) and a.size()==cols.size() else []
	for id in ids:
		if not m.rows.has(id):continue
		var ex=m.rows[id];var spec=SPEC[id]
		levels[id]={};limit[id]=1;gap[id]=""
		var base=raw.get(id+"/1",[]);var rx=RegEx.new();rx.compile(spec.regex)
		if not desc.has(id) or base.size()!=cols.size():
			gap[id]="缺唯一原一级资料。";continue
		var mat=rx.search(str(desc[id].get("Explain1","")))
		if mat==null or int(mat.get_string(1))!=spec.mp[0] or int(mat.get_string(2))!=spec.damage[0] or (id=="600003" and int(mat.get_string(3))!=spec.drain[0]) or int(ex.level)!=spec.levels[0] or int(ex.cost)!=spec.mp[0] or int(ex.percent)!=spec.damage[0] or ex.route_proof!=provenance(cols,base):
			gap[id]="原一级文本数值或真实路由不符；保留既有可核一级。";continue
		for tier in range(2,MAX+1):
			var row=raw.get(id+"/"+str(tier),[]);var nd=tree.get(id+"%02d"%tier,{})
			var text_=str(desc[id].get("Explain"+str(tier),""));mat=rx.search(text_)
			if row.size()!=cols.size() or mat==null:
				gap[id]="第%d阶缺唯一原记录或说明。"%tier;break
			var expect=[str(ex.prerequisite)+"01",id+"%02d"%(tier-1)];var pre=[];var ok=true
			for i in 6:
				var v=nd.get("Precondition"+str(i))
				if v==null:ok=false
				elif v!="0":pre.append(v)
			if pre!=expect or nd.get("ClanType")!=str(m.sid) or nd.get("Level")!=str(spec.levels[tier-1]) or nd.get("Page")!=str(ex.page) or not str(nd.get("Pos","")).is_valid_int() or int(nd.Pos)!=int(ex.pos) or not ok:
				gap[id]="第%d阶原等级、门派、页位、前置链不符。"%tier;break
			for key in ["Crystal1","Crystal2","Crystal3","EMoneyLearn","ClanProffer","NeedGod","GetType"]:
				if nd.get(key)!="0":ok=false
			var fees=[]
			for key in ["Money","EMoney","NeedExp"]:
				if not str(nd.get(key,"")).is_valid_int() or int(nd.get(key,-1))<0:ok=false;break
				fees.append(int(nd[key]))
			var mp=int(mat.get_string(1));var pct=int(mat.get_string(2));var drain=int(mat.get_string(3)) if id=="600003" else 0
			if not ok or mp!=spec.mp[tier-1] or pct!=spec.damage[tier-1] or (id=="600003" and drain!=spec.drain[tier-1]):
				gap[id]="第%d阶数值或额外门槛未核实。"%tier;break
			for i in cols.size():
				var wanted=base[i]
				if cols[i]=="uLevel":wanted=str(tier)
				elif cols[i]=="dwCostMp":wanted=str(mp)
				if row[i]!=wanted:ok=false;break
			var proof=provenance(cols,row)
			if not ok or proof.is_empty() or proof!=ex.route_proof:
				gap[id]="第%d阶原法术字段、演出/时序有未解释差异。"%tier;break
			var out=ex.duplicate(true)
			out.merge({"rank":tier,"level":spec.levels[tier-1],"cost":mp,"percent":pct,"description":text_,"source_costs":fees,"route_proof":proof,"presentation_rank":tier,"requires":expect},true)
			if id=="600003":out.secondary_pct=drain;out.description+=" 本机仅按实际HP损失恢复，不溢出，不从过杀吸取。"
			else:out.description+=" 本机实际可核活体主将星值决定目标数；动画多拍不重复伤害。"
			levels[id][tier]=out;limit[id]=tier
