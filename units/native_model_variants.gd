extends RefCounted
## Read individual, actual monster model files. File variation is not an in-game
## morphology name, star unlock or monster identity. Never render attachment boxes.
const Reader=preload("res://units/c3_reader.gd")
const FILE_CAP=8*1024*1024
const CODES={"idle":100,"walk":110,"run":120,"attack":401,"hit":320,"ko":330,"cast":520}
const EPS=.00005 # Absolute source bind-matrix tolerance, well below one source unit.
static func folder_ok(s:String,cap:int=4)->bool:
	if s.is_empty() or s.length()>cap or int(s)<1:return false
	for c in s.to_ascii_buffer():
		if c<48 or c>57:return false
	return s.length()==s.to_ascii_buffer().size()
static func stem_ok(s:String)->bool:
	if s.length()==1:return s in ["1","2","3","4","5","6","7","8","9","a","b","c","d","e","f","g","h"]
	return s.length()==2 and s.left(1) in ["a","b","c","d","e","f","g","h"] and s.right(1) in ["1","2"]
static func _child(path:String,part:String)->String:
	var d=DirAccess.open(path) if not path.is_empty() else null
	if d==null:return ""
	var candidates=[]
	for n in d.get_directories():
		if n.to_lower()==part.to_lower():candidates.append(n)
	for n in d.get_files():
		if n.to_lower()==part.to_lower():return ""
	if candidates.size()!=1 or d.is_link(candidates[0]):return ""
	return path.path_join(candidates[0])
static func category_dir(root:String,category:String)->String:
	if not root.is_absolute_path() or root.begins_with("//") or category not in ["monster","mount"]:return ""
	return _child(_child(root.simplify_path(),"c3"),category)
static func _directory(root:String,folder:String,category:String="monster")->String:
	if not folder_ok(folder,6 if category=="mount" else 4):return ""
	return _child(category_dir(root,category),folder)
static func mount_folders(root:String)->Array:
	var path=category_dir(root,"mount")
	if path.is_empty():return []
	var d=DirAccess.open(path);var rows={};var ambiguous={}
	if d.get_directories().size()>4096:return []
	for folder in d.get_directories():
		if not folder_ok(folder,6) or d.is_link(folder):continue
		var id=int(folder)
		if rows.has(id):ambiguous[id]=true
		else:rows[id]=folder
	var keys=rows.keys();keys.sort();var out=[]
	for id in keys:
		if not ambiguous.has(id):out.append(rows[id])
	return out
static func _path(dir:String,name:String)->String:
	var d=DirAccess.open(dir) if not dir.is_empty() else null
	if d==null:return ""
	var candidates=[]
	for n in d.get_files():
		if n.to_lower()==name.to_lower():candidates.append(n)
	for n in d.get_directories():
		if n.to_lower()==name.to_lower():return ""
	if candidates.size()!=1 or d.is_link(candidates[0]):return ""
	var p=dir.path_join(candidates[0]);var n=FileAccess.get_size(p)
	return p if n>0 and n<=FILE_CAP else ""
static func files(root:String,folder:String,category:String="monster")->Array:
	var path=_directory(root,folder,category)
	if path.is_empty():return []
	var d=DirAccess.open(path);var found={"1":true};var f=d.get_files()
	if f.size()>4096:return []
	for n in f:
		var s=n.get_basename().to_lower()
		if n.get_extension().to_lower() in ["c3","dds"] and stem_ok(s):found[s]=true
	var keys=found.keys();keys.sort()
	var result=[]
	for s in keys:result.append({"stem":s,"model":not _path(path,s+".c3").is_empty(),"texture":not _path(path,s+".dds").is_empty()})
	return result
static func _delta(a:Vector3,b:Vector3)->float:
	var d=(a-b).abs()
	return maxf(d.x,maxf(d.y,d.z))
static func _matrix_delta(a:Transform3D,b:Transform3D)->float:
	if not a.origin.is_finite() or not b.origin.is_finite() or not a.basis.x.is_finite() or not a.basis.y.is_finite() or not a.basis.z.is_finite() or not b.basis.x.is_finite() or not b.basis.y.is_finite() or not b.basis.z.is_finite():return INF
	return maxf(_delta(a.origin,b.origin),maxf(_delta(a.basis.x,b.basis.x),maxf(_delta(a.basis.y,b.basis.y),_delta(a.basis.z,b.basis.z))))
static func _body(path:String)->Dictionary:
	var raw=Reader.layout(path) if not path.is_empty() else {}
	if raw.is_empty() or raw.body.is_empty() or raw.names.count("v_body")!=1 or raw.names.size()!=raw.motions.size():return {}
	var slot:int=raw.names.find("v_body");var bind=Reader.block_for(raw,"v_body",slot,0)
	if bind.is_empty() or raw.body.max_bone>=bind.nb:return {}
	var mats=Reader.at_frame(bind,int(bind.keys[0]))
	for m in mats:
		if not is_finite(_matrix_delta(m,m)):return {}
	var posed=Reader.skinned(raw.body,mats)
	for v in posed:
		if not v.is_finite() or v.abs().length()>1000000.:return {}
	return {"raw":raw,"slot":slot,"bind":bind,"mats":mats,"posed":posed}
static func _motion(mesh:Dictionary,clip:Dictionary)->bool:
	if clip.is_empty() or clip.frames<2 or clip.keys.size()<2:return false
	var first=Reader.skinned(mesh,Reader.at_frame(clip,0));var moved=false
	for v in first:
		if not v.is_finite() or v.abs().length()>1000000.:return false
	for q in [.25,.5,.75,1.]:
		var verts=Reader.skinned(mesh,Reader.at_frame(clip,int((clip.frames-1)*q)))
		for i in verts.size():
			var v=verts[i]
			if not v.is_finite() or v.abs().length()>1000000.:return false
			if v.distance_squared_to(first[i])>0.000001:moved=true
	return moved
static func _bad(s:String)->Dictionary:return {"ok":false,"reason":s,"mode":"unusable","actions":{}}
static func inspect(root:String,folder:String,stem:String,category:String="monster")->Dictionary:
	if not stem_ok(stem):return _bad("不是受支持的模型文件名")
	var dir=_directory(root,folder,category)
	if dir.is_empty():return _bad("目录缺失、链接或名称歧义")
	var source=_path(dir,stem+".c3");var skin=_path(dir,stem+".dds")
	if source.is_empty() or skin.is_empty():return _bad("缺同名原模型/原贴图，未选别的文件替代")
	var body=_body(source)
	if body.is_empty():return _bad("原v_body网格或独立骨骼绑定无法核实")
	var image=Image.new();var bytes=FileAccess.get_file_as_bytes(skin)
	if bytes.size()<128 or bytes.slice(0,4).get_string_from_ascii()!="DDS " or bytes.decode_u32(12)>2048 or bytes.decode_u32(16)>2048 or image.load_dds_from_buffer(bytes)!=OK or (image.is_compressed() and image.decompress()!=OK) or not image.get_used_rect().has_area():return _bad("同名原DDS无法读取或全透明")
	var base=_body(_path(dir,"1.c3"));var max_delta=-1.;var equivalent=false
	var reason="没有本组默认1.c3可核对；仅展示此文件自身原静姿"
	if not base.is_empty():
		reason="主体槽/骨数或原绑定结构不同；不能共用动作"
		if base.raw.names==body.raw.names and base.slot==body.slot and base.bind.nb==body.bind.nb and base.bind.keys.size()==1 and body.bind.keys.size()==1:
			max_delta=0.
			for i in body.mats.size():max_delta=maxf(max_delta,_matrix_delta(body.mats[i],base.mats[i]))
			equivalent=is_finite(max_delta) and max_delta<=EPS
			reason="原绑定矩阵不同；仅展示自身原静姿" if not equivalent else "同目录1.c3原绑定矩阵等价；逐个核验本组原动作"
	var anchor={};var anchor_slot=-1
	if category=="mount":
		anchor_slot=body.raw.names.find("v_mount")
		if body.raw.names.count("v_mount")==1:
			anchor=Reader.block_for(body.raw,"v_mount",anchor_slot,1)
		if anchor.is_empty():
			equivalent=false;reason="缺具名v_mount原挂点；仅展示自身原静姿"
		elif equivalent:
			var old_anchor=Reader.block_for(base.raw,"v_mount",anchor_slot,1)
			if old_anchor.is_empty() or anchor.keys.size()!=1 or old_anchor.keys.size()!=1 or _matrix_delta(Reader.at_frame(anchor,0)[0],Reader.at_frame(old_anchor,0)[0])>EPS:
				equivalent=false;reason="坐骑v_mount原绑定不等价；不播放共享挂点动作"
	var tracks={};var actions={}
	if equivalent:
		for a in CODES:
			var code=int(CODES[a]);var p=_path(dir,"%03d.c3"%code)
			var data=Reader.layout(p) if not p.is_empty() else {}
			var m=Reader.block_for(data,"v_body",body.slot,body.bind.nb)
			if not _motion(body.raw.body,m):continue
			var record={"motion":m,"path":p}
			if category=="mount":
				var point=Reader.block_for(data,"v_mount",anchor_slot,1)
				if point.is_empty() or point.frames!=m.frames or point.keys.size()<1:continue
				var finite=true
				for at in [0,int(point.frames*.5),int(point.frames)-1]:
					var tr=Reader.at_frame(point,at)[0]
					if not is_finite(_matrix_delta(tr,tr)):finite=false;break
				if not finite:continue
				record.anchor=point
			tracks[code]=record;actions[a]=int(m.frames)
		if not actions.has("idle"):tracks.clear();actions.clear();reason="原绑定等价但待机动作不能核实；仅独立静姿"
	var mode="animated" if actions.has("idle") else "bind"
	var helpers=Array(body.raw.names).filter(func(n):return n!="v_body")
	return {"ok":true,"mode":mode,"reason":reason,"bind_delta":max_delta,"bones":int(body.bind.nb),"slot":body.slot,"helper_names":helpers,"source":source,"skin":skin,"mesh":body.raw.body,"bind":body.bind,"image":image,"tracks":tracks,"actions":actions,"anchor_bind":anchor,"anchor_slot":anchor_slot,"category":category}
