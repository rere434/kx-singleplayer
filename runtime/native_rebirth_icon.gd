extends RefCounted
## Exact source Frame0 and original 22px equipment marker. Does not infer
## the unseen passive-rebirth panel layout or other state icons.
const Safe=preload("res://runtime/local_path.gd")
const GUI="ini/skin/default/GUI.ini"
const ANI="ani/control.ani"
const SECTION="453-3258"
const KEY="equip_newbornpic"
const REL="data/interface/equip/newbornpic.dds"
static func section(root:String,rel:String,id:String)->Dictionary:
	var p=Safe.file(root,rel);var f=FileAccess.open(p,FileAccess.READ) if p!="" else null
	if f==null or f.get_length()<1 or f.get_length()>16*1024*1024:return {}
	# Section names and relevant fields are ASCII even when unrelated
	# captions are GBK. Do not reinterpret those captions as UTF8.
	var result={};var seen=false;var active=false;var raw=f.get_buffer(f.get_length())
	if raw.find(0)>=0:return {}
	for l in raw.get_string_from_ascii().split("\n",false):
		var row=l.strip_edges().to_lower()
		if row.begins_with("[") and row.ends_with("]"):
			active=row=="["+id.to_lower()+"]"
			if active:
				if seen:return {}
				seen=true
		elif active and row.contains("="):
			var n=row.find("=");var k=row.substr(0,n).strip_edges()
			if result.has(k):return {}
			result[k]=row.substr(n+1).strip_edges().replace("\\","/")
	return result if seen else {}
static func read_exact(root:String)->Dictionary:
	var gui=section(root,GUI,SECTION);var ani=section(root,ANI,KEY)
	if gui.get("x")!="147" or gui.get("y")!="282" or gui.get("w")!="22" or gui.get("h")!="22" or gui.get("type")!="4" or gui.get("anisection")!=KEY or ani.get("frameamount")!="1" or ani.get("frame0")!=REL:return {"ok":false,"status":"original_layout_or_ani_missing"}
	var path=Safe.file(root,REL)
	var f=FileAccess.open(path,FileAccess.READ) if path!="" else null
	if f==null or f.get_length()<128 or f.get_length()>1024*1024:return {"ok":false,"status":"original_dds_missing","rel":REL}
	var raw=f.get_buffer(f.get_length());var img=Image.new()
	if raw.slice(0,4).get_string_from_ascii()!="DDS " or raw.decode_u32(12)!=32 or raw.decode_u32(16)!=32 or img.load_dds_from_buffer(raw)!=OK or (img.is_compressed() and img.decompress()!=OK):return {"ok":false,"status":"original_dds_decode","rel":REL}
	var rect=img.get_used_rect()
	if not rect.has_area() or rect.size.x>32 or rect.size.y>32:return {"ok":false,"status":"original_dds_empty","rel":REL}
	return {"ok":true,"status":"actual_original_icon","rel":REL,"gui":Rect2i(147,282,22,22),"image_px":Vector2i(32,32),"used_rect":rect,"sha":FileAccess.get_sha256(path),"texture":ImageTexture.create_from_image(img.get_region(rect))}
