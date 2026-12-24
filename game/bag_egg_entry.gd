extends RefCounted
## Original 5670 local help 3 explicitly says right-clicking a held egg enters incubation.
const P=preload("res://game/egg_package.gd")
const KEY="res://rules/bag_egg_entry.json"
const OVER="user://bag_egg_entry.local.json"
static func mode()->String:
	var b=JSON.parse_string(FileAccess.get_file_as_string(KEY))
	if not b is Dictionary or b.size()!=2 or b.get("schema")!="kx.bag-egg-entry/1":return ""
	var m=b.get("mode")
	var dir=DirAccess.open("user://")
	if dir==null or dir.is_link(OVER.get_file()) or dir.dir_exists(OVER.get_file()):return ""
	if FileAccess.file_exists(OVER):
		var f=FileAccess.open(OVER,FileAccess.READ)
		if not f or f.get_length()>512:return ""
		var v=JSON.parse_string(f.get_as_text());if not v is Dictionary or v.size()!=1:return ""
		m=v.get("mode")
	return m if m is String and m in ["place_one","confirm_first"] else ""
static func native(root:String)->bool:
	var db=P.DB.new();db.root_path=root;db._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var raw=P.Role._read(db,"ini/Helptxt.ini",256*1024)
	if raw.is_empty() or raw.has(0):return false
	var key="";var seen=false;var lines=""
	for s in db._decode(raw,db._utf8_probe(raw)).split("\n",false):
		var row=s.strip_edges()
		if row.begins_with("[") and row.ends_with("]"):
			key=row
			if key=="[3]":
				if seen:return false
				seen=true
		elif key=="[3]":lines+=row+"\n"
	return seen and lines.contains("批量孵化所") and lines.contains("右键点击背包中的蛋宠") and lines.contains("蛋宠直接进入孵化状态")
