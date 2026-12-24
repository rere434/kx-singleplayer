extends RefCounted
## 5670 native starter armor source. Every track is bound to the same original
## PHY slot, not the first MOTI or a sibling's motion. Only the main textured
## body is drawn: actual small one-bone helper geometry is not visible armor.
const Reader=preload("res://units/c3_reader.gd")
const Local=preload("res://runtime/local_path.gd")
const SPEC={
	"537":{"type":"402700","faction":1,"slots":9,"bones":69},
	"536":{"type":"402600","faction":2,"slots":9,"bones":46},
	"534":{"type":"301800","faction":3,"slots":9,"bones":84},
	"535":{"type":"402500","faction":4,"slots":9,"bones":84},
	"533":{"type":"201600","faction":5,"slots":9,"bones":101},
	"251":{"type":"312000","faction":6,"slots":13,"bones":52}}
const REQUIRED={"idle":100,"walk":110,"run":120,"attack":401,"hit":320,"ko":330}
const OPTIONAL={"cast":520}
const TABLES=["version.dat","ini/EudemonType.ini","ini/RoleCreateEudemonSel.dat"]
const MAX_FILE=8*1024*1024

static func applies(look:String)->bool:return SPEC.has(look)
static func _bad(reason:String,missing:Array=[])->Dictionary:
	return {"ok":false,"message":reason,"missing":missing,"actions":{},"optional_missing":[]}

static func _read(root:String,rel:String,cap:int)->Dictionary:
	var path=Local.file(root,rel)
	if path=="" or FileAccess.get_size(path)<=0 or FileAccess.get_size(path)>cap:return {}
	var bytes=FileAccess.get_file_as_bytes(path)
	if bytes.find(0)>=0:return {}
	var digest=HashingContext.new();digest.start(HashingContext.HASH_SHA256);digest.update(bytes)
	return {"text":bytes.get_string_from_ascii(),"sha256":digest.finish().hex_encode()}

static func source_plan(root:String,look:String)->Dictionary:
	if not applies(look):return _bad("不是5670六原生物种的确切外观 ID。")
	var spec:Dictionary=SPEC[look]
	var version=_read(root,TABLES[0],1024)
	var types=_read(root,TABLES[1],2*1024*1024)
	var roles=_read(root,TABLES[2],64*1024)
	var missing=[]
	if version.is_empty():missing.append(TABLES[0])
	if types.is_empty():missing.append(TABLES[1])
	if roles.is_empty():missing.append(TABLES[2])
	if not missing.is_empty():return _bad("原版本或明文物种/原生外观选择表缺失。",missing)
	if version.text.strip_edges()!="5670":return _bad("原版本不是5670，未使用旧版外观映射。",[TABLES[0]])
	var count=0;var same=false
	for line in String(types.text).split("\n",false):
		var row=line.trim_suffix("\r").split("\t",true)
		if row.size()>=1 and row[0]==spec.type:
			count+=1;same=row.size()>=81 and row[79]==look and row[80]==look
	if count!=1 or not same:return _bad("原 EudemonType 两个外观列或唯一物种 ID 不符。",[TABLES[1]])
	var faction="";var animal="";var selection=0;var armor=""
	for line in String(roles.text).split("\n",false):
		var s=line.strip_edges()
		if s.begins_with("[@faction") and s.ends_with("]"):
			faction=s.trim_prefix("[@faction").trim_suffix("]");animal=""
		elif s.begins_with("[") and s.ends_with("]"):
			animal=s.trim_prefix("[").trim_suffix("]")
			if animal==spec.type and faction==str(spec.faction):selection+=1
		elif animal==spec.type and faction==str(spec.faction) and s.begins_with("armor="):
			if armor!="":return _bad("原生首选身体选择行重复。",[TABLES[2]])
			armor=s.trim_prefix("armor=").strip_edges()
	var options=armor.split(" ",false)
	if selection!=1 or options.is_empty() or options[0]!="000000":return _bad("原生角色选择表没有唯一的000000首身体。",[TABLES[2]])
	for token in options:
		if token.length()!=6 or not token.is_valid_int() or "%06d"%int(token)!=token:return _bad("原生身体选项不是原6位编号。",[TABLES[2]])
	var folder="c3/monster/"+look
	var base=folder+"/"+look+options[0]
	var files={"body":base+".c3","texture":base+".dds"}
	for key in REQUIRED:files[key]=folder+"/%03d.c3"%REQUIRED[key]
	var opt={}
	for key in OPTIONAL:opt[key]=folder+"/%03d.c3"%OPTIONAL[key]
	return {"ok":true,"look":look,"type_id":spec.type,"faction":spec.faction,"slots":spec.slots,"expected_bones":spec.bones,"armor":"000000","armor_choices":Array(options),"base":base,"folder":folder,"files":files,"optional":opt,"table_signatures":{TABLES[0]:version.sha256,TABLES[1]:types.sha256,TABLES[2]:roles.sha256}}

static func _finite_pose(m:Dictionary,f:int)->bool:
	for x in Reader.at_frame(m,f):
		if not x.origin.is_finite() or not x.basis.x.is_finite() or not x.basis.y.is_finite() or not x.basis.z.is_finite():return false
	return true

## Validate every original matrix/quaternion float before the interpolator can
## hide a corrupt quaternion behind its identity fallback.
static func _finite_keys(m:Dictionary)->bool:
	var b:PackedByteArray=m.buf
	for j in m["keys"].size():
		var start=16+j*int(m.rowsize)+int(m.ib)
		for off in range(0,int(m.nb)*int(m.stride),4):
			if not is_finite(b.decode_float(start+off)):return false
	return true

## Shared strict reader for the actual 9/10/13/16 slot examples. It accepts
## either placement of the PHY4 and MOTI lists, and retains their order.
static func inspect_body(meshfile:String,texfile:String,expected_slots:int=0,expected_bones:int=0)->Dictionary:
	var names=PackedStringArray();var nodes=[];var body={};var motions=[]
	if meshfile=="" or not FileAccess.file_exists(meshfile) or FileAccess.get_size(meshfile)<=0 or FileAccess.get_size(meshfile)>MAX_FILE:return _bad("原主体文件缺失或超限。")
	var mesh_hash=FileAccess.get_sha256(meshfile)
	for chunk in Reader.chunks(meshfile):
		var b:PackedByteArray=chunk[1]
		if chunk[0] in ["PHY4","PHY ","PHY"]:
			var name=Reader.name_of(b)
			if chunk[0]!="PHY4" or not name.begins_with("v_") or name.contains("/") or name.contains("\\") or name in names:return _bad("原主体部分存在未支持格式/歧义槽。")
			var off=4+b.decode_u32(0)
			if off+12>b.size():return _bad("原 PHY 槽头不完整。")
			var flag=b.decode_u32(off);var nv=b.decode_u32(off+4)+b.decode_u32(off+8)
			var mesh=Reader.mesh_body(b)
			if mesh.is_empty():return _bad("原 PHY4 槽顶点/UV/索引布局不可核："+name)
			if name=="v_body":body=mesh
			elif flag not in [0,1] or nv>64 or nv<1 or int(mesh.max_bone)!=0:return _bad("非主体槽不是已证的小型单骨辅助，不猜第二套材质："+name)
			names.append(name);nodes.append({"name":name,"flag":flag,"vertices":nv,"bones":0,"max_bone":mesh.max_bone})
		elif chunk[0]=="MOTI":motions.append(b)
	if body.is_empty() or names.size()!=motions.size() or names.size()<2 or (expected_slots>0 and names.size()!=expected_slots):return _bad("PHY4/MOTI逐槽数与实际原主体不符。")
	var layout={"names":names,"motions":motions,"body":body}
	var slot=names.find("v_body")
	var bind=Reader.block_for(layout,"v_body",slot,expected_bones)
	if bind.is_empty() or int(body.max_bone)>=int(bind.nb) or int(bind.nb)<2:return _bad("主体实际原绑定骨数不符。")
	for i in nodes.size():
		var n=nodes[i]
		var m=Reader.block_for(layout,n.name,i,0)
		if m.is_empty() or int(n.max_bone)>=int(m.nb) or (i!=slot and m.nb!=1) or m.frames!=bind.frames:return _bad("基座逐槽绑定不相容："+str(n.name))
		if not _finite_keys(m) or not _finite_pose(m,0):return _bad("原绑定姿态数据不有限："+str(n.name))
		n.bones=m.nb
	if texfile=="" or not FileAccess.file_exists(texfile) or FileAccess.get_size(texfile)<128 or FileAccess.get_size(texfile)>MAX_FILE:return _bad("同原主体stem的贴图缺失或超限。")
	var tex_hash=FileAccess.get_sha256(texfile)
	var bytes=FileAccess.get_file_as_bytes(texfile);var im=Image.new()
	if bytes.slice(0,4).get_string_from_ascii()!="DDS " or bytes.decode_u32(12)>2048 or bytes.decode_u32(16)>2048 or im.load_dds_from_buffer(bytes)!=OK or (im.is_compressed() and im.decompress()!=OK) or not im.get_used_rect().has_area():return _bad("同stem原DDS无效或全透明。")
	if FileAccess.get_sha256(meshfile)!=mesh_hash or FileAccess.get_sha256(texfile)!=tex_hash:return _bad("主体或纹理在读取期间改变。")
	return {"ok":true,"mesh_sha256":mesh_hash,"texture_sha256":tex_hash,"nodes":nodes,"names":names,"slot":slot,"bones":int(bind.nb),"vertices":body.pos.size(),"triangles":int(body.index.size()/3),"body":body,"image":im,"texture_px":im.get_size(),"bind_frames":bind.frames}

## A motion-only file has no labels, so the exact original sibling path and
## ordered slot list are obligatory. A file with PHY labels must match in full.
## A static accessory is allowed; a static main action is not a real clip.
static func inspect_action(base:Dictionary,path:String)->Dictionary:
	if not base.get("ok",false) or path=="" or not FileAccess.file_exists(path) or FileAccess.get_size(path)<=0 or FileAccess.get_size(path)>MAX_FILE:return _bad("原动作文件缺失或超限。")
	var clip_hash=FileAccess.get_sha256(path)
	var data=Reader.layout(path)
	if data.is_empty() or data.motions.size()!=base.nodes.size() or (not data.names.is_empty() and data.names!=base.names):return _bad("原动作槽序/总数不符。")
	var primary={};var frames=0
	for i in base.nodes.size():
		var n=base.nodes[i]
		var m=Reader.block_for(data,n.name,i,int(n.bones))
		if m.is_empty() or (frames>0 and frames!=m.frames):return _bad("原动作逐槽骨数或帧数不符："+str(n.name))
		frames=int(m.frames)
		if not _finite_keys(m):return _bad("原动作关键帧有非有限数据："+str(n.name))
		for f in [0,int((frames-1)*.5),frames-1]:
			if not _finite_pose(m,f):return _bad("原动作含无效姿态："+str(n.name))
		if i==int(base.slot):primary=m
	if primary.is_empty() or frames<2 or primary["keys"].size()<2:return _bad("主体没有可播放的原动作。")
	var start=Reader.skinned(base.body,Reader.at_frame(primary,0));var moved=false
	for v in start:
		if not v.is_finite():return _bad("主体蒙皮出现无效位置。")
	for pct in [.25,.5,.75,1.]:
		var vs=Reader.skinned(base.body,Reader.at_frame(primary,int((frames-1)*pct)))
		for j in vs.size():
			if not vs[j].is_finite():return _bad("动作蒙皮出现无效位置。")
			if vs[j].distance_squared_to(start[j])>0.000001:moved=true
	if not moved:return _bad("主体所有抽验帧实际无位移。")
	if FileAccess.get_sha256(path)!=clip_hash:return _bad("动作文件在读取期间改变。")
	return {"ok":true,"sha256":clip_hash,"frames":frames,"motion":primary,"kind":primary.kind,"slot":base.slot}

static func load_native(root:String,look:String)->Dictionary:
	var plan=source_plan(root,look)
	if not plan.ok:return plan
	var paths={};var missing=[];var optional_missing=[];var failed={};var signatures=plan.table_signatures.duplicate()
	for k in plan.files:
		var rel=plan.files[k];paths[k]=Local.file(root,rel)
		if paths[k]=="":missing.append(rel)
	for k in plan.optional:
		var rel=plan.optional[k];paths[k]=Local.file(root,rel)
		if paths[k]=="":optional_missing.append(rel)
	if paths.body=="" or paths.texture=="":
		return {"ok":false,"message":"缺首选原生主体/同stem原DDS；不借1.c3或别种体。","plan":plan,"missing":missing,"optional_missing":optional_missing,"actions":{}}
	var base=inspect_body(paths.body,paths.texture,plan.slots,plan.expected_bones)
	if not base.ok:
		return {"ok":false,"message":base.message,"plan":plan,"missing":missing,"optional_missing":optional_missing,"invalid":{"body":plan.files.body,"texture":plan.files.texture},"actions":{}}
	signatures[plan.files.body]=base.mesh_sha256;signatures[plan.files.texture]=base.texture_sha256
	var actions={};var clips={}
	for k in REQUIRED.keys()+OPTIONAL.keys():
		var rel=plan.files.get(k,plan.optional.get(k,""))
		if paths[k]=="":continue
		var c=inspect_action(base,paths[k])
		if not c.ok:
			failed[rel]=c.message
			if REQUIRED.has(k):missing.append(rel)
			else:optional_missing.append(rel)
			continue
		actions[k]=c.frames;clips[k]={"tracks":[c.motion],"unique":{int(base.slot):c.motion},"frames":c.frames,"src":rel}
		signatures[rel]=c.sha256
	var intact=missing.is_empty() and source_current(root,signatures)
	var reason="" if intact else ("原生来源文件在核验期间改变。" if missing.is_empty() else "原生主体可读，但必需原动作缺失或逐槽不相容。")
	return {"ok":intact,"message":reason,"plan":plan,"base":base,"clips":clips,"missing":missing,"optional_missing":optional_missing,"invalid_actions":failed,"actions":actions,"bones":base.bones,"vertices":base.vertices,"texture_px":base.texture_px,"source_signatures":signatures,"renderable":actions.has("idle")}

static func verify_native(root:String,look:String)->Dictionary:
	var q=load_native(root,look)
	if q.has("base"):
		q.nodes=q.base.nodes.duplicate(true);q.body_slot=q.base.slot;q.triangles=q.base.triangles;q.erase("base")
	q.erase("clips")
	return q

static func source_current(root:String,signatures:Dictionary)->bool:
	var matches=0
	for look in SPEC:
		var folder="c3/monster/"+look
		var required=TABLES.duplicate();required.append(folder+"/"+look+"000000.c3");required.append(folder+"/"+look+"000000.dds")
		for c in REQUIRED.values():required.append(folder+"/%03d.c3"%c)
		var valid=true
		for rel in required:
			if not signatures.has(rel):valid=false;break
		if not valid:continue
		var allowed=required.duplicate()
		for c in OPTIONAL.values():allowed.append(folder+"/%03d.c3"%c)
		for rel in signatures:
			if not rel in allowed:valid=false;break
		if valid:matches+=1
	if matches!=1:return false
	for rel in signatures:
		var p=Local.file(root,rel)
		if p=="" or str(signatures[rel]).length()!=64 or FileAccess.get_sha256(p)!=str(signatures[rel]):return false
	return true
