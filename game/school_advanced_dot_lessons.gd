extends "res://game/martial_ranks.gd"
const POISON="300043"
const ARROW="500006"
const MONEY="100709"
const IDS=[POISON,ARROW,MONEY]
const CONFIG="res://rules/school_advanced_dots_policy.json"
const LOCAL_DOTS="user://school_advanced_dots.local.json"
const LEVELS=[104,114,124,134,144,154,164,169,174,176,178,180]
const FACT={
 POISON:{"name":"嗜血大法","sid":3,"pre":"300042","pos":"03","levels":LEVELS,"mp":[69,81,92,101,110,120,130,132,139,150,165,175],"targets":[2,2,2,3,3,4,4,5,5,5,5,5],"percent":[5,6,7,7,8,9,9,10,11,11,11,11],"cap":[3500,4000,4500,5000,5500,6000,6500,7000,8000,9000,10000,12000],"status_turns":[2,2,2,3,3,4,4,5,5,5,5,5],"text_turns":[3,3,3,4,4,4,5,5,5,5,5,5],"group":"magic_300043_sta","source_attack":"conjure-xiuluo"},
 ARROW:{"name":"火雨流星","sid":5,"pre":"501003","pos":"13","levels":LEVELS,"mp":[69,81,92,101,110,120,130,132,139,150,165,180],"percent":[105,108,111,114,118,122,126,130,135,135,135,135],"burn_pct":[5,5,5,5,5,5,6,8,10,12,14,16],"cap":[50,75,100,150,200,250,300,500,800,950,1150,1300],"status_turns":[2,2,2,2,2,2,3,3,3,3,3,3],"group":"magic_406_ground","source_attack":"magic_406"},
 MONEY:{"name":"千金聚散","sid":1,"pre":"100007","pos":"04","levels":[54,64,74,84,94,104,114,124,134,144,154,164],"rates":[10,15,20,25,30,35,40,45,50,55,60,65],"source_attack":"magic_303"}
}
var gap={}
var status_path=""
var status_stamp=[]
static func settings()->Dictionary:
	var p=JSON.parse_string(FileAccess.get_file_as_string(CONFIG))
	if not p is Dictionary or p.get("schema")!="kx.school-advanced-dots/1":return {}
	var valid={"poison_duration_mode":["client_table","guide_text"],"arrow_duration_mode":["client_table","guide_text"],"poison_overlap":["replace","independent"],"burn_overlap":["replace","independent"],"poison_basis":["cast_max_hp","actual_initial_loss"],"money_rounding":["nearest","floor","ceil"]}
	var B=preload("res://game/school_training.gd")
	if FileAccess.file_exists(LOCAL_DOTS):
		var f=FileAccess.open(LOCAL_DOTS,FileAccess.READ)
		if not f or f.get_length()>8192:return {}
		var o=JSON.parse_string(f.get_as_text())
		if not o is Dictionary:return {}
		for k in o:
			if k in ["fees","upgrade"] and o[k] is Dictionary:
				for id in o[k]:
					if id not in IDS:return {}
					p[k][id]=o[k][id]
			elif k in valid or k in ["enabled","arrow_burn_chance"]:p[k]=o[k]
			else:return {}
	if not p.get("enabled") is bool or not B.uint(p.get("arrow_burn_chance"),100):return {}
	for k in valid:
		if p.get(k) not in valid[k]:return {}
	if not p.get("fees") is Dictionary or not p.get("upgrade") is Dictionary or p.fees.size()!=3 or p.upgrade.size()!=3:return {}
	for id in IDS:
		if not B.uint(p.fees.get(id),1000000) or not p.upgrade.get(id) is Array or p.upgrade[id].size()!=2:return {}
		for n in p.upgrade[id]:
			if not B.uint(n,50000):return {}
	return p
func unchanged(m,id:String)->bool:
	return id==MONEY or (status_path!="" and m.db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"])==status_path and m.stamp(status_path)==status_stamp)
static func expected_text(id:String,t:int)->String:
	var d=FACT[id]
	if id==POISON:return "消耗%d点法力，以修罗之力，令%d个目标中毒并造成其%s%d%%的伤害（上限%d），并在后面的%d回合持续受到此伤害。"%[d.mp[t],d.targets[t],"生命总值" if t==0 else "总生命值",d.percent[t],d.cap[t],d.text_turns[t]]
	if id==ARROW:return "消耗%d点法力，用燃烧之箭连击单个敌人，造成%d%%的伤害，并烧灼敌人，每回合造成初始伤害%d%%（最多%d点）的伤害，持续3回合。"%[d.mp[t],d.percent[t],d.burn_pct[t],d.cap[t]]
	var rate="6.0" if t==10 else str(int(d.rates[t])/10.0).trim_suffix(".0")
	return "被动技能，蜀山不传之秘，使用任意剑阵，都可让己方所有人在战斗结束时额外获得%s%%的金钱。"%rate
static func expected_group(id:String,rank:int)->String:
	var base=FACT[id].source_attack
	return base if id==MONEY or rank<=2 else base+"_"+str(mini(5,ceili(rank/2.)))
func parse_advanced(m)->Array:
	levels={};limit={};price={};gap={};status_path="";status_stamp=[]
	var p=settings();if p.is_empty() or not p.enabled:return []
	var ids=IDS.filter(func(id):return FACT[id].sid==m.sid)
	if ids.is_empty():return []
	var id=ids[0];var d=FACT[id];var passive=id==MONEY;var poison=id==POISON
	gap[id]="原续修表不齐或前置尚未核。";limit[id]=0;levels[id]={};price[id]=p.upgrade[id]
	if not m.rows.has(d.pre):return []
	var desc=m.sections(m.text(m.files[0]),ids)
	if desc.get(id,{}).get("Name")!=d.name:return []
	var keys=[]
	for r in range(1,13):keys.append(id+"%02d"%r)
	var trees=m.sections(m.text(m.files[1]),keys)
	var statuses={}
	if not passive:
		status_path=m.db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"]);status_stamp=m.stamp(status_path)
		var f=FileAccess.open(status_path,FileAccess.READ) if status_path!="" else null
		if not f or f.get_length()>4194304:return []
		var h=f.get_line().trim_prefix("\uFEFF").strip_edges().split("\t")
		var fields=["dwSkillID","strNameEffect","strAddEffect","strStatusEffect","strEventEffect","eIsGoodStatus","bShow","dwTurnAmount","strStatusName","strStatusDesc","dwScreen","dwCard"]
		if not fields.all(func(k):return h.count(k)==1):return []
		while f.get_position()<f.get_length():
			var line=f.get_line()
			if line.length()>32768:return []
			var a=line.split("\t")
			if a.size()<=h.find("dwSkillID"):continue
			var k=a[h.find("dwSkillID")]
			if k.left(6)!=id:continue
			if a.size()!=h.size() or statuses.has(k):statuses[k]={};continue
			var row={}
			for col in fields:row[col]=a[h.find(col)]
			statuses[k]=row
	var f=FileAccess.open(m.files[2],FileAccess.READ)
	if not f or f.get_length()>8388608:return []
	var cols=f.get_line().trim_prefix("\uFEFF").strip_edges().split("\t")
	var want={"uTarget":"10" if passive else ("4" if poison else "1"),"strUsrOrPet":"U","nUsingType":"2" if passive else "1","dwCostHp":"0","dwCostGp":"0","uBatTypeLimit":"1","uHitCount":"1" if passive or poison else "3","uAtkAction":"607" if passive else ("611" if poison else "751"),"uAtkDelay":"1000" if passive or poison else "700","strHitEffect":"beat_303" if passive else ("magic_300042_beat" if poison else "beat_shot")}
	for k in want.keys()+["idType","uLevel","dwCostMp","strAtkEffect"]:
		if cols.count(k)!=1:return []
	var raw={}
	while f.get_position()<f.get_length():
		var ln=f.get_line()
		if ln.length()>32768:return []
		if ln.get_slice("\t",0)!=id:continue
		var a=ln.split("\t")
		if a.size()<=cols.find("uLevel"):continue
		var key=a[cols.find("uLevel")]
		raw[key]=a if not raw.has(key) and a.size()==cols.size() else []
	var base=raw.get("1",[])
	if base.size()!=cols.size() or not want.keys().all(func(k):return base[cols.find(k)]==want[k]):return []
	var result=[]
	for rank in range(1,13):
		var i=rank-1;var key=id+"%02d"%rank;var nd=trees.get(key,{})
		var ex=expected_text(id,i)
		if desc[id].get("Explain"+str(rank))!=ex:break
		var row=raw.get(str(rank),[]);if row.size()!=base.size():break
		var ok=true;var pres=[]
		for j in 6:
			var val=nd.get("Precondition"+str(j))
			if val==null:ok=false
			elif val!="0":pres.append(val)
		var expected=[d.pre+"01"];if rank>1:expected.append(id+"%02d"%(rank-1))
		for k in ["Crystal1","Crystal2","Crystal3","EMoneyLearn","ClanProffer","NeedGod","GetType"]:
			if nd.get(k)!="0":ok=false
		var fees=[]
		for k in ["Money","EMoney","NeedExp"]:
			var val=str(nd.get(k,""))
			if not val.is_valid_int() or int(val)<0:ok=false;break
			fees.append(int(val))
		var mp=0 if passive else d.mp[i]
		for j in cols.size():
			var val=base[j]
			if cols[j]=="uLevel":val=str(rank)
			elif cols[j]=="dwCostMp":val=str(mp)
			elif cols[j]=="strAtkEffect":val=expected_group(id,rank)
			if row[j]!=val:ok=false;break
		if not ok or pres!=expected or nd.get("ClanType")!=str(d.sid) or nd.get("Level")!=str(d.levels[i]) or nd.get("Pos")!=d.pos or nd.get("Page")!="1":break
		var r={"id":id,"name":d.name,"rank":rank,"prerequisite":d.pre,"requires":expected,"level":d.levels[i],"cost":mp,"page":1,"pos":int(d.pos),"source_costs":fees,"branch_fee":int(p.fees[id]),"description":ex}
		if passive:
			r.merge({"passive":true,"target_kind":"passive","targets":0,"rate_permille":d.rates[i],"rounding":p.money_rounding})
			r.description+=" 只真实本人使用剑阵后普通有效胜的同一银两奖池一次计算，且可与已核天机经验并行。"
		else:
			var st=statuses.get(key,{})
			var want_status={"strNameEffect":"NULL" if poison else "bufftip_406","strAddEffect":"NULL","strStatusEffect":d.group,"strEventEffect":"NULL","eIsGoodStatus":"0","bShow":"1","dwTurnAmount":str(d.status_turns[i]),"strStatusName":d.name,"strStatusDesc":"令范围对手中毒，持续损失HP" if poison else "弓箭对单个目标连续射击，并有一定几率在格子上留下烈火，持续伤害","dwScreen":"0","dwCard":"0"}
			if not want_status.keys().all(func(k):return st.get(k)==want_status[k]):break
			var proof=provenance(cols,row)
			if proof.is_empty():break
			var ticks=d.status_turns[i] if (p.poison_duration_mode if poison else p.arrow_duration_mode)=="client_table" else (d.text_turns[i] if poison else 3)
			r.merge({"target_kind":"enemy","targets":d.targets[i] if poison else 1,"hits":1,"percent":d.percent[i],"cap":d.cap[i],"turns":ticks,"route_proof":proof,"status_group":d.group,"tick_group":"NULL","overlap":p.poison_overlap if poison else p.burn_overlap})
			if poison:r.basis=p.poison_basis
			else:r.burn_pct=d.burn_pct[i];r.burn_chance=int(p.arrow_burn_chance)
			r.description+=" 实际首伤一次，不乘原演出拍；真实后续状态按本机当前%d轮，原状态表与文字有冲突。"%ticks
			if not poison:r.description+=" 原状态描述地火概率未量化，当前仅实际受击体以配置%d%%新生灼烧。"%r.burn_chance
		if rank==1:result.append(r)
		else:levels[id][rank]=r
		limit[id]=rank
	if limit[id]==12:gap[id]=""
	return result
