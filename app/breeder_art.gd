extends RefCounted
## Strict link to original control frames; never substitute unrelated pet art.
const DB=preload("res://runtime/content_db.gd")
static func declared(root:String,section:String)->Dictionary:
	if root.is_empty():return {}
	var db=DB.new();db.root_path=root
	var ap=db._safe_file(["ani","Control.Ani"]);var f=FileAccess.open(ap,FileAccess.READ) if ap!="" else null
	if not f or f.get_length()<1 or f.get_length()>3*1024*1024:return {}
	var txt=f.get_buffer(f.get_length()).get_string_from_ascii().replace("\r","")
	var needle="["+section+"]"
	var pos=txt.find(needle)
	if pos<0 or (pos>0 and txt.unicode_at(pos-1)!=10) or txt.count(needle)!=1:return {}
	var chunk=txt.substr(pos+needle.length());var end=chunk.find("\n[")
	if end>=0:chunk=chunk.left(end)
	var paths={};var count=-1
	for raw in chunk.split("\n",false):
		var s=raw.strip_edges()
		if s.begins_with("FrameAmount="):
			if count>=0:return {}
			count=int(s.trim_prefix("FrameAmount="))
		elif s.begins_with("Frame"):
			var key=s.get_slice("=",0).trim_prefix("Frame")
			if not key.is_valid_int() or not s.count("=")==1 or paths.has(int(key)):return {}
			paths[int(key)]=s.get_slice("=",1).replace("\\","/").to_lower()
	if count<1 or paths.size()!=count:return {}
	return paths
static func decode(root:String,rel:String)->Texture2D:
	var db=DB.new();db.root_path=root
	var p=db._safe_file(Array(rel.split("/")))
	var f=FileAccess.open(p,FileAccess.READ) if p!="" else null
	if not f or f.get_length()<128 or f.get_length()>1048576:return null
	var blob=f.get_buffer(f.get_length())
	if blob.slice(0,4).get_string_from_ascii()!="DDS " or blob.decode_u32(12)>512 or blob.decode_u32(16)>512:return null
	var img=Image.new()
	if img.load_dds_from_buffer(blob)!=OK or img.is_empty() or (img.is_compressed() and img.decompress()!=OK):return null
	var bounds=img.get_used_rect()
	if bounds.size.x<1 or bounds.size.y<1:return null
	return ImageTexture.create_from_image(img.get_region(bounds))
static func frame(root:String,section:String,idx:int,expected:String)->Texture2D:
	var path=declared(root,section).get(idx,"")
	return decode(root,path) if path==expected.to_lower() else null
static func control(root:String,section:String,prefix:String,text:String)->BaseButton:
	var frames=[];var paths=declared(root,section)
	for i in 4:
		var expected=prefix+["normal","click","unclick","emboss"][i]+".dds"
		if paths.get(i,"")!=expected:break
		var tex=decode(root,expected)
		if tex==null:break
		frames.append(tex)
	if frames.size()==4:
		var b=TextureButton.new();b.ignore_texture_size=true;b.stretch_mode=TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		b.texture_normal=frames[0];b.texture_pressed=frames[1];b.texture_disabled=frames[2];b.texture_hover=frames[3]
		b.set_meta("original_control",section);b.accessibility_name=text;b.tooltip_text=text;return b
	var fallback=Button.new();fallback.text=text;fallback.tooltip_text=text;return fallback
