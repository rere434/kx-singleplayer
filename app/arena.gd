extends Control
## Selected native battle stage: owner-supplied geometry, UV, triangles and bind pose.
## Lens and projected unit formation are local presentation choices. No exported art in project.
signal target_picked(id: String)
const TrapGrid=preload("res://game/trap_grid.gd")
# Receipt explicitly distinguishes executed original body motion from missing art.
signal confusion_motion(actor:String,target:String,clip:String)
signal counter_motion(actor:String,target:String,clip:String)
const Formation=preload("res://game/local_battle_formation.gd")
const Scenery=preload("res://world/battle_scenery.gd")
var scenery:Dictionary={}
const PartyCast=preload("res://fx/source_party_cast.gd")
const SourceCues=preload("res://fx/source_combat_cues.gd")
const DaoReflectCues=preload("res://fx/dao_reflect_presentation.gd")
const DaoActive=preload("res://fx/dao_control_presentation.gd")
const DaoControl=preload("res://game/pet_dao_control.gd")
const DaoCounterLabels=preload("res://fx/earned_dao_counter_labels.gd")
const CounterCues=preload("res://fx/native_counter_presentation.gd")
const TrapCues=preload("res://fx/native_trap_presentation.gd")
const InitiativeCue=preload("res://fx/initiative_presentation.gd")
const ImmortalSpring=preload("res://fx/immortal_spring_presentation.gd")
const GhostRevivalCues=preload("res://fx/ghost_revival_presentation.gd")
const ImmortalThunder=preload("res://fx/immortal_thunder_presentation.gd")
const ImmortalDirect=preload("res://fx/immortal_direct_presentation.gd")
const ImmortalCompound=preload("res://fx/immortal_compound_presentation.gd")
const ImmortalAllyCompound=preload("res://fx/immortal_ally_compound_presentation.gd")
const GuardFormation=preload("res://fx/guard_formation_presentation.gd")
const ImmortalArray=preload("res://fx/immortal_array_presentation.gd")
const ImmortalSever=preload("res://fx/immortal_sever_presentation.gd")
const TigerRainbow=preload("res://fx/immortal_tiger_rainbow_presentation.gd")
const Demon=preload("res://fx/immortal_demon_presentation.gd")
const NativePetPresentation=preload("res://fx/native_pet_presentation.gd")
const SpringPresentation=preload("res://fx/pet_spring_heal_presentation.gd")
const VenomPresentation=preload("res://fx/pet_venom_presentation.gd")
const FortitudePresentation=preload("res://fx/pet_fortitude_presentation.gd")
const BatchPetPresentation=preload("res://fx/pet_batch_presentation.gd")
const AdvancedPetPresentation=preload("res://fx/pet_advanced_presentation.gd")
const SupportPetPresentation=preload("res://fx/pet_support_presentation.gd")
const StarBitePresentation=preload("res://fx/pet_star_bite_presentation.gd")
const Reader=preload("res://units/c3_reader.gd")
const Avatar=preload("res://units/unit_avatar.gd")
const Fx=preload("res://fx/skill_fx.gd")
const Penglai=preload("res://fx/penglai_presentation.gd")
const SecondarySchool=preload("res://fx/secondary_school.gd")
const SchoolPresentation=preload("res://fx/school_presentation.gd")
const JianqiMotion=preload("res://fx/jianqi_motion.gd")
const MultiHit=preload("res://fx/multi_hit_layout.gd")
const EntryMotion=preload("res://fx/entry_motion.gd")
const FINAL_FOCUS=Vector3(-75,150,-35)
var stage_focus:=FINAL_FOCUS
# Official battle screenshots place enemies upper left and allies on the lower right.
# Ratios are our responsive staging, not extracted or asserted client coordinates.
const FEET=TrapGrid.FEET
# Only the explicit three-enemy encounter uses this spacious local formation.
# The original 30-slot role-to-coordinate mapping is still unproven.
const TRIO_FEET=TrapGrid.TRIO_FEET
const HEIGHT={"hero1":.203,"hero2":.177,"pet1":.164,"pet2":.174,"enemy1":.236,"enemy2":.189}
const GOLD=Color("#f5db9e")
const JADE=Color("#a9ecbd")
const ROSE=Color("#eea992")
const INK=Color("#122422")
var source_state:Dictionary={}
var pet_support_routes:Dictionary={}
var pet_support_routes_read:=false
var pet_support_monsters:Dictionary={}
var pet_support_monsters_read:=false
var actors:Dictionary={}
var _appearance_root := ""
var _seat_feet:Dictionary={}
var _physical_slots:Dictionary={}
var _seat_heights:Dictionary={}
var _avatar_fallbacks:Dictionary={}
var _swap_events:Dictionary={}
var _seat_generation:Dictionary={}
var swaps_seen:=0
var last_swap:Dictionary={}
var actor_sources:Dictionary={}
var clips:Dictionary={}
var loaded:Dictionary={}
var tex_flags:Dictionary={}
var arena_vp:SubViewport
var back:TextureRect
var marks:Overlay
var shadows:Overlay
var sk_fx
var source_cues=SourceCues.new()
var _defeat_audio_marks:Dictionary={}
const PresentPolicy=preload("res://fx/turn_presentation_policy.gd")
const PresentGate=preload("res://fx/turn_presentation_gate.gd")
var present_gate=PresentGate.new()
var _present_build=false
var _present_managed=false
var _present_media=false
var _present_motion_span=0.
var _present_damage_deadlines={}
var last_presentation:Dictionary={}
signal presentation_opened(epoch:int)

var hot_event_ref:Dictionary={};var dew_event_ref:Dictionary={};var injury_event_ref:Dictionary={}
var native_flight_refs:Dictionary={}
var immortal_array_status={}
var immortal_sever_no_status=false
var native_array_refs:Dictionary={}
var trap_recipes:Dictionary={}
var trap_path_feedback:Dictionary={}
var _trap_retiring:Dictionary={}
var graded_status:Dictionary={};var control_refs:Dictionary={};var null_status_verified:Dictionary={};var control_pending:Dictionary={};var control_attempted:Dictionary={};var control_serial:=0
var selected:String=""
var hover_target:=""
var legal: Array=[]
var flags:Dictionary={}
var tips:Array=[]
var graph_ready:=false
var refs:Dictionary={}
var display_names:=true
var display_battle_hint:=true
var title_time:=0.
var toast:=""
var missing_units:=0
var starter_faces:Dictionary={}
var hunt_faces:Dictionary={}
var hunt_face_count:=0
var _music_ok:=false
var bg_meshes:Array=[]
var stage_camera:Camera3D
var entry_motion=EntryMotion.new()
var entry_seats:Dictionary={}
var entry_pending:=false
var entry_started:=0
class Overlay extends Node2D:
	var owner_arena
	var front:=true
	func _draw():
		if is_instance_valid(owner_arena):owner_arena.paint(self,front)

func _make_geo(root_path:String)->bool:
	scenery=Scenery.load_selection(str(get_meta("battle_scenery_world","")))
	if root_path.is_empty() or not scenery.ok:return false
	var stage_id=str(scenery.id)
	scenery.paired=Scenery.checked_pair(root_path,stage_id)
	if not scenery.paired:
		if stage_id!="6000" or not Scenery.legacy_no_folder(root_path):
			scenery.error="BINI/BMAP 缺失或不匹配";return false
	var geom=[]
	for i in range(1,int(scenery.parts)+1):
		var rel="c3/3dbattle/"+stage_id+"/"+str(i)
		scenery.error="缺少或不支持网格/贴图 "+str(i)
		var model=preload("res://runtime/local_path.gd").file(root_path,rel+".c3")
		var skin=preload("res://runtime/local_path.gd").file(root_path,rel+".dds")
		if model.is_empty() or skin.is_empty():return false
		var raw=Reader.layout(model)
		if stage_id=="6010" and i==2:
			# Its PHY3 positions/UV/weights match PHY4; each vertex also stores a
			# 12-byte normal. Only this static one-bone crystal mesh is validated.
			var cs=Reader.chunks(model)
			if cs.size()!=2 or cs[0][0]!="PHY3" or Reader.name_of(cs[0][1])!="v_body" or cs[1][0]!="MOTI":return false
			raw={"body":Reader.mesh_body(cs[0][1],52),"names":PackedStringArray(["v_body"]),"motions":[cs[1][1]]}
		if raw.is_empty() or raw.body.is_empty():return false
		var m=Reader.block_for(raw,"v_body",raw.names.find("v_body"),1)
		if m.is_empty() or int(raw.body.max_bone)!=0:return false
		var img:=Image.new();var f:=FileAccess.open(skin,FileAccess.READ)
		if not f or f.get_length()<128 or f.get_length()>20000000:return false
		var blob=f.get_buffer(f.get_length())
		if blob.slice(0,4).get_string_from_ascii()!="DDS " or blob.decode_u32(12)>4096 or blob.decode_u32(16)>4096:return false
		if img.load_dds_from_buffer(blob)!=OK:return false
		if img.is_compressed() and img.decompress()!=OK:return false
		img.generate_mipmaps()
		var arr=[];arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX]=Reader.skinned(raw.body,Reader.at_frame(m,0));arr[Mesh.ARRAY_INDEX]=raw.body.index;arr[Mesh.ARRAY_TEX_UV]=raw.body.uv
		var mesh=ArrayMesh.new();mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
		var mat=StandardMaterial3D.new();mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;mat.cull_mode=BaseMaterial3D.CULL_DISABLED;mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		# Cut out leaf/prop holes, keep the translucent water plane blended; never
		# allow opaque black from an atlas to obscure the entire diorama.
		if (stage_id in ["6910","6990"] and i==2) or (stage_id=="6010" and i==3):mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR;mat.alpha_scissor_threshold=.25
		if stage_id=="6910" and i==3:mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_texture=ImageTexture.create_from_image(img)
		geom.append([mesh,mat,arr[Mesh.ARRAY_VERTEX].size(),arr[Mesh.ARRAY_INDEX].size()/3])
	scenery.erase("error")
	arena_vp=SubViewport.new();arena_vp.name="Arena"+stage_id+"MeshViewport";arena_vp.own_world_3d=true
	arena_vp.render_target_update_mode=SubViewport.UPDATE_ONCE;arena_vp.size=Vector2i(960,640);add_child(arena_vp)
	var n=Node3D.new();arena_vp.add_child(n)
	for g in geom:
		var mi=MeshInstance3D.new();mi.mesh=g[0];mi.material_override=g[1];n.add_child(mi);bg_meshes.append({"vertices":g[2],"triangles":g[3]})
	var cam=Camera3D.new();cam.fov=51.;cam.far=10000.;cam.near=1.;n.add_child(cam)
	var eye=Vector3(400,450,1050)
	if stage_id=="6990":
		# This mesh is a low courtyard with no sky dome. Aim down at its real
		# floor rather than inventing a sky or exposing the empty viewport.
		eye=Vector3(400,710,1050);stage_focus=Vector3(-75,-200,-35)
	cam.look_at_from_position(eye,stage_focus,Vector3.UP);cam.current=true;stage_camera=cam
	back=TextureRect.new();back.name="Original"+stage_id+"Geometry";back.mouse_filter=Control.MOUSE_FILTER_IGNORE
	back.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;back.texture=arena_vp.get_texture();back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);add_child(back);back.z_index=0
	return true

func refresh_player_preferences(p:Dictionary):
	display_names=bool(p.get("names",true));display_battle_hint=bool(p.get("battle_hint",true))
	if is_instance_valid(marks):marks.queue_redraw()
func setup(root_path:String,avatar_ids:Dictionary,snap:Dictionary)->void:
	refresh_player_preferences(preload("res://runtime/player_preferences.gd").current())
	clip_contents=true;mouse_filter=Control.MOUSE_FILTER_STOP
	if not mouse_exited.is_connected(_clear_hover):mouse_exited.connect(_clear_hover)
	if graph_ready:
		update_state(snap);return
	graph_ready=true
	source_state=snap.duplicate(true)
	_physical_slots={};_seat_feet=FEET.duplicate()
	var enemies=snap.get("units",[]).filter(func(u):return u.side=="enemy")
	_seat_heights=HEIGHT.duplicate()
	if enemies.size()==3:
		_seat_feet.merge(TRIO_FEET,true)
		for id in TRIO_FEET:_seat_heights[id]=.18
	var extra_seats=Formation.placements(enemies.size())
	for id in extra_seats:
		var p=extra_seats[id]
		_seat_feet[id]=p.foot;_seat_heights[id]=p.height
	if not _make_geo(root_path):tex_flags.fallback=true
	shadows=Overlay.new();shadows.owner_arena=self;shadows.front=false;shadows.z_index=1;add_child(shadows)
	_appearance_root=root_path;_avatar_fallbacks=avatar_ids.duplicate()
	pet_support_routes.clear();pet_support_routes_read=false;pet_support_monsters.clear();pet_support_monsters_read=false
	for u in snap.get("units",[]):_bind_avatar(u)
	sk_fx=Fx.new();sk_fx.name="OriginalSkillFX";add_child(sk_fx);sk_fx.z_index=10
	var fx_cache:=OS.get_environment("KX_FX_CACHE")
	if fx_cache.is_empty():fx_cache=str(get_meta("prepared_fx_cache",""))
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--fx-cache="):fx_cache=a.trim_prefix("--fx-cache=")
	tex_flags.fx=sk_fx.setup(root_path,fx_cache)
	var source_skills={JianqiMotion.ID:true,"6101360":true,"100003":true}
	source_skills.merge(PartyCast.OUTCOME)
	source_skills.merge({"6101362":true,"6101363":true,"6101364":true,"6100178":true,"6200178":true})
	source_skills.merge(BatchPetPresentation.NAMES)
	source_skills.merge(AdvancedPetPresentation.NAMES)
	source_skills.merge(SecondarySchool.STAR_SKILLS)
	source_skills.merge({"400001":true,"600003":true,"300027":true,"300028":true,"200640":true,"300042":true,"200083":true,"300067":true,"300005":true,"400020":true,"300012":true})
	source_skills.merge({"300043":true,"500006":true,"400032":true})
	source_skills.merge(SecondarySchool.CAP_STATUS)
	source_skills.merge(SecondarySchool.ATTR_SIGN)
	source_skills.merge(SecondarySchool.CONTROL)
	source_skills.merge(SecondarySchool.SLEEP_STATUS)
	source_skills.merge(SecondarySchool.CONDITIONAL)
	source_skills.merge(TrapCues.NAMES)
	source_skills.merge(ImmortalDirect.NAMES)
	source_skills.merge(ImmortalCompound.NAMES)
	source_skills.merge(ImmortalAllyCompound.NAMES)
	source_skills.merge(GuardFormation.NAMES)
	source_skills.merge(ImmortalArray.NAMES)
	source_skills.merge(ImmortalSever.NAMES)
	source_skills.merge(TigerRainbow.NAMES)
	source_skills.merge(Demon.NAMES)
	NativePetPresentation.install(sk_fx,root_path,source_skills)
	source_cues.setup(root_path)
	graded_status=SecondarySchool.graded_status_refs(root_path)
	hot_event_ref=graded_status.get("200024:1",{}).get("event",{})
	dew_event_ref=graded_status.get("200083:1",{}).get("event",{})
	injury_event_ref=SecondarySchool.periodic_tick_ref(root_path,"400001")
	native_flight_refs=SecondarySchool.direct_flight_refs(root_path)
	native_array_refs=SecondarySchool.direct_array_refs(root_path)
	immortal_array_status=SecondarySchool._match_status_rows(root_path,ImmortalArray.source_status_specs())
	immortal_sever_no_status=ImmortalSever.actual_absent_status(root_path)
	trap_recipes=TrapCues.recipes(root_path)
	control_refs.clear();null_status_verified.clear();control_attempted.clear();control_pending.clear()
	for k in SecondarySchool.CONTROL.keys()+SecondarySchool.SLEEP_STATUS.keys()+SecondarySchool.PERIODIC.keys()+SecondarySchool.DOT_STATUS.keys()+SecondarySchool.CAP_STATUS.keys():
		if SecondarySchool.GRADED_STATUS.has(k):continue
		var ref=SecondarySchool.control_status_ref(root_path,k)
		if not ref.is_empty():control_refs[k]=ref
		elif SecondarySchool.verified_null_status(root_path,k):null_status_verified[k]=true
	for k in SecondarySchool.GRADED_STATUS:
		var ref=graded_status.get(k+":1",{}).get("state",{})
		if not ref.is_empty():control_refs[k]=ref
		elif graded_status.get(k+":1",{}).get("null_state",false):null_status_verified[k]=true
	if not root_path.is_empty() and not tex_flags.get("fallback",false):
		scenery.music_ref=Scenery.music(root_path,str(scenery.get("id","")),bool(scenery.get("paired",false)))
		if not scenery.music_ref.is_empty():_music_ok=sk_fx.audio.music(scenery.music_ref)
	marks=Overlay.new();marks.owner_arena=self;marks.z_index=12;add_child(marks)
	resized.connect(_layout);_layout();update_state(snap)
	entry_pending=bool(get_meta("source_entry",false)) and is_instance_valid(stage_camera)
	if entry_pending:_begin_entry.call_deferred()

func _bind_avatar(u:Dictionary)->void:
	var root_path:=_appearance_root
	var uid:String=u.id;var av=Avatar.new();av.name="Avatar_"+uid
	add_child(av);actors[uid]=av;flags[uid]={};clips[uid]=int(clips.get(uid,-1))+1;_seat_generation[uid]=int(_seat_generation.get(uid,0))+1
	var source_id:=str(u.get("source_appearance",_avatar_fallbacks.get(uid,"")))
	if uid in ["pet1","pet2"] and not source_id.begins_with("monster_"):source_id=""
	actor_sources[uid]=source_id
	var face_only:bool=preload("res://quests/hunt3557/registry.gd").is_portrait(source_id,str(u.get("source_type",""))) and u.side=="enemy" and get_meta("hunt_portrait",null) is Texture2D
	var starter_tag=str(u.get("starter_portrait_look",""))
	var native_starter=starter_tag!="" and str(preload("res://game/role_creation.gd").NATIVE.get(u.get("source_type",""),""))==starter_tag and u.side=="ally" and source_id=="monster_"+starter_tag
	var real:bool=not face_only and not root_path.is_empty() and not source_id.is_empty() and av.configure(root_path,source_id,"idle",str(u.get("right_hand","demo")))
	if real and native_starter:
		for need in ["walk","run","attack","hit","ko"]:
			if not av.set_action(need):real=false;break
		if real:av.set_action("idle")
	loaded[uid]=real
	if real:
		av.set_facing(-1 if u.side=="ally" else 1)
	elif native_starter:
		av.hide();var tex=preload("res://game/role_creation.gd").png_face(root_path,starter_tag)
		if tex!=null:starter_faces[uid]=tex
		else:missing_units+=1
	elif source_id=="yuanying_face_92" and uid=="hero1" and u.get("source_type")=="yuan":
		av.hide();var tex=preload("res://game/yuan_ying.gd").texture(root_path,"data/playerface/92.dds")
		if tex!=null:starter_faces[uid]=tex
		else:missing_units+=1
	elif face_only:
		av.hide();hunt_faces[uid]=get_meta("hunt_portrait");hunt_face_count+=1
	else:
		av.hide();missing_units+=1

static func _pet_identity(u:Dictionary)->Array:
	return [u.get("source_pet_id",""),u.get("source_type",""),u.get("source_appearance",""),u.get("starter_portrait_look","")]

func _rebind_pet(old:Dictionary,u:Dictionary,reported:Dictionary)->void:
	var id:String=u.id
	# The simulator is authoritative. An event without a changed actual occupant never fabricates a swap.
	var reason=""
	if reported.get("previous_id","")!="" and reported.get("previous_id")==old.get("source_pet_id") and reported.get("new_id")==u.get("source_pet_id") and reported.get("previous_appearance")==old.get("source_appearance") and reported.get("new_appearance")==u.get("source_appearance"):
		reason=str(reported.get("reason",""))
	if not loaded.get(id,false) and not starter_faces.has(id) and not hunt_faces.has(id):missing_units=maxi(0,missing_units-1)
	starter_faces.erase(id)
	if hunt_faces.erase(id):hunt_face_count=maxi(0,hunt_face_count-1)
	tips=tips.filter(func(t):return t.id!=id)
	if is_instance_valid(sk_fx):sk_fx.retire_seat(id,_chest(id),_foot(id))
	var retired=actors[id];actors.erase(id);retired.hide();retired.free()
	_bind_avatar(u)
	var av=actors[id];av.position=_foot(id);av.z_index=roundi(_seat_feet[_physical_slots.get(id,id)].y*7)
	if loaded[id]:av.set_height_px(_height(id))
	if selected==id:selected=""
	if hover_target==id:_clear_hover()
	var phrase="倒下，替补出战" if reason=="defeat" else ("收回，召唤" if reason=="manual" else "换为")
	var availability="" if loaded[id] else (" · 原头像，缺角色动画" if starter_faces.has(id) else " · 缺本机外观")
	toast="%s%s：%s%s"%[str(old.get("name","原幻兽")),phrase,str(u.get("name","新幻兽")),availability]
	title_time=2.1;swaps_seen+=1
	last_swap={"slot":id,"from":str(old.get("source_pet_id","")),"to":str(u.get("source_pet_id","")),"model":actor_sources[id],"reason":reason,"name":u.get("name",""),"original_motion":loaded[id]}

func _begin_entry():
	if not entry_pending:return
	entry_pending=false
	var seats={}
	for u in source_state.get("units",[]):
		if actors.has(u.id):seats[u.id]={"foot":_foot(u.id),"height":_height(u.id)}
	if not entry_motion.prepare(_appearance_root,stage_camera,stage_focus,size,seats):return
	entry_started=Time.get_ticks_msec()
	arena_vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	apply_entry(entry_motion.pose(entry_motion.start_ms))
func apply_entry(p:Dictionary)->void:
	stage_camera.transform=p.transform
	entry_seats=p.seats
	_place_actors()
	_repaint()
func finish_entry()->void:
	entry_pending=false
	if entry_seats.is_empty():return
	entry_motion.active=false
	entry_seats.clear()
	if is_instance_valid(stage_camera):stage_camera.transform=entry_motion.endpoint
	if is_instance_valid(arena_vp):arena_vp.render_target_update_mode=SubViewport.UPDATE_ONCE
	_place_actors()
	_repaint()
func _input(ev:InputEvent):
	# No modal interlude: the first real command may skip and execute on the same event.
	if (entry_pending or entry_motion.active) and ((ev is InputEventMouseButton or ev is InputEventKey or ev is InputEventScreenTouch or ev is InputEventJoypadButton) and ev.pressed):
		finish_entry()
func _place_actors():
	for uid in actors:
		var av=actors[uid];av.position=_foot(uid);av.z_index=roundi(Vector2(_seat_feet.get(_physical_slots.get(uid,uid),Vector2(.5,.5))).y*7)
		if loaded[uid]:av.set_height_px(_height(uid))
func _layout():
	if not graph_ready:return
	if not entry_seats.is_empty():finish_entry()
	if is_instance_valid(arena_vp):
		arena_vp.size=Vector2i(maxi(160,int(size.x)),maxi(120,int(size.y)));arena_vp.render_target_update_mode=SubViewport.UPDATE_ONCE
	_place_actors()
	if is_instance_valid(sk_fx):
		sk_fx.view_factor=clampf(size.y/620.,.45,1.6)
		_sync_control_layers()
	_repaint()
func _repaint():
	if is_instance_valid(shadows):shadows.queue_redraw()
	if is_instance_valid(marks):marks.queue_redraw()
	queue_redraw()
func _foot(id:String)->Vector2:
	if id.begins_with("cell:"):
		var tile=TrapGrid.coords(id)
		if TrapGrid.valid(tile):return size*TrapGrid.normalized(tile)
	if entry_seats.has(id):return entry_seats[id].foot
	return size*Vector2(_seat_feet.get(_physical_slots.get(id,id),Vector2(.5,.5)))
func _height(id:String)->float:
	if entry_seats.has(id):return entry_seats[id].height
	var fraction=float(_seat_heights.get(id,.18))
	return maxf(30.,minf(size.y*fraction,size.x*.19))
func _chest(id:String)->Vector2:return _foot(id)-Vector2(0,_height(id)*.53)
func _clear_hover()->void:
	if hover_target=="" and mouse_default_cursor_shape==Control.CURSOR_ARROW:return
	hover_target="";mouse_default_cursor_shape=Control.CURSOR_ARROW;_repaint()
func show_legal_targets(ids:Array)->void:
	if not ids.is_empty():finish_entry()
	legal=ids.duplicate();_clear_hover();_repaint()
func highlight_target(id:String)->void:selected=id;_repaint()
func _target_mode()->String:
	var hud:=get_node_or_null("BattleHUD")
	return str(hud.get("modes")) if hud!=null else ""
func _target_at(point:Vector2)->String:
	var aiming:=not legal.is_empty() and _target_mode() in ["aim","catch"]
	if aiming and legal[0].begins_with("cell:") and size.x>0 and size.y>0:
		var tile=TrapGrid.cell_at(point/size)
		return TrapGrid.key(tile) if TrapGrid.valid(tile) and TrapGrid.key(tile) in legal else ""
	var hud:=get_node_or_null("BattleHUD")
	var reviving:=hud!=null and _target_mode()=="aim" and str(hud.get("chosen")) in ["200032","6197191"]
	var best:="";var near:=INF
	for u in source_state.get("units",[]):
		var id:=str(u.id)
		if reviving:
			if u.get("side")!="ally" or u.hp>0 or not id in legal:continue
		elif u.hp<=0 or (aiming and not id in legal):continue
		var h:=_height(id);var dist:=point.distance_to(_chest(id))
		# The lit ring is an actual click target, including its perimeter.
		var foot_delta:=(point-_foot(id))/Vector2(h*.38+4.,h*.12+4.)
		var in_ring:=aiming and foot_delta.length_squared()<=1.
		if (dist<minf(h*.60,55.) or in_ring) and dist<near:near=dist;best=id
	return best
func _gui_input(ev:InputEvent):
	# The first press must really land on the arena, never through the HUD or a modal.
	var drag=get_node_or_null("CaptureTug")
	var tap=get_node_or_null("DirectAttackClick")
	if drag!=null and drag.arena_event(ev):
		if tap!=null:tap.capture_start(ev,drag)
		accept_event();return
	if tap!=null and tap.arena_event(ev):accept_event();return
	if ev is InputEventMouseMotion and not legal.is_empty() and _target_mode() in ["aim","catch"]:
		var under:=_target_at(ev.position)
		if under!=hover_target:
			hover_target=under;mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND if under!="" else Control.CURSOR_ARROW;_repaint()
	elif ev is InputEventMouseButton and ev.button_index==MOUSE_BUTTON_LEFT and ev.pressed:
		var best:=_target_at(ev.position)
		if not best.is_empty():target_picked.emit(best);accept_event()
func update_state(snap:Dictionary)->void:
	var last_result=str(source_state.get("result",""));var last_battle=str(source_state.get("battle_id",""))
	var previous={};var prior_bodies={}
	for old in source_state.get("units",[]):
		if str(old.get("id",""))!="":prior_bodies[old.id]=old
		if old.get("id","") in ["hero1","pet1","pet2"] and old.get("side","")=="ally":previous[old.id]=old
	var next={}
	for unit in snap.get("units",[]):
		if str(unit.get("id","")) in ["hero1","pet1"] and unit.get("physical_slot",unit.id) in ["hero1","pet1"] and unit.get("physical_slot",unit.id)!=unit.id:next[unit.id]=unit.physical_slot
	if next.size()==1:next={} # refuse half/same-seat displacement
	if next!=_physical_slots:
		finish_entry()
		if is_instance_valid(sk_fx):
			for id in ["hero1","pet1"]:
				if actors.has(id):sk_fx.retire_seat(id,_chest(id),_foot(id))
		_physical_slots=next;_place_actors()
	source_state=snap.duplicate(true)
	if last_result=="" and snap.get("result","")=="win" and is_instance_valid(sk_fx):sk_fx.audio.play("sound/bor_eas_win.wav",-15)
	for u in snap.get("units",[]):
		if not actors.has(u.id):continue
		if u.id=="hero1" and previous.has(u.id) and u.get("battle_weapon_item","")!=previous[u.id].get("battle_weapon_item","") and _pet_identity(previous[u.id])==_pet_identity(u) and u.get("right_hand","")!=previous[u.id].get("right_hand",""):
			# Same actual actor/node and physical seat, not a pet rebind. Never attach an unrelated sword for missing art.
			var av=actors[u.id];var real=av.configure(_appearance_root,str(u.get("source_appearance","")),"idle",str(u.get("right_hand","")))
			if not real and loaded.get(u.id,false):missing_units+=1
			if real and not loaded.get(u.id,false):missing_units=maxi(0,missing_units-1)
			loaded[u.id]=real;av.visible=real
			if real:av.set_facing(-1);av.set_height_px(_height(u.id))
		if u.get("side","")=="ally" and previous.has(u.id) and _pet_identity(previous[u.id])!=_pet_identity(u):
			_rebind_pet(previous[u.id],u,_swap_events.get(u.id,{}))
		_swap_events.erase(u.id)
		if int(u.hp)<=0 and not flags[u.id].has("ko"):
			flags[u.id].ko=true
			var id:String=u.id
			# Allow a last impact before the fall. Subsequent redraws do not restart the clip.
			var delay=maxf(.24,float(_present_damage_deadlines.get(id,0.))+.06) if _present_managed and present_gate.active else .24
			var before=prior_bodies.get(id,{})
			var real_defeat=_defeat_audio_marks.get(id,"")==last_battle and last_battle!="" and last_battle==str(snap.get("battle_id","")) and not before.is_empty() and int(before.get("hp",0))>0 and int(u.hp)==0 and _pet_identity(before)==_pet_identity(u) and before.get("assist_uid","")==u.get("assist_uid","")
			_after(delay,func():
				if _action(id,"ko",false) and real_defeat:source_cues.play_native_action(self,id,330),[id])
		elif int(u.hp)>0 and flags[u.id].has("ko"):
			# Same original actor, a new life. Retire old scheduled KO/hit/restore
			# callbacks without cancelling the newly queued true revive route.
			var id:String=u.id;flags[id].erase("ko");_seat_generation[id]=int(_seat_generation.get(id,0))+1
			clips[id]=int(clips.get(id,0))+1;tips=tips.filter(func(q):return q.id!=id)
			if loaded.get(id,false):actors[id].show();_action(id,"idle",false)
	_defeat_audio_marks.clear()
	_sync_control_layers()
	_repaint()

func _exact_status_ref(id:String,rank_:int,periodic:bool=false)->Dictionary:
	if SecondarySchool.GRADED_STATUS.has(id):
		if rank_==1:
			return (hot_event_ref if id=="200024" else dew_event_ref if id=="200083" else injury_event_ref if id=="400001" else {}) if periodic else control_refs.get(id,{})
		return graded_status.get(id+":"+str(rank_),{}).get("event" if periodic else "state",{})
	return control_refs.get(id,{}) if rank_==1 and not periodic else {}

func _control_key(unit:String,id:String,rank_:int=1)->String:
	# Different legitimate statuses can use the exact same source group
	# (blood poison and tiger injury). One identical layer per seat avoids
	# decorative duplication; either real remaining state keeps it alive.
	return unit+":"+str(_exact_status_ref(id,rank_).get("name",id))+":"+str(_seat_generation.get(unit,0))
func _sync_control_layers()->void:
	if not is_instance_valid(sk_fx):return
	var wanted={}
	for u in source_state.get("units",[]):
		var uid=str(u.get("id",""))
		if not actors.has(uid):continue
		var native=preload("res://game/native_divine_art.gd")
		if native.label(u)!="" and loaded.get(uid,false) and actor_sources.get(uid)==u.source_appearance and not starter_faces.has(uid) and not hunt_faces.has(uid):
			var meta:Dictionary=sk_fx.groups.get(native.STATUS,{})
			if meta.get("status")=="ready" and not meta.get("extra",{}).get("inferMaterialLayers"):
				var key=uid+":"+native.STATUS+":"+str(_seat_generation.get(uid,0))
				_trap_layer(key,native.ID,{"name":native.STATUS,"field":"SkillStatus.strStatusEffect","anchor":"target"},_chest(uid),wanted)
		var fortitude_ref=FortitudePresentation.status_ref(self,u)
		if not fortitude_ref.is_empty():
			var key=uid+":"+str(fortitude_ref.name)+":"+str(_seat_generation.get(uid,0))
			_trap_layer(key,"6101363",fortitude_ref,_chest(uid),wanted)
		for batch_id in ["6101359","6101358","6101355","6101367","6101360","6101373"]:
			var batch_ref=BatchPetPresentation.status_ref(self,u,batch_id)
			if batch_ref.is_empty():continue
			var key=BatchPetPresentation.state_key(self,uid,str(batch_ref.name))
			_trap_layer(key,batch_id,batch_ref,_chest(uid),wanted)
		for support_id in ["6101352","6101369","6101372","6101382"]:
			var support_ref=SupportPetPresentation.status_ref(self,u,support_id)
			if support_ref.is_empty():continue
			var key=BatchPetPresentation.state_key(self,uid,str(support_ref.name))
			_trap_layer(key,support_id,support_ref,_chest(uid),wanted)
		for id in SecondarySchool.lasting_states(u):
			var rank_=SecondarySchool.state_rank(u,id)
			var ref=_exact_status_ref(id,rank_)
			if ref.is_empty():continue
			var key=_control_key(uid,id,rank_)
			wanted[key]=true
			if control_pending.has(key):continue
			# Missing art is reported once per contiguous true life/status.
			if control_attempted.has(key) and not bool(control_attempted[key]):continue
			control_attempted[key]=sk_fx.status_layer(id,key,ref,_foot(uid) if ref.anchor=="ground" else _chest(uid))
	_sync_trap_layers(wanted)
	for key in control_attempted.keys():
		if not wanted.has(key):control_attempted.erase(key)
	sk_fx.prune_status(wanted)
func _trap_point(cell:String)->Vector2:return size*TrapCues.cell_uv(cell)
func _trap_layer(key:String,id:String,ref:Dictionary,pos:Vector2,wanted:Dictionary)->void:
	if ref.is_empty():return
	wanted[key]=true
	if control_pending.has(key) or (control_attempted.has(key) and not bool(control_attempted[key])):return
	control_attempted[key]=sk_fx.status_layer(id,key,ref,pos)

func _sync_trap_layers(wanted:Dictionary)->void:
	var records=source_state.get("traps",{}).duplicate(true)
	records.merge(_trap_retiring,true)
	for cell in records:
		var r=records[cell]
		if not r is Dictionary or r.get("cell")!=cell or not TrapCues.record(r,trap_recipes):continue
		var ref=TrapCues.group_ref(str(r.trap_groups[1]),"TrapEffect.column2.local_ground","ground")
		_trap_layer(TrapCues.grid_key(r),str(r.skill),ref,_trap_point(cell),wanted)
	for u in source_state.get("units",[]):
		var uid=str(u.get("id",""))
		if not actors.has(uid) or int(u.get("hp",0))<=0:continue
		for k in ["trap_frozen","trap_burning"]:
			var r=u.get(k,{})
			if not r is Dictionary or int(r.get("turns",0))<=0 or not TrapCues.record(r,trap_recipes):continue
			var ref=TrapCues.group_ref(str(r.status_group),"TrapSkillStatus.strStatusEffect","target" if k=="trap_frozen" else "ground")
			_trap_layer(TrapCues.state_key(r,uid,int(_seat_generation.get(uid,0))),str(r.skill),ref,_chest(uid) if k=="trap_frozen" else _foot(uid),wanted)

func _trap_delay_status(r:Dictionary,uid:String,delay:float)->void:
	var key=TrapCues.state_key(r,uid,int(_seat_generation.get(uid,0)))
	control_serial+=1;var serial=control_serial;control_pending[key]=serial
	_after(delay,func():
		if control_pending.get(key)!=serial:return
		control_pending.erase(key);_sync_control_layers(),[uid])

func _trap_missing_note(e:Dictionary)->String:
	var groups=e.trap_groups.duplicate()
	groups.append(e.status_group)
	groups.append(e.tick_group)
	var absent={}
	for name_ in groups:
		if name_!="NULL" and sk_fx._material_texture(str(name_))==null:absent[name_]=true
	return " · 缺%d组原陷阱/状态媒体"%absent.size() if not absent.is_empty() else " · 原列本机阶段映射"

func _stage_control_result(id:String,uid:String,delay:float,rank_:int=1)->void:
	if _exact_status_ref(id,rank_).is_empty():return
	var key=_control_key(uid,id,rank_)
	control_serial+=1;var serial=control_serial;control_pending[key]=serial
	# Do not show status art before the actual native first impact.
	_after(delay,func():
		if control_pending.get(key)!=serial:return
		control_pending.erase(key);_sync_control_layers(),[uid])

func _after(t:float,fn:Callable,seats:Array=[],renewed_seat:String="")->void:
	var stamp={}
	# A true revival result is scheduled before the next authoritative snapshot,
	# which alone makes the occupant alive and advances that seat generation.
	for id in seats:stamp[id]=int(_seat_generation.get(id,0))+(1 if id==renewed_seat else 0)
	var guarded=func():
		for id in stamp:
			if stamp[id]!=_seat_generation.get(id,0):return
		fn.call()
	if _present_build:present_gate.add(t,guarded)
	elif _present_managed and present_gate.active:present_gate.add_during(t,guarded)
	else:
		var tw=create_tween();tw.tween_interval(t);tw.tween_callback(guarded)
func _action(id:String,act:String,restore:bool=true)->bool:
	if not actors.has(id) or not loaded[id]:return false
	if flags[id].has("ko") and act not in ["ko","hit"]:return false
	var av=actors[id]
	# Generic skill animation is not source evidence for a native starter.
	# Explicit original skill codes continue to go through _source_cast.
	if act=="cast" and av.is_native_starter_bound():return false
	clips[id]+=1
	var moved=av.set_action(act)
	if not moved and act=="cast":moved=av.set_action("attack")
	if moved:
		av.reset_action()
		if _present_build and act in ["attack","cast","defend"]:
			_present_media=true
			_present_motion_span=maxf(_present_motion_span,clampf(float(av.info().get("frames",1))/float(Avatar.FPS),.05,12.))
	if restore:
		var version:int=clips[id]
		_after(.53 if act=="hit" else .80,func():
			if clips.get(id,0)==version and not flags[id].has("ko"):av.set_action("idle"),[id])
	return moved
func _source_cast(uid:String,code:int,allow_pending_ko:bool=false)->bool:
	if code<=0 or not loaded.get(uid,false) or not actors.has(uid) or (flags[uid].has("ko") and not allow_pending_ko):return false
	var av=actors[uid]
	if not av.play_source_action(code):return false
	clips[uid]+=1;var version:int=clips[uid];av.reset_action()
	# Complete the selected source clip at our avatar playback rate before restoring.
	var t:float=clampf(float(av.info().get("frames",1))/float(Avatar.FPS),.05,12.)
	if _present_build:_present_media=true;_present_motion_span=maxf(_present_motion_span,t)
	_after(t,func():
		if clips.get(uid,0)==version and not flags[uid].has("ko"):av.set_action("idle"),[uid])
	return true

func _secondary_motion(id:String,motions:Array,serial:int)->Array:
	var absent:Array=[]
	for step in motions:
		var code:=int(step.code)
		if not loaded.get(id,false) or not actors[id].has_source_action(code):
			if not code in absent:absent.append(code)
			continue
		if _present_build:
			_present_media=true
			_present_motion_span=maxf(_present_motion_span,float(step.at)+actors[id].source_duration(code))
		if float(step.at)<=0.:
			_source_cast(id,code)
		else:
			_after(float(step.at),func():
				if flags.get(id,{}).get("last_order",-1)==serial:_source_cast(id,code),[id])
	return absent

func _pop(id:String,text:String,c:Color,offset:float=0.):
	tips.append({"id":id,"text":text,"color":c,"age":0.,"offset":offset});_repaint()
func presentation_blocked()->bool:return _present_managed and present_gate.blocked()
func presentation_remaining()->float:return present_gate.remaining() if _present_managed else 0.

func invalidate_presentation()->void:
	_defeat_audio_marks.clear();present_gate.invalidate()
	_present_build=false
	_present_managed=false
	_present_damage_deadlines.clear()
	_trap_retiring.clear();trap_path_feedback.clear()
	tips.clear()
	control_pending.clear()
	if is_instance_valid(sk_fx):sk_fx.retire_turn_fx()

func present_turn(events:Array,settings:Dictionary={})->Dictionary:
	if not graph_ready or not is_instance_valid(sk_fx) or presentation_blocked():return {"ok":false,"reason":"presentation_busy","remaining":presentation_remaining()}
	# Discard only completed/explicitly truncated action effects. Living states
	# come from the previous authoritative snapshot and are retained.
	invalidate_presentation()
	_present_managed=true
	for id in actors:
		if not loaded.get(id,false) or flags[id].has("ko"):continue
		var act=str(actors[id].action)
		if act.begins_with("source:") or act in ["attack","hit","cast","defend"]:
			clips[id]+=1;actors[id].set_action("idle")
	present_gate.begin()
	_present_build=true;_present_media=false;_present_motion_span=0.
	var before_fx=sk_fx.issued_fx;var before_sound=sk_fx.issued_sounds
	play_events(events)
	_present_build=false
	var fx_span=sk_fx.presentation_timings()
	var cfg=settings if not settings.is_empty() else PresentPolicy.settings()
	var proof=bool(fx_span.has_media) or _present_media or sk_fx.issued_fx>before_fx or sk_fx.issued_sounds>before_sound
	last_presentation=present_gate.seal(cfg,maxf(_present_motion_span,float(fx_span.span)),proof)
	last_presentation.ok=true
	last_presentation.config_note=str(cfg.get("note",""))
	sk_fx.scale_pending_presentation(float(last_presentation.scale))
	return last_presentation.duplicate(true)

func play_events(events:Array)->void:
	_defeat_audio_marks.clear()
	for e in events:
		if e.get("kind")=="defeat" and str(e.get("target",""))!="":_defeat_audio_marks[str(e.target)]=str(source_state.get("battle_id",""))
	if not events.is_empty():finish_entry()
	var elapsed:=.15
	var cnts={};var spring_labels={}
	var counter_results={}
	var trap_triggers={};var trap_steps={};var trap_cast_delay={};var trap_cancelled={};var trap_burns={};var initiative_wait={};var initiative_results={}
	var effect_time:Dictionary={};var core_results:Dictionary={};var damage_delays:Dictionary={};var status_delays:Dictionary={};var control_cues:Dictionary={}
	for event_i in events.size():
		var e:Dictionary=events[event_i]
		var a:String=str(e.get("actor",""));var dst:String=str(e.get("target",""));var s:String=str(e.get("skill",""));var k:String=str(e.get("kind",""));var amount:int=int(e.get("amount",0))
		if SupportPetPresentation.owns_event(events,event_i):
			if k=="cast":SupportPetPresentation.present(self,events,event_i)
			continue
		if AdvancedPetPresentation.owns_event(events,event_i):
			if k=="cast":AdvancedPetPresentation.present(self,events,event_i)
			elif k=="damage" and e.get("phase")=="batch_dot_tick" and AdvancedPetPresentation.tick_ok(source_state,actor_sources,e) and amount>0 and actors.has(dst):
				_pop(dst,str(AdvancedPetPresentation.NAMES.get(s,"神技"))+" −%d"%amount,Color("#ffde59"))
			elif k=="damage" and e.get("art_scope")!="owned_divine_batch" and amount>0 and actors.has(dst):_pop(dst,"−%d"%amount,Color("#ffde59"))
			continue
		if BatchPetPresentation.NAMES.has(s) or (e.get("art_scope")=="owned_divine_batch" and BatchPetPresentation.NAMES.has(e.get("incoming_skill",""))):
			if k=="cast":BatchPetPresentation.present(self,events,event_i)
			# Real diverted HP loss without a matching source receipt remains
			# numeric UI only. Never consume it as an additional native hit.
			elif k=="damage" and e.get("art_scope")!="owned_divine_batch" and amount>0 and actors.has(dst):_pop(dst,"−%d"%amount,Color("#ffde59"))
			continue
		if k=="god_power_gain":
			if actors.has(dst):
				var gp_note=ImmortalSever.gain_label(source_state,actor_sources,events,event_i)
				if gp_note.is_empty():gp_note=ImmortalArray.gain_label(source_state,actor_sources,events,event_i)
				if gp_note.is_empty():gp_note=Demon.gain_label(source_state,actor_sources,events,event_i)
				if gp_note.is_empty():gp_note=TigerRainbow.gain_label(source_state,actor_sources,events,event_i)
				if gp_note.is_empty():gp_note=ImmortalAllyCompound.gain_label(source_state,actor_sources,events,event_i)
				if not gp_note.is_empty():
					var same_gp:String=dst
					_after(maxf(.15,elapsed+.12),func():_pop(same_gp,gp_note,Color("#badbff")),[same_gp])
			continue
		if s==ImmortalSpring.ID:
			if k=="cast":
				toast="春风回阳术";title_time=1.15
				var plan=ImmortalSpring.plan(source_state,actor_sources,events,event_i)
				if plan.is_empty() or not actors.has(a):
					toast+=" · 本次来源/受体/神力收据未通过";continue
				var grade=int(e.rank);var exact=sk_fx.describe(s,grade)
				spring_labels.merge(plan.labels,true)
				var play_ok=ImmortalSpring.native_route(exact) and preload("res://game/martial_ranks.gd").exact_route(e.source_route,exact)
				var delay=1.8 if play_ok else 0.
				for index in plan.labels:effect_time[index]=delay
				if play_ok:
					flags[a].last_order=int(flags[a].get("last_order",0))+1
					var absent=_secondary_motion(a,plan.motions,int(flags[a].last_order))
					var contacts=[]
					for index in plan.labels:
						var uid=str(events[index].target);contacts.append({"id":uid,"pos":_chest(uid)})
					sk_fx.play_skill(s,_chest(a),_chest(dst),grade,[{"contacts":contacts}])
					for index in plan.labels:control_cues[index]=320
					toast+=" · %d阶 · 神力−500 · 原表无光效组"%grade
					for miss in absent:toast+=" · 缺本人动作%d"%miss
					if not sk_fx.missing_audio_refs(s,grade).is_empty():toast+=" · 缺原音"
				else:toast+=" · 缺本阶原缓存，仅显示实际变化"
				elapsed=delay
			elif k=="buff" and spring_labels.has(event_i) and actors.has(dst):
				var who=dst;var caption=str(spring_labels[event_i]);var motion=int(control_cues.get(event_i,0))
				_after(float(effect_time[event_i]),func():
					if motion==320:_source_cast(who,motion)
					_pop(who,caption,JADE),[a,who])
			continue
		if Demon.NAMES.has(s):
			if k=="cast":
				toast=Demon.NAME;title_time=1.15
				var dp=Demon.plan(source_state,actor_sources,events,event_i)
				if dp.is_empty() or not actors.has(a) or a!=dst:
					toast+=" · 本人神力/版本及真实状态未核，不播放";continue
				var grade=NativePetPresentation.rank(e);var route=sk_fx.describe(s,grade)
				var play_ok=Demon.original(grade,route) and preload("res://game/martial_ranks.gd").exact_route(e.source_route,route)
				toast+=" · %d阶 · 神力−500 · %s"%[grade,{"actual_5670":"5670原状态时长","current_explain":"当前说明时长","historical_guide":"历史口径"}[e.source_mode]]
				if play_ok:
					flags[a].last_order=int(flags[a].get("last_order",0))+1
					var absent=_secondary_motion(a,dp.motions,int(flags[a].last_order))
					for miss in absent:toast+=" · 缺本人动作%d"%miss
					sk_fx.play_skill(s,_chest(a),_chest(a),grade,dp.pulses)
					var media_note=sk_fx.material_notice(s,grade)
					if not media_note.is_empty():toast+=" · "+media_note
					if not sk_fx.missing_audio_refs(s,grade).is_empty():toast+=" · 缺原音"
				else:toast+=" · 缺本阶精确原路线，仅显示实际状态"
				var ref=_exact_status_ref(s,int(dp.state_rank))
				if ref.is_empty() or not sk_fx.groups.get(ref.get("name",""),{}).has("src"):toast+=" · 缺原持续状态组"
				if dp.fresh:_stage_control_result(s,a,.01,int(dp.state_rank))
				var who=a;var caption=str(dp.label)
				_after(.01,func():_pop(who,caption,JADE),[who])
				elapsed=.01
			# The actual self state appears once; no false actor/target
			# replacement, card effect, 901/320 or periodic animation.
			continue
		if TigerRainbow.NAMES.has(s) or TigerRainbow.NAMES.has(str(e.get("incoming_skill",""))):
			if k=="cast" and TigerRainbow.NAMES.has(s):
				toast=TigerRainbow.NAMES[s];title_time=1.15
				var ep=TigerRainbow.plan(source_state,actor_sources,events,event_i,_chest,_foot)
				if ep.is_empty() or not actors.has(a) or not actors.has(dst):
					toast+=" · 本阶神力/实际攻击收据未核，不播放";continue
				var grade=NativePetPresentation.rank(e);var route=sk_fx.describe(s,grade)
				var play_ok=TigerRainbow.original(s,grade,route) and preload("res://game/martial_ranks.gd").exact_route(e.source_route,route)
				toast+=" · %d阶 · 神力−300"%grade
				if play_ok:
					flags[a].last_order=int(flags[a].get("last_order",0))+1
					var absent=_secondary_motion(a,ep.motions,int(flags[a].last_order))
					for miss in absent:toast+=" · 缺本人动作%d"%miss
					sk_fx.play_skill(s,_chest(a),_chest(dst),grade,ep.pulses)
					var media_note=sk_fx.material_notice(s,grade)
					if not media_note.is_empty():toast+=" · "+media_note
					if not sk_fx.missing_audio_refs(s,grade).is_empty():toast+=" · 缺所属原音"
					if s==TigerRainbow.TIGER:
						var raw=graded_status.get(s+":"+str(grade),{})
						toast+=(" · 技能及持续原图声NULL" if raw.get("null_state",false) else " · 技能原图声NULL；状态行未核")+" · 动作附属另核"
					else:toast+=" · 官网直伤口径 · 三原拍按实际不同敌，不重复补伤"
					# The original 320 stubs are bound only to the corresponding
					# true damage result. Never borrow a generic motion.
					for pulse in ep.pulses:
						for contact in pulse.contacts:
							var who=str(contact.id)
							if not actors.has(who):continue
							if not loaded.get(who,false) or not actors[who].has_source_action(320):
								toast+=" · "+who+"缺本人320";continue
							_after(float(pulse.at),func():_source_cast(who,320),[a,who])
				else:toast+=" · 缺本阶精确原路线，仅显示实际结果"
				for j in ep.labels:
					var item=events[j];var who=str(item.target);var caption=str(ep.labels[j])
					if not actors.has(who):continue
					var delay=maxf(.01,float(ep.effect_time[j])) if play_ok else .15
					var is_damage=item.get("kind")=="damage"
					if is_damage:damage_delays[who]=maxf(delay,float(damage_delays.get(who,0.)))
					_after(delay,func():_pop(who,caption,Color("#ffde59") if is_damage else Color("#ded0ff")),[a,who])
				elapsed=ep.last_impact if play_ok else .15
			elif s==TigerRainbow.TIGER and k=="damage" and e.get("phase")=="tick" and actors.has(dst) and TigerRainbow.tick_valid(source_state,actor_sources,e):
				var who=dst;var loss=amount
				damage_delays[who]=maxf(.15,float(damage_delays.get(who,0.)))
				# Native periodic media is NULL. Display the genuine HP loss
				# without initiating a new attack, hit animation, or sound.
				_after(.15,func():_pop(who,"星煞内伤 −%d"%loss,Color("#ffde59")),[who])
			# All initial outcomes have already been attached to the exact
			# original pulses above. No generic duplicate popup/animation.
			continue
		if s==ImmortalSever.ID or str(e.get("incoming_skill",""))==ImmortalSever.ID:
			if k=="cast" and s==ImmortalSever.ID:
				toast=ImmortalSever.NAME;title_time=1.15
				var sp=ImmortalSever.plan(source_state,actor_sources,events,event_i)
				if sp.is_empty() or not actors.has(a) or not actors.has(dst):
					toast+=" · 仙阶/神力/当前HP实据未核，不播放";continue
				var grade=NativePetPresentation.rank(e);var route=sk_fx.describe(s,grade)
				var original_ok=immortal_sever_no_status and ImmortalSever.original(grade,route) and preload("res://game/martial_ranks.gd").exact_route(e.source_route,route)
				toast+=" · %d阶 · 神力−500 · 原当前HP削减%d%% / 上限%d"%[grade,int(e.hp_cut_pct),int(e.hp_cut_cap)]
				toast+=" · 本机%s"%("直伤管线" if e.damage_mode=="direct_pipeline" else "当前HP直减")
				if original_ok:
					flags[a].last_order=int(flags[a].get("last_order",0))+1
					for miss in _secondary_motion(a,sp.motions,int(flags[a].last_order)):toast+=" · 缺本人动作%d"%miss
					sk_fx.play_phase(s,"intone",_chest(a),_chest(dst),grade)
					if sp.contact:
						sk_fx.play_phase(s,"hit",_chest(a),_chest(dst),grade,{"contacts":[{"id":dst,"pos":_chest(dst)}]})
						var victim=dst
						if loaded.get(victim,false) and actors[victim].has_source_action(320):
							_after(.01,func():_source_cast(victim,320),[a,victim])
						else:toast+=" · 缺目标自身320"
					toast+=" · 原主图音NULL；无原持续状态"
				else:toast+=" · 本阶原路线/无状态源未核，只有实际结果"
				for j in sp.labels:
					var outcome=events[j];var who=str(outcome.target);var caption=str(sp.labels[j]);var is_loss=outcome.get("kind")=="damage" and int(outcome.amount)>0
					if not actors.has(who):continue
					if is_loss:damage_delays[who]=maxf(.01,float(damage_delays.get(who,0.)))
					_after(.01,func():_pop(who,caption,Color("#ffde59") if is_loss else Color("#ded0ff")),[a,who])
				elapsed=.01
			# Actual HP events already rendered once, no false target attack
			# for evade/rounding zero, no original FX for local guardian split.
			continue
		if ImmortalArray.NAMES.has(s):
			if k=="cast":
				toast=ImmortalArray.NAMES[s];title_time=1.15
				var ip=ImmortalArray.plan(source_state,actor_sources,events,event_i)
				if ip.is_empty() or not actors.has(a) or not actors.has(dst):
					toast+=" · 神力/仙阶/护阵或实际阵位未核，不播放";continue
				var grade=NativePetPresentation.rank(e);var route=sk_fx.describe(s,grade);var key=s+":"+str(grade)
				var slots_=native_array_refs.get(key,[])
				var source_ok=ImmortalArray.original(s,grade,route) and preload("res://game/martial_ranks.gd").exact_route(e.source_route,route) and GuardFormation.match_array_groups(e,slots_) and immortal_array_status.get(key,[])==[s+"%02d"%grade,"noconfirm074","NULL","0"]
				toast+=" · %d阶 · 神力−%d"%[grade,int(e.gp_cost)]
				if e.office_required:toast+=" · 实际护阵%d星"%int(e.office_stars)
				else:toast+=" · 原金仙无护阵星门槛"
				if source_ok:
					flags[a].last_order=int(flags[a].get("last_order",0))+1
					var absent=_secondary_motion(a,ip.motions,int(flags[a].last_order))
					for miss in absent:toast+=" · 缺本人动作%d"%miss
					# Raw attack action=0 and raw hit320 have no associated
					# image/sound or recipient attack. Only true native 902.
					sk_fx.play_phase(s,"intone",_chest(a),_chest(dst),grade)
					toast+=" · 原发动图音NULL"
				else:toast+=" · 本阶原动作/阵槽/状态未核，仅显示实际阵势"
				var known=0
				for name_ in slots_:
					if sk_fx.groups.get(name_,{}).has("src"):known+=1
				toast+=(" · 原阵面候选%d/3，生命周期另核，不播"%known if slots_.size()==3 else " · 原阵面槽未核")
				for j in ip.labels:
					var who=str(events[j].target)
					if actors.has(who):_pop(who,str(ip.labels[j]),JADE)
				elapsed=0.
			continue
		if GuardFormation.NAMES.has(s):
			if k=="cast":
				toast=GuardFormation.NAMES[s];title_time=1.15
				var fp=GuardFormation.plan(source_state,actor_sources,events,event_i)
				if fp.is_empty() or not actors.has(a) or not actors.has(dst):
					toast+=" · 护阵/施法来源或实际阵势收据未核，不播放";continue
				var grade=NativePetPresentation.rank(e);var route=sk_fx.describe(s,grade)
				var slots=native_array_refs.get(s+":"+str(grade),[])
				var play_ok=GuardFormation.original(s,grade,route) and preload("res://game/martial_ranks.gd").exact_route(e.source_route,route) and GuardFormation.match_array_groups(e,slots)
				toast+=" · %d阶 · 实际护阵%d星"%[grade,int(e.office_stars)]
				if play_ok:
					flags[a].last_order=int(flags[a].get("last_order",0))+1
					var absent=_secondary_motion(a,fp.motions,int(flags[a].last_order))
					for miss in absent:toast+=" · 缺本人动作%d"%miss
					sk_fx.play_skill(s,_chest(a),_chest(dst),grade,fp.pulses)
					var media_note=sk_fx.material_notice(s,grade)
					toast+=" · 原发动光效（本机锚位）" if media_note.is_empty() else " · "+media_note
					if not sk_fx.missing_audio_refs(s,grade).is_empty():toast+=" · 缺所属原发动音"
				else:toast+=" · 缺本阶精确原路线，仅显示实际阵势"
				if s=="100706" and e.get("first_turn_remaining",[]) is Array and not e.get("first_turn_remaining",[]).is_empty():toast+=" · 本机首回合剩余先行"
				var known=0
				for name_ in slots:
					if sk_fx.groups.get(name_,{}).has("src"):known+=1
				toast+=(" · 原阵面候选%d/3，生命周期另核，不播"%known if slots.size()==3 else " · 原阵面槽源未核")
				for j in fp.labels:
					var who=str(events[j].target)
					if actors.has(who):_pop(who,str(fp.labels[j]),JADE)
				elapsed=0.
			# Actual formation is a state change, never a series of target 320
			# hits or a made-up persistent array animation.
			continue
		if ImmortalAllyCompound.NAMES.has(s):
			if k=="cast":
				toast=ImmortalAllyCompound.NAMES[s];title_time=1.15
				var ap=ImmortalAllyCompound.plan(source_state,actor_sources,events,event_i,_chest,_foot)
				if ap.is_empty() or not actors.has(a) or not actors.has(dst):
					toast+=" · 原规则模式/神力/真实盟友未核，不播放原演出";continue
				var grade=NativePetPresentation.rank(e);var route=sk_fx.describe(s,grade)
				var play_ok=ImmortalAllyCompound.original(s,route) and preload("res://game/martial_ranks.gd").exact_route(e.source_route,route)
				toast+=" · %d阶 · 神力−%d · %s"%[grade,int(e.gp_cost),"现行5670" if e.source_mode=="actual_5670" else "历史规则口径"]
				var delay=1.8 if play_ok else 0.
				if play_ok:
					flags[a].last_order=int(flags[a].get("last_order",0))+1
					var absent=_secondary_motion(a,ap.motions,int(flags[a].last_order))
					for miss in absent:toast+=" · 缺本人动作%d"%miss
					sk_fx.play_skill(s,_chest(a),_chest(dst),grade,ap.pulses)
					toast+=" · 技能原表无阶段光效组；字标另核"
					if not sk_fx.missing_audio_refs(s,grade).is_empty():toast+=" · 缺原音"
				else:toast+=" · 缺本阶精确原路线，仅显示实际状态"
				var verified=graded_status.get(s+":"+str(grade),{}).get("null_state",false)
				toast+=(" · 原持续状态组空" if verified else " · 本阶原状态行未核")
				for j in ap.labels:
					var who=str(events[j].target)
					if not actors.has(who):continue
					var caption=str(ap.labels[j]);var motion=play_ok and j in ap.fresh
					_after(delay,func():
						if motion:_source_cast(who,320)
						_pop(who,caption,JADE),[a,who])
				elapsed=delay
			# Original NULL persistent media; no fabricated state or periodic
			# effect. Actual source status and values remain in the snapshot.
			continue
		if ImmortalCompound.NAMES.has(s):
			if k=="cast":
				toast=ImmortalCompound.NAMES[s];title_time=1.15
				var cp=ImmortalCompound.plan(source_state,actor_sources,events,event_i,_chest,_foot)
				if cp.is_empty() or not actors.has(a) or not actors.has(dst):
					toast+=" · 神力/受体来源未核，不播放原演出";continue
				var grade=NativePetPresentation.rank(e);var route=sk_fx.describe(s,grade)
				var play_ok=ImmortalCompound.original(s,grade,route) and preload("res://game/martial_ranks.gd").exact_route(e.source_route,route)
				toast+=" · %d阶 · 神力−500"%grade
				var delay=1.8 if play_ok else 0.
				if play_ok:
					flags[a].last_order=int(flags[a].get("last_order",0))+1
					var absent=_secondary_motion(a,cp.motions,int(flags[a].last_order))
					for miss in absent:toast+=" · 缺本人动作%d"%miss
					sk_fx.play_skill(s,_chest(a),_chest(dst),grade,cp.pulses)
					var media_note=sk_fx.material_notice(s,grade)
					if not media_note.is_empty():toast+=" · "+media_note
					if not sk_fx.missing_audio_refs(s,grade).is_empty():toast+=" · 缺原音"
				else:toast+=" · 缺本阶精确原路线，仅显示实际状态"
				var state_ref=_exact_status_ref(s,grade)
				if state_ref.is_empty() or not sk_fx.groups.get(state_ref.get("name",""),{}).has("src"):toast+=" · 缺原持续状态组"
				for j in cp.labels:
					var who=str(events[j].target)
					if not actors.has(who):continue
					var caption=str(cp.labels[j]);var fresh=j in cp.fresh
					if fresh:_stage_control_result(s,who,delay,grade)
					var motion=play_ok and fresh
					_after(delay,func():
						if motion:_source_cast(who,320)
						_pop(who,caption,Color("#ded0ff")),[a,who])
				elapsed=delay
			# One compound state result per actual recipient. No secondary generic
			# damage popup or repeated spell cue for the second attribute.
			continue
		if k=="cast" and s==ImmortalSpring.CURSE and e.has("gp_cost") and not ImmortalSpring.paid(source_state,actor_sources,e):
			toast="血煞咒 · 本次神力或本人来源未核";title_time=1.15;continue
		if k=="cast" and ImmortalDirect.NAMES.has(s):
			var p=ImmortalDirect.plan(source_state,actor_sources,events,event_i,_chest,_foot)
			toast=ImmortalDirect.NAMES[s];title_time=1.15
			if p.is_empty() or not actors.has(a) or not actors.has(dst):
				toast+=" · 神力/实际目标来源未核，不播放原演出";continue
			var grade=NativePetPresentation.rank(e);var route=sk_fx.describe(s,grade)
			toast+=" · %d阶 · 神力−%d · 技能表无绑定图音；动作附属另核"%[grade,int(e.gp_cost)]
			effect_time.merge(p.effect_time,true)
			flags[a].last_order=int(flags[a].get("last_order",0))+1
			if ImmortalDirect.original(s,route) and preload("res://game/martial_ranks.gd").exact_route(e.source_route,route):
				var absent=_secondary_motion(a,p.motions,int(flags[a].last_order))
				for miss in absent:toast+=" · 缺本人动作%d"%miss
				sk_fx.play_skill(s,_chest(a),_chest(dst),grade,p.pulses)
				# No original graphics or audio are bound. If the original
				# victim body has action 320, schedule its known raw hit beats;
				# this is presentation only, never additional HP deductions.
				if not p.effect_time.is_empty():
					if not loaded.get(dst,false) or not actors[dst].has_source_action(320):toast+=" · 缺目标动作320"
					else:
						var target=dst
						for pulse in p.pulses:
							if not pulse.contacts.is_empty():_after(float(pulse.at),func():_source_cast(target,320),[a,target])
				if s=="500055":toast+=" · 原三拍，单次实际结算"
			else:toast+=" · 缺本阶精确原路线，仅实际损血"
			elapsed=p.first_impact;continue
		if k=="damage" and ImmortalDirect.NAMES.has(s) and not effect_time.has(event_i):continue
		if k=="cast" and s==ImmortalThunder.ID:
			var lightning=ImmortalThunder.plan(source_state,actor_sources,events,event_i,_chest,_foot)
			toast="雷霆之刃";title_time=1.15
			if lightning.is_empty() or not actors.has(a):
				toast+=" · 神力/实际目标来源未核，不播放原演出";continue
			var rank_=int(e.rank)
			toast+=" · %d阶 · 神力−%d"%[rank_,int(e.gp_cost)]
			effect_time.merge(lightning.effect_time,true)
			var actual_route=sk_fx.describe(s,rank_)
			var route_ok=preload("res://game/martial_ranks.gd").exact_route(e.source_route,actual_route) and ImmortalThunder.original_recipe(actual_route)
			flags[a].last_order=int(flags[a].get("last_order",0))+1
			if route_ok:
				var absent=_secondary_motion(a,lightning.motions,int(flags[a].last_order))
				if not absent.is_empty():toast+=" · 缺本人动作903"
				sk_fx.play_skill(s,_chest(a),_chest(dst),rank_,lightning.pulses)
				for i in lightning.effect_time:control_cues[i]=320
				var note=sk_fx.material_notice(s,rank_)
				if not note.is_empty():toast+=" · "+note
				if not sk_fx.missing_audio_refs(s,rank_).is_empty():toast+=" · 缺原音"
			else:
				toast+=" · 缺本阶精确原缓存，仅实际损血，不借低阶"
			elapsed=.15;continue
		if k=="damage" and s==ImmortalThunder.ID and not effect_time.has(event_i):continue
		if s==GhostRevivalCues.ID:
			if k=="cast":
				toast=GhostRevivalCues.NAME;title_time=1.15
				var result=GhostRevivalCues.plan(source_state,actor_sources,events,event_i,_chest,_foot)
				if result.is_empty() or not actors.has(a) or not actors.has(dst) or not flags[dst].has("ko"):
					toast+=" · 未核实同一阵亡野鬼的复起，不播放原演出";continue
				var grade=int(e.rank);var route=sk_fx.describe(s,grade)
				toast+=" · %d阶"%grade
				effect_time.merge(result.effect_time,true);elapsed=result.first_impact
				if not GhostRevivalCues.original(route,grade) or not preload("res://game/martial_ranks.gd").exact_route(e.source_route,route):
					toast+=" · 缺准确本阶缓存，只显示实际复起；不借低阶";continue
				flags[a].last_order=int(flags[a].get("last_order",0))+1
				if not _secondary_motion(a,result.motions,int(flags[a].last_order)).is_empty():toast+=" · 缺本人动作612"
				sk_fx.play_skill(s,_chest(a),_chest(dst),grade,result.pulses)
				var note=sk_fx.material_notice(s,grade)
				if not note.is_empty():toast+=" · "+note
				if not sk_fx.missing_audio_refs(s,grade).is_empty():toast+=" · 缺原音"
				continue
			if k!="revive" or not effect_time.has(event_i):continue
		if k=="local_disaster_lightning":
			if actors.has(dst) and s=="local_disaster_lightning" and amount>0:_pop(dst,"雷击 −%d"%amount,Color("#bdcbff"))
			continue
		if k=="trap_move":
			if not TrapCues.route_feedback(source_state,actor_sources,e):continue
			if bool(e.cancelled) and not events.slice(event_i+1).any(func(q):return q.get("kind")=="trap_step" and q.get("actor")==a and q.get("target")==e.cells[-1]):continue
			var cells=e.cells.duplicate();var span=.16+minf(.72,.065*float(cells.size()))
			trap_path_feedback={"actor":a,"cells":cells,"cancelled":bool(e.cancelled),"age":0.,"span":span}
			for j in cells.size():trap_steps[a+":"+str(cells[j])]=.08+minf(.65,.065*float(j+1))
			if bool(e.cancelled):trap_cancelled[a]=true
			else:trap_cast_delay[a]=span+.16
			continue
		if k=="trap_step":continue # contact verified separately against exact actual stored trap
		if TrapCues.NAMES.has(s):
			if k=="trap_place":
				var route=sk_fx.describe(s,NativePetPresentation.rank(e))
				if not TrapCues.place_ok(source_state,actor_sources,e,trap_recipes,route) or not actors.has(a):continue
				var rank_=int(e.rank);var pos=_trap_point(e.cell)
				flags[a].last_order=int(flags[a].get("last_order",0))+1
				var absent=_secondary_motion(a,[{"at":0.,"code":901}],int(flags[a].last_order))
				sk_fx.play_phase(s,"intone",_chest(a),pos,rank_)
				# Raw hit count 0: NEVER use play_skill's minimum-one-hit
				# clamp, nor the generic monster_beattack stub on a tile.
				if int(route.actions.bHasAtk)==1:sk_fx.play_phase(s,"attack",_chest(a),pos,rank_)
				var first=TrapCues.group_ref(str(e.trap_groups[0]),"TrapEffect.column1.local_place","ground")
				if not first.is_empty():sk_fx._push_layer(s,first,pos)
				toast=TrapCues.NAMES[s]+" · 真实布置地格"+_trap_missing_note(e)
				if not absent.is_empty():toast+=" · 缺本人901"
				if sk_fx.material_notice(s,rank_).contains("缺"):toast+=" · 原起手/旧命中组缺"
				if s=="501224":toast+=" · 原攻击门关闭，专项音时机未证"
				elif not sk_fx.missing_audio_refs(s,rank_).is_empty():toast+=" · 缺原音"
				title_time=1.5
				_pop(str(e.cell),"布置"+TrapCues.NAMES[s],JADE)
				continue
			if k=="trap_trigger":
				var r=TrapCues.trigger_record(source_state,actor_sources,events,event_i,trap_recipes)
				if r.is_empty() or not trap_steps.has(dst+":"+str(e.cell)):continue
				var arrival=float(trap_steps[dst+":"+str(e.cell)]);var cell=str(e.cell);var who=dst;var tkey=TrapCues.key(e,dst)
				trap_triggers[tkey]={"at":arrival,"record":r}
				_trap_retiring[cell]=r
				var ref=TrapCues.group_ref(str(e.trap_groups[2]),"TrapEffect.column3.local_contact","ground")
				_after(arrival,func():
					_trap_retiring.erase(cell);_sync_control_layers()
					if not ref.is_empty():sk_fx._push_layer(s,ref,_trap_point(cell))
					_pop(cell,"踩中"+TrapCues.NAMES[s],Color("#ded0ff"))) # cell survives actor replacement; scene epoch still guards this callback
				continue
			if k=="trap_expire":
				var prior=source_state.get("traps",{}).get(dst,{})
				if TrapCues.same(e,prior,trap_recipes) and e.get("actor")==e.owner:
					_trap_retiring.erase(dst);_pop(dst,"陷阱失效",JADE)
				continue
			if k=="trap_thaw":
				var previous=TrapCues.unit(source_state,dst).get("trap_frozen",{})
				if a==dst and TrapCues.same(e,previous,trap_recipes):
					var who=dst;_after(.08,func():_pop(who,"冰冻解除",JADE),[who])
				continue
			var info=trap_triggers.get(TrapCues.key(e,dst),{})
			var contact=not info.is_empty() and TrapCues.same(e,info.record,trap_recipes) and actors.has(dst)
			if k=="freeze" and s=="501224" and contact and amount==1 and e.get("current_attack_cancelled")==true:
				var who=dst;var at=float(info.at)+.07
				_trap_delay_status(e,who,at);_after(at,func():_pop(who,"冰冻 · 中止本次攻击",Color("#ded0ff")),[who])
				continue
			if k=="resist" and contact:
				var label=CounterCues.resistance_label(source_state,actor_sources,e)
				if label.is_empty():label=str(e.get("reason","陷阱抵抗"))
				var who=dst;_after(float(info.at)+.07,func():_pop(who,label,JADE),[who])
				continue
			if k=="debuff" and s=="501225" and contact and e.get("stat")=="trap_burn" and amount>0:
				var who=dst;var at=float(info.at)+.12
				trap_burns[TrapCues.key(e,dst)]=e.duplicate(true)
				_trap_delay_status(e,who,at);_after(at,func():_pop(who,"阳炎 · %d回合"%amount,Color("#ded0ff")),[who])
				continue
			if k=="damage" and s=="501225" and amount>=0 and actors.has(dst) and e.get("target_body")==actor_sources.get(dst,""):
				var phase=str(e.get("phase",""));var prior=TrapCues.unit(source_state,dst).get("trap_burning",{})
				var periodic=phase=="tick" and (TrapCues.same(e,prior,trap_recipes) or TrapCues.same(e,trap_burns.get(TrapCues.key(e,dst),{}),trap_recipes))
				if (phase=="trap_trigger" and contact) or periodic:
					var who=dst;var at=maxf(.15,float(damage_delays.get(dst,0.))+.12) if periodic else float(info.at)+.07
					var ref=TrapCues.group_ref(str(e.tick_group),"TrapSkillStatus.strEventEffect","ground") if periodic else {}
					var label=("阳炎持续" if periodic else "阳炎")+" −%d"%amount
					damage_delays[dst]=at
					_after(at,func():
						if not ref.is_empty():sk_fx._push_layer(s,ref,_foot(who))
						if not flags[who].has("ko"):_action(who,"hit")
						_pop(who,label,Color("#ffde59")),[who])
				continue
			# No legacy cast/target FX path for ground trap IDs, including
			# resisted/expired or malformed rows that lack exact proven record.
			continue
		if k=="initiative_strike":
			var receipt=InitiativeCue.receipt(source_state,actor_sources,events,event_i)
			if receipt.is_empty() or trap_cancelled.has(dst) or not actors.has(a) or not actors.has(dst):continue
			var who=a;var victim=dst;var at=maxf(.15,float(trap_cast_delay.get(victim,.15)))
			var own=loaded.get(who,false) and InitiativeCue.own_bow(actors[who])
			var shot_span=actors[who].source_duration(401) if own else .25
			if _present_build and own:
				_present_media=true;_present_motion_span=maxf(_present_motion_span,at+shot_span)
			var hit_i=int(receipt.hit)
			if hit_i>=0:initiative_results[hit_i]=true;effect_time[hit_i]=at+.15
			if int(receipt.evade)>=0:effect_time[int(receipt.evade)]=at+.15
			# Only postpone a genuinely surviving original ordinary attack;
			# if the simulator cut it off, there is no later cast to schedule.
			trap_cast_delay[victim]=at+maxf(.3,shot_span)+.12;initiative_wait[victim]=true
			_after(at,func():
				var motion=false
				if own:
					# Authoritative earlier approach had a live shooter. A later
					# committed normal hit may already mark pending KO in the final
					# snapshot; play this earlier real bow clip before that fall.
					motion=_source_cast(who,401,true)
					if motion:InitiativeCue.own_bow_sound(self,who)
				var note="先发制人 · 本机自身弓普攻" if motion else "先发制人 · 缺本人原弓动作"
				toast=note;title_time=1.15;_pop(who,note,JADE),[who,victim])
			continue
		if k=="cast" and s=="attack" and (trap_cast_delay.has(a) or trap_cancelled.has(a)):
			if trap_cancelled.has(a) or not actors.has(a) or not actors.has(dst):continue
			var at=float(trap_cast_delay[a]);var who=a
			var own=loaded.get(who,false) and actors[who].has_source_action(401)
			if _present_build and own:
				_present_media=true;_present_motion_span=maxf(_present_motion_span,at+actors[who].source_duration(401))
			_after(at,func():
				_action(who,"attack");source_cues.play_basic(self,who)
				toast=("普通攻击 · 先发结算后" if initiative_wait.has(who) else "普通攻击 · 实际近身路径后");title_time=1.15,[who,dst])
			elapsed=at+.15
			continue
		if k in ["ordinary_catch","ordinary_escape"]:
			if actors.has(dst) and k=="ordinary_catch":actors[dst].hide();_seat_generation[dst]=int(_seat_generation.get(dst,0))+1
			_pop(dst,"已入笼" if k=="ordinary_catch" else "挣脱",JADE);continue
		if k=="pet_swap":
			if a=="hero1" and dst in ["pet1","pet2"] and e.get("reason","") in ["manual","defeat"]:_swap_events[dst]=e.duplicate(true)
			continue
		if s in PartyCast.CORE_AUTO_REVIVE:
			if PartyCast.auto_revive_result(source_state,actor_sources,events,event_i) and actors.has(dst):
				var same:String=dst;var note="自动复活 +%d"%amount
				# A passive can defeat and restore within a single committed simulator
				# action. Never fabricate an intermediate KO model or play the raw cast stub.
				_after(maxf(.15,float(damage_delays.get(dst,elapsed))+.12),func():_pop(same,note,JADE),[same])
			continue
		if s in PartyCast.CORE_REGEN:
			if PartyCast.passive_regen(e) and actors.has(dst):
				var same:String=dst;var note="内丹回复 +%d"%amount
				_after(.15,func():_pop(same,note,Color("#dbbaff")),[same])
			continue
		if k=="evade" and (s=="school_accuracy" or PartyCast.passive_evade(e)) and SecondarySchool.attribute_evade(e):
			if actors.has(dst):
				var same:String=dst;var note=SecondarySchool.attribute_evade_label(e)
				_after(maxf(.15,float(effect_time.get(event_i,elapsed))),func():_pop(same,note,JADE),[same])
			continue
		if s in PartyCast.CORE_EVADE:
			if PartyCast.passive_evade(e) and actors.has(dst):
				var same:String=dst;_after(maxf(.15,float(effect_time.get(event_i,elapsed))),func():_pop(same,"闪避",JADE),[same])
			continue
		if SecondarySchool.dot_tick(e):
			if not actors.has(dst) or ((s in SecondarySchool.ADVANCED_DOT or ((s=="400001" or s in SecondarySchool.GRADED_POISONS) and e.has("rank"))) and not SecondarySchool.advanced_tick_receipt(source_state,actor_sources,events,event_i)):continue
			var victim:String=dst;var note=str(SecondarySchool.DOT_NAMES[s])+" −%d"%amount;var event_ref=_exact_status_ref(s,NativePetPresentation.rank(e),true) if s=="400001" else {};var t=maxf(.15,float(damage_delays.get(dst,0.))+.12);damage_delays[dst]=t
			# This periodic effect belongs only to the actual victim, not to
			# the possibly removed/dead caster or its current replacement.
			_after(t,func():
				if not event_ref.is_empty():sk_fx._push_layer("400001",event_ref,_chest(victim))
				_pop(victim,note,Color("#ffde59")),[victim])
			continue
		if s in SecondarySchool.GRADED_WOUNDS and k=="damage" and e.get("phase")=="tick":continue
		if k=="hot_suppressed" and s in ["200024","200083"]:
			if not actors.has(dst):continue
			var suppressed_target:String=dst;var suppressed_label:String=("玉清" if s=="200024" else "甘露")+" · 本回合未叠加"
			var slot:int=cnts.get(dst,0);cnts[dst]=slot+1
			_after(.15,func():_pop(suppressed_target,suppressed_label,Color("#ded0ff"),float(slot%3)*13.),[suppressed_target])
			continue
		if SecondarySchool.hot_tick(e):
			if not actors.has(dst):continue
			var tick_target:String=dst;var tick_skill:String=s;var name_:String="玉清" if s=="200024" else "甘露";var ref:Dictionary=_exact_status_ref(s,NativePetPresentation.rank(e),true);var text:String=(name_+" +%d"%amount) if amount>0 else (name_+" · 生命已满")
			var slot:int=cnts.get(dst,0);cnts[dst]=slot+1
			_after(maxf(.15,float(status_delays.get(dst,0.))+.12),func():
				if flags[tick_target].has("ko"):return
				if not ref.is_empty():sk_fx._push_layer(tick_skill,ref,_chest(tick_target))
				_pop(tick_target,text,Color("#dbbaff"),float(slot%3)*13.),[tick_target])
			continue
		if s in ["6100178","6200178"]:
			if k=="cast":StarBitePresentation.present(self,events,event_i)
			elif e.get("phase")=="rend_tick" and StarBitePresentation.tick_ok(source_state,actor_sources,events,event_i) and actors.has(dst):
				var actual_dst:String=dst;var tip="撕裂 −%d"%amount
				_after(maxf(.15,float(damage_delays.get(dst,0.))+.12),func():_pop(actual_dst,tip,Color("#ffde59")),[actual_dst])
			continue
		if s=="6101363":
			if k=="cast":FortitudePresentation.present(self,events,event_i)
			continue
		if s=="6101362" and (e.get("art_scope")=="owned_divine_venom" or VenomPresentation.owned_context(source_state,a)):
			if k=="cast":VenomPresentation.present(self,events,event_i)
			elif e.get("phase")=="venom_tick" and VenomPresentation.tick_ok(source_state,actor_sources,e) and actors.has(dst):
				var same:String=dst;var label="万毒 −%d"%amount
				var delay=maxf(.15,float(damage_delays.get(dst,0.))+.12)
				if e.get("tick_timing")=="immediate":delay=maxf(1.12,delay)
				_after(delay,func():_pop(same,label,Color("#ffde59")),[same])
			continue
		if s=="6101364" and (e.get("art_scope")=="owned_spring_heal" or SpringPresentation.owned_context(source_state,a)):
			if k=="cast":SpringPresentation.present(self,events,event_i)
			continue
		if NativePetPresentation.NAMES.has(s):
			if k=="cast":NativePetPresentation.present(self,events,event_i)
			elif k=="skip" and actors.has(dst):_pop(dst,"眩晕 · 跳过行动",Color("#ded0ff"))
			continue
		if k=="dao_reflect_contact":
			var caption=DaoReflectCues.label(source_state,actor_sources,e)
			if not caption.is_empty() and actors.has(a):
				var who=a;var peer=dst
				_after(maxf(.15,float(damage_delays.get(who,elapsed))+.12),func():_pop(who,caption,JADE),[who,peer])
			continue
		if s in DaoControl.IDS and k=="cast":
			toast="内丹 · "+str(DaoControl.NAMES[s]);title_time=1.15
			var plan=DaoActive.cast_plan(source_state,actor_sources,events,event_i)
			if plan.is_empty() or not actors.has(a) or not actors.has(dst):
				toast+=" · 本次实际身份/施法未核";continue
			var route=sk_fx.describe(s,1)
			if preload("res://game/martial_ranks.gd").exact_route(plan.proof,route):
				if not _source_cast(a,901):toast+=" · 缺本人901动作"
				if not DaoActive.exact(plan.proof,route,sk_fx.groups):toast+=" · 原特效组缺件"
				if plan.damage>0:
					var pulse={"contacts":[{"id":dst,"pos":_chest(dst)}]}
					var beats=int(route.actions.uHitCount);var impacts=[]
					for j in range(beats):impacts.append(pulse)
					sk_fx.play_skill(s,_chest(a),_chest(dst),1,impacts)
					elapsed=1.8+(.8 if beats==2 else 0.)
					if beats==2:toast+=" · 原两拍，单次伤害"
				else:sk_fx.play_phase(s,"attack",_chest(a),_chest(dst),1);elapsed=.15
				if plan.proof.groups.is_empty():toast+=" · 原图音组为空（按原表）"
			else:
				toast+=" · 缺精确原组，仅实际结果";elapsed=.15
			continue
		if s in DaoControl.IDS and k=="dao_control_roll":
			if not DaoActive.proof(source_state,actor_sources,events,event_i).is_empty() and actors.has(dst):
				var who=dst;var desc=str(DaoControl.NAMES[s])+" · "+str(e.get("reason",""))
				if e.get("applied",false):desc+=" · 2回合"
				_after(elapsed+.12,func():_pop(who,desc,Color("#ded0ff")),[a,who])
			continue
		if s in DaoControl.IDS and k=="dao_control_status":continue
		if s in DaoControl.IDS and k=="skip":
			if e.get("active_skill")==s and str(e.get("status_source_pet_uid",""))!="" and actors.has(dst):
				var who=dst;var desc=str(DaoControl.NAMES[s])+" · 未行动"
				_after(elapsed+.12,func():_pop(who,desc,Color("#ded0ff")),[who])
			continue
		if k=="dao_counter_contact" or (k=="counter_immune" and s=="6198030"):
			var dao_note=DaoCounterLabels.label(source_state,actor_sources,events,event_i)
			if not dao_note.is_empty() and actors.has(a):
				var dao_owner=a;var dao_peer=dst;var delay=maxf(.15,float(damage_delays.get(a,elapsed))+.12)
				_after(delay,func():_pop(dao_owner,dao_note,JADE),[dao_owner,dao_peer])
			continue
		if k=="counter_attack":
			var hit_i=CounterCues.result_index(source_state,actor_sources,events,event_i)
			if hit_i<0 or not actors.has(a) or not actors.has(dst):continue
			var who=a;var victim=dst;var original_star_counter=e.get("pet_star_counter",false)==true
			var delay=maxf(.15,float(damage_delays.get(who,elapsed))+.12)
			var own_motion=loaded.get(who,false) and actors[who].has_source_action(401)
			# This is a clearly labelled local adaptation of the exact original
			# actor's own ordinary 401; 900003 has NO recovered cast recipe.
			if _present_build and own_motion:
				_present_media=true;_present_motion_span=maxf(_present_motion_span,delay+actors[who].source_duration(401))
			counter_results[hit_i]=true;effect_time[hit_i]=delay+.12
			_after(delay,func():
				var clip=""
				if own_motion and not flags[who].has("ko"):
					_action(who,"attack")
					if actors[who].action=="attack":
						clip=str(actors[who].info().path)
						if not original_star_counter:source_cues.play_basic(self,who)
				var title="不懈追击" if original_star_counter else "反击"
				var note=title+" · 本机普通动作适配" if not clip.is_empty() else title+" · 缺本人401动作"
				toast=note;title_time=1.15;_pop(who,note,Color("#ded0ff"))
				counter_motion.emit(who,victim,clip),[who,victim])
			elapsed=delay+.12
			continue
		if k=="counter_immune":
			var label=CounterCues.immunity_label(source_state,actor_sources,events,event_i)
			if not label.is_empty() and actors.has(a):
				var who=a;var delay=maxf(.15,float(damage_delays.get(dst,elapsed))+.12)
				_after(delay,func():_pop(who,label,JADE),[who,dst])
			continue
		if k=="resist" and e.has("school_resist_skill"):
			var label=CounterCues.resistance_label(source_state,actor_sources,e)
			if not label.is_empty() and actors.has(dst):
				var who=dst
				_after(maxf(.15,elapsed),func():_pop(who,label,JADE),[a,who])
				continue
		if k=="confusion_attack":
			if actors.has(a) and actors.has(dst) and SecondarySchool.confusion_forced(events,event_i):
				var who=a;var victim=dst;var delay=maxf(.15,elapsed)
				# Later committed result labels retain order within the action;
				# the same victim's original ordinary motion is not a spell.
				flags[who].last_order=int(flags[who].get("last_order",0))+1
				for j in range(event_i+1,events.size()):
					var hit:Dictionary=events[j]
					if hit.get("kind") in ["cast","confusion_attack"]:break
					if hit.get("actor")==who and hit.get("target")==victim and hit.get("skill")=="attack" and hit.get("phase")=="confusion":effect_time[j]=delay+.12
				_after(delay,func():
					var clip=""
					if loaded.get(who,false) and actors[who].has_source_action(401) and not flags[who].has("ko"):
						_action(who,"attack")
						if actors[who].action=="attack":
							clip=str(actors[who].info().path);source_cues.play_basic(self,who)
					_pop(who,"混乱 · 误攻"+(" · 缺自身普攻" if clip.is_empty() else ""),Color("#ded0ff"))
					confusion_motion.emit(who,victim,clip),[who,victim])
				elapsed=delay+.55
			continue
		if k=="cast":
			if s in ["100708","600001","200082","200041","300053","100709","500021"] or CounterCues.PASSIVES.has(s) or s==CounterCues.ID:continue # real passive or unproved counter stub, never an active cast
			if not actors.has(a) or not actors.has(dst):continue
			# Only the original self-charge route was recovered. Even if a cached
			# 400020 entry exists, a release must NEVER replay its charge FX/audio.
			if s=="400020" and (e.get("phase","")!="charge" or a!=dst or not e.has("source_route")):
				flags[a].last_order=int(flags[a].get("last_order",0))+1
				var phase_=str(e.get("phase",""))
				toast="天雷返 · 释放（原释放演出缺证）" if phase_=="release" else "天雷返 · 未证实的施法阶段（不播放原素材）"
				title_time=1.15
				effect_time.merge(SecondarySchool.release_effect_time(events,event_i,actor_sources,source_state),true)
				elapsed=.15
				continue
			var source_motion=-1;var more_motions:Array=[];var basic_notes:Array=[]
			var formal_sword=s==SourceCues.SWORD and (e.has("source_route") or e.has("rank") or e.has("learned_sword"))
			var exact_grade=SecondarySchool.requires_exact_grade(s) or formal_sword
			var fx_rank=int(e.get("rank",1)) if Penglai.KINDS.has(s) or s==JianqiMotion.ID or SourceCues.NAMES.has(s) or SecondarySchool.NAMES.has(s) else 1
			# Only the approved source ranks can request equivalence when no exact cache route exists.
			if not exact_grade and fx_rank==2 and e.get("presentation_rank")==1 and sk_fx.describe(s,2).is_empty():fx_rank=1
			var missing_rank=fx_rank>=3 and not preload("res://game/penglai_upper.gd").cache_matches(e,sk_fx.describe(s,fx_rank))
			if e.has("source_route"):
				var rank_checker=preload("res://game/martial_ranks.gd")
				var chosen_route=SecondarySchool.choose_route_grade(s,int(e.get("rank",1)),exact_grade,sk_fx.describe)
				fx_rank=chosen_route.rank
				missing_rank=not rank_checker.exact_route(e.source_route,chosen_route.route)
			if exact_grade and (NativePetPresentation.rank(e)<1 or NativePetPresentation.rank(e)>12):missing_rank=true
			if formal_sword and not SourceCues.learned_sword(e):missing_rank=true
			if (SecondarySchool.CAP_STATUS.has(s) or s in ["200640","400027","400001"]) and (e.has("source_body") or NativePetPresentation.rank(e)>1) and e.get("source_body")!=actor_sources.get(a):missing_rank=true
			if s in SecondarySchool.NEW_CONTROL and not e.has("rank"):missing_rank=true
			if SecondarySchool.CONDITIONAL.has(s) and not e.has("rank"):missing_rank=true
			if SecondarySchool.NAMES.has(s) and (int(e.get("rank",1))>1 or SecondarySchool.SUPPORT_KINDS.has(s) or s in ["400027","400001","600003","200640","300042","300043","500006"] or SecondarySchool.CONTROL.has(s) or s in SecondarySchool.NEW_CONTROL or SecondarySchool.CONDITIONAL.has(s)) and not e.has("source_route"):missing_rank=true
			var own_star=not SecondarySchool.STAR_SKILLS.has(s) or SecondarySchool.star_owner(source_state,actor_sources,e)
			if SecondarySchool.STAR_SKILLS.has(s):missing_rank=missing_rank or not own_star or not e.has("source_route")
			var own_core=not PartyCast.CORE_ACTIVE.has(s) or PartyCast.core_owner(source_state,actor_sources,e)
			if PartyCast.CORE_ACTIVE.has(s):
				missing_rank=missing_rank or not own_core or not e.has("source_route")
				core_results.merge(PartyCast.core_results(events,event_i),true)
			if PartyCast.OUTCOME.has(s):
				# These offline assignments only know rank I; don't downgrade newer data.
				missing_rank=missing_rank or NativePetPresentation.rank(e)!=1
				var known_actions:Dictionary=sk_fx.describe(s,fx_rank).get("actions",{})
				if not known_actions.is_empty():
					missing_rank=missing_rank or int(known_actions.get("bHasHit",0))!=1 or int(known_actions.get("uHitCount",0))!=1
			if missing_rank:fx_rank=-1 # Never use even a mislabelled I/II cache in place of this grade.
			flags[a].last_order=int(flags[a].get("last_order",0))+1
			if s!=JianqiMotion.ID and not (Penglai.KINDS.has(s) or SchoolPresentation.NAMES.has(s) or SecondarySchool.NAMES.has(s) or SourceCues.NAMES.has(s) or PartyCast.OUTCOME.has(s)):_action(a, "attack" if s=="attack" else ("idle" if s=="defend" else "cast"), s!="defend")
			if s.is_valid_int():
				var r:Dictionary=sk_fx.describe(s,fx_rank)
				var p=MultiHit.plan(events,event_i,r.get("actions",{}),_chest,_foot) if s==MultiHit.ID else {}
				if PartyCast.OUTCOME.has(s):
					# Only enable the exact local row: an absent own motion never falls back to generic cast or melee.
					p=PartyCast.contacts(events,event_i,r.get("actions",{}),_chest,_foot)
					more_motions=_secondary_motion(a,JianqiMotion.timeline(r.get("actions",{})),int(flags[a].last_order))
				if SourceCues.NAMES.has(s) and not missing_rank:
					p=SourceCues.sword_single(events,event_i,r.get("actions",{}),_chest,_foot,str(actor_sources.get(a,""))) if formal_sword else MultiHit.plan(events,event_i,r.get("actions",{}),_chest,_foot,s)
					if formal_sword:
						if p.is_empty() or p.get("malformed",false):basic_notes.append("真实单次结算来源未核；不替画命中")
						elif p.get("source_single_result",false):basic_notes.append("原三拍 · 单次结算")
					if not formal_sword or not p.is_empty():more_motions=_secondary_motion(a,JianqiMotion.timeline(r.get("actions",{})),int(flags[a].last_order))
				if s==JianqiMotion.ID and int(e.get("rank",1))==1:
					# Never replace an absent sword motion with the general cast/attack.
					if actor_sources.get(a,"") in ["player_0001","player_0003"]:
						more_motions=_secondary_motion(a,JianqiMotion.timeline(r.get("actions",{})),int(flags[a].last_order))
				if Penglai.KINDS.has(s):
					var actions:Dictionary=r.get("actions",{})
					p=Penglai.plan(events,event_i,actions,_chest,_foot)
					var code=int(actions.get("uAtkAction",0))
					if int(actions.get("bHasAtk",0)) and code>0 and not _source_cast(a,code):source_motion=code
				if SchoolPresentation.NAMES.has(s):
					p=SchoolPresentation.plan(events,event_i,r.get("actions",{}),_chest,_foot)
					var code=int(p.get("motion",0))
					if code>0 and not _source_cast(a,code):source_motion=code
				if SecondarySchool.NAMES.has(s):
					p=SecondarySchool.plan(events,event_i,r.get("actions",{}),_chest,_foot,actor_sources,source_state)
					if (SecondarySchool.strict_shura_cast(s,e) or SecondarySchool.conditional_exact(e) or SecondarySchool.strict_control_cast(e) or SecondarySchool.strict_disarm_cast(e) or SecondarySchool.strict_charge_cast(e) or s=="300012") and p.is_empty():missing_rank=true;fx_rank=-1
					more_motions=_secondary_motion(a,p.get("motions",[]),int(flags[a].last_order))
					if s in SecondarySchool.PET_CONTRIBUTION and not missing_rank and not p.get("effect_time",{}).is_empty():
						# The original cast names the actual contributing main pet. Its
						# own attack clip is a local synchronized cue, not an unproven
						# original cooperative animation or an additional damage event.
						var pet=str(e.main_pet_id)
						if loaded.get(pet,false) and actors[pet].has_source_action(401):
							var ver=int(clips[pet]);var serial=int(flags[pet].get("last_order",0))
							_after(float(p.first_impact),func():
								if int(clips[pet])==ver and int(flags[pet].get("last_order",0))==serial:_source_cast(pet,401),[pet])
							basic_notes.append("主将自身攻击动作（本机同步）")
						else:basic_notes.append("缺主将自身动作401")
				effect_time.merge(p.get("effect_time",{}),true)
				if (SecondarySchool.CONTROL.has(s) or SecondarySchool.SLEEP_STATUS.has(s) or SecondarySchool.strict_disarm_cast(e) or s=="300012" or SecondarySchool.CONDITIONAL.has(s) or (SecondarySchool.CAP_STATUS.has(s) and SecondarySchool.CAP_SIGN[s]<0) or int(SecondarySchool.ATTR_SIGN.get(s,0))<0) and not missing_rank and int(r.get("actions",{}).get("bHasHit",0))==1:
					var source_hit=int(r.actions.get("uHitAction",0))
					if source_hit>0:
						for idx in p.get("effect_time",{}):
								if idx not in p.get("retained_indices",[]):control_cues[idx]=source_hit
				if (s==SecondarySchool.GRADED_CURSE or s in SecondarySchool.GRADED_POISONS) and not missing_rank:
					var src_hit=int(r.get("actions",{}).get("uHitAction",0))
					if src_hit>0:
						for ri in p.get("effect_time",{}):
							var rk=str(events[int(ri)].get("kind",""))
							if (s==SecondarySchool.GRADED_CURSE and rk=="debuff") or (s in SecondarySchool.GRADED_POISONS and rk=="damage"):control_cues[ri]=src_hit
				if formal_sword and p.is_empty():missing_rank=true
				if not missing_rank:sk_fx.play_skill(int(s),_chest(a),_chest(dst),fx_rank,p.get("pulses",[]))
				if not r.is_empty():
					var f:Dictionary=r.actions;elapsed=clampf(float(int(f.get("uTimeDelayBeforeStart",0))+int(f.get("uIntoneDelay",0))+int(f.get("uAtkDelay",0)))*.001,.12,3.)
			elif s=="attack":
				if bool(get_meta("local_demo_sound",false)) and _appearance_root.is_empty():sk_fx.audio.play("sound/M001atc.wav") # Explicit original local demo only, never a native model.
				else:basic_notes=source_cues.play_basic(self,a)
			toast=("普通攻击" if s=="attack" else ("防御" if s=="defend" else _skill_name(s)));title_time=1.15
			if not basic_notes.is_empty():toast+=" · "+" / ".join(basic_notes)
			if (Penglai.KINDS.has(s) or e.has("source_route")) and int(e.get("rank",1))>1:toast+=" %d阶"%int(e.rank)
			if s==MultiHit.ID or Penglai.KINDS.has(s) or SchoolPresentation.NAMES.has(s) or SecondarySchool.NAMES.has(s) or SourceCues.NAMES.has(s) or PartyCast.OUTCOME.has(s):
				var note="本阶缓存缺失或不匹配；未播低阶演出" if missing_rank else sk_fx.material_notice(s,fx_rank)
				if s==JianqiMotion.ID or Penglai.KINDS.has(s) or SchoolPresentation.NAMES.has(s) or SecondarySchool.NAMES.has(s) or SourceCues.NAMES.has(s) or PartyCast.OUTCOME.has(s):
					var details:Array=[]
					if not note.is_empty():details.append(note)
					for absent in more_motions:details.append("缺动作%d"%absent)
					if source_motion>0:details.append("缺动作%d"%source_motion)
					if sk_fx.missing_audio_refs(s,fx_rank).size()>0:details.append("缺原音")
					if not missing_rank and int(sk_fx.describe(s,fx_rank).get("actions",{}).get("bHasFly",0))==1:
						var index=str(sk_fx.describe(s,fx_rank).actions.uFlyIndex)
						var refs=native_flight_refs.get(index,[])
						if refs.is_empty():details.append("原飞行组未接；索引%s未核"%index)
						else:
							var missing=refs.filter(func(key):return not sk_fx.groups.get(key,{}).has("src"))
							details.append("原飞行组未接：%s（%s）"%["、".join(refs),"原组缺" if not missing.is_empty() else "原组已备，轨迹未恢复"])
					if not missing_rank and native_array_refs.has(s+":"+str(fx_rank)):
						var array_refs:Array=native_array_refs[s+":"+str(fx_rank)]
						var no_array=array_refs.filter(func(key):return not sk_fx.groups.get(key,{}).has("src"))
						if not no_array.is_empty():details.append("原阵面%d组缺"%no_array.size())
						if no_array.size()<array_refs.size():details.append("原阵面已有组，摆位/时序未恢复")
					if s=="200032":details.append("原复起动作未证；恢复原待机")
					if s=="6197191":details.append("原表无命中组；原复起动作未证，恢复原待机")
					if not own_core:details.append("内丹原个体或外观不匹配")
					if not own_star:details.append("主将原个体、星级或外观不匹配")
					if SecondarySchool.GRADED_STATUS.has(s):
						var state_ref=_exact_status_ref(s,fx_rank)
						if graded_status.get(s+":"+str(fx_rank),{}).get("null_state",false):details.append("原持续状态组空；显示实际状态回合")
						elif state_ref.is_empty() or not sk_fx.groups.get(state_ref.get("name",""),{}).has("src"):details.append("缺原持续状态组；显示实际状态回合")
					elif SecondarySchool.CONTROL.has(s) or SecondarySchool.SLEEP_STATUS.has(s) or SecondarySchool.CAP_STATUS.has(s):
						if null_status_verified.has(s):details.append("原持续状态组空；显示实际状态回合")
						elif not control_refs.has(s) or not sk_fx.groups.get(control_refs[s].name,{}).has("src"):details.append("缺原持续状态组；显示实际状态回合")
					if s in ["200024","200083"]:
						var tick_ref=_exact_status_ref(s,fx_rank,true)
						if tick_ref.is_empty() or not sk_fx.groups.get(tick_ref.get("name",""),{}).has("src"):details.append(("缺原甘露周期组" if s=="200083" else "缺原玉清周期组")+"；只显示实际回复")
					if s=="400032":details.append("原三拍 · 各实际接触仅一次结算；原易伤表/术说明冲突，未模拟")
					if s in SecondarySchool.ADVANCED_DOT:
						if not _exact_status_ref(s,fx_rank).is_empty():details.append("原周期事件组空；仅实际损血")
						if s=="500006":details.append("原三拍 · 单次初伤；本机持续附于实际受者")
					if s in SecondarySchool.GRADED_POISONS:details.append("原周期事件组空；仅实际损血")
					if s=="400001":
						var exact_injury=_exact_status_ref(s,fx_rank,true)
						if exact_injury.is_empty() or not sk_fx.groups.get(exact_injury.get("name",""),{}).has("src"):details.append("原内伤周期组缺；周期只显示实际结果")
					note=" / ".join(details)
				if not note.is_empty():toast+=" · "+note
		elif k in ["self_cost","fatigue","damage","heal","mana_recover","bleed","buff","debuff","weaken","bind","sleep","guard","resist","skip","charge","charge_cancel","revive","cleanse","stone","confusion","sleep_resist_buff","control_resist_buff"]:
			if not actors.has(dst):continue
			if (k in ["stone","confusion"] or (k=="sleep" and SecondarySchool.SLEEP_STATUS.has(s))) and (not SecondarySchool.control_result(e) or not effect_time.has(event_i)):continue
			if k=="revive" and (s not in ["200032","6197191",GhostRevivalCues.ID] or not flags[dst].has("ko")):continue
			if k=="cleanse" and s not in ["200012","6197196"]:continue
			if k=="heal" and s in ["200024","200083"]:continue # periodic recovery uses only its verified status event group
			if PartyCast.CORE_ACTIVE.has(s) and k==PartyCast.OUTCOME[s] and not core_results.has(event_i):continue
			if k=="debuff" and s not in ["300005","300067","300012","400001","300072","300042","300043","500006"] and not SecondarySchool.CAP_STATUS.has(s) and not SecondarySchool.ATTR_SIGN.has(s):continue
			if (SecondarySchool.CAP_STATUS.has(s) or SecondarySchool.ATTR_SIGN.has(s)) and not SecondarySchool.support_result(s,e):continue
			if s=="600003" and k=="heal" and (not SecondarySchool.drain_result(e) or not effect_time.has(event_i)):continue
			if SecondarySchool.SUPPORT_KINDS.has(s) and k==SecondarySchool.SUPPORT_KINDS[s] and (not SecondarySchool.support_result(s,e) or not effect_time.has(event_i)):continue
			if s in SecondarySchool.ADVANCED_DOT and k in ["damage","debuff"] and (str(e.get("target_body",""))!=actor_sources.get(dst,"") or str(e.get("source_body",""))!=actor_sources.get(a,"")):continue
			if SecondarySchool.NAMES.has(s) and k in ["damage","debuff","sleep"] and not effect_time.has(event_i):continue
			if SecondarySchool.CONDITIONAL.has(s) and k=="damage" and not SecondarySchool.conditional_result(s,e):continue
			var n:int=cnts.get(dst,0);cnts[dst]=n+1
			var label:String={"self_cost":"耗血 %d"%amount,"fatigue":"力竭 · 下次停手","damage":"−%d"%amount,"heal":"+%d"%amount,"mana_recover":"法力 +%d"%amount,"bleed":"流血 −%d"%amount,"buff":("伤害 +%d%% · %d回合"%[int(e.get("percent",0)),amount] if s=="200005" else "剑阵"),"debuff":"输出 −%d%% · %d回合"%[int(e.get("percent",0)),amount],"weaken":"易伤","bind":"束缚","sleep":"睡眠","guard":"守势","resist":"抵抗","skip":"未行动","charge":"蓄力","charge_cancel":"蓄力解除","revive":"复起","cleanse":"祛邪","stone":"石化","confusion":"混乱","sleep_resist_buff":"抗眠 +%d点"%amount,"control_resist_buff":preload("res://game/sleep_draughts.gd").title(str(e.get("group","")))+" +%d点"%amount}[k]
			if k=="resist" and (int(e.get("sleep_draught_pct",0))>0 or int(e.get("poison_draught_pct",0))>0 or int(e.get("ice_draught_pct",0))>0 or int(e.get("office_resist_pct",0))>0):label=str(e.get("reason","抗眠"))
			if s==CounterCues.ID and k=="damage" and counter_results.has(event_i):label="反击 −%d"%amount
			if s=="6101376" and k=="damage" and e.get("phase")=="thorns_reflected":label="荆棘 −%d"%amount
			if e.get("phase")=="dao_reflected" and k=="damage":label="内丹返伤 −%d"%amount
			if s==InitiativeCue.ID and k=="damage":
				if not initiative_results.has(event_i):continue
				label="先发 −%d"%amount
			if s==GhostRevivalCues.ID and k=="revive":label="复起 +%d"%amount
			if s=="200022" and k=="heal" and amount==0:label="生命已满"
			if s=="300005" and e.get("kind")=="debuff" and e.has("attempt_rank") and not e.get("refreshed",false):label="输出 −%d%% · 余%d回合"%[int(e.get("percent",0)),amount]
			if SecondarySchool.dot_status(e):label=str(SecondarySchool.DOT_NAMES[s])+" · 每回合 −%d · %s%d回合"%[int(e.damage_per_turn),("刷新 · " if bool(e.get("refreshed",false)) else "") if s in SecondarySchool.ADVANCED_DOT else ("余" if not bool(e.get("refreshed",true)) else ""),amount]
			if s=="600003" and SecondarySchool.drain_result(e):label="饮血 +%d"%amount
			if PartyCast.CORE_ACTIVE.has(s) and k==PartyCast.OUTCOME[s]:label=PartyCast.core_active_label(s,e)
			if SecondarySchool.SUPPORT_KINDS.has(s) and k==SecondarySchool.SUPPORT_KINDS[s]:label=SecondarySchool.support_label(e)
			if SecondarySchool.CONTROL_KINDS.has(s):
				var control_name=SecondarySchool.control_label(s)
				if SecondarySchool.control_result(e):label=control_name+" · %s%d回合"%["余" if not bool(e.get("refreshed",true)) else "",amount]
				elif k=="skip":label=control_name+" · 未行动"
				elif k=="resist":label=str(e.get("reason","抵抗"))
			if SecondarySchool.CONDITIONAL.has(s) and k=="damage":label=SecondarySchool.conditional_label(e)
			if s=="400020":
				if k=="charge":label="蓄力 · 下回合敏捷+%d%%"%int(e.get("percent",0))
				elif k=="charge_cancel" and not str(e.get("reason","")).is_empty():label="蓄力解除 · "+str(e.reason)
			var c:Color=Color("#91cfff") if k=="mana_recover" else Color("#dbbaff") if k in ["heal","buff","guard","revive","cleanse"] else (Color("#ffde59") if k in ["damage","bleed"] else Color("#ded0ff"))
			var target_id:String=dst;var kk:String=k;var control_hit=int(control_cues.get(event_i,0));var exact_thunder=s==ImmortalThunder.ID or ImmortalDirect.NAMES.has(s) or s=="400020";var result_delay=float(effect_time.get(event_i,elapsed+n*.15))
			if SecondarySchool.lasting_result(e):
				var state_id=SecondarySchool.control_active_id(e) if SecondarySchool.control_result(e) else s
				_stage_control_result(state_id,dst,result_delay,NativePetPresentation.rank(e) if SecondarySchool.GRADED_STATUS.has(state_id) else 1)
			if k in ["damage","bleed"]:damage_delays[dst]=maxf(result_delay,float(damage_delays.get(dst,0.)))
			if k=="buff" and s in ["200024","200083"]:status_delays[dst]=result_delay
			var body_hit=SourceCues.allow_body_hit(events,event_i,sk_fx.describe)
			_after(result_delay,func():
				if kk=="revive" and flags[target_id].has("ko"):return
				var motion_done=false;var hit_pose=false
				if control_hit>0 and kk in ["stone","confusion","sleep","debuff","damage"]:
					motion_done=_source_cast(target_id,control_hit);hit_pose=motion_done and control_hit==320
				if not motion_done and kk in ["damage","bleed"] and not exact_thunder and s!="6101376" and e.get("phase")!="dao_reflected" and not flags[target_id].has("ko"):hit_pose=_action(target_id,"hit")
				if hit_pose and body_hit and not flags[target_id].has("ko"):source_cues.play_native_action(self,target_id,320)
				_pop(target_id,label,c,float(n%3)*13.),[a,dst],dst if k=="revive" else "")
	if _present_build:_present_damage_deadlines=damage_delays.duplicate()
	_repaint()
func _skill_name(id:String)->String:
	if id in DaoControl.IDS:return DaoControl.NAMES[id]
	if ImmortalDirect.NAMES.has(id):return ImmortalDirect.NAMES[id]
	if ImmortalCompound.NAMES.has(id):return ImmortalCompound.NAMES[id]
	if ImmortalAllyCompound.NAMES.has(id):return ImmortalAllyCompound.NAMES[id]
	if ImmortalSever.NAMES.has(id):return ImmortalSever.NAMES[id]
	if ImmortalArray.NAMES.has(id):return ImmortalArray.NAMES[id]
	if GuardFormation.NAMES.has(id):return GuardFormation.NAMES[id]
	if TigerRainbow.NAMES.has(id):return TigerRainbow.NAMES[id]
	if Demon.NAMES.has(id):return Demon.NAMES[id]
	if id==ImmortalSpring.ID:return "春风回阳术"
	if id==GhostRevivalCues.ID:return GhostRevivalCues.NAME
	if id==ImmortalThunder.ID:return ImmortalThunder.NAME
	if BatchPetPresentation.NAMES.has(id):return str(BatchPetPresentation.NAMES[id])
	if id!="6101360" and AdvancedPetPresentation.NAMES.has(id):return str(AdvancedPetPresentation.NAMES[id])
	if NativePetPresentation.NAMES.has(id):return str(NativePetPresentation.NAMES[id])
	if PartyCast.CORE_ACTIVE.has(id):return str(PartyCast.CORE_ACTIVE[id])
	if SecondarySchool.NAMES.has(id):return str(SecondarySchool.NAMES[id])
	if TrapCues.NAMES.has(id):return str(TrapCues.NAMES[id])
	if SchoolPresentation.NAMES.has(id):return str(SchoolPresentation.NAMES[id])
	return {"200022":"先天愈伤术","200005":"神兵护法","760023":"雷刃式 · 试演","100003":"御剑术","100001":"飞仙剑阵","100008":"剑气千秋","300077":"天魔血煞","6100003":"彗星乱舞","6102319":"强力打击","6100320":"幻影分身击","6101173":"魔眼催眠","6101364":"春风拂体","6100321":"圣光束缚","6101360":"绝命撕咬"}.get(id,id)
func _process(dt:float):
	if not graph_ready:return
	if _present_managed and present_gate.active:
		var old_epoch=present_gate.epoch
		present_gate.step(dt)
		if not present_gate.blocked():presentation_opened.emit(old_epoch)
	if entry_motion.active:
		if Time.get_ticks_msec()-entry_started>=780:finish_entry()
		else:
			var p=entry_motion.step(dt)
			if entry_motion.active and entry_motion.visible_pose(p):apply_entry(p)
			else:finish_entry()
	if hover_target!="" and _target_mode()!="aim":_clear_hover()
	var dirty:=false
	if title_time>0:title_time-=dt;dirty=true
	if not trap_path_feedback.is_empty():
		trap_path_feedback.age=float(trap_path_feedback.age)+dt;dirty=true
		if float(trap_path_feedback.age)>1.2:trap_path_feedback.clear()
	for i in range(tips.size()-1,-1,-1):
		tips[i].age+=dt;dirty=true
		if tips[i].age>.88:tips.remove_at(i)
	if dirty and is_instance_valid(marks):marks.queue_redraw()
func _draw():
	if not graph_ready or not tex_flags.get("fallback",false):return
	draw_rect(Rect2(Vector2.ZERO,size),Color("#263d3d"))
	for i in range(14):
		var y:float=size.y*(.24+float(i*i)/235.)
		draw_line(Vector2(0,y),Vector2(size.x,y),Color("#47605a"),1,true)
	for i in range(-6,10):
		draw_line(Vector2(size.x*.5,size.y*.16),Vector2(size.x*(i*.28),size.y),Color("#435a53"),1,true)
func _oval(can:Node2D,p:Vector2,rx:float,ry:float,color:Color,stroke:=false)->void:
	var dots:=PackedVector2Array()
	for k in 41:
		var a=TAU*k/40.;dots.append(p+Vector2(cos(a)*rx,sin(a)*ry))
	if stroke:can.draw_polyline(dots,color,1.5,true)
	else:can.draw_colored_polygon(dots.slice(0,-1),color)
func _text(c:Node2D,p:Vector2,txt:String,sz:int,col:Color,center:bool=false):
	var f:=get_theme_default_font()
	if center:p.x-=f.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x*.5
	c.draw_string_outline(f,p,txt,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,3,Color(.025,.07,.055,.76))
	c.draw_string(f,p,txt,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,col)
func paint(c:Node2D,front:bool):
	var w:=size.x;var h:=size.y;var mode:=_target_mode();var aiming:=mode in ["aim","catch"] and not legal.is_empty()
	if w<40 or h<40:return
	if not front:
		var cell_size=Vector2(w/TrapGrid.COLS,h/TrapGrid.ROWS)
		if aiming and legal[0].begins_with("cell:"):
			for id in legal:
				var p=_foot(id);var hot=id==hover_target or id==selected
				c.draw_rect(Rect2(p-cell_size*.5+Vector2.ONE,cell_size-Vector2.ONE*2.),Color(.3,.75,.8,.22 if hot else .08))
				c.draw_rect(Rect2(p-cell_size*.5+Vector2.ONE,cell_size-Vector2.ONE*2.),GOLD if hot else Color(.55,.8,.86,.72),false,2. if hot else 1.)
				if hot:
					var t=TrapGrid.coords(id);_text(c,p+Vector2(0,5),"空地 %d,%d"%[t.x,t.y],12,GOLD,true)
		var ob:Dictionary=source_state.get("local_field_obstacle",{})
		if int(ob.get("hp",0))>0:
			var loc=TrapGrid.coords(str(ob.cell))
			if TrapGrid.valid(loc):
				var p=TrapGrid.normalized(loc)*size;var box=Rect2(p-cell_size*.5+Vector2.ONE*2.,cell_size-Vector2.ONE*4.)
				c.draw_rect(box,Color(.22,.15,.07,.45));c.draw_rect(box,Color("#f4c574"),false,2.);_text(c,p+Vector2(0,4),"障 "+str(ob.hp),12,Color("#ffdc89"),true)
		for cell in source_state.get("traps",{}):
			var tr=source_state.traps[cell];var p=_foot(cell);var color=Color("#8bdbfb") if tr.skill=="501224" else Color("#efb05e")
			var d=minf(cell_size.x,cell_size.y)*.29
			c.draw_rect(Rect2(p-Vector2(d,d),Vector2(d,d)*2.),Color(.12,.16,.19,.48));c.draw_rect(Rect2(p-Vector2(d,d),Vector2(d,d)*2.),color,false,2.)
			var left=maxi(0,int(tr.ends_round)-int(source_state.get("round",0)))
			_text(c,p+Vector2(0,5),("冰" if tr.skill=="501224" else "炎")+str(left),14,color,true)
	if front and not trap_path_feedback.is_empty():
		var points=PackedVector2Array()
		for cell in trap_path_feedback.cells:points.append(_trap_point(str(cell)))
		var color=Color("#e6ba69") if trap_path_feedback.cancelled else Color("#9ac9ad")
		if points.size()>1:c.draw_polyline(points,color,2.0,true)
		for pos in points:c.draw_circle(pos,3.,color)
		if not points.is_empty():_text(c,points[-1]+Vector2(0,-8),"本机实际路径"+(" · 中止" if trap_path_feedback.cancelled else ""),13,color,true)
	if front:
		_text(c,Vector2(w*.5,maxf(29,h*.115)),"第 %d 回合"%int(source_state.get("round",1)),21,Color("#88f4dc"),true)
		c.draw_rect(Rect2(0,h-29,w,29),Color(.035,.12,.11,.81))
		var footer:="战斗场景 %s · %s · 本机选景"%[scenery.get("id",""),scenery.get("title","")] if not tex_flags.get("fallback",false) else "训练格 · %s"%scenery.get("error","未载入原场景")
		if not tex_flags.get("fallback",false) and not scenery.get("paired",false):footer+=" · 仅网格，缺战图表"
		if not starter_faces.is_empty():footer+="   ◇ 原生宠：原头像代演（非原动作）"
		if hunt_face_count>0:footer+="   ◇ 目标外观 · 原头像（非原动作）"
		if missing_units>0:footer+="   ◇ 训练棋子 %d"%missing_units
		_text(c,Vector2(12,h-9),footer,12,Color("#d5e7cb"))
		if display_battle_hint and title_time>0 and not toast.is_empty():
			var f=get_theme_default_font();var sw=f.get_string_size(toast,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x
			c.draw_rect(Rect2(w*.5-sw*.5-12,53,sw+24,25),Color(.06,.15,.14,.87));_text(c,Vector2(w*.5,72),toast,16,GOLD,true)
	for u in source_state.get("units",[]):
		var id:String=u.id;var p:=_foot(id);var hh:=_height(id);var is_turn:bool=id==source_state.get("actor","");var is_sel:bool=id==hover_target if aiming else (id==selected and mode=="list")
		var color:=JADE if u.side=="ally" else ROSE
		if not front:
			_oval(c,p+Vector2(0,2),hh*.30,hh*.086,Color(0,.08,.06,.38))
			if is_sel or (aiming and id in legal):
				_oval(c,p,hh*.38,hh*.12,GOLD if is_sel else Color("#98ebec"),true)
				if is_sel:
					_oval(c,p,hh*.43,hh*.15,GOLD,true)
					for side in [-1.,1.]:
						var q:=p+Vector2(float(side)*(hh*.43+3.),0)
						c.draw_colored_polygon(PackedVector2Array([q,q+Vector2(side*7.,-4),q+Vector2(side*7.,4)]),GOLD)
			continue
		if hunt_faces.has(id) or starter_faces.has(id):
			var tex=hunt_faces.get(id,starter_faces.get(id))
			var d:=minf(hh*.84,w*.125);var rc=Rect2(p-Vector2(d*.5,d+3),Vector2(d,d))
			c.draw_rect(rc.grow(2),Color("#d4b471"));c.draw_rect(rc,Color("#393942"))
			c.draw_texture_rect(tex,rc,false,Color.WHITE if u.hp>0 else Color(.48,.48,.48,.75))
		elif not loaded.get(id,false):
			var fp:=p-Vector2(0,hh*.38)
			var diamond:=PackedVector2Array([fp+Vector2(0,-hh*.26),fp+Vector2(hh*.16,-hh*.04),fp+Vector2(hh*.1,hh*.22),fp+Vector2(-hh*.1,hh*.22),fp+Vector2(-hh*.16,-hh*.04)])
			c.draw_colored_polygon(diamond,Color("#294944") if u.side=="ally" else Color("#583d3b"));diamond.append(diamond[0]);c.draw_polyline(diamond,color,2.,true)
			_text(c,fp+Vector2(0,7),str(u.name).left(1),20,color,true)
		var dense:bool=u.side=="enemy" and _seat_heights.has("enemy6")
		var z:=clampf(w/1000.,.72,1.05);var bw:=(48. if dense else 56.)*z;var y:=maxf(26,p.y-hh-2)
		var bar=Rect2(p.x-bw*.5,y,bw,5)
		c.draw_rect(bar.grow(1),Color("#251e2c"))
		c.draw_rect(bar,Color("#562c3c"))
		var life:=clampf(float(u.hp)/maxf(u.max_hp,1),0,1)
		c.draw_rect(Rect2(bar.position,Vector2(bw*life,bar.size.y)),Color("#ff586b"))
		c.draw_line(bar.position+Vector2(0,1),bar.position+Vector2(bw*life,1),Color("#ffb1bc"),1)
		# This is an explicit local text status, not a missing original sleep particle.
		var state_labels=[]
		var native_art_label=preload("res://game/native_divine_art.gd").label(u)
		if native_art_label!="":state_labels.append(native_art_label)
		var venom_label=preload("res://game/pet_venom_art.gd").label(u)
		if venom_label!="":state_labels.append(venom_label)
		var fortitude_label=preload("res://game/pet_fortitude_art.gd").label(u)
		if fortitude_label!="":state_labels.append(fortitude_label)
		var star_melee_label=preload("res://game/pet_star_melee.gd").label(u)
		if star_melee_label!="":state_labels.append(star_melee_label)
		var rend_label=preload("res://game/pet_star_bite.gd").label(u)
		if rend_label!="":state_labels.append(rend_label)
		var batch_label=preload("res://game/pet_batch_art_effects.gd").label(u)
		if batch_label!="":state_labels.append(batch_label)
		var thorn_label=preload("res://game/pet_thorns_art.gd").label(u)
		if thorn_label!="":state_labels.append(thorn_label)
		if int(u.get("local_tempering",{}).get("tier",0))>0:state_labels.append("本机纹%d"%int(u.local_tempering.tier))
		var resist=preload("res://game/sleep_draughts.gd");var short=[]
		for group in resist.GROUPS:
			if not u.has(resist.unit_key(group)):continue
			var sr=resist.record(u,int(source_state.get("round",0)),group)
			if not sr.is_empty():short.append({"sleep":"眠","stone":"石","confusion":"乱","poison":"毒","ice":"冻"}[group]+"+%d"%int(sr.points))
		if not short.is_empty():state_labels.append("抗"+"/".join(short))
		if int(u.get("shura_sleep",0))>0 and not SecondarySchool.SLEEP_STATUS.has(str(u.get("shura_sleep_id","300526"))):state_labels.append("眠%d"%int(u.shura_sleep))
		if u.get("tianlei_charge",{}) is Dictionary and int(u.get("tianlei_charge",{}).get("ready",0))>0:state_labels.append("蓄")
		state_labels.append_array(SecondarySchool.support_status(u))
		var family=SecondarySchool.family_label(u)
		if not family.is_empty():state_labels.append(family)
		for tk in ["trap_frozen","trap_burning"]:
			var tr=u.get(tk,{})
			if tr is Dictionary and int(tr.get("turns",0))>0 and TrapCues.record(tr,trap_recipes):state_labels.append(("冰%d" if tk=="trap_frozen" else "炎%d")%int(tr.turns))
		var actual_controls=SecondarySchool.control_states(u)
		for control_id in actual_controls:state_labels.append({"stone":"石%d","confusion":"乱%d","sleep":"眠%d"}[SecondarySchool.control_type(control_id)]%actual_controls[control_id])
		if u.hp>0 and not state_labels.is_empty():_text(c,Vector2(bar.end.x+4,bar.position.y+5)," ".join(state_labels),11,Color("#ded0ff"))
		var nm:=str(u.name) if u.hp>0 else str(u.name)+" · 倒"
		var base:=p+Vector2(0,maxf(14,h*.025));var fs:=maxi(11 if dense else 12,roundi((12. if dense else 14.)*z))
		if is_sel and aiming:
			nm="目标 · "+nm
			var tw:=get_theme_default_font().get_string_size(nm,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x
			c.draw_rect(Rect2(base-Vector2(tw*.5+5,fs),Vector2(tw+10,fs+5)),Color(.13,.09,.055,.94))
		if display_names or (is_sel and aiming):_text(c,base,nm,fs,GOLD if is_sel else (color if u.hp>0 else Color.LIGHT_GRAY),true)
		if is_turn and u.hp>0 and str(source_state.get("result","")).is_empty():
			var tip=Vector2(p.x,y-7)
			c.draw_colored_polygon(PackedVector2Array([tip+Vector2(-6,-16),tip+Vector2(6,-16),tip+Vector2(6,-10),tip+Vector2(11,-10),tip,tip+Vector2(-11,-10),tip+Vector2(-6,-10)]),Color("#ff7073"))

	if front:
		for pop in tips:
			var p:=(_trap_point(pop.id) if str(pop.id).begins_with("cell:") else _chest(pop.id))+Vector2(pop.offset,-8.-pop.age*45.)
			var col:Color=pop.color;col.a=clampf((.88-float(pop.age))/.30,0,1)
			_text(c,p,str(pop.text),22,col,true)
func _exit_tree()->void:
	invalidate_presentation()
	# The main scene removes the stage before queue_free; do not wait for another frame.
	if is_instance_valid(sk_fx) and is_instance_valid(sk_fx.audio):
		sk_fx.clear_fx()
		sk_fx.audio.shutdown()

func diagnostics()->Dictionary:
	return {"battle_scenery":scenery.duplicate(true),"original_stage":not tex_flags.get("fallback",true) if tex_flags.has("fallback") else not bg_meshes.is_empty(),"geometry":bg_meshes,"avatars":loaded,"avatar_sources":actor_sources,"fx_ready":tex_flags.get("fx",false),"bgm":_music_ok,"fx_shown":sk_fx.issued_fx if sk_fx!=null else 0,"sounds":sk_fx.issued_sounds if sk_fx!=null else 0}
