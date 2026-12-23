extends RefCounted
## Passive local camera samples. Evaluate data only: timestamp, lens and two 3-vectors.
## Projection/axis interpretation is shared with the project's C3 stage, not a verified original engine.
const LocalPath=preload("res://runtime/local_path.gd")
const MAX_KEYS=4096
var root_path:=""
var entries={}
var skill_links={}
var error:=""
static func bad(why:String)->Dictionary:return {"ok":false,"why":why}
static func _relative(raw:String)->bool:
	var p=raw.replace("\\","/").split("/",true)
	if p.size()!=2 or p[0].to_lower()!="ec" or not p[1].to_lower().ends_with(".ec") or p[1].length()>128:return false
	for n in p[1].to_ascii_buffer():
		if not (n>=48 and n<=57 or n>=65 and n<=90 or n>=97 and n<=122 or n in [40,41,45,46,95]):return false
	return not p[1].begins_with(".")
func open(path:String)->Dictionary:
	root_path=path;entries={};skill_links={};error=""
	var route=LocalPath.file(path,"ini/CameraTrack.ini")
	var h=FileAccess.open(route,FileAccess.READ) if route!="" else null
	if not h or h.get_length()>262144:error="缺原镜头路线表或超限。";return bad(error)
	while h.get_position()<h.get_length():
		var a=h.get_line().strip_edges().split("\t",true)
		if a.size()!=4 or a[0].length()>64 or not _relative(a[1]) or a[3] not in ["1","2"]:continue
		var key=a[0]+":"+a[3]
		if not entries.has(key):entries[key]=[]
		var p=a[1].replace("\\","/")
		if p not in entries[key]:entries[key].append(p)
	var spells=LocalPath.file(path,"ini/sdb_tsv/MagicType.tsv");h=FileAccess.open(spells,FileAccess.READ) if spells!="" else null
	if h and h.get_length()<=16777216:
		var header=h.get_line().trim_prefix("\ufeff").strip_edges().split("\t",true)
		var id=header.find("idType");var level=header.find("uLevel");var first=header.find("strCameraTrack_0");var hit=header.find("strCameraTrack_2")
		if mini(mini(id,level),mini(first,hit))>=0:
			while h.get_position()<h.get_length():
				var row=h.get_line().strip_edges().split("\t",true)
				if row.size()<=maxi(maxi(id,level),maxi(first,hit)) or row[id]!="100003" or row[level]!="1":continue
				if skill_links.has(row[id]):skill_links[row[id]]=[];continue
				skill_links[row[id]]=[row[first],row[hit]]
	return {"ok":true}
## Bounded audit of only the EC paths directly referenced by the supplied local camera table.
## A duplicate route is not active merely because both filenames exist.
func audit_routes()->Dictionary:
	var paths={};var unique=0;var ambiguous=0
	for key in entries:
		var alternatives=entries[key]
		if alternatives.size()==1:unique+=1
		elif alternatives.size()>1:ambiguous+=1
		for rel in alternatives:paths[rel]=true
	var good=0;var missing=[];var invalid=[]
	for rel in paths:
		var p=LocalPath.file(root_path,rel)
		if p=="":missing.append(rel);continue
		var f=FileAccess.open(p,FileAccess.READ)
		if f==null or f.get_length()<36 or f.get_length()>4+32*MAX_KEYS:invalid.append(rel);continue
		if decode(f.get_buffer(f.get_length())).ok:good+=1
		else:invalid.append(rel)
	return {"route_keys":entries.size(),"unique":unique,"ambiguous":ambiguous,"paths":paths.size(),"valid":good,"missing":missing,"invalid":invalid}
func lookup(key:String,variant:int)->Dictionary:
	var paths=entries.get(key+":"+str(variant),[])
	if paths.size()!=1:return bad("原表没有唯一的镜头路径；不猜同名候选。")
	var p=LocalPath.file(root_path,paths[0]);var f=FileAccess.open(p,FileAccess.READ) if p!="" else null
	if not f or f.get_length()<36 or f.get_length()>4+32*MAX_KEYS:return bad("缺原轨道或字节数不符："+str(paths[0]))
	var raw=f.get_buffer(f.get_length());var result=decode(raw)
	if result.ok:result["path"]=str(paths[0])
	return result
static func decode(data:PackedByteArray)->Dictionary:
	if data.size()<36:return bad("原轨道太短。")
	var count=data.decode_u32(0)
	if count<1 or count>MAX_KEYS or data.size()!=4+32*count:return bad("原轨道长度和采样数不符。")
	var frames=[];var previous=-1
	for i in count:
		var p=4+i*32;var ms=data.decode_u32(p);var fov=data.decode_float(p+4)
		if (i==0 and ms!=0) or ms<=previous or ms>180000 or not is_finite(fov) or fov<1 or fov>165:return bad("原轨道采样时间或视角不合法。")
		var eye=_vector(data,p+8);var focus=_vector(data,p+20)
		if not eye.is_finite() or not focus.is_finite() or eye.length()>100000 or focus.length()>100000 or eye.distance_squared_to(focus)<0.0001:return bad("视点或注视点未通过检查。")
		frames.append({"ms":ms,"lens":fov,"eye":eye,"focus":focus});previous=ms
	return {"ok":true,"frames":frames,"ms":previous}
static func _vector(data:PackedByteArray,p:int)->Vector3:
	return Vector3(data.decode_float(p),-data.decode_float(p+8),data.decode_float(p+4))
static func at(frames:Array,ms:float)->Dictionary:
	if frames.is_empty():return {}
	if ms<=frames[0].ms:return frames[0]
	if ms>=frames.back().ms:return frames.back()
	var lo=0;var hi=frames.size()-1
	while hi-lo>1:
		var middle=(lo+hi)>>1
		if ms<frames[middle].ms:hi=middle
		else:lo=middle
	var a:Dictionary=frames[lo];var b:Dictionary=frames[hi];var t=(ms-float(a.ms))/float(b.ms-a.ms)
	return {"ms":ms,"lens":lerpf(a.lens,b.lens,t),"eye":a.eye.lerp(b.eye,t),"focus":a.focus.lerp(b.focus,t)}
func pick(which:int)->Dictionary:
	var route:String
	match which:
		0:route="EnterBattle"
		1:route="EnterBattle"
		2,3:
			var links=skill_links.get("100003",[])
			if links.size()!=2:return bad("未找到御剑术一级唯一的原镜头关联。")
			route=links[which-2]
		_:return bad("未知镜头。")
	var v=lookup(route,2 if which==1 else 1)
	if v.ok:v["route"]=route
	return v
