extends RefCounted
## v5670: exact ANI Puzzle0 sequence, never procedural water. Not a general ANI player.
const ANI="ani/cartoonwater.ani"
const PREFIX="data/map/cartoon/water/a/a_water"
const COUNT=45
const SETTINGS="res://rules/map_water.json"
const LOCAL="user://map_water.local.json"
var strip:Array=[]
var status={"state":"not_used","placements":0}
static func expected(i:int)->String:return PREFIX+"%02d.dds"%i
static func read_json(path:String)->Dictionary:
	var f=FileAccess.open(path,FileAccess.READ)
	if f==null or f.get_length()>8192:return {}
	var j=JSON.parse_string(f.get_as_text())
	return j if j is Dictionary else {}
static func config()->Dictionary:
	var v=read_json(SETTINGS)
	if FileAccess.file_exists(LOCAL):
		var o=read_json(LOCAL)
		if o.is_empty():return {}
		for k in o:
			if k not in ["enabled","ms_per_frame"]:return {}
			v[k]=o[k]
	if v.size()!=3 or v.get("schema")!="kx.map-water/1" or not v.get("enabled") is bool:return {}
	var n=v.get("ms_per_frame")
	if not (n is float or n is int) or not is_finite(float(n)) or n!=floor(n) or n<33 or n>2000:return {}
	return v
static func group(r,first_only:bool=false)->Dictionary:
	var file=r.locate(ANI);var f=FileAccess.open(file,FileAccess.READ) if file!="" else null
	if f==null or f.get_length()>1024*1024:return {}
	var found=false;var inside=false;var fields={}
	for line in f.get_as_text().split("\n"):
		var s=line.strip_edges().to_lower()
		if s.begins_with("["):
			inside=s=="[puzzle0]"
			if inside and found:return {}
			if inside:found=true
		elif inside and s!="" and not s.begins_with(";") and not s.begins_with("#"):
			var at=s.find("=")
			if at<=0:
				if first_only:continue
				return {}
			var k=s.left(at).strip_edges()
			if first_only and k!="frame0":continue
			if fields.has(k):return {}
			fields[k]=s.substr(at+1).strip_edges().replace("\\","/")
	if not found:return {}
	if first_only:return fields if fields.get("frame0","")==expected(0) else {}
	if fields.get("frameamount","")!=str(COUNT) or fields.size()!=COUNT+1:return {}
	for i in COUNT:
		if fields.get("frame"+str(i),"")!=expected(i):return {}
	return fields
static func native_header(path:String)->bool:
	if path=="":return false
	var f=FileAccess.open(path,FileAccess.READ)
	if f==null or f.get_length()!=8320:return false
	var b=f.get_buffer(128)
	return b.size()==128 and b.slice(0,4).get_string_from_ascii()=="DDS " and b.decode_u32(4)==124 and b.decode_u32(12)==128 and b.decode_u32(16)==128 and b.decode_u32(76)==32 and b.slice(84,88).get_string_from_ascii()=="DXT1"
static func static_first(r)->String:
	if group(r,true).is_empty():return ""
	var path=r.locate(expected(0))
	return path if native_header(path) else ""
func open(r,layers:Array)->void:
	strip.clear();status={"state":"not_used","placements":0}
	var n=0
	for l in layers:
		if l.get("ani","")!=ANI:continue
		n+=l.ids.count(0)
	if n==0:return
	status={"state":"invalid_ani","placements":n,"required":COUNT,"present":0,"decoded":0,"missing":[],"first":false,"ms_per_frame":0}
	if group(r,true).is_empty():return
	if group(r).is_empty():
		status.first=native_header(r.locate(expected(0)));status.present=int(status.first)
		status.state="static_ani_mismatch" if status.first else "invalid_ani"
		return
	var paths=[]
	for i in COUNT:
		var p=r.locate(expected(i))
		if p!="":
			status.present+=1
		else:status.missing.append(i)
		paths.push_back(p)
	# Reader's strict static admission and this static fallback both require actual first image.
	if not native_header(paths[0]):status.state="missing_or_invalid_first";return
	status.first=true;var cfg=config()
	if cfg.is_empty():status.state="invalid_local_timing";return
	if not cfg.enabled:status.state="animation_disabled";return
	if status.present<COUNT:status.state="static_incomplete";return
	var built=[]
	for i in COUNT:
		var p=paths[i]
		if not native_header(p):status.state="static_invalid_frame";status.bad_frame=i;return
		var texture=r.texture(p)
		if texture==null or texture.get_width()!=128 or texture.get_height()!=128:status.state="static_invalid_frame";status.bad_frame=i;return
		built.append(texture);status.decoded+=1
	strip=built;status.state="animated";status.ms_per_frame=int(cfg.ms_per_frame)
func frame(elapsed:float):
	if strip.size()!=COUNT or not is_finite(elapsed) or elapsed<0:return null
	return strip[posmod(floori(elapsed*1000.0/status.ms_per_frame),COUNT)]
