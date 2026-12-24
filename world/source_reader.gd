extends RefCounted
## Read only loose, unencrypted DMAP(1005), PUL, ANI and image files.
## No client executable, network, archive or asset script is executed.
const NativeWater=preload("res://world/original_water.gd")
var root := ""
var extra := ""
var _dirs := {}
var _ambiguous := {}
var _ini_origins := {}
var _paths := {}
var _anis := {}
var _textures := {}
var _used := {}
var _map_extra := {}
var _clock := 0
var extra_files := {}

func open(base:String, supplement:String="") -> void:
	root = base.replace("\\","/").trim_suffix("/")
	extra = supplement.replace("\\","/").trim_suffix("/")
	_dirs.clear()
	_ambiguous.clear()
	_ini_origins.clear()
	_map_extra.clear()
	_paths.clear()
	_anis.clear()
	clear_textures()
	extra_files.clear()

func clear_textures() -> void:
	_textures.clear()
	_used.clear()
	_clock = 0

func _safe(rel:String) -> bool:
	return not rel.is_empty() and not rel.begins_with("/") and not rel.contains(":") and not rel.split("/").has("..") and not rel.split("/").has(".")

func _under(base:String, rel:String) -> String:
	if base.is_empty() or not _safe(rel): return ""
	var cur := base
	for part in rel.split("/", false):
		if not _dirs.has(cur):
			var d := DirAccess.open(cur)
			if not d: return ""
			var names := {}
			var ambiguous := {}
			for n in d.get_directories():
				if names.has(n.to_lower()) or d.is_link(n):ambiguous[n.to_lower()]=true
				else:names[n.to_lower()]=n
			for n in d.get_files():
				if names.has(n.to_lower()) or d.is_link(n):ambiguous[n.to_lower()]=true
				else:names[n.to_lower()]=n
			for key in ambiguous:names.erase(key)
			_dirs[cur] = names
			_ambiguous[cur] = ambiguous
		if not _dirs[cur].has(part): return ""
		cur=cur.path_join(_dirs[cur][part])
	return cur

# Per-file plain overlay. Never opens an archive or transforms any input.
# Missing clear subpaths may fall back. Ambiguous names, links and directory/file
# collisions are explicit refusals, not a reason to select a weaker stale copy.
func _ini_candidate(base:String,rel:String)->Dictionary:
	var miss={"status":"absent","path":""}
	if base=="":return miss
	var cur=base;var parts=rel.split("/",true)
	for i in parts.size():
		var part=parts[i]
		if part=="" or part in [".",".."] or part.contains(":"):return {"status":"unsafe","path":""}
		_under(cur,part) # prime existing case-folded component metadata
		if _ambiguous.get(cur,{}).has(part):return {"status":"ambiguous_or_link","path":""}
		if not _dirs.get(cur,{}).has(part):return miss
		cur=cur.path_join(_dirs[cur][part])
		if (i<parts.size()-1 and not DirAccess.dir_exists_absolute(cur)) or (i==parts.size()-1 and not FileAccess.file_exists(cur)):return {"status":"wrong_kind","path":""}
	return {"status":"present","path":cur}

func _ini_locate(rel:String)->String:
	var result={"status":"absent","path":"","source":"","relative":rel}
	for pair in [[root,"primary"],[extra,"supplement"]]:
		if str(pair[0])=="":continue
		for prefix in ["ini_明文/","ini/"]:
			var candidate=prefix+rel.trim_prefix("ini/")
			var q=_ini_candidate(pair[0],candidate)
			if q.status=="absent":continue
			result={"status":q.status,"path":q.path,"source":str(pair[1])+("/clear" if prefix=="ini_明文/" else "/ini"),"relative":candidate}
			_ini_origins[rel]=result;_paths[rel]=q.path
			if q.path!="" and pair[1]=="supplement":extra_files[rel]=true;_map_extra[rel]=true
			return q.path
	_ini_origins[rel]=result;_paths[rel]="";return ""

func ini_origin(path:String)->Dictionary:
	var rel=path.replace("\\","/").to_lower()
	if not rel.begins_with("ini/") or not _safe(rel) or rel.split("/",true).has(""):return {"status":"unsafe","path":""}
	locate(rel);return _ini_origins.get(rel,{}).duplicate()

func locate(path:String) -> String:
	var rel:=path.replace("\\","/").to_lower()
	if _paths.has(rel):
		if extra_files.has(rel):_map_extra[rel]=true
		return _paths[rel]
	if rel.begins_with("ini/"):
		if not _safe(rel) or rel.split("/",true).has(""):return ""
		return _ini_locate(rel)
	var resolved := _under(root,rel)
	if resolved.is_empty() and not extra.is_empty():
		resolved = _under(extra,rel)
		# Original earlier six-part sample has a reorganized bamboo directory;
		# only match source map + layer + DDS ID, not basename alone.
		if resolved.is_empty() and rel.begins_with("data/map/puzzle/bamboo/"):
			var p := rel.split("/")
			if p.size()==7 and p[4] in ["bg","scene"] and p[5]=="01":
				resolved = _under(extra,"tiles/%s/dds/%s" % [p[4],p[6]])
		if not resolved.is_empty():
			extra_files[rel]=true
			_map_extra[rel]=true
	_paths[rel] = resolved
	return resolved

func valid_stem(s:String)->bool:
	if s.length()<1 or s.length()>128 or s!=s.to_lower() or s.contains(".") or not _safe(s) or s.contains("/") or s.contains("\\"):return false
	for i in s.length():
		var c=s.unicode_at(i)
		if c<32 or c==127:return false
	return s.is_valid_filename()
func ids(include_supplement:bool=false) -> PackedStringArray:
	var out:=PackedStringArray();var seen:={}
	for origin in [root,extra] if include_supplement else [root]:
		var p:=_under(origin,"map/map")
		if p.is_empty():continue
		var folder:=DirAccess.open(p)
		if not folder:continue
		for n in folder.get_files():
			var id=n.get_basename().to_lower()
			if n.get_extension().to_lower()!="dmap" or folder.is_link(n) or seen.has(id) or not valid_stem(id):continue
			if _under(origin,"map/map/"+id+".dmap").is_empty():continue
			seen[id]=true;out.append(id)
	out.sort();return out

func spawn_cell(g:Dictionary)->Vector2i:
	var w:int=g.cols;var h:int=g.rows;var grid:PackedByteArray=g.grid
	var center=Vector2i(w/2,h/2);var best:=Vector2i(-1,-1);var dist:=9223372036854775807
	# Choose a central cell with a real adjacent walkable cell, not an isolated decorative pixel.
	for y in h:
		for x in w:
			var off=y*w+x;if grid[off]==0:continue
			var d=(x-center.x)*(x-center.x)+(y-center.y)*(y-center.y)
			if d>=dist:continue
			if (x>0 and grid[off-1]!=0) or (x+1<w and grid[off+1]!=0) or (y>0 and grid[off-w]!=0) or (y+1<h and grid[off+w]!=0):
				best=Vector2i(x,y);dist=d
				if dist==0:return best
	return best

func _str_at(a:PackedByteArray, at:int, length:int) -> String:
	if at<0 or at+length>a.size():return ""
	var b:=at
	while b<at+length and a[b]!=0:b+=1
	return a.slice(at,b).get_string_from_ascii().replace("\\","/").to_lower()

func _bytes(rel:String, cap:int) -> PackedByteArray:
	var p:=locate(rel)
	if p.is_empty():return PackedByteArray()
	var f:=FileAccess.open(p,FileAccess.READ)
	if not f or f.get_length()>cap:return PackedByteArray()
	return f.get_buffer(f.get_length())

func _ani(rel:String) -> Dictionary:
	if _anis.has(rel):return _anis[rel]
	var rows:={}
	var ambiguous:={}
	var key:=""
	var data:=_bytes(rel,32*1024*1024)
	for raw in data.get_string_from_ascii().split("\n",false):
		var l:=raw.strip_edges().to_lower()
		if l.begins_with("[") and l.ends_with("]"):key=l.substr(1,l.length()-2)
		elif l.begins_with("frame0=") and not key.is_empty():
			var file=l.substr(7).strip_edges().replace("\\","/")
			if rows.has(key) and rows[key]!=file:ambiguous[key]=true
			else:rows[key]=file
	for k in ambiguous:rows.erase(k)
	_anis[rel]=rows
	return rows

func _pul(rel:String) -> Dictionary:
	var b:=_bytes(rel,32*1024*1024)
	if b.size()<272 or not _str_at(b,0,8).begins_with("puzzle"):return {}
	var w:=b.decode_u32(264)
	var h:=b.decode_u32(268)
	if w<=0 or h<=0 or w>16384 or h>16384 or w*h>8000000 or 272+w*h*2>b.size():return {}
	var refs:=PackedInt32Array()
	refs.resize(w*h)
	var keys:={}
	var distinct:={}
	var total:=0
	var ready:=0
	var name:=_str_at(b,8,256)
	var a:=_ani(name)
	for i in range(w*h):
		var num:=b.decode_u16(272+i*2)
		refs[i]=num
		if num==65535:continue # deliberate empty cell
		total+=1
		if not keys.has(num):
			var relative:String=a.get("puzzle%d"%num,"")
			keys[num]=locate(relative) if not relative.is_empty() else ""
			if name==NativeWater.ANI and num==0:keys[num]=NativeWater.static_first(self)
			distinct[num]=relative
		if not str(keys[num]).is_empty():ready+=1
	return {"source":rel,"ani":name,"cols":w,"rows":h,"ids":refs,"files":keys,"names":distinct,"total":total,"present":ready,"offset":Vector2.ZERO}

func read_map(id:String) -> Dictionary:
	_map_extra.clear()
	var b:=_bytes("map/map/"+id+".dmap",256*1024*1024)
	if b.size()<276 or b.decode_u32(0)!=1005:return {"error":"不是已支持的 DMAP 1005 格式"}
	var w:=b.decode_u32(268)
	var h:=b.decode_u32(272)
	if w==0 or h==0 or w*h>4000000 or w>8192 or h>8192 or 276+(6*w+4)*h+8>b.size():return {"error":"DMAP 格网长度异常"}
	var m:=PackedByteArray()
	m.resize(w*h)
	var walkable:=0
	for y in range(h):
		var at:=276+y*(6*w+4)
		for x in range(w):
			if b.decode_u16(at+x*6)==0 and b.decode_u16(at+x*6+2)!=10:
				m[y*w+x]=1
				walkable+=1
	var base_ref:=_str_at(b,8,260)
	var base:=_pul(base_ref)
	if base.is_empty():return {"error":"缺少或不能解析地图主图块表 "+base_ref}
	var picture:=Vector2(base.cols*128,base.rows*128)
	var grid_mid:=Vector2(w*0.5,h*0.5)
	var half:=Vector2(32,16)
	var origin:=picture*0.5-Vector2((grid_mid.x-grid_mid.y)*half.x,(grid_mid.x+grid_mid.y)*half.y)
	if id=="bamboo" and w==44 and h==44 and picture==Vector2(1536,640):
		# Visual fit to the original bamboo minimap, not recovered engine math.
		half=Vector2(28,14)
		origin=Vector2(750,-215)
	var tail_at:=276+(6*w+4)*h
	var tails:=b.slice(tail_at)
	var section_total:int=tails.decode_u32(4) if tails.size()>=8 and tails.decode_u32(0)==0 else -1
	var layers:Array=[]
	var missing_layers:Array=[]
	# Extra background PUL references in the length-bounded object tail.
	var needle:=PackedByteArray([46,112,117,108,0])
	var start:=0
	while start<tails.size():
		var end:=tails.find(46,start)
		if end<0:break
		start=end+1
		if end+5>tails.size() or tails.slice(end,end+5)!=needle:continue
		var k:=end-1
		while k>=0 and end-k<=250 and tails[k]>=32 and tails[k]<=126:k-=1
		var rr:=_str_at(tails,k+1,end+5-k-1)
		if not rr.begins_with("map/puzzle/") or rr==base_ref:continue
		var sub:=_pul(rr)
		if not sub.is_empty():
			sub.offset=(picture-Vector2(sub.cols*128,sub.rows*128))*0.5
			layers.append(sub)
		else:missing_layers.append(rr)
	layers.append(base)
	var props:Array=[]
	var missing_prop_cells:Array=[]
	var obj_total:=0
	var obj_present:=0
	# A type-4 record is 424 bytes (including type). Never assume following
	# heterogeneous records have the same size. Find structured ANI references
	# in the tail and verify preceding uint32/type, room and coordinates.
	start=0
	while start<tails.size():
		var s:=tails.find(97,start) # ASCII a, usual filename prefix ani/
		if s<0:break
		start=s+1
		if s<4 or s+420>tails.size() or tails.decode_u32(s-4)!=4:continue
		var ref:=_str_at(tails,s,260)
		if not ref.begins_with("ani/") or not ref.ends_with(".ani"):continue
		var k:=_str_at(tails,s+260,128)
		var ax:=tails.decode_s32(s+388)
		var ay:=tails.decode_s32(s+392)
		if k.is_empty() or ax<0 or ay<0 or ax>=w or ay>=h:continue
		var off:=Vector2(tails.decode_s32(s+404),tails.decode_s32(s+408))
		var value:String=_ani(ref).get(k,"")
		var path:=locate(value) if not value.is_empty() else ""
		obj_total+=1
		if not path.is_empty():
			obj_present+=1
			props.append({"path":path,"at":Vector2i(ax,ay),"pivot":off})
		else:missing_prop_cells.append(Vector2i(ax,ay))
	return {"id":id,"cols":w,"rows":h,"grid":m,"walkable":walkable,"picture":picture,"origin":origin,"step":half,"layers":layers,"missing_layers":missing_layers,
		"ambient":preload("res://world/map_sound_objects.gd").read(tails),"props":props,"missing_prop_cells":missing_prop_cells,"object_refs":obj_total,"objects_found":obj_present,"object_section_declared":section_total,"supplement_count":_map_extra.size(),"minimap":locate("data/minimap/"+id+".jpg"),"external":true}

func _dim(w:int,h:int)->bool:return w>0 and h>0 and w<=8192 and h<=8192 and w*h<=16777216
func _be(b:PackedByteArray,i:int)->int:return (int(b[i])<<8)+int(b[i+1])
func _jpg_size(b:PackedByteArray)->bool:
	if b.size()<12 or b[0]!=255 or b[1]!=216:return false
	var i:=2
	while i+4<=b.size() and i<1048576:
		if b[i]!=255:return false
		while i<b.size() and b[i]==255:i+=1
		if i>=b.size():return false
		var marker:=b[i];i+=1
		if marker in [216,217,218,0]:return false
		if marker==1 or (marker>=208 and marker<=215):continue
		if i+2>b.size():return false
		var n:=_be(b,i);if n<2 or i+n>b.size():return false
		if marker in [192,193,194,195,197,198,199,201,202,203,205,206,207]:
			return n>=8 and _dim(_be(b,i+5),_be(b,i+3))
		i+=n
	return false
func decode_image(file:String)->Image:
	if file.is_empty():return null
	var data:=FileAccess.open(file,FileAccess.READ)
	if not data or data.get_length()>32*1024*1024 or data.get_length()<18:return null
	var b:=data.get_buffer(data.get_length());var im:=Image.new();var err:=ERR_FILE_UNRECOGNIZED
	match file.get_extension().to_lower():
		"dds":
			if b.size()>=128 and b.decode_u32(0)==0x20534444 and b.decode_u32(4)==124 and _dim(b.decode_u32(12),b.decode_u32(16)):err=im.load_dds_from_buffer(b)
		"tga":
			if b[2] in [1,2,3,9,10,11] and _dim(b.decode_u16(12),b.decode_u16(14)):err=im.load_tga_from_buffer(b)
		"jpg","jpeg":
			if _jpg_size(b):err=im.load_jpg_from_buffer(b)
		"png":
			if b.size()>32 and b.slice(0,8)==PackedByteArray([137,80,78,71,13,10,26,10]) and b.slice(12,16).get_string_from_ascii()=="IHDR" and _dim(_be(b,16)*65536+_be(b,18),_be(b,20)*65536+_be(b,22)):err=im.load_png_from_buffer(b)
	if err!=OK or im.is_empty():return null
	if im.is_compressed() and im.decompress()!=OK:return null
	return im
func texture(file:String) -> Texture2D:
	if file.is_empty():return null
	_clock+=1
	if _textures.has(file):
		_used[file]=_clock
		return _textures[file]
	var im:=decode_image(file)
	var tex:Texture2D=ImageTexture.create_from_image(im) if im!=null else null
	# Cache even unsupported files so a bad tile cannot retry every frame.
	if _textures.size()>=420:
		var lowest:=_clock
		var victim:=""
		for p:String in _used:
			if int(_used[p])<lowest:
				lowest=int(_used[p])
				victim=p
		if not victim.is_empty():
			_textures.erase(victim)
			_used.erase(victim)
	_used[file]=_clock
	_textures[file]=tex
	return tex
