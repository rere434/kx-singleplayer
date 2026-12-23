extends RefCounted
## Only level-one abilities with independently matched names/effects, school-tree and mana.
const Role=preload("res://game/role_creation.gd")
const Db=preload("res://runtime/content_db.gd")
const IDS=["200022","200005"]
const FACT={"200022":["先天愈伤术",2,2,2,26,3,14],"200005":["神兵护法",5,3,1,16,2,10]}
const KEY="penglai_lessons"
const LOCAL="user://school_training.local.json"
const SOURCE_FILES=["MagicExplain.ini","SkillTree.ini","sdb_tsv/MagicType.tsv"]
var root_dir=""
var rows:Dictionary={}
var cfg:Dictionary={}
var status=""
var files:Array=[]
var stamps:Array=[]
var pending:Dictionary={}
var serial=0
var db=Db.new()
# Optional cache shared only within ONE invocation of the resource scan. Never written to disk.
var batch_text=null
func fail(s:String)->Dictionary:return {"ok":false,"message":s}
func invalid(s:String)->Dictionary:status=s;rows={};pending={};return fail(s)
static func uint(x,cap:int)->bool:return (x is float or x is int) and is_finite(float(x)) and x>=0 and x<=cap and x==floor(x)
func stamp(path:String)->Array:
	var f=FileAccess.open(path,FileAccess.READ) if path!="" else null
	return [f.get_length(),FileAccess.get_modified_time(path)] if f else []
func text(path:String)->String:
	var f=FileAccess.open(path,FileAccess.READ) if path!="" else null
	if not f or f.get_length()<1 or f.get_length()>4194304:return ""
	var key=[f.get_length(),FileAccess.get_modified_time(path)]
	if batch_text is Dictionary and batch_text.has(path) and batch_text[path].stamp==key:
		return batch_text[path].decoded
	var b=f.get_buffer(f.get_length());var decoded=db._decode(b,db._utf8_probe(b)) if b.find(0)<0 else ""
	if batch_text is Dictionary:batch_text[path]={"stamp":key,"decoded":decoded}
	return decoded
# Strict only for the selected sections (other raw sections deliberately not imported).
func sections(raw:String,ids:Array)->Dictionary:
	var all={};var key=""
	for ln in raw.split("\n",false):
		ln=ln.strip_edges()
		if ln.begins_with("["):
			key=ln.substr(1,ln.length()-2) if ln.ends_with("]") else ""
			if key in ids:
				if all.has(key):return {}
				all[key]={}
		elif key in ids and ln.contains("="):
			var k=ln.get_slice("=",0)
			if all[key].has(k):return {}
			all[key][k]=ln.substr(k.length()+1)
	return all
func load_source(path:String,override_path:String=LOCAL)->Dictionary:
	rows={};files=[];stamps=[];pending={};root_dir=path;db.root_path=path
	cfg={};var c=JSON.parse_string(FileAccess.get_file_as_string("res://rules/school_training_policy.json"))
	if not c is Dictionary or c.get("schema")!="kx.penglai-lessons/1":return invalid("缺少本机术修规则。")
	if override_path!="" and FileAccess.file_exists(override_path):
		var f=FileAccess.open(override_path,FileAccess.READ)
		if not f or f.get_length()>8192:return invalid("术修覆盖文件不可读。")
		var j=JSON.new()
		if j.parse(f.get_as_text())!=OK or not j.data is Dictionary:return invalid("术修覆盖格式有误。")
		for k in j.data:
			if k not in ["enabled","fees"]:return invalid("未知术修覆盖项。")
			c[k]=j.data[k]
	if not c.get("enabled") is bool or not c.enabled or not c.get("fees") is Dictionary or c.fees.size()!=2:return invalid("本机术修已关闭或费用表异常。")
	for id in IDS:
		if not uint(c.fees.get(id),1000000):return invalid("传习银价格超界。")
	cfg=c
	if not path.is_absolute_path() or not DirAccess.dir_exists_absolute(path):return invalid("未挂载本机资料，不能学习。")
	var cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	if not cp is String or cp.length()!=23940:return invalid("缺少原表文字码页。")
	db._cp=cp
	for n in SOURCE_FILES:
		var bits=["ini"];bits.append_array(n.split("/"));var filename=db._safe_file(bits)
		if filename=="":return invalid("缺 "+n+"，不登记技能。")
		files.append(filename);stamps.append(stamp(filename))
	var m=sections(text(files[0]),IDS);var tr=sections(text(files[1]),["20002201","20000501"])
	var t=FileAccess.open(files[2],FileAccess.READ)
	if m.size()!=2 or tr.size()!=2 or not t or t.get_length()>8*1024*1024:return invalid("缺失或重复的门派原始技能资料。")
	var header=t.get_line().trim_prefix("\uFEFF").strip_edges().split("\t");var ix={}
	for k in ["idType","uLevel","dwCostMp","strUsrOrPet","strAtkSound","strAtkEffect","strHitEffect"]:
		if header.count(k)!=1:return invalid("原技能表缺列："+k)
		ix[k]=header.find(k)
	var match_rows={}
	while t.get_position()<t.get_length():
		var line=t.get_line()
		if line.length()>32000:return invalid("不支持的原技能记录长度。")
		if ix.idType==0 and line.get_slice("\t",0) not in IDS:continue
		var r=line.strip_edges().split("\t")
		if r.size()<=maxi(ix.idType,ix.uLevel):continue
		if r[ix.idType] not in IDS or r[ix.uLevel]!="1":continue
		var id=r[ix.idType]
		if r.size()!=header.size() or match_rows.has(id):return invalid("原技能记录重复/不完整。")
		match_rows[id]=r
	if match_rows.size()!=2:return invalid("本机缺目标两项法术的一级施放资料。")
	for id in IDS:
		var f=FACT[id];var desc=str(m[id].get("Explain1",""));var n=tr[id+"01"];var r=match_rows[id]
		var details=["3名队友14%的生命"] if id=="200022" else ["2名队友的伤害增加10%，持续2回合"]
		if m[id].get("Name")!=f[0] or n.get("ClanType")!="2" or n.get("Level")!=str(f[1]) or n.get("Page")!=str(f[3]) or n.get("Pos")!=str(f[4]) or r[ix.dwCostMp]!=str(f[2]) or r[ix.strUsrOrPet]!="U":return invalid("本版门派、等级、行列或耗蓝与已审核资料不符。")
		for i in 6:
			if n.get("Precondition"+str(i))!="0":return invalid("原法术出现未适配前置，暂停登记。")
		for s in details:
			if not s in desc:return invalid("原技能效果文本与已审核版本不符。")
		for k in ["Money","EMoney","NeedExp"]:
			if not str(n.get(k,"")).is_valid_int() or int(n[k])<0:return invalid("原成本字段无效。")
		rows[id]={"id":id,"name":f[0],"level":int(n.Level),"cost":int(r[ix.dwCostMp]),"targets":f[5],"percent":f[6],"target_kind":"allies","hits":1,"description":("为最多3名友方各恢复14%最大生命。" if id=="200022" else "最多2名友方的直接伤害提高10%，持续2次行动。"),"source_costs":[int(n.Money),int(n.EMoney),int(n.NeedExp)],"source_audio":r[ix.strAtkSound],"source_fx":[r[ix.strAtkEffect],r[ix.strHitEffect]],"page":f[3]}
	status="蓬莱一级法术两卷通过核对。";return {"ok":true,"count":2,"message":status}
func ready()->bool:
	if rows.size()!=2 or files.size()!=3:return false
	for i in 3:
		if stamp(files[i])!=stamps[i]:return false
	return true
func identity(p:Dictionary)->String:
	# Legacy characters have no proven sect: an expressly labeled local auditor course.
	if not p.has("created_role"):return "auditor"
	var a=Role.get_role(p)
	return "penglai" if (not a.is_empty() and uint(a.get("version"),1) and uint(a.get("school_id"),6) and int(a.school_id)==2) else "other"
func store_key()->String:return KEY
func course_ids()->Array:return IDS
func read(p:Dictionary)->Dictionary:
	if not uint(p.get("level"),100000) or p.level<1 or not uint(p.get("gold"),1000000000):return fail("等级或余额异常，保留原档。")
	if not p.has(store_key()):return {"ok":true,"known":{}}
	var s=p[store_key()]
	if not s is Dictionary or s.size()!=3 or s.get("v")!=1 or s.get("kind")!=identity(p) or not s.get("known") is Dictionary:return fail("术修存档与当前身份不符，原档不变。")
	for id in s.known:
		if id not in course_ids() or not uint(s.known[id],1) or s.known[id]!=1:return fail("未知技能或等级，原档不变。")
	return {"ok":true,"known":s.known.duplicate()}
func granted(p:Dictionary)->Array:
	var data=read(p);var out=[]
	if not ready() or not data.ok or identity(p)=="other":return out
	for id in course_ids():
		if data.known.has(id) and p.level>=rows[id].level:out.append(id)
	return out
func check(p:Dictionary,id:String)->Dictionary:
	if not ready() or not rows.has(id):return fail("资料未核实或已更换，不扣费。")
	var data=read(p)
	if not data.ok:return data
	if identity(p)=="other":return fail("本门派课程与当前人物身份不符，不能修习。")
	if data.known.has(id):return fail("已学会，无需重复付费。")
	if int(p.level)<rows[id].level:return fail("需人物达到%d级。"%int(rows[id].level))
	if int(p.gold)<int(cfg.fees[id]):return fail("需本机传习银%d两，现有%d两。"%[cfg.fees[id],p.gold])
	return {"ok":true,"message":("旧档旁听，不改变人物门派。 " if identity(p)=="auditor" else "")+"确认支付%d两修习%s（一级）？"%[cfg.fees[id],rows[id].name]}
func quote(p:Dictionary,id:String)->Dictionary:
	pending={};var out=check(p,id)
	if not out.ok:return out
	serial+=1;pending={"token":serial,"id":id,"gold":p.gold,"level":p.level,"known":read(p).known,"identity":identity(p)};out.token=serial;return out
func cancel():pending={}
func commit(p:Dictionary,token:int,write:Callable)->Dictionary:
	if pending.is_empty() or pending.token!=token:return fail("确认失效，未扣费。")
	var q=pending;pending={};var out=check(p,q.id)
	if not out.ok:return out
	if p.gold!=q.gold or p.level!=q.level or read(p).known!=q.known or identity(p)!=q.identity:return fail("人物状态已改变，请重新预览。")
	var after=p.duplicate(true);after.gold=int(p.gold)-int(cfg.fees[q.id]);var known:Dictionary=q.known.duplicate();known[q.id]=1
	after[store_key()]={"v":1,"kind":q.identity,"known":known}
	if not write.is_valid():return fail("未连接实际存档，不扣费。")
	var ack=write.call(after)
	if not ack is Dictionary or ack.get("ok")!=true:return fail("未能保存，本次不扣费。")
	p.gold=after.gold;p[store_key()]=after[store_key()];return {"ok":true,"message":"已学会%s；第一主角行动时，点「法术」施放。"%rows[q.id].name}
