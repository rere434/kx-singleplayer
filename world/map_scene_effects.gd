extends RefCounted
## Local, optional presentation. No effect key, cache hit or camera setting writes gameplay state.
const Reader=preload("res://world/source_reader.gd")
const Config=preload("res://world/original_water.gd")
const CAVE="68a5a7874168e55bba0a7487f276ed1eb49eba500b1c22d413931c05ae1ecd27"
const BINDING="unique_same_name_scene_directory+embedded_texture_basename"
const CAP_PIXELS=16777216
var _views=[]
var _strips={}
var _cache=null
var _source=null
var _candidates={}
var _pixels=0
var _hashed_bytes=0
var audit={}
func reset()->void:
	_views.clear();_strips.clear();_candidates.clear();_cache=null;_source=null;_pixels=0;_hashed_bytes=0
	audit={"state":"no_records","declared":0,"shown":0,"within":0,"outside":0,"groups":{},"not_bound":{},"placement":"none"}
func options()->Dictionary:
	var cfg=Config.read_json("res://rules/map_scene_effects.json")
	var path="user://map_scene_effects.local.json"
	if FileAccess.file_exists(path):
		var o=Config.read_json(path)
		if o.is_empty():return {}
		for k in o:
			if not k in ["mode","loop"]:return {}
			cfg[k]=o[k]
	if cfg.get("schema")!="kx.scene-effects.policy/1" or cfg.get("mode") not in ["off","calibrated_only","preview_cave"] or not cfg.get("loop") is bool:return {}
	return cfg
func integer(v,lo:int,hi:int)->bool:
	return (typeof(v) in [TYPE_INT,TYPE_FLOAT]) and is_finite(float(v)) and float(v)==floor(float(v)) and v>=lo and v<=hi
func number(v,lo:float,hi:float)->bool:
	return (typeof(v) in [TYPE_INT,TYPE_FLOAT]) and is_finite(float(v)) and v>=lo and v<=hi
func xy(v)->bool:
	return v is Array and v.size()==2 and integer(v[0],-1048576,1048576) and integer(v[1],-1048576,1048576)
func digest(v)->bool:
	if not v is String or v.length()!=64:return false
	for c in v:
		if not c in "0123456789abcdef":return false
	return true
func bounded(file:String,cap:int)->PackedByteArray:
	if file=="":return PackedByteArray()
	var f=FileAccess.open(file,FileAccess.READ)
	return f.get_buffer(f.get_length()) if f and f.get_length()>0 and f.get_length()<=cap else PackedByteArray()
func raw_position(m:Dictionary,record:Dictionary,offset:Vector2)->Vector2:
	return Vector2(record.xy[0],record.xy[1])+offset
func world_offset(m:Dictionary,hash_:String,mode:String,cal:Dictionary)->Dictionary:
	var records=m.get("object_scan",{}).get("effects",[])
	var entry=cal.get("maps",{}).get(m.id,{}) if cal.get("schema","")=="kx.scene-anchors/1" and cal.get("maps",{}) is Dictionary else {}
	if cal.get("maps",{}) is Dictionary and cal.get("maps",{}).has(m.id):
		if cal.get("schema","")!="kx.scene-anchors/1" or not entry is Dictionary or not entry.has("anchors") or entry.get("sha256","")!=hash_ or not digest(hash_):return {}
		var by_id={}
		for r in records:by_id[int(r.record)]=r
		var picks=entry.anchors
		if not picks is Array or picks.size()!=2:return {}
		var d=[];var seen=[]
		for one in picks:
			if not one is Dictionary or not integer(one.get("record"),0,30000) or not xy(one.get("world")):return {}
			var r=by_id.get(int(one.record),{})
			if r.is_empty() or not xy(r.get("xy")) or r.key!=one.get("key",""):return {}
			var target=Vector2(one.world[0],one.world[1])
			if not Rect2(Vector2.ZERO,m.picture).has_point(target) or (not seen.is_empty() and seen[0].distance_to(target)<32.):return {}
			seen.append(target);d.append(target-Vector2(r.xy[0],r.xy[1]))
		if d[0]!=d[1]:return {}
		return {"type":"user_two_observed_anchors","offset":d[0]}
	if mode=="preview_cave" and m.id=="5topure05-01" and hash_==CAVE and m.cols==92 and m.rows==92 and m.picture==Vector2(2048,1920):
		return {"type":"cave_centered_candidate_not_original_screen_proof","offset":Vector2(-1920,-512)}
	return {}
func same_counts(v,expected:Dictionary)->bool:
	if not v is Dictionary or v.size()!=expected.size():return false
	for key in expected:
		if not integer(v.get(key),1,30000) or int(v.get(key))!=expected[key]:return false
	return true
func load_catalog(root_:String)->Dictionary:
	if root_=="" or (not root_.begins_with("user://") and not root_.is_absolute_path()) or root_.begins_with("res://"):return {}
	_cache=Reader.new();_cache.open(root_)
	var b=bounded(_cache._under(root_,"scene_effects.json"),8*1024*1024)
	if b.is_empty():return {}
	var obj=JSON.parse_string(b.get_string_from_utf8())
	return obj if obj is Dictionary and obj.get("schema")=="kx.local.scene-effects/1" and obj.get("maps") is Dictionary and obj.get("groups") is Dictionary and obj.groups.size()<=10000 else {}
func source_ok(group:Dictionary,key:String)->bool:
	var dir=str(group.get("source_dir","")).to_lower();var parts=dir.split("/")
	if (parts.size()<4 or parts.size()>16) or not dir.begins_with("c3/effect/scene/") or parts[-1]!=key or not _source._safe(dir) or dir.contains("//"):return false
	if _source._under(_source.root,dir)=="":return false
	if not _candidates.has(key) or _candidates[key]!=1:return false
	var rows=group.get("sources");var seen={};var c3=false;var mat=false
	if not rows is Array or rows.is_empty() or rows.size()>512:return false
	for r in rows:
		if not r is Dictionary or not r.get("path") is String or not digest(r.get("sha256")) or not integer(r.get("size"),1,134217728):return false
		var p=r.path.replace("\\","/").to_lower()
		if p.get_base_dir()!=dir or p.get_extension() not in ["c3","dds"] or seen.has(p):return false
		seen[p]=true;c3=c3 or p.ends_with(".c3");mat=mat or p.ends_with(".dds")
		var file=_source._under(_source.root,p)
		if file=="":return false
		var f=FileAccess.open(file,FileAccess.READ)
		if not f or f.get_length()!=int(r.size) or _hashed_bytes+f.get_length()>256*1024*1024:return false
		_hashed_bytes+=f.get_length()
		if FileAccess.get_sha256(file)!=r.sha256:return false
	var gd=DirAccess.open(_source._under(_source.root,dir))
	if not gd:return false
	# Any C3 or DDS addition changes the primary group: regenerate, rather than silently retaining old layers.
	for name_ in gd.get_files():
		if name_.get_extension().to_lower() in ["c3","dds"] and not seen.has(dir+"/"+name_.to_lower()):return false
	return c3 and mat
func directory_index()->void:
	var base=_source._under(_source.root,"c3/effect/scene")
	if base=="":return
	var todo=[base];var scanned=0
	while not todo.is_empty():
		var current=todo.pop_back();var d=DirAccess.open(current)
		if not d:_candidates.clear();return
		var seen={}
		for entry in Array(d.get_directories())+Array(d.get_files()):
			scanned+=1
			var n=entry.to_lower()
			if scanned>250000 or d.is_link(entry) or seen.has(n):_candidates.clear();return
			seen[n]=true
			if d.dir_exists(entry):
				_candidates[n]=int(_candidates.get(n,0))+1
				todo.append(current.path_join(entry))
func u24(b:PackedByteArray,i:int)->int:return int(b[i])+(int(b[i+1])<<8)+(int(b[i+2])<<16)
func webp_size(b:PackedByteArray)->Vector2i:
	if b.size()<30 or b.slice(0,4).get_string_from_ascii()!="RIFF" or b.slice(8,12).get_string_from_ascii()!="WEBP":return Vector2i.ZERO
	match b.slice(12,16).get_string_from_ascii():
		"VP8X":return Vector2i(1+u24(b,24),1+u24(b,27))
		"VP8L":
			if b[20]!=0x2f:return Vector2i.ZERO
			var n=b.decode_u32(21);return Vector2i(1+(n&16383),1+((n>>14)&16383))
		"VP8 ":
			if b[23]!=157 or b[24]!=1 or b[25]!=42:return Vector2i.ZERO
			return Vector2i(b.decode_u16(26)&16383,b.decode_u16(28)&16383)
	return Vector2i.ZERO
func load_group(key:String,g:Dictionary)->Dictionary:
	if g.get("status")!="ready" or g.get("binding")!=BINDING:return {"reason":"missing_or_partial_group"}
	var rel=str(g.get("src","")).to_lower()
	if rel!="atlases/"+key+".webp" or not digest(g.get("sha256")) or not source_ok(g,key):return {"reason":"invalid_or_changed_sources"}
	for field in ["cellW","cellH","cols","frames"]:
		if not integer(g.get(field),1,4096):return {"reason":"invalid_atlas"}
	if g.cols>g.frames or g.frames>1024 or not number(g.get("fps"),.1,120.) or not number(g.get("duration"),.001,3600.):return {"reason":"invalid_atlas"}
	if not g.get("anchor") is Array or g.anchor.size()!=2 or not number(g.anchor[0],0,1) or not number(g.anchor[1],0,1):return {"reason":"invalid_anchor"}
	if not number(g.get("map_width"),.1,8192.) or not number(g.get("map_height"),.1,8192.):return {"reason":"invalid_extent"}
	var size=Vector2i(int(g.cols)*int(g.cellW),int(ceil(float(g.frames)/float(g.cols)))*int(g.cellH))
	if size.x>8192 or size.y>8192 or size.x*size.y+_pixels>CAP_PIXELS:return {"reason":"texture_budget"}
	var path=_cache._under(_cache.root,rel);var b=bounded(path,32*1024*1024)
	if b.is_empty() or FileAccess.get_sha256(path)!=g.sha256 or webp_size(b)!=size:return {"reason":"invalid_atlas"}
	var im=Image.new()
	if im.load_webp_from_buffer(b)!=OK or im.get_size()!=size:return {"reason":"invalid_atlas"}
	_pixels+=size.x*size.y
	return {"reason":"ready","texture":ImageTexture.create_from_image(im),"g":g}
func start(r,m:Dictionary,hash_:String,layer:Node,cache_dir:String="",opts:Variant=null,cal:Variant=null)->void:
	reset();_source=r
	var raw=m.get("object_scan",{});var list=raw.get("effects",[]);audit.declared=list.size()
	if list.is_empty():return
	if raw.get("status")!="typed" or not raw.get("invalid",[]).is_empty():audit.state="unparsed";return
	var policy=options() if opts==null else opts
	if not policy is Dictionary or policy.get("mode") not in ["off","calibrated_only","preview_cave"] or not policy.get("loop") is bool:audit.state="invalid_policy";return
	if policy.mode=="off":audit.state="off";return
	var survey=cal if cal is Dictionary else Config.read_json("user://map_scene_fx_calibration.local.json") if FileAccess.file_exists("user://map_scene_fx_calibration.local.json") else {}
	var align=world_offset(m,hash_,policy.mode,survey)
	if align.is_empty():audit.state="unverified_placement";return
	audit.placement=align.type
	for one in list:
		if Rect2(Vector2.ZERO,m.picture).has_point(raw_position(m,one,align.offset)):audit.within+=1
		else:audit.outside+=1
	if cache_dir=="":cache_dir=OS.get_environment("KX_SCENE_FX_CACHE")
	if cache_dir=="":cache_dir="user://kx_scene_fx"
	var cat=load_catalog(cache_dir)
	if cat.is_empty():audit.state="missing_catalog";return
	var maprow=cat.maps.get(m.id,{})
	var expected={}
	for one in list:expected[one.key]=int(expected.get(one.key,0))+1
	if not maprow is Dictionary or maprow.get("state")!="typed" or maprow.get("placements")!=list.size() or not same_counts(maprow.get("keys"),expected) or str(maprow.get("path","")).replace("\\","/").to_lower()!="map/map/"+m.id+".dmap" or maprow.get("sha256")!=hash_ or not digest(hash_):audit.state="changed_map";return
	directory_index();audit.state="checked"
	for one in list:
		var key=one.key
		if not _strips.has(key):_strips[key]=load_group(key,cat.groups.get(key,{}) if cat.groups.get(key) is Dictionary else {})
		var v=_strips[key];audit.groups[key]=v.reason
		if v.reason!="ready":audit.not_bound[v.reason]=int(audit.not_bound.get(v.reason,0))+1;continue
		if _views.size()>=2048:audit.not_bound["node_budget"]=int(audit.not_bound.get("node_budget",0))+1;continue
		var tr=one.raw6
		if tr.size()!=6 or tr[0]!=0. or tr[1]!=0. or tr[2]!=0. or tr[3]<=0 or tr[3]>8 or not is_equal_approx(tr[3],tr[4]) or not is_equal_approx(tr[4],tr[5]):
			audit.not_bound["unverified_transform"]=int(audit.not_bound.get("unverified_transform",0))+1;continue
		var g=v.g;var s=Sprite2D.new();s.centered=false;s.texture=v.texture;s.region_enabled=true
		s.region_rect=Rect2(0,0,g.cellW,g.cellH);s.position=raw_position(m,one,align.offset)
		s.offset=-Vector2(g.anchor[0]*g.cellW,g.anchor[1]*g.cellH)
		s.scale=Vector2(float(g.map_width)/g.cellW,float(g.map_height)/g.cellH)*float(tr[3])
		s.set_meta("map_effect_record",one.record);s.set_meta("source_effect_key",key);s.set_meta("placement_evidence",align.type);layer.add_child(s)
		_views.append({"node":s,"g":g,"loop":policy.loop,"frame":0});audit.shown+=1
func step(t:float)->void:
	for v in _views:
		if not is_instance_valid(v.node):continue
		var g=v.g;var f=floori(maxf(0,t)*float(g.fps))
		f=f%int(g.frames) if v.loop else mini(f,int(g.frames)-1)
		if f!=v.frame:
			v.node.region_rect=Rect2((f%int(g.cols))*int(g.cellW),floori(float(f)/g.cols)*int(g.cellH),g.cellW,g.cellH);v.frame=f
