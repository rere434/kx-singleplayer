extends RefCounted
## Passive local camera samples. Evaluate data only: timestamp, lens and two 3-vectors.
## Projection/axis interpretation is shared with the project's C3 stage, not a verified original engine.
const LocalPath=preload("res://runtime/local_path.gd")
const MAX_KEYS=4096
var root_path:=""
var entries={}
var skill_links={}
var ranked_skill_links={}
var error:=""
static func bad(why:String)->Dictionary:return {"ok":false,"why":why}
static func _relative(raw:String)->bool:
	var p=raw.replace("\\","/").split("/",true)
	if p.size()!=2 or p[0].to_lower()!="ec" or not p[1].to_lower().ends_with(".ec") or p[1].length()>128:return false
	for n in p[1].to_ascii_buffer():
		if not (n>=48 and n<=57 or n>=65 and n<=90 or n>=97 and n<=122 or n in [40,41,45,46,95]):return false
	return not p[1].begins_with(".")
func open(path:String)->Dictionary:
	root_path=path;entries={};skill_links={};ranked_skill_links={};error=""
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
		var required=["idType","uLevel","strCameraTrack_0","strCameraTrack_1","strCameraTrack_2","strCameraTrack_3"]
		if required.all(func(k):return header.count(k)==1):
			var cols=required.map(func(k):return header.find(k));var seen={};var tok=RegEx.new();tok.compile("^[A-Za-z0-9_-]{1,64}$")
			while h.get_position()<h.get_length():
				var line=h.get_line()
				if line.length()>32768:ranked_skill_links.clear();skill_links.clear();break
				var row=line.strip_edges().split("\t",true)
				if row.size()!=header.size():continue
				var id_=row[cols[0]];var grade_=row[cols[1]]
				if not id_.is_valid_int() or id_!=str(int(id_)) or int(id_)<1 or id_.length()>10 or not grade_.is_valid_int() or str(int(grade_))!=grade_ or int(grade_)<1 or int(grade_)>12:continue
				var key=id_+":"+grade_
				if seen.has(key):ranked_skill_links.erase(key);continue
				seen[key]=true
				var links=[]
				for c in cols.slice(2):
					var value=str(row[c])
					if value in ["NULL","0",""]:links.append("")
					elif tok.search(value)!=null:links.append(value)
					else:links.append(null)
				if links.has(null):continue
				ranked_skill_links[key]=links
			var sword=ranked_skill_links.get("100003:1",[])
			if sword.size()==4:skill_links["100003"]=[sword[0],sword[2]]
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
# Strict per-rank MagicType camera links, all four actual source columns.
# No lower-rank fallback or automatic choice between variant 1 and 2.
func skill_route(id:String,grade:int,phase:int,variant:int)->Dictionary:
	if grade<1 or grade>12 or phase<0 or phase>3 or variant not in [1,2]:return bad("原阶/阶段/分支不合法。")
	var links=ranked_skill_links.get(id+":"+str(grade),[])
	if links.size()!=4:return bad("本阶没有唯一原MagicType镜头行，不借其他阶。")
	var name_=str(links[phase])
	if name_.is_empty():return bad("本阶该原镜头列为空。")
	var r=lookup(name_,variant)
	if not r.ok:return r
	r.merge({"route":name_,"skill_id":id,"rank":grade,"source_phase":phase,"source_field":"strCameraTrack_"+str(phase),"source_variant":variant},true)
	return r

func skill_choices(actions:Array)->Array:
	var out=[];var seen={}
	# Actions are the current real BattleSim list, not the whole MagicType
	# table. Require explicit rank when present; no invented other rank.
	for a in actions:
		if not a is Dictionary or not a.get("id") is String or not a.has("rank"):continue
		var id_=str(a.id);var rank_=a.rank
		if not typeof(rank_) in [TYPE_INT,TYPE_FLOAT] or not is_finite(float(rank_)) or float(rank_)!=floor(float(rank_)) or int(rank_)<1 or int(rank_)>12:continue
		var key=id_+":"+str(int(rank_))
		if seen.has(key):continue
		seen[key]=true
		var links=ranked_skill_links.get(key,[])
		if links.size()!=4:continue
		for phase in range(4):
			var route=str(links[phase])
			if route.is_empty():continue
			for branch in [1,2]:
				if not entries.has(route+":"+str(branch)):continue
				var r=skill_route(id_,int(rank_),phase,branch)
				out.append({"id":id_,"rank":int(rank_),"name":str(a.get("name",id_)).left(32),"source_phase":phase,"source_variant":branch,"route":route,"ok":r.ok,"path":str(r.get("path","")),"why":str(r.get("why","")),"castable_now":a.get("enabled",false)==true})
	return out

# Catalog source-only coverage. Callers provide independently admitted exact
# ranks; this is not a declaration either of learned status or valid casting.
func audit_skill_routes(admitted:Array)->Dictionary:
	var phases=0;var nulls=0;var rows=0;var missing_rows=[];var unique=0;var ambiguous=0;var missing=0;var paths={};var checked={}
	for key in admitted:
		var links=ranked_skill_links.get(key,[])
		if links.size()!=4:missing_rows.append(key);continue
		rows+=1
		for phase in range(4):
			var route=str(links[phase])
			if route.is_empty():nulls+=1;continue
			phases+=1
			for branch in [1,2]:
				var candidates=entries.get(route+":"+str(branch),[])
				if candidates.is_empty():missing+=1;continue
				if candidates.size()!=1:ambiguous+=1;continue
				var track_key=route+":"+str(branch)
				if not checked.has(track_key):checked[track_key]=lookup(route,branch)
				var r=checked[track_key]
				if r.ok:unique+=1;paths[r.path]=true
				else:missing+=1
	return {"input_ranks":admitted.size(),"exact_rows":rows,"unverified_rows":missing_rows,"non_null_phase_refs":phases,"null_phase_refs":nulls,"ready_variant_refs":unique,"ambiguous_variant_refs":ambiguous,"missing_variant_refs":missing,"unique_paths":paths.keys()}

# Individual named original EC files can be inspected independently even
# when a source route has several possible files. This never makes the
# selected file the active variant of an ambiguous skill.
func raw_files()->Array:
	var paths={}
	for row in entries.values():
		for rel in row:paths[rel]=true
	var out=paths.keys();out.sort();return out

func raw_file(rel:String)->Dictionary:
	if not _relative(rel) or rel not in raw_files():return bad("原路线表没有这个明确EC文件；不扫描或借不相关文件。")
	var r=_read_path(rel)
	if r.ok:r.source_raw_file=true
	return r

func _read_path(rel:String)->Dictionary:
	if not _relative(rel):return bad("不合规原EC路径。")
	var p=LocalPath.file(root_path,rel);var f=FileAccess.open(p,FileAccess.READ) if p!="" else null
	if not f or f.get_length()<36 or f.get_length()>4+32*MAX_KEYS:return bad("缺原轨道或字节数不符："+rel)
	var raw=f.get_buffer(f.get_length());var result=decode(raw)
	if result.ok:result["path"]=rel
	return result

func lookup(key:String,variant:int)->Dictionary:
	var paths=entries.get(key+":"+str(variant),[])
	if paths.size()!=1:return bad("原表没有唯一的镜头路径；不猜同名候选。")
	return _read_path(str(paths[0]))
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
