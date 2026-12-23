extends Node2D
## Real, orthographic C3 avatar for an external owner-supplied client directory.
## The node's origin is the projected foot. No assets or derived frames go in res://.
const Reader = preload("res://units/c3_reader.gd")
const S := 320
const CODES := {"idle":100,"walk":110,"run":120,"attack":401,"hit":320,"ko":330,"cast":520}
const FPS := 22.0 # demo presentation pace, not a recovered server clock
var unit_id := ""
var action := ""
var last_error := ""
var height_px := 112.0
var look_dir := 1
var playing := true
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

func configure(root_path:String,id:String,initial_action:String="idle")->bool:
	if not is_instance_valid(_vp):_setup()
	for p in _parts:
		if is_instance_valid(p.instance):p.instance.free()
	_parts.clear();_clips.clear();_active.clear();_screen.hide()
	last_error="";unit_id=id;_root_path=root_path;action="";_elapsed=0.;_last_frame=-1
	var files:Array=[];var is_person:=id in ["player_0001","player_0003"]
	if is_person:
		var female:=id=="player_0001"
		var sex_code:="0001" if female else "0003"
		var arm:="001" if female else "003"
		files=[
			["c3/body/100"+("1" if female else "3")+"000100","v_body"],
			["c3/head/"+arm+("117100" if female else "117000"),"v_body"],
			["c3/hair/"+arm+"119000","v_body"],["c3/weapon/420000","v_r_weapon"]]
		_anim_dir="c3/"+sex_code+"/420"
	elif id.begins_with("monster_"):
		var pet_id:=id.trim_prefix("monster_")
		if pet_id.is_empty() or pet_id.length()>4 or int(pet_id)<1:return _fail("Expected a positive 1–4 digit local monster directory")
		for cp in pet_id.to_ascii_buffer():
			if cp<48 or cp>57:return _fail("Expected ASCII digits in monster ID")
		_anim_dir="c3/monster/"+pet_id
		files=[[_anim_dir+"/1","v_body"]]
	else:return _fail("Unsupported unit ID: "+id)
	var primary_names:=PackedStringArray()
	for spec in files:
		var src:String=spec[0]
		var file_base:=_root_path.path_join(src)
		var data:Dictionary=Reader.layout(file_base+".c3")
		if data.is_empty() or data.body.is_empty():return _fail("Missing/unsupported drawable PHY4: "+src)
		if primary_names.is_empty():primary_names=data.names
		var mesh:Dictionary=data.body
		var slot:=primary_names.find(spec[1])
		var own_slot:int=data.names.find("v_body")
		if own_slot<0 or slot<0:return _fail("Missing source part "+str(spec))
		var bind:Dictionary=Reader.block_for(data,"v_body",own_slot,0)
		if bind.is_empty() or mesh.max_bone>=bind.nb:return _fail("Invalid bind slot: "+src)
		var image:=Image.new()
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
	if not set_action("idle"):return false
	_apply_frame(0);_fit()
	if initial_action!="idle" and not set_action(initial_action):return false
	_screen.show();playing=true;return true

func set_action(next:String)->bool:
	next= {"die":"ko","death":"ko","skill":"cast","move":"walk"}.get(next,next)
	if not CODES.has(next):return _fail("Unknown action: "+next)
	return _play_code(next,int(CODES[next]))

func play_source_action(code:int)->bool:
	if code<1 or code>999 or _parts.is_empty():return false
	return _play_code("source:"+str(code),code)

func _play_code(next:String,code:int)->bool:
	if next==action and not _active.is_empty():return true
	if not _clips.has(next):
		var src:=_anim_dir+"/%03d.c3"%code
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
	_active=_clips[next];action=next;_elapsed=0.;_last_frame=-1
	_apply_frame(0);last_error="";return true

func set_facing(direction:int)->void:
	look_dir=-1 if direction<0 else 1
	# With our default source-side (yaw 115), an unmirrored nose aims left.
	if is_instance_valid(_screen):_screen.flip_h=(look_dir>0)
func set_height_px(value:float)->void:
	height_px=clampf(value,12,480)
	if is_instance_valid(_screen):
		var s:=height_px/(S*maxf(_visible_ratio,0.01))
		_screen.scale=Vector2(s,s);_screen.position=Vector2(0,-height_px/2)
func reset_action()->void:
	_elapsed=0.;_last_frame=-1;_apply_frame(0)
func _process(delta:float)->void:
	if _active.is_empty() or not playing or not is_visible_in_tree():return
	_elapsed+=delta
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
	_last_frame=f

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
