extends "res://game/school_training.gd"
## Local source-driven school courses; the first skill and its actual prerequisite chain.
const LOCAL_MARTIAL="user://martial_school.local.json"
const LOCAL_TRIO="user://three_schools.local.json"
const SCHOOL_NAMES={1:"蜀山",3:"修罗",4:"禅宗",5:"望月",6:"罗刹"}
const TRIO_FEES=["300005","400028","501001"]
const COURSES={1:["100001","100701"],3:["300005"],4:["400028"],5:["501001"],6:["600008","600005"]}
const SKILL={
	"300005":{"name":"化兵咒","level":5,"mp":3,"page":2,"pos":16,"pre":"","t":"enemy","tokens":["2个目标的伤害降低10%","持续2回合"],"description":"让两名敌人造成的直接伤害减少10%，各持续两个行动回合。重复施放只刷新，不叠加。"},
	"400028":{"name":"横扫千军","level":2,"mp":1,"pos":26,"pre":"","t":"enemy","tokens":["横扫2个敌人","55%"],"description":"选定首要敌人并横扫一名仍存活的其他敌人；每名受到普通攻击55%的伤害。"},
	"501001":{"name":"六合箭","level":2,"mp":1,"pos":26,"pre":"","t":"enemy","tokens":["攻击2个敌人","50%"],"description":"两名敌人各受普通攻击50%的伤害。原演出分三拍，不将总伤害再乘三。"},
	"100001":{"name":"飞仙剑阵","level":2,"mp":1,"pos":16,"pre":"","t":"allies","tokens":["伤害提高2%，但所受伤害增加2%"],"description":"全体存活队友造成及承受的伤害均提高2%；阵法持续时间用本机规则。"},
	"100701":{"name":"万剑诀","level":3,"mp":1,"pos":36,"pre":"100001","t":"enemy","tokens":["攻击2个敌人","50%"],"description":"须在己方剑阵中施放。至多两个敌人各受一次相当于普通攻击50%的伤害。"},
	"600008":{"name":"绝命之刃","level":3,"mp":10,"pos":13,"pre":"","t":"enemy","tokens":["10%生命","连续攻击三次","单次最高造成67%","下一回合内将无法行动"],"description":"消耗10%生命，向一敌最多连击三次；每击至多普通攻击的67%。下次行动跳过，休整期间更易受伤。"},
	"600005":{"name":"幻雷之刃","level":13,"mp":15,"pos":12,"pre":"600008","t":"enemy","tokens":["2个敌人造成50%"],"description":"点选首要目标，若另一敌人仍存活也会命中；每名目标各受一次普通攻击50%的伤害。"}
}
var sid:int
func setup_school(i:int):
	sid=i;return self
func store_key()->String:return "martial_lessons"
func course_ids()->Array:return COURSES.get(sid,[])
func identity(p:Dictionary)->String:
	var a=Role.get_role(p)
	return "school_"+str(sid) if not a.is_empty() and int(a.school_id)==sid else "other"
func _trio_policy(path:String)->bool:
	var c=JSON.parse_string(FileAccess.get_file_as_string("res://rules/three_schools_policy.json"))
	if not c is Dictionary or c.get("schema")!="kx.three-schools/1":return false
	if path!="" and FileAccess.file_exists(path):
		var f=FileAccess.open(path,FileAccess.READ)
		if not f or f.get_length()>8192:return false
		var j=JSON.new()
		if j.parse(f.get_as_text())!=OK or not j.data is Dictionary:return false
		for k in j.data:
			if k not in ["enabled","fees","refresh_curse"]:return false
			c[k]=j.data[k]
	if not c.get("refresh_curse") is bool or not c.get("enabled") is bool or not c.enabled or not c.get("fees") is Dictionary or c.fees.size()!=TRIO_FEES.size():return false
	for i in TRIO_FEES:
		if not uint(c.fees.get(i),1000000):return false
	cfg=c;return true
func _policy(more:String)->bool:
	var c=JSON.parse_string(FileAccess.get_file_as_string("res://rules/martial_school_policy.json"))
	if not c is Dictionary or c.get("schema")!="kx.martial-schools/1":return false
	if more!="" and FileAccess.file_exists(more):
		var f=FileAccess.open(more,FileAccess.READ);if not f or f.get_length()>8192:return false
		var parser=JSON.new()
		if parser.parse(f.get_as_text())!=OK or not parser.data is Dictionary:return false
		var patch=parser.data
		for k in patch:
			if k not in ["enabled","fees","life_basis","fatigue_extra_pct"]:return false
			c[k]=patch[k]
	if not c.get("enabled") is bool or not c.enabled or c.get("life_basis") not in ["current","maximum"] or not uint(c.get("fatigue_extra_pct"),100) or not c.get("fees") is Dictionary or c.fees.size()!=4:return false
	for i in (COURSES[1]+COURSES[6]):
		if not uint(c.fees.get(i),1000000):return false
	cfg=c;return true
func load_source(path:String,override_path:String=":auto:")->Dictionary:
	cfg={};rows={};files=[];stamps=[];pending={};root_dir=path;db.root_path=path
	var trio= sid in [3,4,5]
	var policy_path=override_path if override_path!=":auto:" else (LOCAL_TRIO if trio else LOCAL_MARTIAL)
	if sid not in COURSES or not (_trio_policy(policy_path) if trio else _policy(policy_path)):return invalid("本机职业或调参文件无效，不收学费。")
	if not path.is_absolute_path() or not DirAccess.dir_exists_absolute(path):return invalid("需要真实本机技能目录。")
	db._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var ids=course_ids();var tree_keys=[];for i in ids:tree_keys.append(i+"01")
	for f in SOURCE_FILES:
		var bits=["ini"];bits.append_array(f.split("/"));var absolute=db._safe_file(bits)
		if absolute=="":return invalid("缺真实原表："+f)
		files.append(absolute);stamps.append(stamp(absolute))
	var descs=sections(text(files[0]),ids);var trees=sections(text(files[1]),tree_keys)
	var tab=FileAccess.open(files[2],FileAccess.READ);if not tab or tab.get_length()>8388608 or descs.size()!=ids.size() or trees.size()!=ids.size():return invalid("缺门派原表、重复记录或术名。")
	var cols=tab.get_line().trim_prefix("\uFEFF").strip_edges().split("\t");var ix={}
	for k in ["idType","uLevel","dwCostMp","strUsrOrPet","strAtkSound","strIntoneSound","strAtkEffect","strHitEffect"]:
		if cols.count(k)!=1:return invalid("原技能表列不符。")
		ix[k]=cols.find(k)
	var raw={}
	while tab.get_position()<tab.get_length():
		var line=tab.get_line()
		if line.length()>32000:return invalid("原表行过长。")
		if ix.idType==0 and line.get_slice("\t",0) not in ids:continue
		var r=line.split("\t")
		if r.size()<=maxi(ix.idType,ix.uLevel) or r[ix.idType] not in ids or r[ix.uLevel]!="1":continue
		if raw.has(r[ix.idType]) or r.size()!=cols.size():return invalid("有重复或不齐的一级记录。")
		raw[r[ix.idType]]=r
	for i in ids:
		if not raw.has(i):return invalid("缺真实人物一级技能："+i)
		var f=SKILL[i];var r=raw[i];var m=descs[i];var n=trees[i+"01"]
		var pre=f.pre+"01" if f.pre!="" else "0"
		if m.get("Name")!=f.name or n.get("ClanType")!=str(sid) or n.get("Level")!=str(f.level) or n.get("Page")!=str(f.get("page",1)) or n.get("Pos")!=str(f.pos) or n.get("Precondition0")!=pre or r[ix.dwCostMp]!=str(f.mp) or r[ix.strUsrOrPet]!="U":return invalid("原表：门派、学习等级、前置或耗蓝未匹配。")
		for j in range(1,6):
			if n.get("Precondition"+str(j))!="0":return invalid("出现未兼容的其他前置。")
		for sample in f.tokens:
			if not sample in str(m.get("Explain1","")):return invalid("原一级效果文本未核对。")
		var prices=[]
		for k in ["Money","EMoney","NeedExp"]:
			if not str(n.get(k,"")).is_valid_int() or int(n[k])<0:return invalid("原成本字段不可读。")
			prices.append(int(n[k]))
		rows[i]={"id":i,"name":f.name,"level":f.level,"cost":f.mp,"target_kind":f.t,"hits":1,"description":f.description,"page":int(n.Page),"pos":int(n.Pos),"source_costs":prices,"prerequisite":f.pre,"source_fx":[r[ix.strAtkEffect],r[ix.strHitEffect]],"source_audio":[r[ix.strIntoneSound],r[ix.strAtkSound]]}
		if i=="300005":
			rows[i].refresh_curse=cfg.refresh_curse
			if not cfg.refresh_curse:rows[i].description="让两名敌人的直接伤害降低10%，各持续两个个人行动回合。已有诅咒保留剩余回合，不刷新。"
		if i=="600008":
			rows[i].life_basis=cfg.life_basis;rows[i].fatigue_extra_pct=int(cfg.fatigue_extra_pct)
	if sid==3:
		var path_status=db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"])
		var fs=FileAccess.open(path_status,FileAccess.READ) if path_status!="" else null
		if not fs or fs.get_length()>4*1024*1024:return invalid("缺原法术状态表。")
		var hdr=fs.get_line().trim_prefix("\uFEFF").strip_edges().split("\t");var keys={}
		for k in ["dwSkillID","dwTurnAmount","strStatusName"]:
			if hdr.count(k)!=1:return invalid("原法术状态表列不符。")
			keys[k]=hdr.find(k)
		var count=0
		while fs.get_position()<fs.get_length():
			var ln=fs.get_line()
			if ln.length()>32768:return invalid("无效的原状态表行。")
			var entry=ln.split("\t")
			if entry.size()<=keys.dwSkillID or entry[keys.dwSkillID]!="30000501":continue
			if entry.size()!=hdr.size() or entry[keys.dwTurnAmount]!="2" or entry[keys.strStatusName]!="化兵咒":return invalid("原化兵咒状态不符。")
			count+=1
		if count!=1:return invalid("失去唯一的化兵咒状态行。")
		files.append(path_status);stamps.append(stamp(path_status))
	status="%s的%d项一级法术与实际本机资料相符。"%[SCHOOL_NAMES[sid],ids.size()];return {"ok":true,"count":rows.size(),"message":status}
func ready()->bool:
	if rows.size()!=course_ids().size() or rows.is_empty() or files.size()!=(4 if sid==3 else 3) or files.size()!=stamps.size():return false
	for j in files.size():
		if stamp(files[j])!=stamps[j]:return false
	return true
func read(p:Dictionary)->Dictionary:
	var v=super.read(p)
	if not v.ok:return v
	for i in v.known:
		var pre=SKILL[i].pre
		if pre!="" and not v.known.has(pre):return fail("存档含有未学前置的术法，原档保留。")
	return v
func check(p:Dictionary,id:String)->Dictionary:
	var result=super.check(p,id)
	if not result.ok:return result
	var pre=SKILL[id].pre
	if pre!="" and not read(p).known.has(pre):return fail("须先学会"+SKILL[pre].name+" I。")
	return result
