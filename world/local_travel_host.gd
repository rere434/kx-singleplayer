extends Control
## Formal world-only local transit; native O/R remains separate.
const Plan=preload("res://game/local_travel.gd")
const Role=preload("res://game/role_creation.gd")
const INK=Color("#3b2b24")
const GOLD=Color("#ffe0ad")
const FLAG=Color("#eec5fd")
var app
var w
var h
var plan
var station:=Vector2i(-1,-1)
var origin_proof:Dictionary={}
var list_proofs:Dictionary={}
var selected:=""
var switch_button:Button
var tag:Button
var desc:Label
var modal:Window
var choice:Label
var summary:Label
var confirm:Button
var option_buttons={}
var options:VBoxContainer
var warning:=""
var busy:=false
var event_id:=0
var opening_identity:Array=[]
var epoch:=0.
func host_ok()->bool:
	return is_instance_valid(app) and is_instance_valid(w) and app.screen=="world" and app.world_view==w and not w.is_queued_for_deletion() and not app.training and not app.block_save and w._m.get("external",false) and not w._tour and w._travel_persist.is_valid() and w._root==app.source and FileAccess.file_exists(app.SLOT) and not Role.get_role(app.profile).is_empty() and app.scan_result.get("ok",false)
func identity()->Array:
	var r=Role.get_role(app.profile)
	return [app.source,w._extra,app.SLOT,r.get("name",""),r.get("avatar",""),r.get("school_id",0),w._current_id,w._arrival_domain]
func setup(hud,world,host)->void:
	name="LocalTravel";h=hud;w=world;app=host;mouse_filter=MOUSE_FILTER_IGNORE;set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	switch_button=h._button("单机行旅",interact);switch_button.name="LocalTravelGo";switch_button.tooltip_text="先走到现场行旅站，选实图，确认后才能写档换图。";add_child(switch_button)
	desc=h._label(12,FLAG);desc.name="LocalTravelHint";desc.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;add_child(desc)
	tag=h._button("◇ 行旅站",interact);tag.name="LocalTravelSign";tag.tooltip_text="原创单机路标，不是原传送 NPC。";tag.add_theme_stylebox_override("normal",h._style(Color("#3c314ae8"),Color("#bc95cd")));add_child(tag);tag.hide()
	h.resized.connect(reflow);w.map_changed.connect(changed);reflow();changed(w._current_id)
func _exit_tree()->void:
	if is_instance_valid(modal):modal.hide()
func reflow()->void:
	if not is_instance_valid(switch_button):return
	var y=247 if h.has_node("LocalPatrol") else 162
	h._bounds(switch_button,h.radar.position.x+1,y,121,28);h._bounds(desc,h.radar.position.x+3,y+32,120,64)
func changed(_id)->void:
	event_id+=1;close();origin_proof={};station=Vector2i(-1,-1);warning="正在检查原图站位";busy=true
	load_origin.call_deferred(event_id)
func _proof()->Dictionary:
	var current=Plan.new()
	if not current.setup(w._root,w._extra):return {"ok":false,"reason":"地图/路标/转场原表不完整。"}
	if not current.source_domain_ok(w):return {"ok":false,"reason":"此原实例不是开放的单机旅行地景。"}
	var result=current.inspect(w._current_id)
	if not result.ok:return result
	if result.digest!=w._loaded_dmap or not w.is_reachable_cell(result.station) or Vector2i(result.raw.picture)!=Vector2i(w._m.picture):return {"ok":false,"reason":"场景已变或不在行旅站连通区。"}
	plan=current;return result
func load_origin(token:int)->void:
	if token!=event_id or not host_ok():busy=false;return
	var q=_proof()
	if token!=event_id:return
	busy=false
	if not q.ok:warning=q.reason;refresh();return
	origin_proof=plan.fingerprint(q);station=q.station;warning="";refresh()
func _another_window()->bool:
	var win=get_window()
	return win!=null and win.get_last_exclusive_window()!=null and win.get_last_exclusive_window()!=win and win.get_last_exclusive_window()!=modal
func _context_ok()->bool:
	return host_ok() and station.x>=0 and not origin_proof.is_empty() and origin_proof.id==w._current_id and w._travel_key=="" and not w._occupied and not w._merchant_open() and not w._on_arrival and not w._mini and not _another_window()
func _at_station()->bool:
	return _context_ok() and w._cell==station and w._route.is_empty() and w._feet.distance_to(w._xy(station))<0.5
func _reserve_busy()->bool:
	if station.x<0:return false
	for at in [w._quest,w._poi_cell,w._entry]:
		if Plan.nearby(station,at):return true
	var p=h.get_node_or_null("LocalPatrol")
	if p!=null and not p.marker.is_empty() and (Plan.nearby(station,p.marker.cell) or Plan.nearby(station,p.marker.actor_cell)):return true
	return false
func interact()->void:
	if not _context_ok() or busy:return
	if is_instance_valid(modal) and modal.visible:return
	if _reserve_busy():app.tell("行旅站和当前其他互动相邻，先结束该项互动。");return
	if not w._route.is_empty():app.tell("等脚步停稳后再选择行旅。");return
	if not _at_station():
		if not w.move_to_cell(station):app.tell("本站不可达，不移动地图。");return
		app.tell("走到紫色单机行旅站 (%d,%d) 后再次点站牌。"%[station.x,station.y]);return
	open_here()
func _txt(t:String,n=14,col=GOLD)->Label:
	var a=Label.new();a.text=t;a.add_theme_color_override("font_color",col);a.add_theme_font_size_override("font_size",n);a.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;return a
func _style_button(t:String,act:Callable)->Button:
	var b=h._button(t,act);b.add_theme_font_size_override("font_size",14);b.custom_minimum_size=Vector2(100,29);return b
func create_modal()->void:
	if is_instance_valid(modal):return
	modal=Window.new();modal.name="LocalTravelWindow";modal.title="单机行旅 · 山河驿";modal.transient=true;modal.exclusive=true;modal.visible=false;modal.min_size=Vector2i(535,400);modal.size=Vector2i(615,445);add_child(modal)
	modal.close_requested.connect(close)
	var pane=PanelContainer.new();modal.add_child(pane);pane.set_anchors_and_offsets_preset(PRESET_FULL_RECT);pane.add_theme_stylebox_override("panel",h._style(INK,Color("#c99a6b"),7))
	var margin=MarginContainer.new();pane.add_child(margin)
	for k in ["left","right","top","bottom"]:margin.add_theme_constant_override("margin_"+k,12)
	var box=VBoxContainer.new();box.add_theme_constant_override("separation",7);margin.add_child(box)
	box.add_child(_txt("◇ 山河驿　／　单机行旅",22))
	summary=_txt("",13);box.add_child(summary)
	var sc=ScrollContainer.new();sc.size_flags_vertical=SIZE_EXPAND_FILL;sc.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;box.add_child(sc)
	options=VBoxContainer.new();options.size_flags_horizontal=SIZE_EXPAND_FILL;options.add_theme_constant_override("separation",5);sc.add_child(options)
	choice=_txt("先选去处。",13);choice.custom_minimum_size.y=42;choice.name="LocalTravelChoice";box.add_child(choice)
	var bottom=HBoxContainer.new();box.add_child(bottom)
	confirm=_style_button("确认启程",commit);confirm.name="LocalTravelConfirm";confirm.disabled=true;bottom.add_child(confirm)
	bottom.add_child(_style_button("留在此处",close))
func _why(id:String,q:Dictionary)->String:
	if id==w._current_id:return "你在这里。"
	var cargo=w.auxiliary_move_reason("local_travel")
	if cargo!="":return cargo
	if not q.ok:return str(q.reason)
	if not app.journey.can_enter(id):return str(app.journey.entry_status(id).message)
	if plan.original_precedence(w,id):return "已有可核实原切图点，请使用原图路标 O → R。"
	return ""
func _coverage(q:Dictionary)->String:
	return "原分块 %d/%d%s"%[q.present,q.total,"，另有缺层" if not q.missing_layers.is_empty() else ""]
func open_here()->void:
	if not _at_station() or _reserve_busy() or busy:return
	busy=true
	var q=_proof()
	if not q.ok or plan.fingerprint(q)!=origin_proof:
		warning="源站场景或原资料已变；请重新进入本地图。";app.tell(warning);station=Vector2i(-1,-1);busy=false;refresh();return
	create_modal()
	for n in options.get_children():options.remove_child(n);n.queue_free()
	selected="";list_proofs={};option_buttons={};confirm.disabled=true;choice.text="先选目的地。缺图保留暗底，不用假地图补齐。"
	summary.text="%s (%d,%d)  ·  %s\n此站为单机新增；不代表原游戏地理连接、传送使或服务端条件。"%[q.name,station.x,station.y,_coverage(q)]
	for id in Plan.ORDER:
		var dest=plan.inspect(id)
		var why=_why(id,dest)
		var row=HBoxContainer.new();options.add_child(row)
		var text="%s\n%s"%[plan.cfg[id].name,why if not why.is_empty() else (_coverage(dest)+" · 站位(%d,%d)"%[dest.station.x,dest.station.y])]
		if why.is_empty():list_proofs[id]=plan.fingerprint(dest)
		var desc_=_txt(text,13,Color("#e1cdb7") if why.is_empty() else Color("#bca89c"));desc_.size_flags_horizontal=SIZE_EXPAND_FILL;row.add_child(desc_)
		var b=_style_button("前往" if why.is_empty() else "不可选",pick.bind(id));b.name="Trip_"+id;b.disabled=not why.is_empty();row.add_child(b);option_buttons[id]=b
	busy=false;opening_identity=identity();modal.popup_centered_clamped(Vector2i(615,445),0.94)
func pick(id:String)->void:
	if not is_instance_valid(modal) or not modal.visible or not _at_station() or opening_identity!=identity() or not list_proofs.has(id):return
	selected=id
	var q=list_proofs[id]
	for i in option_buttons:
		if list_proofs.has(i):option_buttons[i].text="已选择" if i==id else "前往"
	choice.text="确认前往 %s 的单机行旅站 (%d,%d)？%s"%[q.name,q.station.x,q.station.y,("仍缺%d个原图块；这些区域保持暗底。" % q.missing) if q.missing>0 else "站位与返程均已核验。"]
	if not q.missing_layers.is_empty():choice.text+=" 原图还有缺层。"
	confirm.disabled=false
func close()->void:
	if is_instance_valid(modal):modal.hide()
	selected="";list_proofs={};opening_identity=[]
	if is_instance_valid(confirm):confirm.disabled=true
func commit()->void:
	if busy or not is_instance_valid(modal) or not modal.visible or not list_proofs.has(selected) or not _at_station() or opening_identity!=identity() or _reserve_busy():return
	var id=selected;var pictured=list_proofs[id];busy=true
	var src=_proof()
	if not src.ok or plan.fingerprint(src)!=origin_proof:
		busy=false;close();app.tell("源站数据已变，未写档或换图。");return
	var q=plan.inspect(id)
	if not q.ok or plan.fingerprint(q)!=pictured or not _why(id,q).is_empty() or not _at_station():
		busy=false;close();app.tell("目的地资料、返程或开放条件已变，未换图；请重查。");return
	var target={"map":id,"cell":[q.station.x,q.station.y],"leader":w._avatar_index,"zoom":1.1}
	var writer=w._travel_persist.bind(target)
	if not w._install_map(id,q.station,"",q.raw,writer,q.reader,q.digest,true):
		busy=false;close();app.tell("行旅写档或地形核验失败，仍在原站。");return
	close();busy=false;app.tell("已到 %s 单机行旅站；可从此站返程。%s"%[q.name,_coverage(q)])
func refresh()->void:
	if not host_ok():hide();return
	show();reflow()
	var usable=_context_ok() and not _reserve_busy()
	switch_button.disabled=busy or not usable
	switch_button.text="本站启程" if _at_station() else "单机行旅"
	desc.text="站位 %d,%d\n到场后手动确认"%[station.x,station.y] if station.x>=0 else warning.left(46)
	if not usable or w._mini or (is_instance_valid(modal) and modal.visible):
		tag.hide();queue_redraw();return
	var p=w.size*.5+(w._xy(station)-w._camera)*w._camera_scale()
	var good=Rect2(Vector2(h.radar.position.x+132,100),Vector2(maxf(1,w.size.x-h.radar.position.x-344),maxf(1,w.size.y-230))).has_point(p)
	tag.visible=good;tag.disabled=busy
	if good:
		tag.text="选择去处" if _at_station() else "◇ 行旅站"
		h._bounds(tag,p.x-52,p.y-53,104,29)
	queue_redraw()
func _process(dt:float)->void:
	epoch+=dt
	if epoch<.13:return
	epoch=0
	if not host_ok():hide();close();return
	if is_instance_valid(modal) and modal.visible and (not _at_station() or opening_identity!=identity()):
		close();app.tell("已离开行旅站，取消未确认路线。")
	refresh()
func _draw()->void:
	if not is_instance_valid(tag) or not tag.visible or not is_instance_valid(w):return
	var p=w.size*.5+(w._xy(station)-w._camera)*w._camera_scale()
	draw_colored_polygon(PackedVector2Array([p+Vector2(0,-13),p+Vector2(22,0),p+Vector2(0,13),p+Vector2(-22,0)]),Color("#5b476aa0"))
	draw_polyline(PackedVector2Array([p+Vector2(0,-13),p+Vector2(22,0),p+Vector2(0,13),p+Vector2(-22,0),p+Vector2(0,-13)]),FLAG,2,true)
	draw_line(p-Vector2(0,13),p-Vector2(0,25),FLAG,2)
