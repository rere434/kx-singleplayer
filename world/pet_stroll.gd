extends Control
## One privately owned pet follows the actual travelled line. No battle slots, stats or save writes.
const Avatar=preload("res://units/unit_avatar.gd")
const Reader=preload("res://units/c3_reader.gd")
const Db=preload("res://runtime/content_db.gd")
const Roles=preload("res://game/role_creation.gd")
const NativeStarter=preload("res://units/native_starter_models.gd")
const LocalAsset=preload("res://runtime/local_path.gd")
const PREF="kx_session_stroll"
var host
var w
var button:BaseButton
var menu:=PopupMenu.new()
var choices:Dictionary={}
var looks:Dictionary={}
var native_plans:Dictionary={}
var actor
var selected:=""
var birth_uid:=""
var terrain:=""
var last_point:=Vector2.ZERO
var trail:Array[Vector2]=[]
var distance_left:=0.0
var last_message:=""
var skin_count:=0
var db=Db.new()
var owned_seen_at:=0.0
var gap:=54.0
var enabled:=true
var config_issue:=""
var default_height:=64.0
func setup(app,world):
	name="StrollControl";host=app;w=world;db.root_path=w._root
	mouse_filter=Control.MOUSE_FILTER_IGNORE;set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var cfg=JSON.parse_string(FileAccess.get_file_as_string("res://rules/pet_stroll_policy.json"))
	if not cfg is Dictionary:cfg={}
	if FileAccess.file_exists("user://pet_stroll.local.json"):
		var f=FileAccess.open("user://pet_stroll.local.json",FileAccess.READ)
		var o=JSON.parse_string(f.get_as_text()) if f!=null and f.get_length()<=8192 else null
		if not o is Dictionary:config_issue="遛宠参数不可读。"
		else:
			for k in o:
				if k not in ["enabled","follow_distance","height"]:config_issue="遛宠参数含未知项。";break
				cfg[k]=o[k]
	if not cfg is Dictionary or cfg.get("schema")!="kx.pet-stroll/1" or not cfg.get("enabled") is bool or not Roles._exact_int(cfg.get("follow_distance"),24,120) or not Roles._exact_int(cfg.get("height"),32,100):config_issue="遛宠参数不在允许范围内。"
	if config_issue=="":enabled=cfg.enabled;gap=cfg.follow_distance;default_height=cfg.height
	var icons=_icons()
	if icons.size()==4:
		var b=TextureButton.new();b.ignore_texture_size=true;b.stretch_mode=TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		b.texture_normal=icons[0];b.texture_pressed=icons[1];b.texture_disabled=icons[2];b.texture_hover=icons[3];button=b
	else:
		var b=Button.new();b.text="遛";b.add_theme_font_size_override("font_size",12);button=b
	button.name="WalkPetBtn";button.accessibility_name="遛宠";button.tooltip_text="遛宠：从自己的幻兽中选一只在地图跟随；与出战阵容无关。"
	button.focus_mode=Control.FOCUS_NONE;button.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND;button.pressed.connect(open_or_rest);add_child(button)
	button.disabled=not enabled or config_issue!=""
	if button.disabled:button.tooltip_text=config_issue if config_issue!="" else "本机配置已关闭遛宠。"
	menu.name="OwnedPetWalkMenu";add_child(menu);menu.id_pressed.connect(_selected_menu);resized.connect(place);place();w.avatar_travelled_to.connect(_stepped)
	var a=host.get_meta(PREF,{})
	if a is Dictionary and a.get("owner")==_owner() and enabled and config_issue=="" and not str(a.get("id","")).is_empty() and not str(a.get("birth","")).is_empty() and a.birth==_birth(_owned(str(a.id))):choose(str(a.id))
func _owner()->String:
	return JSON.stringify([host.active_slot,w._root,Roles.get_role(host.profile)])
func _icons()->Array:
	var refs={};var inside=false
	for raw in w._s._bytes("ani/control.ani",8*1024*1024).get_string_from_ascii().split("\n",false):
		var s=raw.strip_edges()
		if s.begins_with("["):inside=s.to_lower()=="[main_strollbtn]";continue
		if not inside:continue
		for i in 4:
			if s.to_lower().begins_with("frame%d="%i):
				if refs.has(i):return []
				refs[i]=s.substr(7).replace("\\","/").to_lower()
	var textures=[]
	for i in 4:
		if not refs.has(i) or not str(refs[i]).begins_with("data/interface/") or str(refs[i]).contains(".."):return []
		var path=db._safe_file(Array(str(refs[i]).split("/")))
		var t=w._s.texture(path) if path!="" else null
		if t==null:return []
		var image=t.get_image()
		if image==null:return []
		var rect=image.get_used_rect()
		if not rect.has_area():return []
		var a=AtlasTexture.new();a.atlas=t;a.region=Rect2(rect);textures.append(a)
	skin_count=textures.size();return textures
func place():
	if button:button.position=Vector2(size.x-394,41);button.size=Vector2(26,19)
func _source_looks():
	looks={};native_plans={};var dup={};var owned_types={}
	for pet in host.profile.get("pets",{}).values():
		if pet is Dictionary and pet.get("type_id") is String:owned_types[pet.type_id]=true
	for raw in w._s._bytes("ini/eudemontype.ini",4*1024*1024).get_string_from_ascii().split("\n",false):
		var a=raw.strip_edges().split("\t",true)
		if a.size()<81 or not a[0].is_valid_int():continue
		var id=str(a[0])
		if not owned_types.has(id):continue
		if looks.has(id) or dup.has(id):looks.erase(id);dup[id]=true;continue
		var l=str(a[79]);looks[id]=l if (l==str(a[80]) and l.length()<=4 and l.is_valid_int() and int(l)>0 and str(int(l))==l) else ""
func _birth(p:Dictionary)->String:
	var b=p.get("birth6",{});return str(b.get("uid","")) if b is Dictionary else ""
func _owned(id:String)->Dictionary:
	var p=host.profile.get("pets",{}).get(id,{})
	if not p is Dictionary or not p.get("type_id") is String:return {}
	return p
func _paths(p:Dictionary)->Dictionary:
	if p.is_empty():return {"why":"这只个体不在随身幻兽里。"}
	var look=str(looks.get(p.type_id,""))
	if look=="":return {"why":"缺唯一原物种与一致外观号。"}
	if NativeStarter.applies(look):
		# Menu only resolves the actual files; selection uses full Avatar binding.
		if p.type_id!=NativeStarter.SPEC[look].type:return {"why":"原生物种与首选身体的唯一外键不符。"}
		if not native_plans.has(look):native_plans[look]=NativeStarter.source_plan(w._root,look)
		var plan=native_plans[look]
		if not plan.ok:return {"why":plan.message}
		var native_paths={}
		for k in plan.files:
			var rel=plan.files[k];var actual=LocalAsset.file(w._root,rel)
			if actual=="" or FileAccess.get_size(actual)<=0:return {"why":"缺原生主体、贴图或必需动作："+rel}
			native_paths[k]=actual
		return {"why":"","look":look,"paths":native_paths,"native":true}
	var base="c3/monster/"+look+"/"
	var paths={}
	for f in ["1.c3","1.dds","100.c3","110.c3"]:
		var pth=db._safe_file(Array((base+f).split("/")))
		if pth=="" or pth.simplify_path().to_lower()!=w._root.path_join(base+f).simplify_path().to_lower() or (OS.get_name()!="Windows" and pth.simplify_path()!=w._root.path_join(base+f).simplify_path()) or not FileAccess.file_exists(w._root.path_join(base+f)):return {"why":"缺原身体、贴图或动作："+base+f}
		paths[f]=pth
	return {"why":"","look":look,"paths":paths}
func _announce(t:String):last_message=t;w.notice.emit(t)
func open_or_rest():
	if not enabled or config_issue!="" or not is_instance_valid(w):return
	if selected!="":rest();_announce("已收回遛宠；出战阵容不变。");return
	_source_looks();menu.clear();choices.clear()
	var owned=host.profile.get("pets",{});var keys=owned.keys();keys.sort();var i=0;var counts={};var used={}
	for k in keys:
		var p=_owned(str(k))
		if not p.is_empty():
			var label=_pet_label(p);counts[label]=int(counts.get(label,0))+1
	for k in keys:
		var p=_owned(str(k))
		if p.is_empty():continue
		var r=_paths(p);choices[i]=str(k)
		var label=_pet_label(p);used[label]=int(used.get(label,0))+1
		if int(counts.get(label,0))>1:label+=" · 第%d只"%int(used[label])
		menu.add_item(label+("　（缺原件）" if r.why!="" else ""),i)
		menu.set_item_disabled(menu.get_item_index(i),r.why!="");menu.set_item_tooltip(menu.get_item_index(i),r.why if r.why!="" else "放出这只个体；不改变主副将。");i+=1
	if i==0:menu.add_item("没有可选的随身幻兽。");menu.set_item_disabled(0,true)
	menu.position=Vector2i(button.get_screen_position()+Vector2(0,button.size.y));menu.popup()
func _pet_label(p:Dictionary)->String:
	return "%s · %d级 · %s"%[str(p.get("name","幻兽")),int(p.get("level",1)),"出征" if p.get("deployed",false) else "未出征"]
func _selected_menu(i:int):
	if choices.has(i):choose(str(choices[i]))
func _clear_actor():
	if is_instance_valid(actor) and not actor.is_queued_for_deletion():actor.hide();actor.queue_free()
	actor=null;trail.clear();distance_left=0.0;terrain=""
func rest():
	_clear_actor();selected="";birth_uid=""
	if host.has_meta(PREF):host.remove_meta(PREF)
	if button:button.tooltip_text="遛宠：从自己的随身幻兽中选一只。"
func choose(id:String)->bool:
	if not enabled or config_issue!="" or host.training or w._tour or not w._m.get("external",false) or Roles.get_role(host.profile).is_empty():return false
	var p=_owned(id);_source_looks();var r=_paths(p)
	if r.why!="":_announce(r.why+"，未显示替身。");return false
	if not r.get("native",false):
		var tex=w._s.texture(r.paths["1.dds"])
		var image=tex.get_image() if tex!=null else null
		if image==null or not image.get_used_rect().has_area():_announce("原贴图没有可见区域，不能绘出这只幻兽。");return false
		var mesh=Reader.layout(r.paths["1.c3"]);var slot=int(mesh.get("names",PackedStringArray()).find("v_body"));var bind=Reader.block_for(mesh,"v_body",slot,0) if slot>=0 else {}
		if bind.is_empty():_announce("原身体未能读取蒙皮，不换替身。");return false
		for key in ["100.c3","110.c3"]:
			var clip=Reader.block_for(Reader.layout(r.paths[key]),"v_body",slot,bind.nb)
			if clip.is_empty() or int(clip.frames)<2 or clip.get("keys",PackedInt32Array()).size()<2:_announce("原待机或行走与身体不匹配，未显示替身。");return false
	var fresh=Avatar.new();fresh.name="StrollingPet";w._plane.add_child(fresh)
	if not fresh.configure(w._root,"monster_"+r.look,"idle") or not fresh.has_source_action(110):
		fresh.queue_free();_announce("无法绘出本机原宠物或行走动作，未显示替身。");return false
	_clear_actor();actor=fresh;actor.set_height_px(default_height);selected=id;birth_uid=_birth(p);terrain=w._current_id
	# Start on a verified adjacent cell, then follow where the player really walked (not a straight line across a wall).
	var src:Vector2i=w._cell;var start=src
	for d in [Vector2i(-1,0),Vector2i(0,1),Vector2i(1,0),Vector2i(0,-1)]:
		if w._can_step(src,src+d):start=src+d;break
	actor.position=w._xy(start);trail=[Vector2(w._xy(src))];distance_left=actor.position.distance_to(trail[0]);last_point=trail[0];_record(w._feet)
	host.set_meta(PREF,{"owner":_owner(),"id":id,"birth":birth_uid});button.tooltip_text="收回 "+_pet_label(p)
	_announce(str(p.get("name","幻兽"))+" 已出来同行；不会改变出战、经验或忠诚。");return true
func _stepped(pt:Vector2):
	if selected!="" and terrain==w._current_id and is_instance_valid(actor) and not actor.is_queued_for_deletion():_record(pt)
func _record(pt:Vector2):
	var d=last_point.distance_to(pt)
	if d<=0.15:return
	trail.append(pt);distance_left+=d;last_point=pt
func _process(dt:float):
	if selected=="" or not is_instance_valid(w) or not is_inside_tree():return
	if terrain!=w._current_id or not is_instance_valid(actor) or actor.is_queued_for_deletion() or actor.get_parent()!=w._plane:
		var id=selected;_clear_actor();selected="";if not choose(id):rest()
		return
	owned_seen_at+=dt
	if owned_seen_at>=0.25:
		owned_seen_at=0
		var current=_owned(selected)
		if current.is_empty() or _birth(current)!=birth_uid:rest();return
	# Only sample the avatar's line. Very large discontinuities are a move between world placements, not a path to cross.
	var pt:Vector2=w._feet
	if last_point.distance_to(pt)>100 or trail.size()>2048:
		var id=selected;_clear_actor();selected="";if not choose(id):rest()
		return
	_record(pt)
	var step=minf(maxf(0.0,distance_left-gap),minf(dt,0.18)*235.0);var before:Vector2=actor.position
	while step>0.001 and not trail.is_empty():
		var target:Vector2=trail[0];var remain:float=actor.position.distance_to(target)
		if remain<=step:
			actor.position=target;trail.pop_front();distance_left=maxf(0.0,distance_left-remain);step-=remain
		else:
			actor.position=actor.position.move_toward(target,step);distance_left=maxf(0.0,distance_left-step);step=0.0
	var delta:Vector2=actor.position-before;var act="walk" if delta.length_squared()>0.001 else "idle"
	if actor.action!=act:actor.set_action(act)
	if absf(delta.x)>0.025:actor.set_facing(1 if delta.x>0 else -1)
func stroll_state()->Dictionary:
	return {"key":selected,"uid":birth_uid,"map":terrain,"root_body":actor.unit_id if is_instance_valid(actor) else "","action":actor.action if is_instance_valid(actor) else "","foot":actor.position if is_instance_valid(actor) else Vector2.ZERO,"hero":w._feet,"trail_distance":distance_left,"native_button_states":skin_count,"notice":last_message}
