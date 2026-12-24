extends Control
## Original map image, explicit domain and original marker cells; circulation/green labels are a local presentation.
const Index=preload("res://world/map_labels.gd")
const PAGE=8
var h
var w
var db=Index.new()
var loaded=false
var mode=true
var domain=""
var map_key=""
var all:Array=[]
var displayed:Array=[]
var pins:Array=[]
var lines:Array=[]
var current={}
var active={}
var page=0
var portrait:Texture2D
var board:=Rect2()
var field:=Rect2()
var choose:OptionButton
var msg:Label
var help:AcceptDialog
var go:Button
var auto_button:Button
var next_page:Button
var coords:Label
var title:Label
var close_button:Button
var help_button:Button
var edge=Color("#a75e48")
func label_(font:int,color:Color,center:bool=false)->Label:
	var l=Label.new();l.mouse_filter=MOUSE_FILTER_IGNORE;l.add_theme_font_size_override("font_size",font);l.add_theme_color_override("font_color",color);l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER;l.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	if center:l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	add_child(l);return l
func box_(fill:String)->StyleBoxFlat:
	var b=StyleBoxFlat.new();b.bg_color=Color(fill);b.border_color=Color("#975843");b.set_border_width_all(1);b.set_corner_radius_all(5);b.content_margin_left=4;b.content_margin_right=4;b.content_margin_top=1;b.content_margin_bottom=1;return b
func button_(name_:String,t:String,action:Callable)->Button:
	var b=Button.new();b.name=name_;b.text=t;b.focus_mode=Control.FOCUS_NONE;b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND;b.add_theme_font_size_override("font_size",13);b.add_theme_color_override("font_color",Color("#472e27"));b.add_theme_color_override("font_hover_color",Color("#673321"));b.add_theme_stylebox_override("normal",box_("#efd3ab"));b.add_theme_stylebox_override("hover",box_("#ffe1aa"));b.add_theme_stylebox_override("pressed",box_("#dba787"));b.add_theme_stylebox_override("disabled",box_("#c3b0a3"));b.pressed.connect(action);add_child(b);return b
func setup(hud,world)->void:
	name="NativeMapAtlas";h=hud;w=world;mouse_filter=Control.MOUSE_FILTER_STOP;clip_contents=true;visible=false;z_index=3
	help=AcceptDialog.new();help.title="山河图 · 寻路说明";help.exclusive=true;add_child(help)
	help_button=button_("MapHelp","?",func():explain("本机游览：从原地图表和原NPC旗标读取绿色路标。点名字看原格，再点「走到这里」。绿色代表可达，不代表有原任务。跨实例不混用。开启寻路时也可点地图地面。"))
	auto_button=button_("MapAuto","寻路已开启",func():mode=not mode;refresh_note())
	title=label_(19,Color("#663c2c"),true);close_button=button_("CloseAtlas","×",h.toggle_map);close_button.tooltip_text="合上山河图，回到世界（M）"
	choose=OptionButton.new();choose.name="LogicalMap";choose.add_theme_font_size_override("font_size",13);choose.tooltip_text="同一地表会被多个逻辑图域复用；没有明确来源时不画任何 NPC。";add_child(choose);choose.item_selected.connect(pick)
	next_page=button_("Page","",func():page=(page+1)%maxi(1,ceili(float(all.size())/PAGE));plot())
	msg=label_(13,Color("#59372d"));coords=label_(13,Color("#31503b"));go=button_("WalkToNPC","走到这里",navigate);resized.connect(layout)
func bounds(c,x:float,y:float,ww:float,hh:float)->void:c.position=Vector2(x,y);c.size=Vector2(maxf(1,ww),maxf(1,hh))
func popup()->void:
	if not loaded or db.source!=w._root:db.scan(w._root);loaded=true
	visible=true;var current_map=key()
	if map_key!=current_map:reset_for_map()
	layout();refresh_note()
func key()->String:return w._root+"|"+w._current_id+"|"+w._arrival_domain
func clear_owned_target()->void:
	if not active.is_empty() and w._poi_npc==active.id and w._poi_domain==active.domain and w._poi_cell==active.cell:
		if w._route_end==active.cell and not w._on_arrival and not w._occupied:w.move_to_cell(w._cell)
		w._poi_npc="";w._poi_domain="";w._poi_label="";w._poi_cell=Vector2i(-1,-1);w.queue_redraw()
	active={}
func reset_for_map()->void:
	clear_owned_target()
	map_key=key();all=[];page=0;current={};active={};domain=""
	portrait=w._s.texture(w._m.minimap)
	var ids=db.domains(w);choose.clear();choose.add_item("选择原图域");choose.set_item_metadata(0,"")
	for id in ids:
		choose.add_item("图域 "+str(id));choose.set_item_metadata(choose.item_count-1,id)
	choose.disabled=ids.size()<2
	if ids.size()==1:choose.select(1);pick(1)
	else:choose.select(0);plot()
func pick(i:int)->void:
	if i<0 or i>=choose.item_count:return
	clear_owned_target();current={};domain=str(choose.get_item_metadata(i));page=0;all=db.list(w,domain)
	var binding=w._s.memo_minimap.binding(w._s,w._current_id,domain) if domain!="" else {"path":str(w._m.minimap)}
	portrait=w._s.texture(str(binding.path));layout();plot()
func colorbox(r:Rect2,fill:Color,stroke:Color,thick:int=2)->void:
	draw_rect(r,fill);draw_rect(r,stroke,false,thick)
func panel_size(vw:Vector2)->Vector2:
	var tall=clampf(vw.y*.75,286,565) if vw.x>=1040 else clampf(minf(vw.y*.68,vw.y-200),260,490)
	var aspect=portrait.get_size().aspect() if portrait!=null else Vector2(w._m.get("picture",Vector2(1,1))).aspect()
	return Vector2(minf(clampf(vw.x*.62,460,708),maxf(460,28+(tall-132)*aspect)),tall)
func layout()->void:
	if not is_instance_valid(w) or not is_instance_valid(go) or size.x<20:return
	var vw=h.size;var sz=panel_size(vw);var width=sz.x;var height=sz.y;var xx=(vw.x-width)*.5
	if vw.x<1040:xx=maxf(10,minf(xx,vw.x-200-width))
	position=Vector2(xx,maxf(h.drawer.get_rect().end.y+6,maxf(124,(vw.y-height)*.48)));size=Vector2(width,height)
	field=Rect2(10,45,size.x-20,size.y-132)
	var aspect=portrait.get_size().aspect() if portrait!=null else Vector2(w._m.get("picture",Vector2(1,1))).aspect()
	var fit_width=minf(field.size.x,field.size.y*aspect);var fit=Vector2(fit_width,fit_width/maxf(.001,aspect));board=Rect2(field.get_center()-fit*.5,fit)
	bounds(help_button,8,7,27,27);bounds(auto_button,38,7,97,27);bounds(title,140,4,size.x-285,34);bounds(close_button,size.x-37,7,28,27)
	var y=field.end.y+7
	bounds(choose,12,y,130,27);bounds(next_page,148,y,74,27);bounds(msg,230,y,size.x-242,27);bounds(coords,13,y+34,size.x-175,29);bounds(go,size.x-145,y+34,132,29)
	plot()
func place_in(hud_size:Vector2)->void:
	if hud_size.x<=5:return
	var sz=panel_size(hud_size);var width=sz.x;var height=sz.y;var xx=(hud_size.x-width)*.5
	if hud_size.x<1040:xx=maxf(10,minf(xx,hud_size.x-200-width))
	position=Vector2(xx,maxf(h.drawer.get_rect().end.y+6,maxf(124,(hud_size.y-height)*.48)));size=Vector2(width,height);layout()
func plot()->void:
	if not is_instance_valid(go):return
	for n in pins:n.hide();remove_child(n);n.queue_free()
	pins.clear();lines.clear();displayed.clear()
	var rects=[];var start=page*PAGE;var names={}
	for item in all:names[item.name]=int(names.get(item.name,0))+1
	if board.size.x>15 and not w._m.is_empty():
		for i in range(start,mini(all.size(),start+PAGE)):
			var r=all[i];var at:Vector2=board.position+w._xy(r.cell)/Vector2(w._m.picture)*board.size
			if not board.has_point(at):continue
			var t=str(r.name).left(10)+("  "+str(r.id) if names.get(r.name,0)>1 else "");var bw=clampf(get_theme_default_font().get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x+16,50,144)
			var offsets=[Vector2(6,-24),Vector2(6,2),Vector2(-bw-6,-24),Vector2(-bw-6,2)]
			for d in range(1,9):offsets.append(Vector2(6,-24-d*24));offsets.append(Vector2(6,2+d*24))
			var found=false;var hit=Rect2()
			for off in offsets:
				var a:Vector2=(at+off).clamp(board.position+Vector2(2,2),board.end-Vector2(bw+2,24))
				hit=Rect2(a,Vector2(bw,22));found=true
				for occupied in rects:
					if hit.grow(2).intersects(occupied):found=false;break
				if found:break
			if not found:continue
			var pin=button_("Npc"+r.id,t,select.bind(r));pin.tooltip_text="%s #%s · 原格(%d,%d)"%[r.name,r.id,r.cell.x,r.cell.y];pin.flat=false
			for k in ["normal","hover","pressed"]:
				var sty=box_("#233e2eeb" if k=="normal" else "#38683e");sty.border_color=Color("#79b46e");pin.add_theme_stylebox_override(k,sty)
				pin.add_theme_color_override("font_color" if k=="normal" else "font_"+k+"_color",Color("#baff83"))
			bounds(pin,hit.position.x,hit.position.y,bw,22);pins.append(pin);displayed.append(r);rects.append(hit)
			lines.append([at,hit.get_center(),r.id])
	refresh_note();queue_redraw()
func select(row:Dictionary)->void:
	if not visible or key()!=map_key or not db.current(w,row) or row.domain!=domain:return
	current=row.duplicate(true);refresh_note();queue_redraw()
func refresh_note()->void:
	if not is_instance_valid(go):return
	auto_button.text="寻路已开启" if mode else "寻路已暂停";title.text="%s    ×1"%str(w.LABELS.get(w._current_id,w._current_id)).split(" ·")[0]
	next_page.visible=all.size()>PAGE;next_page.text="%d/%d  ›"%[page+1,maxi(1,ceili(float(all.size())/PAGE))]
	msg.text="同地表多域，请先选 ID。" if domain=="" and choose.item_count>1 else ("%d 个可达原 NPC · 当前 %d 个标签"%[all.size(),pins.size()] if domain!="" else "未找到准确原图域，不标 NPC。")
	if not w.has_viewable_source_terrain():msg.text="原地形不可见｜"+msg.text
	if portrait==null:msg.text="无原地图缩图 · 坐标示意｜"+msg.text
	coords.text="点绿字看原格与身份，再选择前往。"
	for i in pins.size():
		var style=pins[i].get_theme_stylebox("normal");style.border_color=Color("#ffea82") if current.get("id","")==displayed[i].id else Color("#79b46e")
	if not current.is_empty():coords.text="%s  [%d,%d] · 图域%s / NPC #%s"%[current.name,current.cell.x,current.cell.y,current.domain,current.id]
	go.disabled=not mode or current.is_empty() or not db.current(w,current) or w._occupied or w._tour
func explain(t:String)->void:help.dialog_text=t;help.popup_centered_clamped(Vector2i(450,145),.88)
func navigate()->void:
	if not visible or key()!=map_key or go.disabled or w._arrival_domain not in ["",domain] or not db.current(w,current):return
	if not db.fresh():
		db.scan(w._root);reset_for_map();layout();msg.text="本机图表已变动，请重新选择。";return
	if w.move_to_cell(current.cell):
		active=current.duplicate(true);w._apply_poi(domain,active.cell,active.name,active.id);h.toggle_map()
		w.notice.emit("按本机图域 %s 寻路：%s #%s (%d,%d)。站稳后按 F。"%[domain,active.name,active.id,active.cell.x,active.cell.y])
	else:msg.text="此格从当前站位无法走到；没有自动交谈。"
func nearby()->bool:
	if active.is_empty() or w._occupied or w._tour or map_key!=key() or not db.current(w,active):return false
	return w._route.is_empty() and w._cell==active.cell and w._poi_npc==active.id and w._poi_cell==active.cell and w._poi_domain==active.domain
func offer()->bool:
	if not nearby():return false
	if not db.fresh():
		clear_owned_target();db.scan(w._root);reset_for_map();w.notice.emit("原图资料已变，请重新选点。");return true
	w._ensure_poi_dialog();var d=w._poi_dialog
	if d._worker!=null:w.notice.emit("原任务索引正在读取，请稍后再按 F。");return true
	if not d._loaded or d._root!=w._root:d.db.load_local(w._root);d._loaded=true;d._root=w._root
	for row in d.db.cards(w,active.domain):
		if row.kind=="原NPC图标" and row.npc_id==active.id and row.reachable and row.cell==[active.cell.x,active.cell.y] and not row.get("quests",[]).is_empty():return false
	explain("%s · #%s\n图域 %s / 原格 (%d,%d)\n已到本机原 NPC 旗标。没有核实可接的原对白或委托；本页仅查看原位置，不发奖、不开店。"%[active.name,active.id,active.domain,active.cell.x,active.cell.y]);return true
func _gui_input(e:InputEvent)->void:
	if not visible or not e is InputEventMouseButton or not e.pressed or e.button_index!=MOUSE_BUTTON_LEFT or not board.has_point(e.position):return
	accept_event();if not mode or w._occupied:return
	var pos=(e.position-board.position)/board.size*Vector2(w._m.picture)
	if w.has_local_encounter() and pos.distance_to(w._xy(w._entry))<26:
		active={};h.toggle_map();w.approach_encounter();return
	var cell=w._inverse(pos)
	if w.is_reachable_cell(cell) and w.move_to_cell(cell):active={};h.toggle_map()
	else:coords.text="此处不可走，请另选原格。"
func _draw()->void:
	if w==null or w._m.is_empty() or board.size.x<1:return
	colorbox(Rect2(Vector2.ZERO,size),Color("#d89a86"),edge,3)
	colorbox(Rect2(Vector2(4,4),size-Vector2(8,8)),Color("#edc2a3"),Color("#f7d7b0"),1)
	draw_line(Vector2(6,39),Vector2(size.x-6,39),Color("#b18061"),2)
	draw_rect(field,Color("#614c42"))
	w.draw_overview_on(self,board,domain)
	for pair in lines:
		var c=Color("#fff087") if str(current.get("id",""))==pair[2] else Color("#8bdb72")
		draw_line(pair[0],pair[1],Color("#1b4128"),3,true);draw_line(pair[0],pair[1],c,1,true);draw_circle(pair[0],3.5,Color("#253322"));draw_circle(pair[0],2.3,c)
