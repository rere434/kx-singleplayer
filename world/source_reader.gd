extends RefCounted
## Read only loose, unencrypted DMAP(1005), PUL, ANI and image files.
## No client executable, network, archive or asset script is executed.
var root := ""
var extra := ""
var _dirs := {}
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
			for n in d.get_directories(): 
				if not d.is_link(n): names[n.to_lower()] = n
			for n in d.get_files():
				if not d.is_link(n): names[n.to_lower()] = n
			_dirs[cur] = names
		if not _dirs[cur].has(part): return ""
		cur=cur.path_join(_dirs[cur][part])
	return cur

func locate(path:String) -> String:
	var rel:=path.replace("\\","/").to_lower()
	if _paths.has(rel):
		if extra_files.has(rel):_map_extra[rel]=true
		return _paths[rel]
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

func ids() -> PackedStringArray:
	var out:=PackedStringArray()
	var p:=_under(root,"map/map")
	if not p.is_empty():
		for n in DirAccess.get_files_at(p):
			if n.get_extension().to_lower()=="dmap":out.append(n.get_basename().to_lower())
	out.sort()
	return out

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
	var key:=""
	var data:=_bytes(rel,32*1024*1024)
	for raw in data.get_string_from_ascii().split("\n",false):
		var l:=raw.strip_edges().to_lower()
		if l.begins_with("[") and l.ends_with("]"):key=l.substr(1,l.length()-2)
		elif l.begins_with("frame0=") and not key.is_empty():rows[key]=l.substr(7).strip_edges().replace("\\","/")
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
	layers.append(base)
	var props:Array=[]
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
	return {"id":id,"cols":w,"rows":h,"grid":m,"walkable":walkable,"picture":picture,"origin":origin,"step":half,"layers":layers,
		"props":props,"object_refs":obj_total,"objects_found":obj_present,"object_section_declared":section_total,"supplement_count":_map_extra.size(),"minimap":locate("data/minimap/"+id+".jpg"),"external":true}

func texture(file:String) -> Texture2D:
	if file.is_empty():return null
	_clock+=1
	if _textures.has(file):
		_used[file]=_clock
		return _textures[file]
	var data:=FileAccess.open(file,FileAccess.READ)
	if not data or data.get_length()>32*1024*1024:return null
	var b:=data.get_buffer(data.get_length())
	var im:=Image.new()
	var err:=ERR_FILE_UNRECOGNIZED
	match file.get_extension().to_lower():
		"dds":
			if b.size()>=128 and b.decode_u32(0)==0x20534444 and b.decode_u32(12)*b.decode_u32(16)<=16777216:
				err=im.load_dds_from_buffer(b)
		"tga":
			if b.size()>=18 and b.decode_u16(12)>0 and b.decode_u16(14)>0 and b.decode_u16(12)*b.decode_u16(14)<=16777216:err=im.load_tga_from_buffer(b)
		"jpg","jpeg":err=im.load_jpg_from_buffer(b)
		"png":err=im.load_png_from_buffer(b)
	var tex:Texture2D=null
	if err==OK:
		if im.is_compressed():im.decompress()
		tex=ImageTexture.create_from_image(im)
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
