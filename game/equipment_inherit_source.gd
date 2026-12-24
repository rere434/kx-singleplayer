extends RefCounted
## Original 5670 inheritance table, source text and client GUI geometry.
const DB=preload("res://runtime/content_db.gd")
const RefineSource=preload("res://game/equipment_refine_source.gd")
const PATHS=[["version.dat"],["ini","EquipOperator.ini"],["ini","StrRes.ini"],["ini","skin","default","GUI.ini"],["ani","Control.Ani"]]
const CONTROLS={"0-2345":[268,170,532,369],"2345-5611":[287,42,111,24],"0-2404":[17,67,494,284],"2404-5621":[34,30,76,80],"2404-5622":[38,175,67,67],"2404-5624":[281,40,35,19],"2404-5625":[324,38,21,23],"2404-5637":[283,134,34,18],"2404-5638":[324,131,21,23],"2404-5642":[278,250,78,28],"2404-5643":[275,225,17,21],"2404-5644":[297,225,50,21],"2404-5647":[167,204,307,21]}
var root=""
var files=[]
var fee_rows={}
var soul_fee=0
var layout={}
var error=""
func fail(s:String)->bool:error=s;files=[];fee_rows={};soul_fee=0;layout={};return false
func current(deep:=false)->bool:
	if files.size()!=PATHS.size():return false
	var db=DB.new();db.root_path=root
	for i in PATHS.size():
		var p=db._safe_file(PATHS[i]);var old=files[i];var f=FileAccess.open(p,FileAccess.READ) if p!="" else null
		if f==null or p!=old.path or f.get_length()!=old.size or FileAccess.get_modified_time(p)!=old.mtime or (deep and FileAccess.get_sha256(p)!=old.sha):return false
	return true
func load_local(path:String)->bool:
	root=path;files=[];fee_rows={};soul_fee=0;layout={};error=""
	if not root.is_absolute_path():return fail("缺实际客户端根。")
	var db=DB.new();db.root_path=root;db._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var text=[]
	for i in PATHS.size():
		var p=db._safe_file(PATHS[i]);var f=FileAccess.open(p,FileAccess.READ) if p!="" else null
		if f==null or f.get_length()<1 or f.get_length()>[128,2097152,16777216,8388608,8388608][i]:return fail("原传承资料缺失："+"/".join(PATHS[i]))
		files.append({"path":p,"size":f.get_length(),"mtime":FileAccess.get_modified_time(p),"sha":FileAccess.get_sha256(p)})
		text.append(db._decode(f.get_buffer(f.get_length()),false))
	if text[0].strip_edges()!="5670":return fail("原客户端版本未核。")
	var parser=RefineSource.new()
	for ln in parser.section(text[1],"StarInheritedPrice").split("\n",false):
		var l=ln.strip_edges()
		if l=="" or l.begins_with(";"):continue
		var f=l.replace("\t"," ").split(" ",false)
		if f.size()!=2 or not RefineSource.num(f[0],120) or not RefineSource.num(f[1],1000000) or int(f[0])<1 or int(f[1])!=136 or fee_rows.has(int(f[0])):return fail("传承原收费阶谱未核。")
		fee_rows[int(f[0])]=int(f[1])
	if fee_rows.size()!=120:return fail("原传承收费120阶缺失。")
	var raw_soul_fee=parser.section(text[1],"SoulInheritedPrice").strip_edges()
	if raw_soul_fee!="29":return fail("原附灵传承29登记缺失。")
	soul_fee=int(raw_soul_fee)
	for clue in ["281606=副装备无精炼属性","281609=主装备的精炼必需小于副装备","281611=绑定装备不可被作为副装备","281612=传承后副装备的精炼等级或附灵属性将被清零","281623=该装备有未选择的附灵属性","281624=传承后副装备的精炼或附灵属性将被清空并覆盖到主装备上","281626=请放入同一部位的装备"]:
		if not text[2].contains(clue):return fail("原传承条件未核。")
	for k in CONTROLS:
		var fields={}
		for line in parser.section(text[3],k).split("\n",false):
			var e=line.strip_edges()
			if not e.contains("="):continue
			fields[e.get_slice("=",0)]=e.substr(e.find("=")+1)
		var r=[]
		for dim in ["x","y","w","h"]:
			if not RefineSource.num(str(fields.get(dim,"")),4096):return fail("原控件位置缺失。")
			r.append(int(fields[dim]))
		if r!=CONTROLS[k]:return fail("原控制布局与本版本证据不同。")
		layout[k]=r
	for key in ["KiloSmelt_InheritBtn","KiloSmelt_SmritiBtn","KiloSmelt_ChoicePic","KiloSmelt_GemPic"]:
		var part=parser.section(text[4],key)
		if not part.contains("Frame0=data/interface/KiloSmelt/"):return fail("原传承皮肤登记缺失。")
	return current(true) or fail("读取期间原传承资料发生变化。")
