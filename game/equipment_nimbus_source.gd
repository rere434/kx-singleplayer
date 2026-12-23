extends RefCounted
## Actual client 5670 help [58], map destination and string table. Distinct
## historical accumulated spirit vs the old direct drill's tool provenance.
const DB=preload("res://runtime/content_db.gd")
const PATHS=[["version.dat"],["ini","Helptxt.ini"],["ini","MapDestination.ini"],["ini","StrRes.ini"]]
const FIRST=6000
const SECOND=18000
const VALUES=[0,1,5,20,200]
var root=""
var files=[]
var error=""
func fail(s:String)->bool:error=s;files=[];return false
func current(deep:=false)->bool:
	if files.size()!=PATHS.size():return false
	var db=DB.new();db.root_path=root
	for i in PATHS.size():
		var p=db._safe_file(PATHS[i]);var old=files[i];var f=FileAccess.open(p,FileAccess.READ) if p!="" else null
		if f==null or p!=old.path or f.get_length()!=old.size or FileAccess.get_modified_time(p)!=old.mtime or (deep and FileAccess.get_sha256(p)!=old.sha):return false
	return true
func section(t:String,key:String)->String:
	var start=t.find("["+key+"]")
	if start<0:return ""
	var rest=t.substr(start+key.length()+2);var e=rest.find("\n[")
	return rest.substr(0,e) if e>=0 else rest
func load_local(path:String)->bool:
	root=path;files=[];error=""
	if not root.is_absolute_path():return fail("缺展开的原客户端资料。")
	var db=DB.new();db.root_path=root;db._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var data=[]
	for i in PATHS.size():
		var p=db._safe_file(PATHS[i]);var f=FileAccess.open(p,FileAccess.READ) if p!="" else null
		if f==null or f.get_length()<1 or f.get_length()>[128,4194304,2097152,16777216][i]:return fail("缺原灵气资料："+"/".join(PATHS[i]))
		files.append({"path":p,"mtime":FileAccess.get_modified_time(p),"size":f.get_length(),"sha":FileAccess.get_sha256(p)})
		data.append(db._decode(f.get_buffer(f.get_length()),false))
	if data[0].strip_edges()!="5670":return fail("仅已核客户端5670原灵气。")
	var h=section(data[1],"58").replace(" ","").replace("\t","").replace("\r","")
	for clue in ["6000时，可以直接开启该装备的第一个洞","18000时，可以直接开启该装备的第二个洞","副装备将消失","副装备品质良品上品精品仙品","提升灵气值+1+5+20+200"]:
		if not h.contains(clue):return fail("原帮助[58]开孔、消耗或品质灵气证据不全。")
	var map=section(data[2],"装备灵气")
	if not map.contains("同类品质装备") or not map.contains("npcid=1668"):return fail("原灵宝仙同类融合身份未核。")
	for clue in ["160043=这个凡俗物品，无法通过修炼获得灵气。","160047=绑定装备不可进行各种融合操作！","160052=主炼物品无法再作为辅助材料","190227=武器不能用灵石开洞"]:
		if not data[3].contains(clue):return fail("原融合禁止条件缺证。")
	return current(true) or fail("原资料读取期间改变。")
static func stage(points:int)->int:return 2 if points>=SECOND else (1 if points>=FIRST else 0)
static func initial(piece:Dictionary)->Dictionary:
	var holes=int(piece.get("socket",{}).get("holes",0))
	return {"schema":1,"points":SECOND if holes==2 else (FIRST if holes==1 else 0),"opened_mask":0}
static func get_progress(piece:Dictionary)->Dictionary:return piece.get("nimbus",initial(piece)).duplicate(true)
