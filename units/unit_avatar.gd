extends Node2D
## Real, orthographic C3 avatar for an external owner-supplied client directory.
## The node's origin is the projected foot. No assets or derived frames go in res://.
const Reader = preload("res://units/c3_reader.gd")
const Variants=preload("res://units/native_model_variants.gd")
const NativeStarter=preload("res://units/native_starter_models.gd")
const LocalAsset=preload("res://runtime/local_path.gd")
const S := 320
const CODES := {"idle":100,"walk":110,"run":120,"attack":401,"hit":320,"ko":330,"cast":520}
const FPS := 22.0 # demo presentation pace, not a recovered server clock
var unit_id := ""
var action := ""
var last_error := ""
var height_px := 112.0
var look_dir := 1
var playing := true
var walk_rate:=1.0 # Map-only optional stride cadence multiplier; never attack/idle/jump.
var _root_path := ""
var _anim_dir := ""
var _parts:Array=[]
var _clips:Dictionary={}
var _active:Dictionary={}
var _screen:Sprite2D
var _vp:SubViewport
var _stage:Node3D
var _camera:Camera3D
var _last_frame:=-1
var _elapsed:=0.
var _visible_ratio:=0.6
var _height_3d:=0.
var _yaw_deg:=115.0
var _idle_mid:=Vector3.ZERO
var _idle_box:=0.0
var _idle_camera_pos:=Vector3.ZERO
var _motion_center:=Vector2.ZERO
var _native_layout:Dictionary={}
var _variant_file:=""
var _variant_tracks:Dictionary={}
var _variant_report:Dictionary={}
var _mount_marker:MeshInstance3D
var _mount_requested:=false
var _mount_anchor:=Vector3.ZERO
var _mount_valid:=false
var _mount_pose:=Transform3D.IDENTITY
var _candidate_rider:Node2D
var _candidate_rider_root:Node3D
var _candidate_actions:Dictionary={}
var _candidate_group:=""
const AXES=Basis(Vector3.RIGHT,PI*.5)

func _ready()->void:
	if not is_instance_valid(_vp):_setup()
func _setup()->void:
	_vp=SubViewport.new();_vp.name="C3Viewport";_vp.size=Vector2i(S,S)
	_vp.transparent_bg=true;_vp.own_world_3d=true
	_vp.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE
	add_child(_vp)
	_stage=Node3D.new();_vp.add_child(_stage)
	_camera=Camera3D.new();_camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	_camera.near=0.05;_camera.far=5000;_stage.add_child(_camera);_camera.current=true
	_screen=Sprite2D.new();_screen.name="ProjectedC3";_screen.texture=_vp.get_texture();_screen.centered=true
	add_child(_screen)

func _fail(reason:String)->bool:
	last_error=reason;return false

func configure(root_path:String,id:String,initial_action:String="idle",right_hand:String="demo")->bool:
	if not is_instance_valid(_vp):_setup()
	clear_candidate_rider()
	_native_layout.clear();_variant_file="";_variant_tracks.clear();_variant_report.clear();_mount_valid=false;_mount_requested=false
	if is_instance_valid(_mount_marker):_mount_marker.hide()
	for p in _parts:
		if is_instance_valid(p.instance):p.instance.free()
	_parts.clear();_clips.clear();_active.clear();_screen.hide()
	_idle_box=0.;_motion_center=Vector2.ZERO
	last_error="";unit_id=id;_root_path=root_path;action="";_elapsed=0.;_last_frame=-1
	var native={};var files:Array=[];var is_person:=id in ["player_0001","player_0003"]
	if is_person:
		var female:=id=="player_0001"
		var sex_code:="0001" if female else "0003"
		var arm:="001" if female else "003"
		files=[
			["c3/body/100"+("1" if female else "3")+"000100","v_body"],
			["c3/head/"+arm+("117100" if female else "117000"),"v_body"],
			["c3/hair/"+arm+"119000","v_body"]]
		if right_hand=="demo":files.append(["c3/weapon/420000","v_r_weapon"])
		elif (right_hand=="420000" and female) or (right_hand.begins_with("iron/3/") and not female):
			var lk=preload("res://game/weapon_look_link.gd")
			var body_look=1 if female else 3
			var visual=right_hand if female else right_hand.trim_prefix("iron/3/")
			var db=preload("res://runtime/content_db.gd").new();db.root_path=root_path
			if not lk.six(visual) or lk.look_up(lk.file_map(db),"420000",body_look).get("id","")!=visual:return _fail("Weapon does not match explicit source look "+str(body_look))
			files.append(["c3/weapon/"+visual,"v_r_weapon"])
		elif right_hand.begins_with("sword/"):
			var pieces=right_hand.split("/",true);var look=1 if female else 3
			var lk=preload("res://game/weapon_look_link.gd")
			var db=preload("res://runtime/content_db.gd").new();db.root_path=root_path
			if pieces.size()!=4 or pieces[1]!=str(look) or not preload("res://game/sword_source.gd").item_id(pieces[2]) or pieces[2]=="420000" or not lk.six(pieces[3]) or lk.look_up(lk.file_map(db),pieces[2],look).get("id","")!=pieces[3]:return _fail("Sword item and explicit look do not agree")
			files.append(["c3/weapon/"+pieces[3],"v_r_weapon"])
		elif right_hand.begins_with("school/"):
			var pieces=right_hand.split("/",true);var look=1 if female else 3
			var lk=preload("res://game/weapon_look_link.gd");var source=preload("res://game/school_weapon_source.gd")
			var db=preload("res://runtime/content_db.gd").new();db.root_path=root_path
			if pieces.size()!=4 or pieces[1]!=str(look) or not source.weapon_id(pieces[2]) or not lk.six(pieces[3]) or pieces[3].left(3)!=pieces[2].left(3) or lk.look_up(lk.file_map(db),pieces[2],look).get("id","")!=pieces[3]:return _fail("School weapon and explicit source look do not agree")
			files.append(["c3/weapon/"+pieces[3],"v_r_weapon"])
		elif right_hand!="":return _fail("No verified right hand for this look")

		_anim_dir="c3/"+sex_code+"/"+(right_hand.split("/")[2].left(3) if right_hand.begins_with("school/") else "420")
	elif id.begins_with("object_"):
		var prop:=id.trim_prefix("object_")
		if prop.length()!=3 or int(prop)<1 or prop!="%03d"%int(prop):return _fail("Invalid local destructible ID")
		_anim_dir="c3/destroyedrole/"+prop
		files=[[_anim_dir+"/1","v_body"]]
	elif id.begins_with("monster_"):
		var pet_id:=id.trim_prefix("monster_")
		if pet_id.is_empty() or pet_id.length()>4 or int(pet_id)<1:return _fail("Expected a positive 1–4 digit local monster directory")
		for cp in pet_id.to_ascii_buffer():
			if cp<48 or cp>57:return _fail("Expected ASCII digits in monster ID")
		_anim_dir="c3/monster/"+pet_id
		if NativeStarter.applies(pet_id):
			native=NativeStarter.load_native(root_path,pet_id)
			if not native.ok:return _fail(str(native.message)+" "+str(native.get("missing",[])))
			_native_layout=native.base
			files=[[native.plan.base,"v_body"]]
		else:files=[[_anim_dir+"/1","v_body"]]
	else:return _fail("Unsupported unit ID: "+id)
	var primary_names:=PackedStringArray()
	for spec in files:
		var src:String=spec[0]
		var file_base:=_root_path.path_join(src)
		var data:Dictionary=native.base if not native.is_empty() else Reader.layout(file_base+".c3")
		if data.is_empty() or data.body.is_empty():return _fail("Missing/unsupported drawable PHY4: "+src)
		if primary_names.is_empty():primary_names=data.names
		var mesh:Dictionary=data.body
		var slot:=primary_names.find(spec[1])
		var own_slot:int=data.names.find("v_body")
		if own_slot<0 or slot<0:return _fail("Missing source part "+str(spec))
		var bind:Dictionary={"nb":native.base.bones} if not native.is_empty() else Reader.block_for(data,"v_body",own_slot,0)
		if bind.is_empty() or mesh.max_bone>=bind.nb:return _fail("Invalid bind slot: "+src)
		var image:Image=native.base.image if not native.is_empty() else Image.new()
		if native.is_empty():
			var texture_path:=file_base+".dds"
			var f:=FileAccess.open(texture_path,FileAccess.READ)
			if not f or f.get_length()<128 or f.get_length()>Reader.LIMIT:return _fail("Missing/invalid DDS: "+src)
			var blob:=f.get_buffer(f.get_length())
			if blob.slice(0,4).get_string_from_ascii()!="DDS " or blob.decode_u32(12)>4096 or blob.decode_u32(16)>4096:return _fail("Invalid DDS header: "+src)
			if image.load_dds_from_buffer(blob)!=OK:return _fail("Unsupported DDS: "+src)
			if image.is_compressed() and image.decompress()!=OK:return _fail("DDS decompression failed: "+src)
		var material:=StandardMaterial3D.new();material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		material.cull_mode=BaseMaterial3D.CULL_DISABLED;material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		material.alpha_scissor_threshold=0.24
		material.texture_repeat=true;material.albedo_texture=ImageTexture.create_from_image(image)
		var node:=MeshInstance3D.new();node.material_override=material;_stage.add_child(node)
		_parts.append({"instance":node,"mesh":mesh,"src":src,"slot":slot,"node":spec[1],"bones":bind.nb,
			"material":material,"posed":PackedVector3Array(),"is_weapon":spec[1]=="v_r_weapon"})
	if not native.is_empty():_clips=native.clips
	if not set_action("idle"):return false
	_apply_frame(0);_fit()
	if initial_action!="idle" and not set_action(initial_action):return false
	_screen.show();playing=true;return true

func variant_report()->Dictionary:return _variant_report.duplicate(true)
func is_native_starter_bound()->bool:return not _native_layout.is_empty() and not _active.is_empty()

func configure_variant(root_path:String,folder:String,stem:String,category:String="monster")->bool:
	# Deliberately separate from the ordinary game avatar. The user can view file
	# variants without assigning an unproven form or an alternative body to combat.
	if not is_instance_valid(_vp):_setup()
	clear_candidate_rider()
	for p in _parts:
		if is_instance_valid(p.instance):p.instance.free()
	_parts.clear();_clips.clear();_active.clear();_screen.hide();_variant_tracks.clear()
	_native_layout.clear();_variant_file=stem;_variant_report={};playing=false;_idle_box=0.;_motion_center=Vector2.ZERO;_mount_valid=false;_mount_requested=false
	if is_instance_valid(_mount_marker):_mount_marker.hide()
	unit_id=category+"_"+folder;_root_path=root_path;_anim_dir="";action="";_elapsed=0.;_last_frame=-1
	var x=Variants.inspect(root_path,folder,stem,category)
	_variant_report={"mode":x.mode,"reason":x.reason,"actions":x.actions,"file":stem,"bind_delta":x.get("bind_delta",-1.),"bones":x.get("bones",0),"helpers":x.get("helper_names",[]),"skin":x.get("skin",""),"category":category,"anchor_slot":x.get("anchor_slot",-1),"anchor":not x.get("anchor_bind",{}).is_empty()}
	if not x.ok:return _fail(str(x.reason))
	var material:=StandardMaterial3D.new()
	material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;material.cull_mode=BaseMaterial3D.CULL_DISABLED;material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	material.alpha_scissor_threshold=.24;material.texture_repeat=true;material.albedo_texture=ImageTexture.create_from_image(x.image)
	var mi:=MeshInstance3D.new();mi.material_override=material;_stage.add_child(mi)
	_parts.append({"instance":mi,"mesh":x.mesh,"src":x.source,"slot":x.slot,"node":"v_body","bones":x.bones,"material":material,"posed":PackedVector3Array(),"is_weapon":false})
	_variant_tracks=x.tracks
	if x.mode=="animated":
		if not set_action("idle"):return false
	else:
		action="bind";_active={"tracks":[x.bind],"unique":{x.slot:x.bind},"frames":1,"src":x.source,"anchor":x.get("anchor_bind",{})}
	_apply_frame(0);_fit();_screen.show();playing=x.mode=="animated";last_error="";return true

func mount_anchor()->Dictionary:
	return {"valid":_mount_valid,"pos":_mount_anchor,"frame":_last_frame,"visible":_mount_requested and _mount_valid}

func set_mount_marker(enabled:bool)->void:
	_mount_requested=enabled
	if enabled and _mount_valid and not is_instance_valid(_mount_marker):
		_mount_marker=MeshInstance3D.new();_mount_marker.name="LocalDebugMountAttachment"
		var sphere=SphereMesh.new();sphere.radius=2.5;sphere.height=5.;_mount_marker.mesh=sphere
		var mat=StandardMaterial3D.new();mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;mat.albedo_color=Color("#79f2ff");mat.no_depth_test=true
		_mount_marker.material_override=mat;_stage.add_child(_mount_marker)
	if is_instance_valid(_mount_marker):
		_mount_marker.position=_mount_anchor;_mount_marker.visible=enabled and _mount_valid

func clear_candidate_rider()->void:
	if is_instance_valid(_candidate_rider_root):_candidate_rider_root.free()
	if is_instance_valid(_candidate_rider):_candidate_rider.free()
	_candidate_rider=null;_candidate_rider_root=null;_candidate_actions.clear();_candidate_group=""

func candidate_info()->Dictionary:
	return {"group":_candidate_group,"actions":_candidate_actions.duplicate(),"visible":is_instance_valid(_candidate_rider_root) and _candidate_rider_root.visible,"part_count":_candidate_rider._parts.size() if is_instance_valid(_candidate_rider) else 0,"rider_frame":_candidate_rider.info().frame if is_instance_valid(_candidate_rider) else -1,"rider_source":_candidate_rider.info().path if is_instance_valid(_candidate_rider) else ""}

func configure_candidate_rider(root_path:String,hero_id:String,group:String)->Dictionary:
	clear_candidate_rider()
	if not _mount_valid or _variant_report.get("category")!="mount" or _variant_report.get("mode")!="animated" or root_path!=_root_path or hero_id not in ["player_0001","player_0003"] or group not in ["1","2","3","4","5","6","7","8","9"]:return {"ok":false,"reason":"需已核对的原坐骑挂点和真实人物动作目录"}
	var sex=hero_id.trim_prefix("player_")
	var rel="c3/"+sex+"/420/"+group
	var local=preload("res://runtime/local_path.gd")
	if local.file(root_path,rel+"/100.c3").is_empty():return {"ok":false,"reason":"无所选人物专用目录的原待机动作"}
	var rider=get_script().new();add_child(rider)
	if not rider.configure(root_path,hero_id,"idle","demo"):
		rider.free();return {"ok":false,"reason":"真实人物自身主体部件缺失"}
	rider._anim_dir=rel;rider._clips.clear();rider._active.clear();rider.action="";rider.playing=false
	# The same named original code must be present in BOTH clips. We never use
	# the regular walking/sword action as a substitute for this directory.
	var candidates={}
	for a in _variant_report.actions:
		var code=int(CODES[a]);var file=local.file(root_path,rel+"/%03d.c3"%code)
		if file.is_empty() or not rider._prepare_code(a,code):continue
		var clip=rider._clips[a];var valid=true;var first_by_part=[];var moved=false
		for i in rider._parts.size():
			var p=rider._parts[i];var m=clip.tracks[i];var first=Reader.skinned(p.mesh,Reader.at_frame(m,0));first_by_part.append(first)
			for at in [0,int(m.frames*.5),int(m.frames)-1]:
				var vs=Reader.skinned(p.mesh,Reader.at_frame(m,at))
				for j in vs.size():
					if not vs[j].is_finite():valid=false;break
					if vs[j].distance_squared_to(first[j])>.000001:moved=true
				if not valid:break
			if not valid:break
		if valid and moved:candidates[a]=int(clip.frames)
	if not candidates.has("idle") or not rider.set_action("idle"):
		rider.free();return {"ok":false,"reason":"所选人物目录和坐骑原动作无法共同核验待机"}
	_candidate_actions=candidates;_candidate_group=group;_candidate_rider=rider
	_candidate_rider_root=Node3D.new();_candidate_rider_root.name="LocalDiagnosticRider";_stage.add_child(_candidate_rider_root)
	# Use the actual component meshes produced by the same avatar reader, inside
	# the SAME 3D viewport and original v_mount pose; no 2D paste or hand offset.
	for p in rider._parts:p.instance.reparent(_candidate_rider_root,false)
	rider._screen.hide();rider._idle_box=0.;rider.playing=false
	_sync_candidate_rider(_last_frame)
	return {"ok":true,"actions":candidates.duplicate(),"reason":"仅原文件挂点组合候选；人物子目录映射、骑姿比例和原同步规则未证"}

func _sync_candidate_rider(frame:int)->void:
	if not is_instance_valid(_candidate_rider_root):return
	_candidate_rider_root.visible=_mount_valid and _candidate_actions.has(action)
	if not _candidate_rider_root.visible:return
	_candidate_rider_root.transform=_mount_pose
	if _candidate_rider.action!=action and not _candidate_rider.set_action(action):
		_candidate_rider_root.hide();return
	var n=maxi(1,int(_candidate_rider.info().frames))
	var f=posmod(frame,n) if action in ["idle","walk","run"] else mini(n-1,maxi(0,frame))
	_candidate_rider.inspect_frame(f)

func set_action(next:String)->bool:
	next= {"die":"ko","death":"ko","skill":"cast","move":"walk"}.get(next,next)
	if not CODES.has(next):return _fail("Unknown action: "+next)
	return _play_code(next,int(CODES[next]))

func play_source_action(code:int)->bool:
	if code<1 or code>999 or _parts.is_empty():return false
	return _play_code("source:"+str(code),code)

func has_source_action(code:int)->bool:
	# A path by itself is not a usable motion. Actually validate frame and bind-slot
	# compatibility for this character without interrupting the current visible clip.
	if code<1 or code>999 or _parts.is_empty():return false
	var was_error=last_error
	var ok=_prepare_code("source:"+str(code),code)
	last_error=was_error
	return ok

# Inspect the exact independently compatible clip without changing animation.
func source_duration(code:int)->float:
	if not has_source_action(code):return 0.
	return clampf(float(_clips.get("source:"+str(code),{}).get("frames",0))/FPS,.05,12.)

func emote_clip(code:int,group:String)->Dictionary:
	if code<1 or code>999 or not unit_id in ["player_0001","player_0003"] or _parts.is_empty() or group.length()!=3 or group!="%03d"%int(group):return {}
	var sex_code=unit_id.trim_prefix("player_")
	var key="emote:"+group+":"+str(code)
	var rel="c3/"+sex_code+"/"+group+"/%03d.c3"%code
	if not _prepare_code(key,code,rel):return {}
	return _clips.get(key,{})
func start_emote(code:int,group:String)->bool:
	var c=emote_clip(code,group);if c.is_empty():return false
	_active=c;action="emote:"+group+":"+str(code);playing=true;reset_action();return true

func _prepare_code(next:String,code:int,exact_rel:String="")->bool:
	if _variant_file!="":
		if not _variant_tracks.has(code):return _fail("该文件原绑定/动作未核实，未借用其他模型动作")
		if not _clips.has(next):
			var row=_variant_tracks[code];var m=row.motion
			_clips[next]={"tracks":[m],"unique":{_parts[0].slot:m},"frames":m.frames,"src":row.path,"anchor":row.get("anchor",{})}
		return true
	if not _native_layout.is_empty():
		if _clips.has(next):return true
		for known in NativeStarter.REQUIRED.keys()+NativeStarter.OPTIONAL.keys():
			var known_code=NativeStarter.REQUIRED.get(known,NativeStarter.OPTIONAL.get(known,-1))
			if code==known_code and _clips.has(known):
				_clips[next]=_clips[known];return true
		var rel=_anim_dir+"/%03d.c3"%code
		if exact_rel!="" and rel!=exact_rel:return _fail("原生动作不能借其他目录。")
		var c=NativeStarter.inspect_action(_native_layout,LocalAsset.file(_root_path,rel))
		if not c.ok:return _fail(c.message+" "+rel)
		_clips[next]={"tracks":[c.motion],"unique":{int(_native_layout.slot):c.motion},"frames":c.frames,"src":rel}
		return true

	if not _clips.has(next):
		var src:=(_anim_dir+"/%03d.c3"%code) if exact_rel=="" else exact_rel
		var data:Dictionary=Reader.layout(_root_path.path_join(src))
		if data.is_empty():return _fail("Missing action "+src)
		var tracks:Array=[];var n_frames:=0
		var shared:Dictionary={}
		for p in _parts:
			if not shared.has(p.slot):
				var mot:Dictionary=Reader.block_for(data,p.node,p.slot,p.bones)
				if mot.is_empty():return _fail("Incompatible action "+src+" / "+p.node+" (wanted "+str(p.bones)+" bones)")
				shared[p.slot]=mot
			var tr:Dictionary=shared[p.slot]
			if n_frames==0:n_frames=tr.frames
			if n_frames!=tr.frames:return _fail("Incompatible lengths across components: "+src)
			tracks.append(tr)
		_clips[next]={"tracks":tracks,"unique":shared,"frames":n_frames,"src":src}
	return true

func _play_code(next:String,code:int)->bool:
	if next==action and not _active.is_empty():return true
	if not _prepare_code(next,code):return false
	_active=_clips[next];action=next;_elapsed=0.;_last_frame=-1
	_apply_frame(0);last_error="";return true

func set_facing(direction:int)->void:
	look_dir=-1 if direction<0 else 1
	# With our default source-side (yaw 115), an unmirrored nose aims left.
	if is_instance_valid(_screen):
		_screen.flip_h=(look_dir>0)
		set_height_px(height_px)
func set_height_px(value:float)->void:
	height_px=clampf(value,12,480)
	if is_instance_valid(_screen):
		var s:=height_px/(S*maxf(_visible_ratio,0.01))
		_screen.scale=Vector2(s,s);_screen.position=Vector2(0,-height_px/2)
		if _height_3d>0.:
			_screen.position+=Vector2(_motion_center.x*(-1. if _screen.flip_h else 1.),-_motion_center.y)*(height_px/_height_3d)
func reset_action()->void:
	_elapsed=0.;_last_frame=-1;_apply_frame(0)
func _process(delta:float)->void:
	if _active.is_empty() or not playing or not is_visible_in_tree():return
	_elapsed+=delta*(clampf(walk_rate,1.,2.) if action=="walk" else 1.)
	var f:=int(_elapsed*FPS);var n:int=_active.frames
	if action in ["idle","walk","run"]: f%=n
	else:f=mini(n-1,f)
	if _last_frame!=f:_apply_frame(f)
func _apply_frame(f:int)->void:
	if _active.is_empty():return
	var cache:Dictionary={}
	for key in _active.unique:
		cache[key]=Reader.at_frame(_active.unique[key],f)
	for i in _parts.size():
		var p:Dictionary=_parts[i];var raw:Dictionary=p.mesh
		var positions:=Reader.skinned(raw,cache[p.slot]);p.posed=positions
		var arrays:=[];arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=positions;arrays[Mesh.ARRAY_TEX_UV]=raw.uv;arrays[Mesh.ARRAY_INDEX]=raw.index
		var cur:=ArrayMesh.new();cur.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		p.instance.mesh=cur
	var anchor:Dictionary=_active.get("anchor",{})
	_mount_valid=false
	if not anchor.is_empty():
		var t:Transform3D=Reader.at_frame(anchor,f)[0];var v=t.origin
		if v.is_finite():
			_mount_anchor=Vector3(v.x,-v.z,v.y);_mount_pose=Transform3D(AXES*t.basis*AXES.inverse(),_mount_anchor);_mount_valid=_mount_pose.basis.x.is_finite() and _mount_pose.basis.y.is_finite() and _mount_pose.basis.z.is_finite()
	if is_instance_valid(_mount_marker):
		_mount_marker.position=_mount_anchor;_mount_marker.visible=_mount_requested and _mount_valid
	_last_frame=f
	_sync_candidate_rider(f)
	if _idle_box>0.:_protect_source_frame()

func _protect_source_frame()->void:
	# The original jump is retained: moving the orthographic crop produces the exact
	# opposite compensation in the sprite's placement. Never normalise away an actual
	# root translation or replace a weapon track. Only the offscreen sampling changes.
	var center:=Vector2.ZERO
	var box:=_idle_box
	if action.begins_with("source:"):
		var lo:=Vector2(INF,INF);var hi:=Vector2(-INF,-INF)
		var right:=_camera.transform.basis.x;var up:=_camera.transform.basis.y
		for part in _parts:
			var bounds:AABB=part.instance.mesh.get_aabb()
			for j in 8:
				var v:=bounds.get_endpoint(j)-_idle_mid
				var xy:=Vector2(v.dot(right),v.dot(up));lo=lo.min(xy);hi=hi.max(xy)
		var margin:=_idle_box*.035
		box=maxf(_idle_box,maxf(hi.x-lo.x,hi.y-lo.y)+2.*margin)
		# Use the minimum camera movement that keeps the complete current pose inside.
		var limit:=maxf(.1,box*.5-margin)
		for axis in 2:center[axis]=clampf(0.,minf(hi[axis]-limit,lo[axis]+limit),maxf(hi[axis]-limit,lo[axis]+limit))
	if center.is_equal_approx(_motion_center) and is_equal_approx(box,_camera.size):return
	_motion_center=center;_camera.size=box
	_camera.position=_idle_camera_pos+_camera.transform.basis.x*center.x+_camera.transform.basis.y*center.y
	_visible_ratio=_height_3d/box
	set_height_px(height_px)

func _fit()->void:
	# Use only the body/head/hair in the idle measurement: the sword can extend past the body.
	# A consistent foot/scale is maintained across all clips.
	var ang:=deg_to_rad(_yaw_deg);var el:=deg_to_rad(17.0)
	var eye:=Vector3(cos(ang)*cos(el),sin(el),-sin(ang)*cos(el))
	var right:=Vector3.UP.cross(eye).normalized();var up:=eye.cross(right).normalized()
	var xmin:=INF;var xmax:=-INF;var ymin:=INF;var ymax:=-INF
	for p in _parts:
		if p.is_weapon:continue
		for v:Vector3 in p.posed:
			xmin=minf(xmin,right.dot(v));xmax=maxf(xmax,right.dot(v));ymin=minf(ymin,up.dot(v));ymax=maxf(ymax,up.dot(v))
	var mid:=right*((xmin+xmax)/2)+up*((ymin+ymax)/2)
	_height_3d=maxf(ymax-ymin,1)
	# 470 leaps forward appreciably during its genuine 401 attack. Overscan the
	# offscreen texture without shrinking the unit in the world.
	var overscan:=3.25 if unit_id=="monster_470" else 2.35
	_camera.size=maxf(_height_3d,xmax-xmin)*overscan
	_camera.look_at_from_position(mid+eye*500,mid,Vector3.UP)
	_idle_mid=mid;_idle_box=_camera.size;_idle_camera_pos=_camera.position;_motion_center=Vector2.ZERO
	_visible_ratio=_height_3d/_camera.size
	set_height_px(height_px);set_facing(look_dir)

func inspect_frame(frame:int)->Dictionary:
	if _active.is_empty():return {}
	_apply_frame(clampi(frame,0,_active.frames-1))
	return info()
func info()->Dictionary:
	var details:Array=[]
	for p in _parts:
		var a:AABB=p.instance.mesh.get_aabb() if p.instance.mesh!=null else AABB()
		details.append({"path":p.src,"triangles":int(p.mesh.index.size()/3),"vertices":p.mesh.pos.size(),"bone_slots":p.bones,"min":a.position,"max":a.end})
	return {"id":unit_id,"action":action,"frame":_last_frame,"frames":_active.get("frames",0),"path":_active.get("src",""),
		"native":not _active.is_empty(),"camera":"orthographic","height":_height_3d,"parts":details,"error":last_error}
