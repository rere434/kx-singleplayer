extends RefCounted
## Only fixed built-in stems, loaded from the local resource tree. No downloaded or embedded art.
const Codec=preload("res://runtime/content_db.gd")
var root:String
var cache:Dictionary={}
var count:=0
func image(stem:String)->Texture2D:
	if cache.has(stem):return cache[stem]
	cache[stem]=null
	if root=="" or not stem.is_valid_identifier():return null
	var cd=Codec.new();cd.root_path=root
	var dirs=["data","interface","main","flash"] if stem in ["taskbtnnormal"] else ["data","interface","mission"]
	dirs.append(stem+".dds")
	var path=cd._safe_file(dirs)
	if path=="":return null
	var f=FileAccess.open(path,FileAccess.READ)
	if not f or f.get_length()<128 or f.get_length()>2097152:return null
	var d=f.get_buffer(f.get_length());f.close()
	if d.slice(0,4).get_string_from_ascii()!="DDS " or d.decode_u32(12)>1024 or d.decode_u32(16)>1024:return null
	var im=Image.new()
	if im.load_dds_from_buffer(d)!=OK or (im.is_compressed() and im.decompress()!=OK):return null
	var rc=im.get_used_rect()
	if not rc.has_area():return null
	cache[stem]=ImageTexture.create_from_image(im.get_region(rc));count+=1
	return cache[stem]
