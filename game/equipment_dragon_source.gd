extends RefCounted
## Independent Dragon Soul family; not pet's soul, ordinary inlay gems,
## refinement stars, or the named Dragon Soul earrings/bow.
const DB=preload("res://runtime/content_db.gd")
const RefSource=preload("res://game/equipment_refine_source.gd")
const PATHS=[["version.dat"],["ini","longhun.ini"],["ini","Helptxt.ini"],["ini","StrRes.ini"],["ini","skin","default","GUI.ini"],["ani","Control.Ani"],["ini","sdb_tsv","ItemType.tsv"]]
const NAMES=["hp","mp","atk","def","spd"]
const FIELDS=["unAttrValueAdd_0","unAttrValueAdd_1","unAttrValueAdd_2","unAttrValueAdd_3","unAttrValueAdd_7"]
const POOLS={1:[9,7,3,2],2:[10,8,4,3],3:[11,9,5,4],4:[12,10,6,5],5:[13,11,7,6],6:[14,12,8,7],7:[15,13,9,8],8:[16,14,10,9],9:[17,15,11,10],10:[17,15,12,11],11:[17,15,13,12],12:[17,15,13],13:[14],14:[15],15:[16],16:[17],17:[18]}
const GEOMETRY={"0-1930":[22,95,346,315],"1930-5629":[205,33,66,67],"1930-5630":[56,33,66,65],"1930-5631":[70,270,65,24],"1930-5632":[185,270,75,25],"0-1931":[22,95,346,315],"1931-5633":[57,0,65,66],"1931-5634":[57,110,67,66],"1931-5636":[203,57,67,68],"1931-5635":[143,65,45,37],"1931-5637":[70,270,75,23],"1931-5638":[185,270,75,25]}
var root=""
var rows={}
var edges={}
var layout={}
var files=[]
var error=""
static func id(rank:int)->String:return str(5000000+rank) if rank>=1 and rank<=18 else ""
static func rank(id_:String)->int:
	if not RefSource.num(id_,5000018) or int(id_)<5000001:return 0
	return int(id_)-5000000
func fail(s:String)->bool:error=s;rows={};edges={};layout={};files=[];return false
func current(deep:=false)->bool:
	if files.size()!=PATHS.size():return false
	var db=DB.new();db.root_path=root
	for i in PATHS.size():
		var p=db._safe_file(PATHS[i]);var old=files[i];var f=FileAccess.open(p,FileAccess.READ) if p!="" else null
		if f==null or p!=old.path or f.get_length()!=old.size or FileAccess.get_modified_time(p)!=old.mtime or (deep and FileAccess.get_sha256(p)!=old.sha):return false
	return true
func load_local(path:String)->bool:
	root=path;rows={};edges={};layout={};files=[];error=""
	if not root.is_absolute_path():return fail("缺原客户端根。")
	var db=DB.new();db.root_path=root;db._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var data=[]
	for i in PATHS.size():
		var p=db._safe_file(PATHS[i]);var f=FileAccess.open(p,FileAccess.READ) if p!="" else null
		if f==null or f.get_length()<1 or f.get_length()>[128,1048576,4194304,16777216,8388608,8388608,67108864][i]:return fail("原龙魂资料缺失："+"/".join(PATHS[i]))
		files.append({"path":p,"size":f.get_length(),"mtime":FileAccess.get_modified_time(p),"sha":FileAccess.get_sha256(p)})
		if i<6:data.append(db._decode(f.get_buffer(f.get_length()),false))
	if data[0].strip_edges()!="5670":return fail("原客户端版本未核。")
	var parser=RefSource.new();var h=parser.section(data[2],"162")
	for clue in ["2个相同等阶的龙魂","12-13阶：3天","14-15阶：5天","16阶以上：7天","若装备未绑定将会被自动绑定"]:
		if not h.contains(clue):return fail("原龙魂融合或高阶保护规则缺失。")
	for clue in ["290502=</S15>如需更换龙魂，需要先摘除已有龙魂","290624=</#0xFFFF00>龙魂位：可镶嵌一个龙魂","290626=摘除%d阶龙魂时,3天内该龙魂将不可交易、不可升级且不可丢弃","290635=该龙魂已是最高等阶","281646=镶嵌龙魂的装备不允许作为追加的副材料"]:
		if not data[3].contains(clue):return fail("原龙魂独立位与保护提示缺失。")
	for ln in data[1].split("\n",false):
		var v=ln.strip_edges().replace("\t"," ").split(" ",false)
		if v.is_empty():continue
		if v.size()!=2 or rank(v[0])==0 or rank(v[1])!=rank(v[0])+1 or edges.has(rank(v[0])):return fail("原龙魂升级边不完整。")
		edges[rank(v[0])]=rank(v[1])
	if edges.size()!=17:return fail("原17阶升级登记缺失。")
	for k in GEOMETRY:
		var f={}
		for line in parser.section(data[4],k).split("\n",false):
			var l=line.strip_edges()
			if l.contains("="):f[l.get_slice("=",0)]=l.substr(l.find("=")+1)
		var r=[]
		for key in ["x","y","w","h"]:
			if not RefSource.num(str(f.get(key,"")),4096):return fail("原龙魂控件缺坐标。")
			r.append(int(f[key]))
		if r!=GEOMETRY[k]:return fail("龙魂控件与当前实证不同。")
		layout[k]=r
	for k in ["DragonAnima_DragonAnimaBG2","DragonAnima_DragonUpdateBG","DragonAnima_EnchaseBtn","DragonAnima_UpdateBtn"]:
		if not parser.section(data[5],k).contains("Frame0=data/interface/"):return fail("原龙魂皮肤登记缺失。")
	var f=FileAccess.open(files[6].path,FileAccess.READ);var header=f.get_line().strip_edges().trim_prefix("\uFEFF").split("\t");var columns={}
	var keys=["uID","szName","strTypeDesc","strDesc","uEmoneyPrice","uPrice","uIDAction","uAmountLimit","ucPackNumLimit","unMonopoly","unAddBat"]+FIELDS
	for k in keys:
		if header.count(k)!=1:return fail("原龙魂物品数据缺列。")
		columns[k]=header.find(k)
	while f.get_position()<f.get_length():
		var line=f.get_line()
		if columns.uID==0 and not line.begins_with("50000"):continue
		var a=line.split("\t")
		if a.size()!=header.size():continue
		var no=rank(a[columns.uID])
		if no==0:continue
		if rows.has(no):return fail("原龙魂阶重复。")
		var d={}
		for k in keys:d[k]=a[columns[k]]
		if d.szName!=str(no)+"阶龙魂" or d.strTypeDesc!="物品说明" or not d.strDesc.contains("将这个龙魂镶嵌到装备") or d.uPrice!="0" or d.uIDAction!="9200000" or d.uAmountLimit!="1" or d.ucPackNumLimit!="0" or d.unMonopoly!=("64" if no>=7 else "0") or not RefSource.num(d.uEmoneyPrice,100000) or not RefSource.num(d.unAddBat,1000):return fail("原龙魂身份不吻合。")
		var values=[]
		for k in FIELDS:
			if not RefSource.num(d[k],1000000) or int(d[k])<1:return fail("原龙魂属性缺证。")
			values.append(int(d[k]))
		var raw=[d.uID,d.szName,d.uEmoneyPrice,d.unAddBat,d.unMonopoly]
		for k in FIELDS:raw.append(d[k])
		rows[no]={"id":d.uID,"name":d.szName,"rank":no,"price":int(d.uEmoneyPrice),"stats":values,"battle_power":int(d.unAddBat),"restricted":no>=12,"source_monopoly":int(d.unMonopoly),"sha":"|".join(raw).sha256_text()}
	if rows.size()!=18:return fail("原18阶龙魂缺失。")
	# Official 2020 original purchase tooltip: 6th costs 128 Spirit
	# Stones, displays five specific flat values, independent of row label.
	if rows[6].price!=128 or rows[6].stats!=[320,64,80,48,38] or rows[1].price!=12 or rows[2].price!=20 or rows[3].price!=30:return fail("原实图价格或效果与本机源不符。")
	return current(true) or fail("读取期间原表变化。")
func record(n:int)->Dictionary:
	var x=rows.get(n,{})
	if x.is_empty():return {}
	return {"schema":1,"id":x.id,"rank":n,"stats":x.stats.duplicate(),"battle_power":x.battle_power,"row_sha":x.sha}
func piece_ok(r:Dictionary)->bool:
	var n=int(r.get("rank",0));var x=record(n)
	if x.is_empty() or r.get("schema")!=1 or r.get("id")!=x.id or r.get("battle_power")!=x.battle_power or r.get("row_sha")!=x.row_sha or not r.get("stats") is Array or r.stats.size()!=5:return false
	for i in 5:
		if r.stats[i]!=x.stats[i]:return false
	return true
static func success_bp(n:int)->int:return 5000 if n>=1 and n<=12 else (10000 if n>=13 and n<=17 else 0)
static func protection_seconds(n:int)->int:return (259200 if n<=13 else (432000 if n<=15 else 604800)) if n>=12 and n<=18 else 0
