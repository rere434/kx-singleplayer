extends Control
## Exploration / physical map viewport. No scene asset is kept in this repository.
signal quest_journal_requested
signal encounter_requested
signal manual_walked(cell:Vector2i)
signal source_quest_requested(logical_map:String,npc_id:String,cell:Vector2i)
signal map_changed(id:String)
signal avatar_travelled_to(point:Vector2) # Actual travelled path, including cell corners crossed within a frame.
signal notice(text:String)

const Source=preload("res://world/source_reader.gd")
const LABELS={"bamboo":"竹林","southgate":"南门 · southgate","hou-pk01":"演武场 · hou-pk01","5topure05-01":"洞窟 · 5topure05-01"}
const FIXTURE="fixture"
const DIRS=[Vector2i(1,0),Vector2i(0,1),Vector2i(-1,0),Vector2i(0,-1),Vector2i(1,1),Vector2i(-1,-1),Vector2i(-1,1),Vector2i(1,-1)]
var _s=Source.new()
var _m:Dictionary={}
var _root:=""
var _extra:=""
var _available:=PackedStringArray()
var _map_names:Dictionary={}
var _map_names_ready:=false
var _cell:=Vector2i.ZERO
var _feet:=Vector2.ZERO
var _entry:=Vector2i.ZERO
var _spawn:=Vector2i.ZERO
var _route:Array[Vector2i]=[]
var _route_manual:=false
var _on_arrival:=false
var _camera:=Vector2.ZERO
var _zoom:=1.1
var _walk:=false
var _face:=1
var _avatar_index:=0
var _actor:Node2D
var _actor_keys=["player_0001","player_0003"]
var _right_hand_modes:Dictionary={}
var _appearance_root:=""
var _formal_appearance:=false
var _ghoststep_provider:Callable
var _ghoststep_pct:=0
var _ghoststep_check_elapsed:=0.
func set_ghoststep_provider(reader:Callable)->void:
	_ghoststep_provider=reader;refresh_ghoststep()
func refresh_ghoststep()->void:
	_ghoststep_pct=0
	if _ghoststep_provider.is_valid() and _formal_appearance and not _tour and _m.get("external",false):
		var pct=_ghoststep_provider.call(_actor_keys[_avatar_index])
		if pct is int and pct in range(0,101):_ghoststep_pct=pct
func ghoststep_pct()->int:return _ghoststep_pct if _formal_appearance and not _tour and _m.get("external",false) else 0
func walk_speed()->float:return 190.*(1.+ghoststep_pct()*.01)
func set_actor_hands(source:String,modes:Dictionary)->void:
	_appearance_root=source
	_right_hand_modes=modes.duplicate(true);_formal_appearance=true
func actor_hand(id:String)->String:
	if not _formal_appearance:return "demo"
	if _appearance_root!=_root:return ""
	return str(_right_hand_modes.get(id,""))
var _plane:Node2D
var _daylight
var _daylight_tint:Color=Color.WHITE
var emote_catalog=preload("res://world/role_emote_catalog.gd").new()
var emote_ms=0.
var emote_receipt={}
func do_emote(code:int)->Dictionary:
	var row=emote_catalog.proof(self,code)
	if not row.ok:return row
	if not _actor.start_emote(code,row.group):return {"ok":false,"why":"原动作未能播放"}
	emote_ms=float(row.frames)/_actor.FPS;emote_receipt=row;notice.emit(row.label);return row
func end_emote():
	if emote_ms>0 and is_instance_valid(_actor) and str(_actor.action).begins_with("emote:"):_actor.set_action("idle")
	emote_ms=0.
var _jump_catalog
var _jump_audio:AudioStreamPlayer
var _jump_active=false
var _jump_start_ms=0
var _jump_elapsed=0.
var _jump_plan={}
var _jump_receipt={}
const Jump=preload("res://world/jump_catalog.gd")
var _demo_marker:Polygon2D
var _mini:=false
var _full_hud:=false
var _show_grid:=false
var _ready_count:=0
var _ref_count:=0
var _current_id:=""
var _notice:=""
var _avatar_enabled:=true
var _label:Label
var _caption:Label
var _quest_tag:Label
var _poi_button:Button
var _poi_talk:Button
var _poi_npc:=""
var _poi_dialog:AcceptDialog
var _poi_cell:=Vector2i(-1,-1)
var _poi_label:=""
var _poi_domain:=""
var _quest:=Vector2i(-1,-1)
var _quest_note:=""
var _direction_wait:=0.0
var _reachable:=0
var _scene_fx=preload("res://world/map_scene_effects.gd").new()
var _cover_strips=preload("res://world/map_covers.gd").new()
var _epoch:=0.0
var _tile_water=preload("res://world/original_water.gd").new()
func tile_water_status()->Dictionary:return _tile_water.status.duplicate(true)
var _route_end:=Vector2i(-1,-1)
var sword_flight
func flying()->bool:return is_instance_valid(sword_flight) and sword_flight.active
var _occupied:=false
var _travel_key:=""
var _arrival_domain:="" # Set only when landing, never by choosing a source gate or map pointer.
var _travel_domain:=""
var _merchant:Node
func set_merchant_host(h:Node)->void:_merchant=h
func native_shop_marker(domain:String,id:String,cell:Vector2i)->bool:
	var bulk=find_child("BulkNativeQuest",true,false)
	if bulk!=null and bulk.pending_at():return _request_original_dialogue()
	var production=get_node_or_null("NativeProductionHost")
	if production!=null and production.verified_marker(domain,id,cell):return true
	return is_instance_valid(_merchant) and _merchant.has_method("verified_marker") and _merchant.verified_marker(domain,id,cell)
func _merchant_open()->bool:
	var production=get_node_or_null("NativeProductionHost")
	return (production!=null and production.blocked()) or (is_instance_valid(_merchant) and bool(_merchant.blocked()))
var _auxiliary_move_guard:Callable
var _travel_gate:Callable
var _travel_persist:Callable
var _prepared_gate:Dictionary={}
var _travel_issue:=""
var _loaded_dmap:=""
const NativeGate=preload("res://world/native_gate.gd")
var _ready_play:=false
var _tour:=false

func _ready() -> void:
	clip_contents=true
	focus_mode=Control.FOCUS_CLICK
	mouse_filter=Control.MOUSE_FILTER_STOP
	_plane=Node2D.new()
	_plane.name="WorldDepth"
	_plane.y_sort_enabled=true
	add_child(_plane)
	_jump_audio=AudioStreamPlayer.new();_jump_audio.bus=preload("res://runtime/player_preferences.gd").bus_name("KXSound");_jump_audio.name="OriginalJumpSound";add_child(_jump_audio)
	_daylight=preload("res://world/native_daylight.gd").new();add_child(_daylight);_daylight.setup(self)
	if not _root.is_empty():_daylight.configure(_root)
	_label=Label.new()
	_label.name="MapSourceLabel"
	_label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_label.add_theme_font_size_override("font_size",15)
	_label.add_theme_constant_override("outline_size",4)
	_label.add_theme_color_override("font_outline_color",Color("16232be8"))
	_label.position=Vector2(16,12)
	add_child(_label)
	_caption=Label.new()
	_caption.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_caption.add_theme_font_size_override("font_size",13)
	_caption.add_theme_constant_override("outline_size",3)
	_caption.add_theme_color_override("font_outline_color",Color("13242a"))
	add_child(_caption)
	_quest_tag=Label.new()
	_quest_tag.name="QuestMarker"
	_quest_tag.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_quest_tag.add_theme_font_size_override("font_size",13)
	_quest_tag.add_theme_color_override("font_color",Color("ffe19a"))
	var tag_bg:=StyleBoxFlat.new()
	tag_bg.bg_color=Color("2e2419e6")
	tag_bg.corner_radius_top_left=4
	tag_bg.corner_radius_top_right=4
	tag_bg.corner_radius_bottom_left=4
	tag_bg.corner_radius_bottom_right=4
	tag_bg.content_margin_left=6
	tag_bg.content_margin_right=6
	tag_bg.content_margin_top=2
	tag_bg.content_margin_bottom=2
	_quest_tag.add_theme_stylebox_override("normal",tag_bg)
	_quest_tag.hide()
	add_child(_quest_tag)
	_poi_button=Button.new()
	_poi_button.name="OriginalMapGuide"
	_poi_button.text="原图路标 [O]"
	_poi_button.add_theme_font_size_override("font_size",13)
	_poi_button.tooltip_text="只读本机地图 ID、NPC 图标、导航点与路线证据"
	_poi_button.pressed.connect(open_poi_view)
	add_child(_poi_button)
	_poi_talk=Button.new()
	_poi_talk.name="OriginalMapTalk"
	_poi_talk.add_theme_font_size_override("font_size",13)
	_poi_talk.tooltip_text="定位不算抵达。步行到蓝色任务 NPC 的原格或相邻可走格，然后按 F。"
	_poi_talk.pressed.connect(request_source_quest)
	add_child(_poi_talk)
	_poi_talk.hide()
	resized.connect(_update_view)
	_ready_play=true
	if not _m.is_empty(): _rebuild_nodes()

func set_fullscreen_hud(on:bool)->void:
	_full_hud=on
	_label.visible=not on;_caption.visible=not on;_poi_button.visible=not on and not _tour
	_update_view()

func set_avatar_enabled(enabled:bool)->void:
	_avatar_enabled=enabled
	if _ready_play and not _m.is_empty():_rebuild_nodes()

func set_supplement_root(path:String)->void:
	_extra=path
	if not _m.is_empty():setup(_root,_current_id)

func setup(root_path:String="",map_id:String="bamboo")->bool:
	_map_names={};_map_names_ready=false
	_tour=false
	_root=root_path;_jump_catalog=null;emote_catalog.open(_root)
	_s.open(_root,_extra)
	if is_instance_valid(_daylight):_daylight.configure(_root)
	_available=_s.ids()
	if not _available.has(map_id) and not _available.is_empty() and map_id!=FIXTURE:map_id=_available[0]
	if _available.is_empty():map_id=FIXTURE
	return switch_map(map_id)

# New-slot preflight uses the same decoder that draws the ground; a named but corrupt file does not qualify.
func has_viewable_source_terrain()->bool:
	if not _m.get("external",false):return false
	var checked:Dictionary={}
	for lay in _m.get("layers",[]):
		for value in lay.get("files",{}).values():
			var path=str(value)
			if path.is_empty() or checked.has(path):continue
			checked[path]=true
			if _s.texture(path)!=null:return true
			# Bound UI latency on an installation with thousands of broken tile files.
			if checked.size()>=64:return false
	return false

func map_caption(id:String,domain:String="")->String:
	if LABELS.has(id):return LABELS[id]
	if id==FIXTURE:return "练习庭"
	if _root.is_empty():return id
	if not _map_names_ready:
		var lib=preload("res://world/map_library.gd").new();lib.build(_root,_extra)
		for key in lib.rows:
			if lib.rows[key].present:_map_names[key]=lib.rows[key].domains
		_map_names_ready=true
	var titles=[];var rows=_map_names.get(id,[])
	for row in rows:
		if row.id==domain and row.name!="":return row.name
		if row.name!="" and not row.name in titles:titles.append(row.name)
	if titles.is_empty():return id
	return titles[0]+(" · "+str(rows.size())+"域" if rows.size()>1 else "")
func list_maps()->Array[Dictionary]:
	var out:Array[Dictionary]=[]
	for id in _available:
		out.append({"id":id,"name":map_caption(id),"availability":"DMAP 在所选根 / 进入后核对图块"})
	if out.is_empty():out.append({"id":FIXTURE,"name":"练习庭 · 原创占位","availability":"没有读到外部地图；不是原作地图"})
	return out

func set_auxiliary_move_guard(guard:Callable)->void:_auxiliary_move_guard=guard
# Shared entry for any later actual ride/cloud movement; no effect on walk/native gate.
func auxiliary_move_reason(kind:String)->String:
	return str(_auxiliary_move_guard.call(kind)) if _auxiliary_move_guard.is_valid() else ""
func set_travel_gate(may_enter:Callable)->void:_travel_gate=may_enter
func set_travel_persist(writer:Callable)->void:_travel_persist=writer
func _reject_gate(text:String,changed:bool=false)->bool:
	_travel_issue=text;notice.emit(text)
	if changed and is_instance_valid(_poi_dialog):_poi_dialog._loaded=false
	return false
func switch_map(id:String)->bool:return _install_map(id,Vector2i(-1,-1),"")
func has_local_encounter()->bool:return not _tour and (_current_id==FIXTURE or LABELS.has(_current_id))
# Isolated visitor: no host/profile, no original quests or map gates, no synthetic encounter at all.
func install_tour(check)->bool:
	if check==null or check.phase!="ready" or check.raw.get("id","")!=check.id or check.start.x<0 or not check.unchanged():return false
	_tour=true;_s=check.reader;_root=_s.root;_extra=_s.extra;_available=PackedStringArray([check.id])
	return _install_map(check.id,check.start,"",check.raw)
func _install_map(id:String,landing:Vector2i,domain:String,prepared:Dictionary={},commit:Callable=Callable(),prepared_reader=null,expected_local_digest:String="",keep_canonical:bool=false)->bool:
	if _jump_active or flying():notice.emit("在空中，先落地再转场。");return false
	if id!=FIXTURE and not _available.has(id):return false
	var result:Dictionary=prepared
	if result.is_empty():
		if id==FIXTURE:result=_synthetic()
		elif not LABELS.has(id):
			var audit=preload("res://world/map_terrain_check.gd").new();audit.begin(_s,id)
			while audit.phase=="checking":audit.step(1024,100000)
			if audit.phase!="ready":notice.emit(audit.why);return false
			result=audit.raw
			if landing==Vector2i(-1,-1):landing=audit.start
		else:result=_s.read_map(id)
	if result.has("error"):
		notice.emit(result.error)
		return false
	if landing!=Vector2i(-1,-1):
		# Check the requested original cell before replacing the current world.
		var x=landing.x;var y=landing.y
		if x<0 or y<0 or x>=result.cols or y>=result.rows or result.grid[y*int(result.cols)+x]==0:return false
		var neighbor=false
		for step in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var n=landing+step
			if n.x>=0 and n.y>=0 and n.x<result.cols and n.y<result.rows and result.grid[n.y*int(result.cols)+n.x]!=0:neighbor=true
		if not neighbor:return false
	if keep_canonical:
		# Local stations preserve the ordinary entry and must share canonical connectivity.
		var normal=Vector2i(int(result.cols/2),int(result.rows/2))
		if expected_local_digest=="" or prepared_reader==null or preload("res://game/local_travel.gd").path(result,normal,landing).is_empty():return false
	# At a prepared native landing the exact DMAP cell and a neighbour are already validated.
	# Commit before replacing any visual or logical scene state. It is the only fallible operation thereafter.
	var use_reader=_s if prepared_reader==null else prepared_reader
	var dmap=use_reader.locate("map/map/"+id+".dmap") if id!=FIXTURE else ""
	var digest=FileAccess.get_sha256(dmap) if dmap!="" else ""
	if commit.is_valid():
		var required_digest=expected_local_digest if expected_local_digest!="" else str(_prepared_gate.get("target_digest",""))
		if digest=="" or (required_digest!="" and digest!=required_digest):return _reject_gate("原目标地图刚刚变更或不可读，未写档。",true)
		var saved=commit.call()
		if not (saved is bool and saved) and not (saved is Dictionary and saved.get("ok",false)==true):
			return _reject_gate(str(saved.get("message","转场存档未通过，留在原地。")) if saved is Dictionary else "转场存档未通过，留在原地。")
	_s=use_reader;_s.clear_textures();_loaded_dmap=digest
	_prepared_gate={}
	_travel_domain=domain;_arrival_domain=domain;_travel_key=""
	_quest=Vector2i(-1,-1)
	_quest_note=""
	_poi_cell=Vector2i(-1,-1)
	_poi_label=""
	_poi_npc=""
	_poi_domain=""
	if _poi_dialog:_poi_dialog.hide()
	_m=result
	if id!=FIXTURE:_m.minimap=_s.memo_minimap.binding(_s,id,domain).path
	_tile_water.open(_s,_m.layers)
	_current_id=id
	_ref_count=0
	_ready_count=0
	for lay in _m.layers:
		_ref_count+=int(lay.total)
		_ready_count+=int(lay.present)
	var midpoint:=Vector2i(int(_m.cols)/2,int(_m.rows)/2)
	_spawn=_nearest(midpoint) if landing==Vector2i(-1,-1) or keep_canonical else landing
	if _spawn.x<0:
		notice.emit("该地图没有已识别的可达格")
		return false
	_keep_component(_spawn)
	var dest:=_spawn+Vector2i(-1,-5)
	_entry=_nearest(dest)
	if _entry==_spawn or _entry.x<0:
		_entry=_nearest(_spawn+Vector2i(3,2))
	if not has_local_encounter():_entry=Vector2i(-1,-1)
	_cell=landing if keep_canonical else _spawn
	_feet=_xy(_cell)
	_route.clear();_route_manual=false
	_route_end=Vector2i(-1,-1)
	_on_arrival=false
	_occupied=false
	_zoom=1.1
	_epoch=0
	_notice="原创练习场 · 未读取原作地图" if id==FIXTURE else "外部原图块 %d/%d · 静态摆件 %d/%d" % [_ready_count,_ref_count,_m.objects_found,_m.object_refs]
	if _ready_count<_ref_count:_notice+=" · 缺图处保留暗底"
	if _tile_water.status.state=="animated":_notice+=" · 原水面45帧（本机帧速）"
	elif int(_tile_water.status.placements)>0 and _tile_water.status.get("first",false):_notice+=" · 原水面静帧（动画未开启或未齐）"
	if _m.get("supplement_count",0)>0:_notice+=" · 补充目录 %d 件"%_m.supplement_count
	if _ready_play:
		_rebuild_nodes()
		if int(_scene_fx.audit.get("shown",0))>0:_notice+=" · 原素材场景特效 %d/%d（%s）"%[_scene_fx.audit.shown,_scene_fx.audit.declared,"本机古洞定位预览" if str(_scene_fx.audit.placement).begins_with("cave_") else "本机双点标定"]
	_update_view()
	map_changed.emit(id)
	notice.emit(_notice)
	return true

func _synthetic()->Dictionary:
	var w:=22
	var h:=20
	var mask:=PackedByteArray()
	mask.resize(w*h)
	for y in range(2,h-2):
		for x in range(2,w-2):
			mask[y*w+x]=int(not (x in [6,7] and y>7 and y<15) and not (y==6 and x>10 and x<16))
	return {"id":FIXTURE,"cols":w,"rows":h,"grid":mask,"walkable":mask.count(1),"picture":Vector2(1152,640),"origin":Vector2(556,-6),"step":Vector2(27,14),"layers":[],"props":[],"object_refs":0,"objects_found":0,"minimap":"","external":false}

func _valid(g:Vector2i)->bool:
	return g.x>=0 and g.y>=0 and g.x<int(_m.cols) and g.y<int(_m.rows) and _m.grid[g.y*int(_m.cols)+g.x]!=0

## This is a passive hint, never a navigation command or interaction hotspot.
## Only accepts cells inside the current spawn-connected movement component.
func set_quest_cell(cell:Variant, note:String="")->bool:
	var old:=_quest
	var old_note:=_quest_note
	_quest=Vector2i(-1,-1)
	_quest_note=""
	var ok:bool=cell==null or (cell is Array and cell.is_empty()) or (cell is String and cell.is_empty())
	if not ok and not _m.is_empty():
		var coords:Array=[]
		if cell is Vector2i or cell is Vector2:
			coords=[cell.x,cell.y]
		elif cell is Array and cell.size()==2:
			coords=cell
		if coords.size()==2 and (coords[0] is int or coords[0] is float) and (coords[1] is int or coords[1] is float):
			var x:=float(coords[0])
			var y:=float(coords[1])
			if x>=0 and x<float(_m.cols) and y>=0 and y<float(_m.rows) and x==floorf(x) and y==floorf(y):
				var at:=Vector2i(int(x),int(y))
				if _valid(at):
					_quest=at
					_quest_note=note.strip_edges().replace("\n"," ").replace("\r"," ").replace("\t"," ").left(14)
					if _quest_note.is_empty():_quest_note="委托地点"
					ok=true
	if old!=_quest or old_note!=_quest_note:_update_view()
	return ok

## Current spawn-connected component; never snaps blocked points onto neighbours.
func is_reachable_cell(cell:Vector2i)->bool:
	return not _m.is_empty() and _valid(cell)

func _nearest(c:Vector2i)->Vector2i:
	if _valid(c):return c
	var best:=Vector2i(-1,-1)
	var delta:=2147483647
	for y in range(_m.rows):
		for x in range(_m.cols):
			if _m.grid[y*int(_m.cols)+x]!=0:
				var d:=(x-c.x)*(x-c.x)+(y-c.y)*(y-c.y)
				if d<delta:
					delta=d
					best=Vector2i(x,y)
	return best

func _keep_component(seed:Vector2i)->void:
	var mask:=PackedByteArray()
	mask.resize(int(_m.cols)*int(_m.rows))
	var q:Array[Vector2i]=[seed]
	mask[seed.y*int(_m.cols)+seed.x]=1
	var i:=0
	while i<q.size():
		var c:=q[i]
		i+=1
		for di in 4:
			var n:Vector2i=c+DIRS[di]
			if _valid(n) and mask[n.y*int(_m.cols)+n.x]==0:
				mask[n.y*int(_m.cols)+n.x]=1
				q.append(n)
	_m.grid=mask
	_reachable=q.size()

func _xy(g:Vector2i)->Vector2:
	return Vector2(_m.origin)+Vector2((g.x-g.y)*float(_m.step.x),(g.x+g.y)*float(_m.step.y))

func _inverse(p:Vector2)->Vector2i:
	var u:Vector2=(p-Vector2(_m.origin))/Vector2(_m.step)
	return Vector2i(roundi((u.x+u.y)*0.5),roundi((u.y-u.x)*0.5))

func _can_step(a:Vector2i,b:Vector2i)->bool:
	if not _valid(b):return false
	var d:=b-a
	if d.x!=0 and d.y!=0:return _valid(a+Vector2i(d.x,0)) and _valid(a+Vector2i(0,d.y))
	return true

func move_to_cell(goal:Vector2i, battle:bool=false, manual:bool=false)->bool:
	refresh_ghoststep()
	if _merchant_open() or _jump_active:return false
	if battle and not has_local_encounter():return false
	if _m.is_empty() or not _valid(goal):return false
	var start:=_cell
	if not _route.is_empty():
		# On new command, continue to nearest legal lattice node; do not tunnel.
		if _feet.distance_to(_xy(_route[0]))<_feet.distance_to(_xy(_cell)):start=_route[0]
	var seen:Dictionary={start:start}
	var queue:Array[Vector2i]=[start]
	var pos:=0
	while pos<queue.size() and not seen.has(goal):
		var c:=queue[pos]
		pos+=1
		for d in DIRS:
			var n:Vector2i=c+d
			if not seen.has(n) and _can_step(c,n):
				queue.append(n)
				seen[n]=c
	if not seen.has(goal):return false
	if start!=goal:end_emote()
	_route.clear()
	var at:=goal
	while at!=start:
		_route.push_front(at)
		at=seen[at]
	if _feet.distance_to(_xy(start))>0.01:_route.push_front(start)
	_route_end=goal
	_route_manual=manual and not battle
	_on_arrival=battle
	if _route.is_empty():_arrived()
	return true

func is_jumping()->bool:return _jump_active
func jump_status()->Dictionary:
	var result=_jump_receipt.duplicate(true);result["active"]=_jump_active
	return result
func _reject_jump(message:String)->bool:
	_jump_receipt={"ok":false,"message":message};notice.emit(message);return false
func jump_to_cell(goal:Vector2i)->bool:
	if _jump_active:return false
	var cargo_block=auxiliary_move_reason("jump")
	if cargo_block!="":return _reject_jump(cargo_block)
	if _merchant_open() or _occupied or not _formal_appearance or _tour or _m.is_empty() or not _m.get("external",false):return _reject_jump("仅真实正式人物站定后可跳跃。")
	if _jump_catalog==null:
		var catalog=Jump.new()
		if not catalog.open(_root):return _reject_jump(catalog.why)
		_jump_catalog=catalog
	if not _jump_catalog.settings.get("enabled",false):return _reject_jump(_jump_catalog.why)
	var route=_jump_catalog.path(self,goal)
	if not route.ok:return _reject_jump(route.message)
	var pose=_jump_catalog.action(_actor)
	if not pose.ok:return _reject_jump(pose.message)
	end_emote()
	if not _actor.play_source_action(Jump.MOTION):return _reject_jump("真实原动作不能播放，未移动人物。")
	_jump_plan=route;_jump_plan["action"]=pose;_jump_start_ms=Time.get_ticks_msec();_jump_elapsed=0.;_jump_active=true
	_walk=false;_route_end=goal;_actor.playing=false;_actor.inspect_frame(0)
	var dest=_xy(goal)
	if absf(dest.x-_feet.x)>.1:_face=1 if dest.x>_feet.x else -1
	_actor.set_facing(_face)
	_jump_audio.stop();_jump_audio.stream=null
	var used_sound=""
	if pose.sound_path!="":
		var clip=AudioStreamWAV.load_from_file(pose.sound_path)
		if clip!=null:
			_jump_audio.stream=clip;_jump_audio.volume_db=float(_jump_catalog.settings.sound_gain_db);_jump_audio.play();used_sound=pose.sound_ref
	_jump_receipt={"ok":true,"map":_current_id,"start":[route.start.x,route.start.y],"target":[goal.x,goal.y],"source":pose.source,"frames":pose.frames,"original_curve":pose.original_curve,"sound_expected":pose.sound_ref,"sound":used_sound,"landed":false,"permission":route.permission,"duration":pose.duration}
	_update_view();return true
func _tick_jump(delta:float):
	# Unlike a reward countdown, a movement clip advances at displayed simulation
	# time. Slow or suspended frames must not teleport the actor through its arc.
	_jump_elapsed+=clampf(delta,0.,.12)
	var pose=_jump_plan.action;var a=clampf(_jump_elapsed/float(pose.duration),0.,1.)
	var start:Vector2i=_jump_plan.start;var target:Vector2i=_jump_plan.target
	# Ground and camera move along the verified segment; vertical lift is entirely
	# the native C3 track, never a second artificial parabola or stretched sprite.
	_feet=_xy(start).lerp(_xy(target),Jump.move_fraction(pose,a))
	var frame=clampi(roundi(a*(int(pose.frames)-1)),0,int(pose.frames)-1)
	if is_instance_valid(_actor) and _actor._last_frame!=frame:_actor.inspect_frame(frame)
	avatar_travelled_to.emit(_feet)
	if a>=1.:
		# Until this atomic landing _cell is the old legal lattice point. No walking
		# event, auto-encounter or quest arrival/reward can fire while airborne.
		_cell=target;_feet=_xy(target);_jump_active=false;_route_end=Vector2i(-1,-1);_jump_receipt.landed=true
		_jump_plan={};_jump_audio.stop();_jump_audio.stream=null
		if is_instance_valid(_actor):_actor.set_action("idle");_actor.playing=true
		notice.emit("已用原动作跳至 (%d,%d)。"%[_cell.x,_cell.y])
	_update_view()

func approach_encounter()->bool:
	if not has_local_encounter():notice.emit("该原图没有配置单机试炼点。");return false
	return move_to_cell(_entry,true)

func _arrived()->void:
	_route_end=Vector2i(-1,-1)
	if _on_arrival:
		_on_arrival=false
		if not _occupied:
			_occupied=true
			encounter_requested.emit()

func resume_world()->void:
	_occupied=false
	_on_arrival=false
	_route.clear();_route_manual=false
	_route_end=Vector2i(-1,-1)
	_feet=_xy(_cell)
	_update_view()

func _rebuild_nodes()->void:
	end_emote()
	for n in _plane.get_children():
		_plane.remove_child(n)
		n.queue_free()
	_actor=null
	_demo_marker=null
	# Original scenery follows character depth. Pivot interpretation, like
	# projection, is an approximation until compared with the original client.
	_cover_strips.reset();_cover_strips.registration.start(_loaded_dmap)
	for data in _m.props:_cover_strips.attach(_s,data,_plane,_xy(data.at),_m.layers[-1] if not _m.layers.is_empty() else {})
	_cover_strips.registration.images.clear()
	_scene_fx.start(_s,_m,_loaded_dmap,_plane)
	if _avatar_enabled and not _root.is_empty() and ResourceLoader.exists("res://units/unit_avatar.gd"):
		var sc:Script=load("res://units/unit_avatar.gd")
		if sc and sc.can_instantiate():
			_actor=sc.new()
			_plane.add_child(_actor)
			if _actor.configure(_root,_actor_keys[_avatar_index],"idle",actor_hand(_actor_keys[_avatar_index])):
				_actor.set_height_px(88)
			else:
				_plane.remove_child(_actor)
				_actor.queue_free()
				_actor=null
	if not _actor:
		_demo_marker=Polygon2D.new()
		_demo_marker.polygon=PackedVector2Array([Vector2(-8,-10),Vector2(0,-23),Vector2(8,-10),Vector2(0,-4)])
		_demo_marker.color=Color("fff0a8")
		_plane.add_child(_demo_marker)
	_walk=false
	_update_view()

func leader_next()->void:
	if _jump_active or flying():return
	end_emote()
	_avatar_index=1-_avatar_index
	refresh_ghoststep()
	if _actor:
		_actor.configure(_root,_actor_keys[_avatar_index],"walk" if _walk else "idle",actor_hand(_actor_keys[_avatar_index]))
		_actor.set_height_px(88)

func _camera_scale()->float:
	return maxf(0.05,_zoom*maxf(0.74,minf(size.x/1050.0,size.y/610.0)))

func _update_view()->void:
	if _m.is_empty() or not _ready_play:return
	var z:=_camera_scale()
	var ext:=size/(2*z)
	var pic:=Vector2(_m.picture)
	_camera=Vector2(clampf(_feet.x,ext.x,pic.x-ext.x) if ext.x*2<pic.x else pic.x*0.5,clampf(_feet.y,ext.y,pic.y-ext.y) if ext.y*2<pic.y else pic.y*0.5)
	_plane.scale=Vector2.ONE*z
	_plane.position=size*0.5-_camera*z
	if _actor:_actor.position=_feet
	if _demo_marker:_demo_marker.position=_feet
	_label.text=map_caption(_current_id,_arrival_domain)+"   /   "+_notice
	_caption.position=Vector2(16,maxf(0,size.y-27))
	_caption.text="点击地面寻路   ·   Ctrl+左键跳跃   ·   WASD 移动   ·   E 遇敌   ·   M 小地图   ·   G 可走格   ·   滚轮缩放"
	if not has_local_encounter():_caption.text=_caption.text.replace("E 遇敌   ·   ","")
	if _show_grid:_caption.text+="   ·   当前格 (%d,%d)"%[_cell.x,_cell.y]
	_poi_button.position=Vector2(maxf(8,size.x-_poi_button.size.x-12),maxf(0,size.y-_poi_button.size.y-6))
	_poi_talk.visible=not _full_hud and not _poi_npc.is_empty()
	if _poi_talk.visible:
		_poi_talk.disabled=not can_talk_source_quest()
		_poi_talk.text="靠近路标后交谈 [F]" if _poi_talk.disabled else "交谈 [F]"
		_poi_talk.reset_size()
		_poi_talk.position=Vector2(_poi_button.position.x-_poi_talk.size.x-8,_poi_button.position.y)
	_quest_tag.visible=false
	if _quest.x>=0:
		var q:=size*0.5+(_xy(_quest)-_camera)*z
		if Rect2(Vector2.ZERO,size).has_point(q):
			_quest_tag.text="◇ "+_quest_note
			_quest_tag.reset_size()
			_quest_tag.position=Vector2(clampf(q.x-_quest_tag.size.x*0.5,0,maxf(0,size.x-_quest_tag.size.x)),clampf(q.y-27*z-_quest_tag.size.y,0,maxf(0,size.y-_quest_tag.size.y)))
			_quest_tag.visible=not (_mini and _mini_rect().grow(3).intersects(_quest_tag.get_rect()))
	queue_redraw()

func _process(delta:float)->void:
	if _merchant_open():return
	if _m.is_empty() or not _ready_play or not is_visible_in_tree():return
	_epoch+=delta
	_cover_strips.step(_epoch)
	_scene_fx.step(_epoch)
	_ghoststep_check_elapsed+=delta
	if _ghoststep_check_elapsed>=1.:
		_ghoststep_check_elapsed=0.;refresh_ghoststep()
	if flying():sword_flight.step(delta);return
	if _jump_active:_tick_jump(delta);return
	if emote_ms>0:
		if _occupied or not is_instance_valid(_actor) or not str(_actor.action).begins_with("emote:") or emote_ms<=delta:end_emote()
		else:emote_ms-=delta
	if not _occupied:
		_direction_wait-=delta
		var focus:=get_viewport().gui_get_focus_owner()
		if _direction_wait<=0 and not Input.is_key_pressed(KEY_ALT) and (_route.is_empty() or _on_arrival) and not (focus is LineEdit or focus is TextEdit):
			var d:=Vector2(int(Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-int(Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),int(Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))-int(Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)))
			if d!=Vector2.ZERO:
				_direction_wait=0.08
				var choices:=DIRS.duplicate()
				choices.sort_custom(func(a,b):return (_xy(_cell+a)-_xy(_cell)).normalized().dot(d.normalized())>(_xy(_cell+b)-_xy(_cell)).normalized().dot(d.normalized()))
				for v in choices:
					if (_xy(_cell+v)-_xy(_cell)).normalized().dot(d.normalized())<0.52:break
					if _can_step(_cell,_cell+v):
						move_to_cell(_cell+v,false,true)
						break
		var dist:=minf(delta,0.18)*walk_speed()
		while not _route.is_empty() and dist>0:
			var dst:=_xy(_route[0])
			var diff:=dst-_feet
			if absf(diff.x)>0.1:_face=1 if diff.x>0 else -1
			var length:=diff.length()
			if length<=dist:
				_feet=dst
				var previous=_cell
				_cell=_route.pop_front()
				avatar_travelled_to.emit(_feet)
				if _route_manual and _cell!=previous and not _on_arrival:manual_walked.emit(_cell)
				dist-=length
			else:
				_feet+=diff*(dist/length)
				avatar_travelled_to.emit(_feet)
				dist=0
		if _route.is_empty():_arrived()
	var walking:=not _route.is_empty() and not _occupied
	if _actor:
		if walking!=_walk:_actor.set_action("walk" if walking else "idle")
		_actor.set_facing(_face)
		_actor.walk_rate=walk_speed()/190.
	_walk=walking
	_update_view()

func _gui_input(ev:InputEvent)->void:
	if _merchant_open():return
	if _m.is_empty() or _occupied:return
	if _jump_active:accept_event();return
	if ev is InputEventMouseButton and ev.pressed:
		var p:Vector2=ev.position
		if ev.button_index==MOUSE_BUTTON_WHEEL_UP:_zoom=clampf(_zoom*1.15,0.55,2.8)
		elif ev.button_index==MOUSE_BUTTON_WHEEL_DOWN:_zoom=clampf(_zoom/1.15,0.55,2.8)
		elif ev.button_index==MOUSE_BUTTON_LEFT:
			grab_focus()
			var wp:Vector2=_camera+(p-size*0.5)/_camera_scale()
			if _mini and not _full_hud and _mini_rect().has_point(p):wp=(p-_mini_rect().position)/_mini_rect().size*Vector2(_m.picture)
			if ev.ctrl_pressed:
				if _mini and not _full_hud and _mini_rect().has_point(p):_reject_jump("从真实地图选跳跃落点，不作小地图瞬移。")
				else:jump_to_cell(_inverse(wp))
			elif has_local_encounter() and wp.distance_to(_xy(_entry))<26:approach_encounter()
			else:
				var g:=_inverse(wp)
				if not move_to_cell(g,false,true):notice.emit("此处不可通行")
		else:return
		accept_event()
		_update_view()

func _unhandled_key_input(ev:InputEvent)->void:
	if _merchant_open():return
	if not is_visible_in_tree() or _m.is_empty() or _occupied or not ev is InputEventKey or not ev.pressed or ev.echo:return
	if _jump_active:get_viewport().set_input_as_handled();return
	if ev.alt_pressed and ev.keycode==KEY_D and not ev.ctrl_pressed and not ev.shift_pressed and not ev.meta_pressed:
		var focus=get_viewport().gui_get_focus_owner();var panel=get_node_or_null("ExplorationHUD/EmoteControl")
		if panel!=null and emote_catalog.hotkey and not (focus is LineEdit or focus is TextEdit):
			panel.toggle();get_viewport().set_input_as_handled()
		return
	match ev.keycode:
		KEY_E:approach_encounter()
		KEY_G:_show_grid=not _show_grid
		KEY_F:request_source_quest()
		KEY_R:use_source_gate()
		KEY_O:open_poi_view()
		KEY_M:_mini=not _mini
		KEY_TAB:leader_next()
		_:return
	get_viewport().set_input_as_handled()
	_update_view()

func _ensure_poi_dialog()->void:
	if not is_instance_valid(_poi_dialog):
		_poi_dialog=preload("res://world/poi_view.gd").new()
		_poi_dialog.exclusive=true
		add_child(_poi_dialog)
		_poi_dialog.point_chosen.connect(_apply_poi)
		_poi_dialog.route_chosen.connect(prepare_source_gate)

## Verified native task destination only. No crossing maps, dialogue, settlement or teleport on arrival.
func navigate_source_quest(logical_id:String,npc_id:String,cell:Vector2i)->bool:
	if _occupied or _m.is_empty() or not _m.get("external",false) or not is_reachable_cell(cell) or npc_id in ["","0"]:return false
	_ensure_poi_dialog()
	if _poi_dialog._worker!=null:return false
	if not _poi_dialog._loaded or _poi_dialog._root!=_root:
		_poi_dialog.db.load_local(_root);_poi_dialog._root=_root;_poi_dialog._loaded=true
	for r in _poi_dialog.db.cards(self,logical_id):
		if str(r.kind)!="原NPC图标" or str(r.get("npc_id",""))!=npc_id or r.get("quests",[]).is_empty() or not r.reachable:continue
		if r.cell!=[cell.x,cell.y] or not move_to_cell(cell):continue
		_apply_poi(logical_id,cell,str(r.label),npc_id)
		return true
	return false

func open_poi_view()->void:
	if _tour:return
	if _m.is_empty() or _occupied:return
	_travel_key=""
	_ensure_poi_dialog()
	_poi_cell=Vector2i(-1,-1);_poi_label="";_poi_domain="";_poi_npc=""
	_poi_dialog.open_for(self,_root)
	queue_redraw()

func _apply_poi(logical:String,cell:Vector2i,label:String,npc_id:String)->void:
	if is_reachable_cell(cell):
		_travel_key=""
		_poi_cell=cell;_poi_label=label;_poi_domain=logical;_poi_npc=npc_id
		notice.emit("原图路标 / 地图 ID %s · %s (%d,%d)"%[logical,label,cell.x,cell.y])
		queue_redraw()

## The game applies its own story gate; no permission callback means no travel.
func _travel_allowed(id:String)->bool:
	return _travel_gate.is_valid() and bool(_travel_gate.call(id))
func gate_info(logical:String,key:String)->Dictionary:
	if not is_instance_valid(_poi_dialog) or not _poi_dialog._loaded or not _m.get("external",false):return {"ok":false,"reason":"没有本机原地图或路标索引。"}
	var db=_poi_dialog.db
	if key.get_slice("-",0)!=logical or not db.maps.has(logical) or db.maps[logical].physical!=_current_id:return {"ok":false,"reason":"当前图不属于所选逻辑图域。"}
	if not NativeGate.allows_domain(_arrival_domain,logical,db.domains(_current_id)):return {"ok":false,"reason":"本机当前原图域未确定或属于另一实例。需从有证原出口进入，不混用同地景。" }
	var q:Dictionary=db.travel.proof(key)
	if not q.ok:return q
	if not db.maps.has(q.dest_domain):return {"ok":false,"reason":"缺少目标 GameMap.dat 外键。"}
	var target:String=db.maps[q.dest_domain].physical
	if not _available.has(target):return {"ok":false,"reason":"目标 "+target+".dmap 不在本机，不能传送。"}
	if not is_reachable_cell(q.source_cell):return {"ok":false,"reason":"无法走到原来源脚格。"}
	if not _travel_allowed(target):return {"ok":false,"reason":"当前进度不允许进入目标。"}
	q["target"]=target;return q
func prepare_source_gate(logical:String,key:String)->bool:
	var q=gate_info(logical,key)
	if not q.ok or _occupied:return _reject_gate(str(q.get("reason","战斗中不能寻路。")))
	var probe=NativeGate.new().verify(self,logical,key)
	if not probe.ok:return _reject_gate(str(probe.reason),true)
	for field in ["record","source_domain","source_cell","target","dest_domain","dest_cell","destination_record"]:
		if probe.q.get(field)!=q.get(field):return _reject_gate("路线资料已变，请重新打开原图路标。",true)
	if not move_to_cell(probe.q.source_cell):return false
	_apply_poi(logical,probe.q.source_cell,"原路线 · [R] 转场","")
	_prepared_gate=probe.q.duplicate(true)
	_travel_key=key;_travel_domain=logical
	notice.emit("已核对双向切图脚格，走到指定格后按 R 确认，本机才会转场。")
	return true
func use_source_gate()->bool:
	if _jump_active:return false
	if _tour:return false
	if _travel_key=="" or _occupied or not _route.is_empty():return false
	if _prepared_gate.is_empty() or _prepared_gate.source_cell!=_cell or _poi_domain!=_travel_domain or _poi_cell!=_cell or _merchant_open():return false
	if not _travel_allowed(str(_prepared_gate.target)):return _reject_gate("当前进度或写档状态不允许过图。")
	var probe=NativeGate.new().verify(self,_travel_domain,_travel_key)
	if not probe.ok or probe.q!=_prepared_gate:
		_prepared_gate={};_travel_key="";return _reject_gate(str(probe.get("reason","原路线、原图或资料版本已变，请重新核验。")),true)
	var q=probe.q;var destination={"map":q.target,"cell":[q.dest_cell.x,q.dest_cell.y],"leader":_avatar_index,"zoom":1.1,"logical_arrival":q.dest_domain}
	var write=_travel_persist.bind(destination.duplicate(true)) if _travel_persist.is_valid() else Callable()
	if not _install_map(q.target,q.dest_cell,q.dest_domain,probe.raw,write,probe.reader):return false
	notice.emit("已按原表双向锚点本机转场 · 地图 %s (%d,%d)。非原服传送脚本。"%[q.dest_domain,q.dest_cell.x,q.dest_cell.y])
	return true

func can_talk_source_quest(include_singleplayer:bool=true)->bool:
	if _jump_active or flying():return false
	if include_singleplayer and not _tour and not _poi_npc.is_empty():
		var survey=get_node_or_null("SouthgateSurvey");if survey!=null and survey.can_talk_here():return true
		var atlas=get_node_or_null("ExplorationHUD/NativeMapAtlas");if atlas!=null and atlas.nearby():return true
	if _arrival_domain!="" and _arrival_domain!=_poi_domain:return false
	if _occupied or not _route.is_empty() or _poi_npc.is_empty() or _poi_domain.is_empty():return false
	if not _m.get("external",false) or not is_instance_valid(_poi_dialog) or not _poi_dialog.db.maps.has(_poi_domain):return false
	if _poi_dialog.db.maps[_poi_domain].physical!=_current_id or not is_reachable_cell(_poi_cell):return false
	var delta:=(_poi_cell-_cell).abs()
	if delta.x>1 or delta.y>1:return false
	return _poi_cell==_cell or _can_step(_cell,_poi_cell)

func request_source_quest()->bool:
	if _jump_active or flying():return false
	if _tour:return false
	var survey=get_node_or_null("SouthgateSurvey");if survey!=null and survey.talk_here():return true
	var cultivation=find_child("OriginalCultivationStory",true,false)
	if cultivation!=null and cultivation.pending_at():return _request_original_dialogue()
	var school_park=find_child("OriginalSchoolPark",true,false)
	if school_park!=null and school_park.pending_at():return _request_original_dialogue()
	var school_hearts=find_child("OriginalSchoolHearts",true,false)
	if school_hearts!=null and school_hearts.pending_at():return _request_original_dialogue()
	for panel_name in ["CultivationFollowup","OriginalTowerEntry"]:
		var local_quest=find_child(panel_name,true,false)
		if local_quest!=null and local_quest.has_method("pending_at") and local_quest.pending_at():return _request_original_dialogue()
	var dispatch=find_child("ReviewedNpcDispatch",true,false)
	if dispatch!=null and dispatch.pending_at():return _request_original_dialogue()
	var production=get_node_or_null("NativeProductionHost")
	if production!=null and production.offer():return true
	if is_instance_valid(_merchant) and _merchant.offer():return true
	var atlas=get_node_or_null("ExplorationHUD/NativeMapAtlas");if atlas!=null and atlas.offer():return true
	return _request_original_dialogue()
func source_shop_dialogue(logical:String,npc_id:String,cell:Vector2i)->bool:
	if _jump_active:return false
	if _occupied or _tour or (_arrival_domain!="" and _arrival_domain!=logical):return false
	_ensure_poi_dialog()
	if _poi_dialog._worker!=null:return false
	if not _poi_dialog._loaded or _poi_dialog._root!=_root:
		_poi_dialog.db.load_local(_root);_poi_dialog._root=_root;_poi_dialog._loaded=true
	for r in _poi_dialog.db.cards(self,logical):
		if str(r.kind)=="原NPC图标" and str(r.get("npc_id",""))==npc_id and not r.get("quests",[]).is_empty() and r.reachable and r.cell==[cell.x,cell.y]:
			_apply_poi(logical,cell,str(r.label),npc_id);return _request_original_dialogue()
	return false
func _request_original_dialogue()->bool:
	if _tour:return false
	if not can_talk_source_quest(false):
		notice.emit("请先在原图路标中选择有原任务记录的 NPC，并走到该 NPC 身边。")
		return false
	source_quest_requested.emit(_poi_domain,_poi_npc,_poi_cell)
	return true

func _mini_rect()->Rect2:
	if _full_hud:
		var pw:float=minf(580.,size.x*0.56)
		var ph:float=minf(size.y*0.48,pw*_m.picture.y/_m.picture.x)
		return Rect2((size-Vector2(pw,ph))*.5,Vector2(pw,ph))
	var aspect:float=_m.picture.x/_m.picture.y
	var ww:=minf(200,size.x*0.30)
	return Rect2(size.x-ww-15,42,ww,minf(144,ww/aspect))

func _apply_daylight(color:Color)->void:
	if _daylight_tint.is_equal_approx(color):return
	_daylight_tint=color
	if is_instance_valid(_plane):_plane.modulate=color
	queue_redraw()
func daylight_status()->Dictionary:return _daylight.summary() if is_instance_valid(_daylight) else {}
func _draw()->void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("17242a"))
	if _m.is_empty():return
	var z:=_camera_scale()
	draw_set_transform(size*0.5-_camera*z,0,Vector2.ONE*z)
	var box:=Rect2(_camera-size/(2*z),size/z)
	if _current_id==FIXTURE:_draw_fixture()
	var water_tex=_tile_water.frame(_epoch)
	for l in _m.layers:
		var off:=Vector2(l.offset)
		var start:=Vector2i((box.position-off).floor()/128.0)-Vector2i.ONE
		var end:=Vector2i((box.end-off).ceil()/128.0)+Vector2i.ONE
		for y in range(maxi(0,start.y),mini(end.y+1,l.rows)):
			for x in range(maxi(0,start.x),mini(end.x+1,l.cols)):
				var tile:int=l.ids[y*int(l.cols)+x]
				if tile==65535:continue
				var tex:Texture2D=water_tex if water_tex!=null and tile==0 and l.ani==_tile_water.ANI else _s.texture(l.files.get(tile,""))
				if tex:draw_texture_rect(tex,Rect2(off+Vector2(x,y)*128,Vector2(128,128)),false,_daylight_tint)
	if _show_grid:
		# Cull in screen space instead of iterating the entire country.
		var c:=_inverse(_camera)
		var radius:=int(ceil(size.x/(z*float(_m.step.x)*4)+size.y/(z*float(_m.step.y)*4)))+3
		for y in range(maxi(0,c.y-radius),mini(_m.rows,c.y+radius+1)):
			for x in range(maxi(0,c.x-radius),mini(_m.cols,c.x+radius+1)):
				var cell:=Vector2i(x,y)
				if _valid(cell):_diamond(_xy(cell),Vector2(_m.step),Color(0.55,0.90,0.82,0.15))
	var ep:=_xy(_entry)
	var k:=1.0+0.10*sin(_epoch*2.4)
	draw_set_transform(size*0.5-_camera*z,0,Vector2.ONE*z)
	if has_local_encounter():
		_diamond(ep,Vector2(23,12)*k,Color("4dc5ab"))
		_diamond(ep,Vector2(17,8)*k,Color("18483e"))
		draw_string(get_theme_default_font(),ep+Vector2(-26,-15),"[ E ]",HORIZONTAL_ALIGNMENT_CENTER,52,16,Color("fff0ad"))
	if _quest.x>=0:
		# Distinct outer ring stays visible even when a quest shares the encounter tile.
		_outline_diamond(_xy(_quest),Vector2(27,15),Color("eebf64"),1.7/z)
	if _poi_cell.x>=0:
		var pt:=_xy(_poi_cell)
		draw_circle(pt,6/z,Color("193653"))
		draw_arc(pt,6/z,0,TAU,20,Color("a0dafa"),2/z,true)
		draw_string(get_theme_default_font(),pt+Vector2(11/z,-3/z),_poi_label.left(14),HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color("e1f7ff"))
	if _route_end.x>=0:
		_diamond(_xy(_route_end),Vector2(8,4),Color("ffecb6"))
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	# Compact mini is navigation artwork only, never used as the world texture.
	if _mini and not _full_hud:
		draw_overview_on(self,_mini_rect())

## Canvas plane varies: fullscreen overlays have to be above the scenery and character children.
func draw_overview_on(canvas:Control,r:Rect2,selected_domain:String="")->void:
	if _m.is_empty():return
	canvas.draw_rect(r.grow(3),Color("d3bf85"));canvas.draw_rect(r,Color("203337"))
	var exact_path:String=_s.memo_minimap.binding(_s,_current_id,selected_domain).path if selected_domain!="" and _current_id!=FIXTURE else str(_m.minimap)
	var mini:Texture2D=_s.texture(exact_path)
	if mini:canvas.draw_texture_rect(mini,r,false)
	else:canvas.draw_string(canvas.get_theme_default_font(),r.position+Vector2(6,17),"坐标导航 · 无原图",HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color.WHITE)
	var spot=r.position+_feet/Vector2(_m.picture)*r.size
	canvas.draw_circle(spot,5,Color("443019"));canvas.draw_circle(spot,3,Color("fbeaa6"))
	if has_local_encounter():canvas.draw_circle(r.position+_xy(_entry)/Vector2(_m.picture)*r.size,3,Color("67e5c3"))
	if _poi_cell.x>=0:
		var pt:Vector2=r.position+_xy(_poi_cell)/Vector2(_m.picture)*r.size
		canvas.draw_circle(pt.clamp(r.position+Vector2(4,4),r.end-Vector2(4,4)),4,Color("83cfff"))
	if _quest.x>=0:
		var qp:Vector2=(r.position+_xy(_quest)/Vector2(_m.picture)*r.size).clamp(r.position+Vector2(6,6),r.end-Vector2(6,6))
		var poly=PackedVector2Array([qp+Vector2(0,-5),qp+Vector2(5,0),qp+Vector2(0,5),qp+Vector2(-5,0),qp+Vector2(0,-5)])
		canvas.draw_polyline(poly,Color("352a18"),4,true);canvas.draw_polyline(poly,Color("ffe292"),2,true)

func _outline_diamond(p:Vector2,r:Vector2,col:Color,width:float)->void:
	draw_polyline(PackedVector2Array([p+Vector2(0,-r.y),p+Vector2(r.x,0),p+Vector2(0,r.y),p+Vector2(-r.x,0),p+Vector2(0,-r.y)]),col,width,true)

func _diamond(p:Vector2,r:Vector2,col:Color)->void:
	draw_colored_polygon(PackedVector2Array([p+Vector2(0,-r.y),p+Vector2(r.x,0),p+Vector2(0,r.y),p+Vector2(-r.x,0)]),col)

func _draw_fixture()->void:
	draw_rect(Rect2(Vector2.ZERO,_m.picture),Color("183139"))
	for y in int(_m.rows):
		for x in int(_m.cols):
			var p:=_xy(Vector2i(x,y))
			var valid:=_valid(Vector2i(x,y))
			if valid:
				_diamond(p,Vector2(_m.step)*0.98,[Color("375954"),Color("3a605a"),Color("355651")][(x*3+y*7)%3])
			elif x>1 and x<_m.cols-2 and y>1 and y<_m.rows-2:
				_diamond(p,Vector2(_m.step),Color("233d43"))
	draw_string(get_theme_default_font(),Vector2(30,50),"离线练习场  /  原创测试图",HORIZONTAL_ALIGNMENT_LEFT,-1,19,Color("c5d5bf"))

func state()->Dictionary:
	return {"map":_current_id,"source":_root,"supplement_root":_extra,"external":_m.get("external",false),"cell":[_cell.x,_cell.y],"position":[_feet.x,_feet.y],"portal":([_entry.x,_entry.y] if has_local_encounter() else []),"encounter_available":has_local_encounter(),"tour":_tour,"spawn":[_spawn.x,_spawn.y],"reachable":_reachable,"raw_walkable":_m.get("walkable",0),"tile_references":_ref_count,"tile_present":_ready_count,"scene_objects":_m.get("object_refs",0),"scene_objects_found":_m.get("objects_found",0),"scene_objects_drawn":_cover_strips.audit.get("drawn",0),"scene_animated":_cover_strips.audit.get("animated",0),"source_effect_render":_scene_fx.audit.duplicate(true),"source_effect_placements":_m.get("object_scan",{}).get("effects",[]).size(),"supplement_files":_m.get("supplement_count",0),"object_section_declared":_m.get("object_section_declared",-1),"source_note":_notice,"quest_cell":[_quest.x,_quest.y] if _quest.x>=0 else [],"quest_note":_quest_note,"poi_cell":[_poi_cell.x,_poi_cell.y] if _poi_cell.x>=0 else [],"known_travel_domain":_arrival_domain,"poi_domain":_poi_domain,"poi_npc_id":_poi_npc,"walk_speed":walk_speed(),"ghoststep_pct":ghoststep_pct(),"steps_left":_route.size()+(1 if _jump_active else 0),"engaged":_occupied or _jump_active,"jumping":_jump_active,"sword_flying":flying(),"avatar":_actor_keys[_avatar_index],"zoom":_zoom}


func save_state()->Dictionary:
	# Deliberately contains no local filesystem paths or unsaved travel target.
	var saved:Vector2i=sword_flight.safe if flying() else _cell
	var data={"map":_current_id,"cell":[saved.x,saved.y],"leader":_avatar_index,"zoom":_zoom}
	if _arrival_domain!="":data["logical_arrival"]=_arrival_domain
	return data

func restore_state(data:Dictionary)->bool:
	var id:String=str(data.get("map",""))
	if id!=FIXTURE and not _available.has(id):return false
	if id==FIXTURE and id!=_current_id and not _available.is_empty():return false
	var coords=data.get("cell",null)
	if not coords is Array or coords.size()!=2:return false
	if not (coords[0] is int or coords[0] is float) or not (coords[1] is int or coords[1] is float):return false
	if absf(coords[0])>100000 or absf(coords[1])>100000:return false
	var restored:=Vector2i(int(coords[0]),int(coords[1]))
	if float(coords[0])!=float(restored.x) or float(coords[1])!=float(restored.y):return false
	var saved_leader=data.get("leader",0)
	if not (saved_leader is int or saved_leader is float):return false
	if not (float(saved_leader)==0.0 or float(saved_leader)==1.0):return false
	var arrived=data.get("logical_arrival","")
	if not arrived is String:return false
	if arrived!="":
		if arrived.length()>10 or not arrived.is_valid_int() or int(arrived)<=0 or str(int(arrived))!=arrived:return false
		var lib=NativeGate.new();lib.read_tables(_root)
		if lib.maps.get(arrived,"")!=id:return false
	# A route arrival may lie in a different connected component than the central spawn.
	# For a proven domain, re-open the exact native cell against raw terrain; never teleport to a guessed centre.
	if id!=_current_id or not _valid(restored):
		if arrived=="":
			if id==_current_id or not switch_map(id) or not _valid(restored):return false
		else:
			if not LABELS.has(id):
				var checked=NativeGate.new().terrain(_root,_extra,id,restored)
				if not checked.ok or not _install_map(id,restored,arrived,checked.raw,Callable(),checked.reader):return false
			else:
				var local=Source.new();local.open(_root,_extra);var raw=local.read_map(id)
				if not NativeGate.valid_landing(raw,restored):return false
				if not _install_map(id,restored,arrived,raw,Callable(),local):return false
	_arrival_domain=arrived
	if id!=FIXTURE:_m.minimap=_s.memo_minimap.binding(_s,id,arrived).path
	if int(saved_leader)!=_avatar_index:leader_next()
	_zoom=clampf(float(data.get("zoom",1.1)),0.55,2.8)
	_cell=restored
	_feet=_xy(_cell)
	resume_world()
	return true
