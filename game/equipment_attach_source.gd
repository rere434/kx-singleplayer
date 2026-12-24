extends RefCounted
## Source proves six materials, five possible types, double chance categories,
## first direct / later explicit choice, not the random numerical value pool.
const Quick=preload("res://game/forge_source_sections.gd")
const DB=preload("res://runtime/content_db.gd")
const Parser=preload("res://game/equipment_refine_source.gd")
const PATHS=[["version.dat"],["ini","EquipOperator.ini"],["ini","StrRes.ini"],["ini","MapDestination.ini"],["ini","skin","default","GUI.ini"],["ani","Control.Ani"],["ini","sdb_tsv","ItemType.tsv"]]
const MATERIALS={"8003000":["斑斓石",12,0],"8003003":["强化斑斓石",29,0],"8003010":["血脂石",136,0],"8003013":["白碧石",2720,0],"2001101":["开天宝锥",2700,96],"2001102":["辟地宝钻",8280,96]}
const GUARANTEED=["8003013","2001101","2001102"]
const STATS=["hp","mp","atk","def","spd"]
const LAYOUT={"0-2349":[17,67,494,284],"2349-5610":[34,30,76,81],"2349-5611":[213,19,214,31],"2349-5612":[164,70,143,76],"2349-5615":[333,70,143,76],"2349-5618":[39,175,67,67],"2349-5619":[154,210,317,72],"2349-5620":[266,155,108,38],"2349-5621":[198,158,76,25],"2349-5623":[367,158,76,25]}
var root=""
var files=[]
var rows={}
var layout={}
var error=""
func fail(s:String)->bool:error=s;files=[];rows={};layout={};return false
func current(deep:=false)->bool:
	if files.size()!=PATHS.size():return false
	var d=DB.new();d.root_path=root
	for i in PATHS.size():
		var p=d._safe_file(PATHS[i]);var old=files[i];var f=FileAccess.open(p,FileAccess.READ) if p!="" else null
		if f==null or p!=old.path or f.get_length()!=old.size or FileAccess.get_modified_time(p)!=old.mtime or (deep and FileAccess.get_sha256(p)!=old.sha):return false
	return true
func load_local(path:String)->bool:
	root=path;files=[];rows={};layout={};error=""
	if not root.is_absolute_path():return fail("缺原根目录。")
	var d=DB.new();d.root_path=root;d._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var text=[]
	for i in PATHS.size():
		var p=d._safe_file(PATHS[i]);var f=FileAccess.open(p,FileAccess.READ) if p!="" else null
		if f==null or f.get_length()<1 or f.get_length()>[128,2097152,16777216,4194304,8388608,8388608,67108864][i]:return fail("原附灵资料缺失："+"/".join(PATHS[i]))
		files.append({"path":p,"size":f.get_length(),"mtime":FileAccess.get_modified_time(p),"sha":FileAccess.get_sha256(p)})
		if i<6:
			var raw=f.get_buffer(f.get_length())
			match i:
				0:text.append(raw.get_string_from_ascii())
				1:text.append(Quick.subset(raw,["AttachSoulItem"],true,d))
				4:text.append(Quick.subset(raw,LAYOUT.keys(),true,d))
				5:text.append(Quick.subset(raw,["KiloSmelt_AddSoul2Btn","KiloSmelt_AttributeRim","KiloSmelt_NAttributeRim","KiloSmel_SelectBtn"],true,d))
				_:text.append(d._decode(raw,false))
	if text[0].strip_edges()!="5670":return fail("仅核5670。")
	var parse=Parser.new();var known={}
	for ln in parse.section(text[1],"AttachSoulItem").split("\n",false):
		var k=ln.strip_edges()
		if k=="" or k.begins_with(";"):continue
		if not MATERIALS.has(k) or known.has(k):return fail("六种原附灵材料登记未核。")
		known[k]=true
	if known.size()!=6:return fail("原附灵材料不齐。")
	for hint in ["斑斓石、强化斑斓石有几率获得双属性","血脂石有较高几率获得双属性","白碧石、开天宝锥、辟地宝钻必定获得双属性","第一次附灵将直接获得属性","此后每次可保留原属性或选择新属性","281623=该装备有未选择的附灵属性"]:
		if not text[2].contains(hint):return fail("原生成、选择或双属性类别未核。")
	if not parse.section(text[3],"装备附灵").contains("npcid=11964"):return fail("原千锤百炼大师未核。")
	for k in LAYOUT:
		var fields={}
		for l in parse.section(text[4],k).split("\n",false):
			var e=l.strip_edges()
			if e.contains("="):fields[e.get_slice("=",0)]=e.substr(e.find("=")+1)
		var box=[]
		for key in ["x","y","w","h"]:
			if not Parser.num(str(fields.get(key,"")),4096):return fail("原附灵界面坐标缺失。")
			box.append(int(fields[key]))
		if box!=LAYOUT[k]:return fail("原附灵界面坐标与本机证据不吻合。")
		layout[k]=box
	for key in ["KiloSmelt_AddSoul2Btn","KiloSmelt_AttributeRim","KiloSmelt_NAttributeRim","KiloSmel_SelectBtn"]:
		if not parse.section(text[5],key).contains("Frame0=data/interface/KiloSmelt/"):return fail("原附灵皮肤登记缺失。")
	var rows_raw=FileAccess.get_file_as_bytes(files[6].path)
	var lines=rows_raw.get_string_from_utf8().split("\n",false);if lines.is_empty():return fail("原附灵道具表缺失。")
	var header=lines[0].strip_edges().trim_prefix("\uFEFF").split("\t");var cols={}
	var wanted=["uID","szName","uPrice","uEmoneyPrice","uAmountLimit","ucPackNumLimit","unMonopoly","strDesc"]
	for k in wanted:
		if header.count(k)!=1:return fail("原附灵道具表缺列。")
		cols[k]=header.find(k)
	for line_no in range(1,lines.size()):
		var line=lines[line_no].trim_suffix("\r");var id=line.get_slice("\t",cols.uID)
		if not MATERIALS.has(id):continue
		var a=line.split("\t")
		if a.size()!=header.size():return fail("原附灵材质行缺损。")
		if rows.has(id):return fail("原附灵道具ID重复。")
		var r={}
		for k in wanted:r[k]=a[cols[k]]
		var proof=MATERIALS[id]
		if r.szName!=proof[0] or r.uEmoneyPrice!=str(proof[1]) or r.uPrice!="0" or r.uAmountLimit!="1" or r.ucPackNumLimit!="0" or r.unMonopoly!=str(proof[2]) or not r.strDesc.contains("附灵"):return fail("原附灵材质身份/用途未核："+id)
		var raw=[]
		for k in wanted:raw.append(r[k])
		rows[id]={"id":id,"name":r.szName,"price":int(r.uEmoneyPrice),"guaranteed":id in GUARANTEED,"sha":"|".join(raw).sha256_text()}
		if id=="8003000":rows[id].ordinary_level_forge=r.strDesc.contains("等级锻造大师") and r.strDesc.contains("装备等级") and r.strDesc.contains("一定几率")
	if rows.size()!=6:return fail("原附灵道具实际行缺失。")
	return current(true) or fail("读取期间原资料变化。")
static func receipt(x:Dictionary)->String:
	var a=[str(x.material),str(x.material_sha),str(int(x.double_bp))]
	for r in x.attrs:a.append("%s:%d:%d:%d"%[r.stat,int(r.value),int(r.lo),int(r.hi)])
	return "|".join(a).sha256_text()
func piece_ok(x:Dictionary)->bool:
	var r=rows.get(x.get("material",""),{})
	if r.is_empty() or x.get("material_sha")!=r.sha or not x.get("attrs") is Array or x.attrs.size() not in [1,2] or x.get("schema")!=1:return false
	var bp=int(x.get("double_bp",-1))
	if r.guaranteed and (bp!=10000 or x.attrs.size()!=2):return false
	if not r.guaranteed and (bp<1 or bp>=10000):return false
	var ids={}
	for a in x.attrs:
		if not a is Dictionary or a.get("stat") not in STATS or ids.has(a.stat) or int(a.get("lo",0))<1 or int(a.get("value",0))<int(a.lo) or int(a.get("value",0))>int(a.get("hi",0)):return false
		ids[a.stat]=true
	return x.get("receipt","")==receipt(x)
