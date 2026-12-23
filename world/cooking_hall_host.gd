extends Control
## Only data-backed local transition; no NPC impersonation or hidden teleport from other maps.
const Hall=preload("res://game/cooking_hall.gd")
const Cook=preload("res://game/cooking.gd")
const Role=preload("res://game/role_creation.gd")
var h;var w;var app
var panel:PanelContainer
var plan
var desc:Label
var confirm_domain:CheckButton
var go_city:Button
var walk:Button
var enter:Button
var opened=false
var own_slot:String
var own_identity:Dictionary={}
func setup(hud,world,host)->void:
	name="CookingHallHost";h=hud;w=world;app=host;own_slot=host.SLOT;own_identity=Role.get_role(host.profile).duplicate(true)
	mouse_filter=MOUSE_FILTER_IGNORE;set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	panel=PanelContainer.new();panel.name="CookingHallWindow";panel.z_index=31;panel.mouse_filter=MOUSE_FILTER_STOP;panel.add_theme_stylebox_override("panel",h._style(Color("#533b32f4"),Color("#d9a56b"),7));add_child(panel);panel.hide()
	var v=VBoxContainer.new();panel.add_child(v)
	var row=HBoxContainer.new();v.add_child(row)
	var t=h._label(20,Color("#ffdda0"));t.text="厨师大厅  /  原图入口";t.size_flags_horizontal=SIZE_EXPAND_FILL;row.add_child(t)
	row.add_child(h._button("×",close))
	desc=Label.new();desc.custom_minimum_size=Vector2(340,108);desc.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;desc.add_theme_font_size_override("font_size",14);v.add_child(desc)
	confirm_domain=CheckButton.new();confirm_domain.name="CookHallDomain";confirm_domain.text="明确选用本机仙隐城域1000";confirm_domain.toggled.connect(func(_x):_refresh());v.add_child(confirm_domain)
	go_city=h._button("本机地图选择 · 仙隐城",_city);go_city.name="CookHallChooseCity";v.add_child(go_city)
	walk=h._button("步行到入口",_walk);walk.name="CookHallWalk";v.add_child(walk)
	enter=h._button("确认本机转场",_enter);enter.name="CookHallEnter";v.add_child(enter)
	h.resized.connect(_layout);panel.resized.connect(_center);w.map_changed.connect(func(_id):close());_layout()
func _center():
	if is_instance_valid(panel):panel.position=(size-panel.size)*.5
func _layout():
	panel.size=Vector2(minf(450,maxf(350,size.x-30)),280);_center()
func allowed()->bool:
	return is_instance_valid(app) and is_instance_valid(w) and app.screen=="world" and app.world_view==w and not app.training and not app.block_save and app.scan_result.get("ok",false) and w.state().external and not w.state().tour and not w.state().engaged and app.SLOT==own_slot and Role.get_role(app.profile)==own_identity
func show_hall():
	if not allowed():return
	panel.show();opened=true;confirm_domain.button_pressed=false;plan=Hall.new()
	var rules=Cook.config()
	if rules.is_empty() or not rules.enabled or not rules.get("allow_hall_entry",true):plan.no("本机厨师大厅入口已关闭。")
	else:plan.begin(app.source,app.supplement)
	_refresh();_layout()
func close():
	opened=false;panel.hide()
func _refresh():
	if plan==null:return
	if plan.phase!="ready":
		confirm_domain.visible=false;go_city.visible=false;walk.visible=false;enter.visible=false
		desc.text=plan.why+"\n当前地图仍可使用明确标记的本机练习灶位。" if plan.phase=="failed" else "正在实解两个原实体地图。缺地图、图块或原锚点时不可转场。";return
	var st=w.state()
	if st.map not in [plan.city,plan.hall]:
		desc.text="两张原图已完成核验。请先通过现有单机地图选择来到仙隐城；之后必须走到本机任务表的食禄仙子位置。\n这不是从任何地点直接使用原服传送。"
		confirm_domain.visible=false;walk.visible=false;enter.visible=false;go_city.visible=true;go_city.disabled=not w._travel_allowed(plan.city);return
	go_city.visible=false
	var is_city=st.map==plan.city
	confirm_domain.visible=is_city and st.known_travel_domain=="" and plan.city_domains.size()>1
	confirm_domain.text="明确选用本机仙隐城域 "+plan.city_domain
	var domain_ok=plan.domain_ok(w,confirm_domain.button_pressed and confirm_domain.visible)
	var point=plan.source_point(w);var reached=st.steps_left==0 and st.cell==[point.x,point.y]
	if is_city:
		desc.text="本机原任务表：食禄仙子 "+plan.npc+" (%d,%d)，域%s。"%[plan.anchor.x,plan.anchor.y,plan.city_domain]+"\n请走到可达相邻格 (%d,%d)。官方旧指南的坐标版本不同，不硬套；本机安全落点非原脚本。"%[point.x,point.y]
	else:
		desc.text="已在实际厨师大厅原图。王一炒的正确坐标尚无证据；从本机返程点 (%d,%d) 返回已核仙隐城邻格。"%[point.x,point.y]
	desc.text+="\n"+("域已明确；可继续。" if domain_ok else "域未明确或当前已落地到另一个域，拒绝冒用。")
	walk.visible=true;enter.visible=true;walk.text="走到食禄仙子位置" if is_city else "走到本机返程点";enter.text="进入厨师大厅（本机）" if is_city else "回仙隐城（本机）"
	walk.disabled=not domain_ok or not w.is_reachable_cell(point) or reached;enter.disabled=not domain_ok or not reached or not w.is_reachable_cell(point)
func _city():
	if not allowed() or plan.phase!="ready" or not go_city.visible or not plan.fresh():return
	var id=plan.city
	if app.select_world_map(id):show_hall()
func _walk():
	if not allowed() or walk.disabled or not plan.fresh():return
	if not w.move_to_cell(plan.source_point(w),false,false):app.tell("原任务锚附近的格点当前不可达。")
func _enter():
	if not allowed() or enter.disabled or not app._wild_slot_current():app.tell("角色档已改变或不可用，尚未过图。");return
	if plan.dispatch(w,confirm_domain.button_pressed and confirm_domain.visible):close()
	else:_refresh()
func _process(_dt):
	if not opened:return
	if not allowed():close();return
	if plan.phase=="terrain":plan.step();_refresh()
	elif plan.phase in ["ready","failed"]:_refresh()
