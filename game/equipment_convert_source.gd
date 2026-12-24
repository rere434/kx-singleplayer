extends RefCounted
## Actual 5670 reversible attribute-pair table, not a guessed family transform.
const DB=preload("res://runtime/content_db.gd")
const Parser=preload("res://game/equipment_refine_source.gd")
const MATERIAL="2002472"
const PAIR={"110":"111","111":"110","120":"121","121":"120","140":"141","141":"140","150":"151","151":"150","160":"161","161":"160","180":"181","181":"180"}
const STAT={"110":"mp","111":"hp","120":"hp","121":"atk","140":"atk","150":"hp","160":"def","161":"spd","180":"spd","181":"def"}
const LAYOUT={"0-1844":[396,90,295,326],"1844-5371":[88,11,66,25],"1844-5372":[12,10,29,25],"1844-5373":[255,10,29,25],"1844-5374":[34,58,98,99],"1844-5375":[156,89,98,98],"1844-5376":[57,216,45,46],"1844-5377":[112,199,156,64],"1844-5378":[48,288,66,27],"1844-5379":[175,288,65,27]}
const PATHS=[["version.dat"],["ini","EquipConvert.ini"],["ini","EquipmentName.ini"],["ini","sdb_tsv","ItemType.tsv"],["ini","StrRes.ini"],["ini","skin","default","GUI.ini"],["ani","Control.Ani"],["ani","ItemMinIcon.Ani"]]
var root=""
var files=[]
var rows={}
var material={}
var layout={}
var requirement={}
var classes={}
var error=""
func fail(s:String)->bool:error=s;files=[];rows={};material={};layout={};requirement={};classes={};return false
func current(deep:=false)->bool:
	if files.size()!=PATHS.size():return false
	var db=DB.new();db.root_path=root
	for i in PATHS.size():
		var path=db._safe_file(PATHS[i]);var a=files[i];var f=FileAccess.open(path,FileAccess.READ) if path!="" else null
		if f==null or path!=a.path or f.get_length()!=a.size or FileAccess.get_modified_time(path)!=a.mtime or (deep and FileAccess.get_sha256(path)!=a.sha):return false
	return true
func load_local(path:String)->bool:
	root=path;files=[];rows={};material={};layout={};requirement={};classes={};error=""
	if not root.is_absolute_path():return fail("缺本机展开原资料。")
	var db=DB.new();db.root_path=root;db._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var src=[]
	for i in PATHS.size():
		var p=db._safe_file(PATHS[i]);var f=FileAccess.open(p,FileAccess.READ) if p!="" else null
		if f==null or f.get_length()<1 or f.get_length()>[128,1048576,2097152,33554432,16777216,8388608,8388608,16777216][i]:return fail("缺兑换原文件："+"/".join(PATHS[i]))
		files.append({"path":p,"size":f.get_length(),"mtime":FileAccess.get_modified_time(p),"sha":FileAccess.get_sha256(p)})
		var data=f.get_buffer(f.get_length());src.append(data.get_string_from_utf8() if i==3 else db._decode(data,false))
	if src[0].strip_edges()!="5670":return fail("原版本未核。")
	var parser=Parser.new()
	for line in parser.section(src[1],"Require").split("\n",false):
		var x=line.strip_edges().split("=")
		if x.size()==2:
			if requirement.has(x[0]) or not Parser.num(x[1],10000000):return fail("原兑换条件重复/缺损。")
			requirement[x[0]]=int(x[1])
	if requirement!={"Quality":4,"Addition":9,"HoleAmount":1,"NeedItem":int(MATERIAL)}:return fail("原兑换品质、追加、孔、材料条件不同。")
	var sort=[]
	for line in parser.section(src[1],"ItemSort").split("\n",false):
		var x=line.strip_edges()
		if x!="":sort.append(int(x))
	if sort!=[1,2,6,8,11,12]:return fail("原六类登记不同。")
	for line in parser.section(src[1],"EquipConvert").split("\n",false):
		var x=line.strip_edges().replace("\t"," ").split(" ",false)
		if x.is_empty():continue
		if x.size()!=2 or x[0].length()!=6 or x[1].length()!=6 or not Parser.num(x[0],999999) or not Parser.num(x[1],999999) or x[0].right(1)!="4" or x[1].right(3)!=x[0].right(3) or PAIR.get(x[0].left(3))!=x[1].left(3) or rows.has(x[0]):return fail("原兑换明确端点不同、重复或非实际同级。")
		rows[x[0]]=x[1]
	if rows.size()!=180:return fail("原180双向兑换表不齐。")
	for id in rows:
		if rows.get(rows[id])!=id:return fail("原成对回程不足。")
	for line in src[2].split("\n",false):
		var x=line.strip_edges().split(",")
		if x.size()==2 and PAIR.has(x[0]):
			if classes.has(x[0]) or x[1].is_empty():return fail("兑换种类重号。")
			classes[x[0]]=x[1]
	if classes.size()!=PAIR.size():return fail("原十二属性分类缺损。")
	var lines=src[3].split("\n",false);var keys=lines[0].trim_prefix("\uFEFF").trim_suffix("\r").split("\t")
	var idx={}
	for k in keys:
		if idx.has(k):return fail("原物表列重复。")
		idx[k]=idx.size()
	for key in ["uID","szName","uPrice","strDesc","uAmountLimit","unMonopoly","uIDAction","ucUseRule"]:
		if not idx.has(key):return fail("原易元石物表字段缺损。")
	var actual={}
	for i in range(1,lines.size()):
		var l=lines[i].trim_suffix("\r");var id=l.get_slice("\t",idx.uID)
		if id!=MATERIAL and not rows.has(id):continue
		var f=l.split("\t")
		if f.size()!=keys.size() or actual.has(id):return fail("原兑换端点或材料行重复/残缺。")
		actual[id]={"name":f[idx.szName],"row_sha":l.sha256_text()}
		if id==MATERIAL:
			if f[idx.szName]!="易元石" or f[idx.uPrice]!="0" or f[idx.uAmountLimit]!="1" or f[idx.unMonopoly]!="87" or f[idx.uIDAction]!="0" or f[idx.ucUseRule]!="0" or not f[idx.strDesc].contains("鲁小班") or not f[idx.strDesc].contains("同类型其它属性"):return fail("原易元石用途不符。")
			material=actual[id].duplicate();material.id=id
	if material.is_empty() or actual.size()!=181:return fail("真实原兑换端点或材料缺证。")
	for clue in ["258343=    请放入追加+%d以上的%s%d洞装备及%s。","258346=兑换后，装备追加等级将降到%u级的0%%，确定兑换吗？","258347=    此物品已封印了幻兽/首领，无法进行此操作！","258391=装备转换成功！"]:
		if not src[4].contains(clue):return fail("原兑换条件或降阶/封印提示未核。")
	for key in LAYOUT:
		var f={}
		for l in parser.section(src[5],key).split("\n",false):
			var x=l.strip_edges().split("=")
			if x.size()==2:f[x[0]]=x[1]
		var d=[]
		for k in ["x","y","w","h"]:
			if not Parser.num(str(f.get(k,"")),4096):return fail("真实原界面坐标未核。")
			d.append(int(f[k]))
		if d!=LAYOUT[key]:return fail("原兑换窗布局不同。")
		layout[key]=d
	if not parser.section(src[6],"Equip_ExchangeBG").contains("Frame0=data/interface/Equip/ExchangeBG.dds") or not parser.section(src[6],"Equip_ExchangeBtn").contains("Frame0=data/interface/Equip/ExchangeBtnNormal.dds") or not parser.section(src[7],"Item"+MATERIAL).contains("Frame0=data/ItemMinIcon/2020094.dds"):return fail("原装备兑换皮肤/材料图登记缺失。")
	return current(true) or fail("原资料读取中变化。")
