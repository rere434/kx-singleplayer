extends RefCounted
## Raw 5670 equipment tempering. Attack column 3 is independently verified
## by official screenshots (32→33:396→409; rank100:1500). Other four column
## names are explicitly local mapped in policy, not claimed original headers.
const DB=preload("res://runtime/content_db.gd")
const PATHS=[["version.dat"],["ini","EquipOperator.ini"],["ini","Helptxt.ini"],["ini","EquipmentName.ini"],["ini","MapDestination.ini"],["ini","StrRes.ini"],["ini","sdb_tsv","ItemType.tsv"]]
const STONE="8003070"
const CHANCE_BP=6500
const MAX_RANK=120
const TYPES={"110":["法力型玉佩类","mp"],"111":["生命型玉佩类","hp"],"120":["生命型手镯类","hp"],"121":["攻击型手镯类","atk"],"140":["攻击型戒指类","atk"],"150":["生命型耳环类","hp"],"131":["蜀山派衣服","def"],"132":["蓬莱派衣服","def"],"133":["修罗派衣服","def"],"134":["禅宗派衣服","def"],"135":["望月派衣服","def"],"160":["防御型腰带类","def"],"161":["敏捷型腰带类","spd"],"180":["敏捷型鞋子类","spd"],"181":["防御型鞋子类","def"],"410":["刀","atk"],"420":["剑","atk"],"431":["轮","atk"],"440":["宝伞","atk"],"500":["弓","atk"],"510":["通用武器刀","atk"],"511":["通用武器枪","atk"],"512":["通用武器斧","atk"],"560":["棍","atk"],"561":["禅杖","atk"],"564":["法杖","atk"],"570":["匕首","atk"]}
const OPTIONAL_TYPES={"151":["法力型耳环类","mp"],"136":["罗刹派衣服","def"]}
const UNKNOWN_COLUMNS=["hp","mp","def","spd"]
var root=""
var files=[]
var rows={}
var types={}
var titles={}
var material={}
var error=""
func fail(note:String)->bool:error=note;files=[];rows={};types={};titles={};material={};return false
static func num(s:String,cap:=1000000000)->bool:return s.is_valid_int() and str(int(s))==s and int(s)>=0 and int(s)<=cap
func section(t:String,key:String)->String:
	var start=t.find("["+key+"]")
	if start<0:return ""
	var rest=t.substr(start+key.length()+2);var e=rest.find("\n[")
	return rest.substr(0,e) if e>=0 else rest
func current(deep:=false)->bool:
	if files.size()!=PATHS.size():return false
	var db=DB.new();db.root_path=root
	for i in PATHS.size():
		var p=db._safe_file(PATHS[i]);var old=files[i];var f=FileAccess.open(p,FileAccess.READ) if p!="" else null
		if f==null or p!=old.path or f.get_length()!=old.size or FileAccess.get_modified_time(p)!=old.mtime or (deep and FileAccess.get_sha256(p)!=old.sha):return false
	return true
func load_local(path:String)->bool:
	root=path;files=[];rows={};types={};titles={};material={};error=""
	if not root.is_absolute_path():return fail("缺少本机原客户端。")
	var db=DB.new();db.root_path=root;db._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var data=[]
	for i in PATHS.size():
		var p=db._safe_file(PATHS[i]);var f=FileAccess.open(p,FileAccess.READ) if p!="" else null
		if f==null or f.get_length()<1 or f.get_length()>[128,2097152,4194304,4194304,4194304,16777216,67108864][i]:return fail("缺原精炼文件："+"/".join(PATHS[i]))
		files.append({"path":p,"size":f.get_length(),"mtime":FileAccess.get_modified_time(p),"sha":FileAccess.get_sha256(p)})
		if i<6:data.append(db._decode(f.get_buffer(f.get_length()),false))
	if data[0].strip_edges()!="5670":return fail("只核客户端5670。")
	var h=section(data[2],"161").replace(" ","").replace("\t","")
	if not h.contains("使用精炼石成功精炼的几率为65%") or not h.contains("装备类型对应的属性提升"):return fail("原精炼成功率或类型属性证据不全。")
	var map=section(data[4],"装备精炼")
	if not map.contains("npcid=11964") or not map.contains("精炼石"):return fail("原千锤百炼大师来源未核。")
	for clue in ["110263=请放入精炼装备","110265=", "武器精炼属性类型与穿戴者职业匹配","281500=该装备精炼达到上限"]:
		if not data[5].contains(clue):return fail("原精炼界面类型或上限未核。")
	var s=section(data[1],"AddStar")
	for line in s.split("\n",false):
		var fields=line.strip_edges().replace("\t"," ").split(" ",false)
		if fields.is_empty():continue
		if fields.size()!=6:return fail("原五属性精炼行不全。")
		for item in fields:
			if not num(item):return fail("原精炼数值异常。")
		var rank=int(fields[0]);var values=[]
		if rank<0 or rank>MAX_RANK or rows.has(rank):return fail("原精炼等级重复或越界。")
		for i in range(1,6):values.append(int(fields[i]))
		rows[rank]={"values":values,"sha":" ".join(fields).sha256_text()}
	if rows.size()!=121 or rows.get(0,{}).get("values")!=[0,0,0,0,0]:return fail("原精炼0–120完整阶数缺失。")
	for rank in range(1,121):
		if not rows.has(rank):return fail("原精炼缺阶。")
		for i in 5:
			if rows[rank].values[i]<=rows[rank-1].values[i]:return fail("原精炼增长谱不连续。")
	if rows[32].values[2]!=396 or rows[33].values[2]!=409 or rows[100].values[2]!=1500:return fail("攻击第三列与所核官方原实图不符。")
	if section(data[1],"AddStarItem").strip_edges()!=STONE:return fail("原精炼材料登记不符。")
	for ln in section(data[1],"StarTitle").split("\n",false):
		var f=ln.strip_edges().replace("\t"," ").split(" ",false)
		if f.is_empty():continue
		if f.size()!=5 or not num(f[0],120) or int(f[0])%10!=0 or not f[1].begins_with("KiloSmelt_"):return fail("原精炼星阶图标登记异常。")
		titles[int(f[0])]=f[1]
	if titles.size()!=12:return fail("原精炼星阶登记不完整。")
	var optional_rows={}
	for ln in data[3].split("\n",false):
		var f=ln.strip_edges().split(",",false)
		if f.size()>=1 and OPTIONAL_TYPES.has(f[0]):
			if not optional_rows.has(f[0]):optional_rows[f[0]]=[]
			optional_rows[f[0]].append(f[1] if f.size()==2 else "")
		if f.size()!=2 or not TYPES.has(f[0]):continue
		if types.has(f[0]) or TYPES[f[0]][0]!=f[1]:return fail("原装备类别与已核名录不符。")
		types[f[0]]=TYPES[f[0]].duplicate()
	if types.size()!=TYPES.size():return fail("原装备类别身份缺失。")
	for key in OPTIONAL_TYPES:
		if optional_rows.get(key,[])==[OPTIONAL_TYPES[key][0]]:types[key]=OPTIONAL_TYPES[key].duplicate()
	var f=FileAccess.open(files[6].path,FileAccess.READ);var header=f.get_line().strip_edges().trim_prefix("\uFEFF").split("\t");var col={}
	var fields=["uID","szName","strTypeDesc","strDesc","uEmoneyPrice","uPrice","uAmountLimit","ucPackNumLimit","unMonopoly","ucUseRule","uIDAction","uGodBillPrice","unMedalPrice","unArenaTLPrice","unContributionPrice","uIntegralPrice","unExploitPrice"]
	for k in fields:
		if header.count(k)!=1:return fail("精炼石原物品表缺列。")
		col[k]=header.find(k)
	while f.get_position()<f.get_length():
		var ln=f.get_line()
		if col.uID==0 and not ln.begins_with(STONE+"\t"):continue
		var a=ln.split("\t")
		if a.size()!=header.size() or a[col.uID]!=STONE:continue
		if not material.is_empty():return fail("精炼石原行重复。")
		for k in fields:material[k]=a[col[k]]
	if material.get("szName")!="精炼石" or material.get("strTypeDesc")!="宝石" or not str(material.get("strDesc","")).contains("一定几率使装备星级提升") or material.get("uEmoneyPrice")!="54" or material.get("uAmountLimit")!="1" or material.get("ucPackNumLimit")!="99":return fail("精炼石原身份、说明或原价不符。")
	for k in ["uPrice","unMonopoly","ucUseRule","uIDAction","uGodBillPrice","unMedalPrice","unArenaTLPrice","unContributionPrice","uIntegralPrice","unExploitPrice"]:
		if material.get(k)!="0":return fail("精炼石原限制/其他币种未核。")
	return current(true) or fail("原资料读取期间变化。")
func stat_for(id:String)->String:return str(types.get(id.left(3),["",""])[1]) if id.length()==6 and num(id) else ""
func effect(rank:int,stat:String,column:int)->Dictionary:
	if not rows.has(rank) or column<1 or column>5 or stat not in ["hp","mp","atk","def","spd"] or (stat=="atk" and column!=3) or (stat!="atk" and column==3):return {}
	var r=rows[rank]
	return {"schema":1,"rank":rank,"stat":stat,"column":column,"value":int(r.values[column-1]),"row_sha":r.sha}
func piece_ok(id:String,record:Dictionary)->bool:
	var r=effect(int(record.get("rank",0)),str(record.get("stat","")),int(record.get("column",0)))
	return not r.is_empty() and stat_for(id)==r.stat and record.get("schema")==1 and r.value==record.get("value") and r.row_sha==record.get("row_sha")
