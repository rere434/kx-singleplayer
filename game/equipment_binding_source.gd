extends RefCounted
const DB=preload("res://runtime/content_db.gd")
const Grocery=preload("res://game/grocery_catalog.gd")
const PATHS=[["version.dat"],["ini","StrRes.ini"]]
var root=""
var shop=Grocery.new()
var files=[]
var error=""
func fail(s:String)->bool:error=s;files=[];return false
func current(deep:=false)->bool:
	if files.size()!=PATHS.size() or not shop.current(root,deep):return false
	var db=DB.new();db.root_path=root
	for i in PATHS.size():
		var p=db._safe_file(PATHS[i]);var old=files[i];var f=FileAccess.open(p,FileAccess.READ) if p!="" else null
		if f==null or p!=old.path or f.get_length()!=old.size or FileAccess.get_modified_time(p)!=old.mtime or (deep and FileAccess.get_sha256(p)!=old.sha):return false
	return true
func load_local(path:String)->bool:
	root=path;files=[];error="";shop=Grocery.new()
	if not root.is_absolute_path() or not shop.read(path):return fail("缺本机原杂货货架或物品表。")
	for id in Grocery.BIND_SYMBOLS:
		if shop.rows.get(id,{}).get("kind")!="binding_symbol" or shop.rows[id].reason!="":return fail("原绑定/解除符身份未核。")
	var db=DB.new();db.root_path=root;db._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"));var data=[]
	for i in PATHS.size():
		var p=db._safe_file(PATHS[i]);var f=FileAccess.open(p,FileAccess.READ) if p!="" else null
		if f==null or f.get_length()<1 or f.get_length()>[128,16777216][i]:return fail("缺原版本/绑定消息证据。")
		files.append({"path":p,"size":f.get_length(),"mtime":FileAccess.get_modified_time(p),"sha":FileAccess.get_sha256(p)})
		data.append(db._decode(f.get_buffer(f.get_length()),false))
	if data[0].strip_edges()!="5670":return fail("只核当版客户端5670。")
	for s in ["180162=该装备当前处于绑定待解除状态，是否重新进行绑定","180169=您的装备已绑定，不可进行出售","180180=该装备已经签订了绑定，并处予绑定待解除状态，无法再次解除","180182=</#00ff00>%s将于%d年%02d月%02d日解除绑定","258332=您的装备上有封印效果，无法解绑，请先取下后再解绑"]:
		if not data[1].contains(s):return fail("原绑定状态、审核日期或封印禁止条件未核。")
	return current(true) or fail("本机绑定资料读取期间变化。")
