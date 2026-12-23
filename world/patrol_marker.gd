extends Control
## Session-only voluntary patrol. Actual source enemy and existing rewarded ordinary battle.
const Incense=preload("res://game/avoid_incense.gd")
const Plan=preload("res://game/local_patrol.gd")
const Fields=preload("res://game/field_encounters.gd")
const Maps=preload("res://world/map_labels.gd")
const Avatar=preload("res://units/unit_avatar.gd")
const Role=preload("res://game/role_creation.gd")
const SESSION="KXPatrolSession"
var h
var w
var app
var plan=Plan.new()
var index
var config_valid=false
var enabled=false
var busy=false
var generation=0
var actor:Node2D
var toggle:Button
var hint:Label
var tag:Button
var marker={}
var visit={}
var row={}
var stamps={}
var reserved=[]
var sequence=0
var current_key=""
var approaching=false
var starting=false
var warning=""
var last_cell=Vector2i(-1,-1)
var retry_cell=Vector2i(-1,-1)
var cooldown:=0.0
func _ready()->void:mouse_filter=MOUSE_FILTER_IGNORE
func identity()->Array:
	var r=Role.get_role(app.profile)
	return [app.source,app.SLOT,str(r.get("name","")),int(r.get("school_id",0)),str(r.get("avatar",""))]
func host_ok()->bool:
	return is_instance_valid(w) and not w.is_queued_for_deletion() and is_instance_valid(app) and app.screen=="world" and app.world_view==w and not app.training and not app.block_save and w._root==app.source and not w._tour and not Role.get_role(app.profile).is_empty() and FileAccess.file_exists(app.SLOT) and app.scan_result.get("ok",false)
func supported()->bool:return host_ok() and w._m.get("external",false) and Plan.valid_domain(w._current_id,w._arrival_domain) and w.has_local_encounter() and app.journey.can_enter(w._current_id)
func formal_map_key()->String:return w._root+"|"+w._current_id+"|"+w._arrival_domain
func setup(hud,world,host)->void:
	name="LocalPatrol";h=hud;w=world;app=host;set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	toggle=h._button("巡猎：关",flip);toggle.name="PatrolToggle";toggle.tooltip_text="单机自选玩法。只计算实际手动走过的不同脚格，不是原作遇敌率或地图刷怪表。";add_child(toggle)
	hint=h._label(12,Color("#ffe0b4"));hint.name="PatrolStatus";hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;add_child(hint)
	tag=h._button("",interact);tag.name="PatrolTrack";tag.tooltip_text="先去实际敌踪格，停稳后再次点击才进入普通战斗。";add_child(tag);tag.hide()
	h.resized.connect(reflow);w.map_changed.connect(changed);w.manual_walked.connect(step);reflow()
	config_valid=plan.read_local();warning=plan.error
	var prior=app.get_meta(SESSION,{})
	if prior is Dictionary and prior.get("on",false) and prior.get("identity",[])==identity():
		enabled=true
		sequence=int(prior.get("sequence",0))
	if not config_valid:enabled=false
	changed(w._current_id);refresh()
func reflow()->void:
	if not is_instance_valid(toggle):return
	var x=h.radar.position.x;h._bounds(toggle,x+1,162,121,27);h._bounds(hint,x+4,192,117,54)
func write_session()->void:
	if not is_instance_valid(app):return
	app.set_meta(SESSION,{"identity":identity(),"on":enabled,"sequence":sequence})
func _exit_tree()->void:
	remove_actor()
	if is_instance_valid(app) and app.screen!="battle":app.remove_meta(SESSION)
func remove_actor()->void:
	if is_instance_valid(actor) and not actor.is_queued_for_deletion():actor.hide();actor.queue_free()
	actor=null
func clear_mark()->void:
	marker={};approaching=false;starting=false;tag.hide();remove_actor()
func reset_steps()->void:
	visit={};if is_instance_valid(w) and w._cell.x>=0:visit[w._cell]=true
	last_cell=w._cell if is_instance_valid(w) else Vector2i(-1,-1);retry_cell=Vector2i(-1,-1)
func changed(_id)->void:
	generation+=1;busy=false;clear_mark();row={};stamps={};reserved=[];index=null;reset_steps();current_key=formal_map_key()
	if enabled and supported():request_sources()
func latch_failure(msg:String)->void:
	enabled=false;busy=false;warning=msg;clear_mark();reset_steps();write_session();app.tell(msg+"；原普通E入口不受此开关影响。")
func flip()->void:
	if busy:return
	if enabled:
		enabled=false;generation+=1;warning="";clear_mark();reset_steps();write_session();refresh();return
	if not supported():return
	config_valid=plan.read_local()
	if not config_valid:latch_failure(plan.error);return
	enabled=true;warning="";reset_steps();write_session();request_sources();refresh()
func request_sources()->void:
	if busy:return
	busy=true
	prepare.call_deferred(generation,current_key)
func _digest(path:String)->String:
	return FileAccess.get_sha256(path) if FileAccess.file_exists(path) else ""
func prepare(token:int,key:String)->void:
	if token!=generation or key!=formal_map_key() or not enabled or not supported():return
	# The ordinary registry is the one used by the existing battle path.
	var art=Plan.visual_proof(w)
	if not art.ok:latch_failure("竹林原图指纹不符本次保守草区，未应用巡猎投放");return
	var catalog=app.field_catalog
	if catalog==null or catalog.root_path!=app.source:
		var next=Fields.new();var result=next.load_local(app.source)
		if not result.ok:latch_failure(str(result.message));return
		app.field_catalog=next;catalog=next
	var r=catalog.inspect(w._current_id,false)
	if not r.ok:latch_failure(str(r.message));return
	index=Maps.new();index.scan(w._root)
	var domain=Plan.AREAS[w._current_id]
	if index.domains(w)!=[domain] or not w.has_viewable_source_terrain():latch_failure("原图域或可见地形不符合巡猎清单");return
	reserved=[]
	for p in index.list(w,domain):reserved.append(p.cell)
	var protection=Incense.guard(app.profile,app.source,r.types)
	if protection.blocked:latch_failure(protection.message);return
	row=r.duplicate(true)
	stamps={Fields.PATCH:_digest(Fields.PATCH),Plan.PATCH:_digest(Plan.PATCH)}
	stamps.merge(art.stamps)
	for name in ["EudemonType.ini","monstertype.ini"]:
		var location=catalog.registry._codec._safe_file(["ini",name])
		var digest=_digest(location)
		if location=="" or digest=="":latch_failure("原物种或怪物表已经不可读");return
		stamps[location]=digest
	busy=false;reset_steps();refresh()
func context_blocked()->bool:
	if w._mini or w._occupied or w._on_arrival or w._merchant_open() or starting:return true
	var win=get_window()
	if win and win.get_last_exclusive_window()!=null and win.get_last_exclusive_window()!=win:return true
	var q=app.journey.summary()
	if q.status=="battle" or q.status=="ready" or q.get("battle_bound",false):return true
	if not w._route.is_empty() and (w._route_end==w._quest or w._route_end==w._poi_cell):return true
	if not w._route.is_empty() and not w._route_manual and not (approaching and not marker.is_empty() and w._route_end==marker.cell):return true
	var field=w.get_node_or_null("FieldTamingMarker")
	if field!=null and field.box.visible:return true
	return false
func step(cell:Vector2i)->void:
	if not enabled or busy or row.is_empty() or not marker.is_empty() or not supported() or context_blocked():return
	if cell!=last_cell:
		visit[cell]=true;last_cell=cell
func check_configuration()->bool:
	for p in stamps:
		if _digest(str(p))!=stamps[p]:return false
	if app.field_catalog==null or app.field_catalog.root_path!=app.source:return false
	var now=app.field_catalog.inspect(w._current_id,false)
	return now.ok and now.types==row.types and now.looks==row.looks and now.percent==row.percent and now.baseline==row.baseline
func discover()->void:
	if not supported() or not enabled or context_blocked() or busy or row.is_empty() or not marker.is_empty():return
	var needed=int(plan.rows[w._current_id].walk_steps)
	if visit.size()-1<needed or retry_cell==w._cell:return
	if not index.fresh() or not check_configuration():latch_failure("原图资料或当前敌队已变，请重新核验");return
	var at=Plan.pick(w,w._cell,sequence,reserved)
	if at.x<0:
		# No nearby sensible foot-cell. Retry only at a newly reached cell, not every frame.
		retry_cell=w._cell;return
	var creature=Plan.actor_site(w,at,w._cell,reserved)
	if creature.x<0:retry_cell=w._cell;return
	var proof=app.field_catalog.registry.rows.get(row.types[0],{})
	if proof.is_empty() or not app.field_catalog.registry._check_model(str(proof.look)).ok:latch_failure("真实敌方模型或必要动作已缺失");return
	actor=Avatar.new();w._plane.add_child(actor)
	if not actor.configure(w._root,row.looks[0],"idle"):
		latch_failure("真实敌方原模型未能绘制");return
	actor.set_height_px(76);actor.position=w._xy(creature)
	sequence+=1;write_session()
	marker={"physical":w._current_id,"domain":Plan.AREAS[w._current_id],"cell":at,"actor_cell":creature,"types":row.types.duplicate(),"names":row.names.duplicate(),"looks":row.looks.duplicate(),"found_after":visit.size()-1,"origin":w._cell,"sequence":sequence}
	app.tell("本机巡猎发现 "+"/".join(marker.names)+"，请到实际脚格(%d,%d)并再次点击。不是原服刷怪点。"%[at.x,at.y])
func nearby()->bool:
	return enabled and not marker.is_empty() and supported() and w._route.is_empty() and not w._occupied and not w._on_arrival and not context_blocked() and marker.physical==w._current_id and w._cell==marker.cell and w.is_reachable_cell(marker.cell) and Plan.clear_site(w,marker.cell,reserved)
func interact()->void:
	if marker.is_empty() or busy or not enabled or not supported() or context_blocked() or not is_instance_valid(actor) or actor.is_queued_for_deletion():return
	if not Plan.clear_site(w,marker.cell,reserved) or not Plan.clear_site(w,marker.actor_cell,reserved):clear_mark();reset_steps();return
	if not nearby():
		approaching=w.move_to_cell(marker.cell);return
	if not index.fresh() or not check_configuration():latch_failure("原图资料或当前敌队已变，请重新核验");return
	if starting:return
	starting=true
	# Exactly the old ordinary-host code path: no reward override, no training/quest receipt.
	app.enter_battle(false)
	if is_instance_valid(app) and app.screen=="world":
		starting=false
		# If the original battle path cannot start (missing action, save disabled, etc.), leave the marker for retry.
		return
	# Previous world is now gone; _exit_tree removes the local visual marker.
func refresh()->void:
	if not is_instance_valid(w) or w.is_queued_for_deletion() or not is_instance_valid(h):return
	var supported_now=supported()
	toggle.visible=supported_now and not w._mini;hint.visible=toggle.visible
	if not supported_now:
		clear_mark();return
	if current_key!=formal_map_key():changed(w._current_id);return
	reflow()
	toggle.text="巡猎：核验中" if busy else ("巡猎：开" if enabled else "巡猎：关")
	toggle.disabled=busy
	if not enabled:
		hint.text=warning.left(32) if warning!="" else "单机自选\n走图寻敌，不自动开战。";tag.hide();return
	if context_blocked():
		# Existing automatic/quest path always wins. No path, progress or pending fight may be hijacked.
		if not w._mini and not w._route.is_empty() and not w._route_manual and not (approaching and not marker.is_empty() and w._route_end==marker.cell):
			clear_mark();reset_steps()
		if is_instance_valid(actor):actor.hide()
		tag.hide();hint.text="巡猎暂停\n任务与导航优先";return
	if warning!="":hint.text=warning.left(45);tag.hide();return
	if marker.is_empty():
		if not busy:
			var required=int(plan.rows[w._current_id].walk_steps)
			hint.text="敌踪尚未可落地\n继续在可见地面走动" if visit.size()-1>=required else "巡猎脚格 %d/%d\n不同格累计"%[mini(maxi(0,visit.size()-1),required),required]
		tag.hide();return
	if not Plan.clear_site(w,marker.cell,reserved) or not Plan.clear_site(w,marker.actor_cell,reserved):clear_mark();reset_steps();return
	if not is_instance_valid(actor) or actor.is_queued_for_deletion():clear_mark();reset_steps();return
	actor.show()
	hint.text="本机敌踪 (%d,%d)\n%s"%[marker.cell.x,marker.cell.y," / ".join(marker.names)]
	var pos:Vector2=w._plane.transform*w._xy(marker.actor_cell)
	var walkable_rect=Rect2(Vector2(h.radar.position.x+h.radar.size.x+18,130),Vector2(maxf(30,size.x-(h.radar.position.x+h.radar.size.x+18)-200),maxf(40,size.y-225)))
	var visible_on_scene=walkable_rect.has_point(pos)
	tag.text=("开战 · " if nearby() else "前往 · ")+str(marker.names[0])+" / "+str(marker.names[1])
	tag.reset_size()
	if visible_on_scene:
		pos.y-=82*w._camera_scale()
		tag.position=(pos-Vector2(tag.size.x*.5,tag.size.y)).clamp(walkable_rect.position,walkable_rect.end-tag.size)
	else:
		h._bounds(tag,h.radar.position.x+4,252,150,26);tag.text="追踪敌踪 · 前往"
	tag.visible=not w._mini;tag.disabled=false
	tag.tooltip_text="玩家立于 (%d,%d)，可见敌模型在 (%d,%d)，需靠近后再次确认。"%[marker.cell.x,marker.cell.y,marker.actor_cell.x,marker.actor_cell.y]
func _process(dt:float)->void:
	if not is_instance_valid(w) or w.is_queued_for_deletion() or not is_instance_valid(app) or app.screen!="world":return
	cooldown+=dt
	if cooldown>=.10:
		cooldown=0
		if enabled and not busy and not row.is_empty():discover()
		refresh()
