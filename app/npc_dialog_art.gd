extends RefCounted
## Reusable NPC speech chrome; no source texture is built into the project.
const Reader=preload("res://world/source_reader.gd")
const SECTIONS={"bg":"npcdialogbox_bg","close":"npcdialogbox_closebtn","next":"npcdialogbox_arrowbtn","choice":"dialogbox_functionico","chat":"dialogbox_chatico","task":"dialogbox_taskico"}
var reader=Reader.new()
var paths:Dictionary={}
var cache:Dictionary={}
var root:=""
func setup(base:String)->void:
	if base==root and not paths.is_empty():return
	root=base;paths.clear();cache.clear();reader.open(base)
	var f=FileAccess.open(reader.locate("ani/control.ani"),FileAccess.READ)
	if not f or f.get_length()>8192000:return
	var b=f.get_buffer(f.get_length());f.close()
	if b.find(0)>=0:return
	var active:=""
	for raw in b.get_string_from_ascii().split("\n",false):
		var line=raw.strip_edges().to_lower()
		if line.begins_with("[") and line.ends_with("]"):
			active=line.substr(1,line.length()-2)
			if not active in SECTIONS.values():active=""
			continue
		if active=="" or not line.begins_with("frame"):continue
		var eq=line.find("=")
		if eq<6:continue
		var index=line.substr(5,eq-5)
		if not index.is_valid_int() or int(index)<0 or int(index)>8:continue
		var rel=line.substr(eq+1).strip_edges().replace("\\","/")
		var k=active+":"+str(int(index))
		if rel.begins_with("data/interface/dialogbox/") and rel.ends_with(".dds") and reader._safe(rel) and not paths.has(k):paths[k]=rel
func tex(kind:String,frame:int=0)->Texture2D:
	var k=str(SECTIONS.get(kind,""))+":"+str(frame)
	if cache.has(k):return cache[k]
	cache[k]=null
	var s:String=paths.get(k,"")
	if s=="":return null
	var t=reader.texture(reader.locate(s))
	if t==null:return null
	var im=t.get_image()
	if im==null or im.is_empty():return null
	var rect=im.get_used_rect()
	if rect.has_area():cache[k]=ImageTexture.create_from_image(im.get_region(rect))
	return cache[k]
