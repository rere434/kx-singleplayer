extends RefCounted
## Optional loose item icons from the actual ItemMinIcon.Ani ID section.
## One bounded read for a page, no user DATA copy, no unknown-item placeholder art.
const Safe=preload("res://runtime/local_path.gd")
const MAX_INDEX=8*1024*1024
const MAX_DDS=2*1024*1024

static func read_exact(root_path:String,ids:Array)->Dictionary:
	var wanted={};var id_re=RegEx.new();id_re.compile("^[0-9]{1,12}$")
	if ids.size()>64:return {}
	for v in ids:
		var id=str(v)
		if id_re.search(id)!=null:wanted[id]={"status":"section_missing"}
	var path=Safe.file(root_path,"ani/ItemMinIcon.Ani")
	if path.is_empty() or FileAccess.get_size(path)<1 or FileAccess.get_size(path)>MAX_INDEX:
		for id in wanted:wanted[id]={"status":"index_missing_or_unsafe"}
		return wanted
	var f=FileAccess.open(path,FileAccess.READ)
	if f==null:
		for id in wanted:wanted[id]={"status":"index_missing_or_unsafe"}
		return wanted
	var current="";var sections={};var duplicates={};var rel_re=RegEx.new();rel_re.compile("^data/itemminicon/[0-9]{1,12}\\.dds$")
	while f.get_position()<f.get_length():
		var ln=f.get_line().strip_edges()
		if ln.begins_with("[") and ln.ends_with("]"):
			current=""
			var tag=ln.substr(1,ln.length()-2)
			if not tag.to_lower().begins_with("item"):continue
			var id=tag.substr(4)
			if not wanted.has(id):continue
			if sections.has(id):duplicates[id]=true;continue
			sections[id]=[];current=id
		elif current!="":
			var eq=ln.find("=")
			if eq>0 and ln.left(eq).strip_edges().to_lower()=="frame0" and sections[current].size()<2:
				sections[current].append(ln.substr(eq+1).strip_edges().replace("\\","/"))
	var loaded={}
	for id in wanted:
		if duplicates.has(id) or sections.get(id,[]).size()>1:
			wanted[id]={"status":"ambiguous_section_or_frame0"};continue
		if not sections.has(id):continue
		if sections[id].size()!=1:
			wanted[id]={"status":"frame0_missing"};continue
		var rel:String=sections[id][0]
		if rel_re.search(rel.to_lower())==null:
			wanted[id]={"status":"unsafe_frame0"};continue
		var key=rel.to_lower()
		if not loaded.has(key):
			var src=Safe.file(root_path,rel)
			var r={"rel":rel,"status":"dds_missing_or_unsafe"}
			if src!="":
				r.status="dds_invalid_or_too_large"
				var fd=FileAccess.open(src,FileAccess.READ)
				if fd and fd.get_length()>=128 and fd.get_length()<=MAX_DDS:
					var raw=fd.get_buffer(fd.get_length())
					if raw.size()>=128 and raw.slice(0,4).get_string_from_ascii()=="DDS " and raw.decode_u32(12)>0 and raw.decode_u32(12)<=1024 and raw.decode_u32(16)>0 and raw.decode_u32(16)<=1024:
						var image=Image.new()
						if image.load_dds_from_buffer(raw)==OK and not image.is_empty():
							var hash=HashingContext.new();hash.start(HashingContext.HASH_SHA256);hash.update(raw)
							r.status="ready";r.texture=ImageTexture.create_from_image(image);r.sha256=hash.finish().hex_encode()
			loaded[key]=r
		wanted[id]=loaded[key].duplicate()
	return wanted
