extends Node
## Explicit production-only two-map station workflow with two user actions:
## walk to the real checked station, then confirm the exact route/cargo.
const Plan=preload("res://game/production_travel.gd")
const Move=preload("res://game/cargo_movement.gd")
const Rest=preload("res://game/local_rest.gd")
const Drop=preload("res://game/cargo_loss.gd")
var app
var w
var raw_host
var plan
var pane:Window
var status:Label
var cargo_text:Label
var primary:Button
var confirm:Button
var ticket={}
func setup(host,world,raw):
	name="ProductionTravelHost";app=host;w=world;raw_host=raw;w.map_changed.connect(func(_id):reset())
func formal()->bool:
	return is_instance_valid(app) and is_instance_valid(w) and app.screen=="world" and w==app.world_view and not w.is_queued_for_deletion() and not app.training and not app.block_save and app.scan_result.get("ok",false) and Rest.owner(app.profile)!="" and FileAccess.file_exists(app.SLOT)
func _label(v:VBoxContainer,txt:String,n:int)->Label:
	var x=Label.new();x.text=txt;x.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;x.add_theme_font_size_override("font_size",n);v.add_child(x);return x
func _button(v:HBoxContainer,txt:String,name_:String,fn:Callable)->Button:
	var b=Button.new();b.text=txt;b.name=name_;b.pressed.connect(fn);v.add_child(b);return b
func _window():
	if is_instance_valid(pane):return
	pane=Window.new();pane.name="ProductionTravelWindow";pane.title="本机生产行旅 · 非原门";pane.transient=true;pane.exclusive=true;pane.min_size=Vector2i(320,200);add_child(pane);pane.hide();pane.close_requested.connect(close)
	var m=MarginContainer.new();pane.add_child(m);m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for k in ["left","top","right","bottom"]:m.add_theme_constant_override("margin_"+k,12)
	var v=VBoxContainer.new();v.add_theme_constant_override("separation",8);m.add_child(v)
	_label(v,"◇ 本机生产行旅（可选）",22)
	_label(v,"原仙隐1000 ↔ 原采集区10481。只有两张实际原地形和确切逻辑域通过才开放；原采集大师和原门未核，不冒充。去程必须空货。",13)
	status=_label(v,"",14);status.custom_minimum_size.y=76
	cargo_text=_label(v,"",13);cargo_text.custom_minimum_size.y=60
	var row=HBoxContainer.new();v.add_child(row)
	primary=_button(row,"准备","ProductionTripStep",step_)
	confirm=_button(row,"确认本机转场","ProductionTripConfirm",commit)
	_button(row,"取消/返回","ProductionTripCancel",close)
func open():
	if not formal():return
	_window();ticket={};confirm.disabled=true;primary.disabled=true;cargo_text.text=""
	if raw_host.task!="" or raw_host._has_pending():
		status.text="请先完成或明确放弃目前的采集/加工工作，未完成物料不会和行旅合并。";pane.popup_centered_clamped(Vector2i(540,330),.94);return
	var cfg=Plan.config();var from=Plan.domain(w.state())
	if cfg.is_empty() or not cfg.enabled:status.text="默认关闭。需要时在本机开发参数中开启生产行旅；载货返城另需开启。"
	elif from=="":status.text="当前并非已确定的1000或10481原逻辑域。从普通列表选了同一地图皮，不是采集区/原仙隐城到达。"
	else:
		if plan==null or plan.root!=app.source or plan.extra!=w._extra or plan.policy!=cfg or plan.phase not in ["checking","finding","ready"]:
			plan=Plan.new();plan.begin(app.source,w._extra)
		refresh()
	pane.popup_centered_clamped(Vector2i(540,330),.94)
func refresh():
	if not is_instance_valid(pane) or plan==null:return
	var from=Plan.domain(w.state());status.text=plan.why
	primary.disabled=true;confirm.disabled=true
	if plan.phase!="ready" or from=="":return
	var s=Move.status(app.profile)
	var q=plan.proof[from];var to=Plan.target(from);var destination=plan.proof[to]
	status.text="实际原域%s · 本机站(%d,%d)\n目的原域%s · 站(%d,%d)；完整图块 %d/%d 与返程已核。"%[from,q.station.x,q.station.y,to,destination.station.x,destination.station.y,q.tile_references,destination.tile_references]
	cargo_text.text="当前原料 %d单位；实际运输车 %s。"%[s.cargo,s.vehicle if s.vehicle!="" else "无"]
	if not s.ok:
		cargo_text.text=s.message;return
	if from==Plan.C and s.cargo>0:
		cargo_text.text+=" 去采集区需空货，先到原矿/木加工师。";return
	if s.cargo>0 and (from!=Plan.A or not plan.policy.allow_loaded_return or not s.loaded or not Plan.Raw.Production.digest(Drop.cart_uid(app.profile,s.vehicle))):
		cargo_text.text+=" 载货返程未获专用配置与真UID车证明。";return
	var at=plan.world_ok(w,from,true)
	if not ticket.is_empty():
		cargo_text.text="已核对待确认路线：%s → %s；原车%s、实际货%d单位。保原物、无额外奖，不是原门。"%[ticket.from,ticket.to,ticket.hold.vehicle,ticket.hold.units]
		confirm.disabled=not at;return
	primary.text="核对本机路线" if at else "步行到本机站"
	primary.disabled=not plan.world_ok(w,from,false)
func step_():
	if not formal() or plan==null or plan.phase!="ready" or not ticket.is_empty() or raw_host.task!="" or raw_host._has_pending():return
	var from=Plan.domain(w.state())
	if not plan.world_ok(w,from,true):
		var q=plan.walk(w,app.profile)
		if not q.ok:status.text=q.message;return
		raw_host.close();pane.hide();app.tell(q.message);return
	if not app._wild_slot_current():status.text="实际存档已变化；未转场。";return
	var q=plan.quote(w,app.profile,app.SLOT)
	if not q.ok:status.text=q.message;return
	ticket=q;refresh()
func commit():
	if not formal() or plan==null or ticket.is_empty() or raw_host.task!="" or raw_host._has_pending():return
	if not app._wild_slot_current():ticket={};status.text="实际档已变；不转场。";return
	var saved=ticket;ticket={}
	var q=plan.transfer(w,app.profile,app.SLOT,saved)
	if not q.ok:status.text=q.message;confirm.disabled=true;primary.disabled=false;return
	raw_host.close();close();app.tell(q.message)
func close():
	if is_instance_valid(pane):pane.hide()
	ticket={}
	if plan!=null and plan.phase in ["checking","finding"]:plan=null
func reset():
	close();plan=null;ticket={}
func _process(_dt):
	if not is_instance_valid(pane) or not pane.visible:return
	if not formal():reset();return
	if plan!=null and plan.phase in ["checking","finding"]:plan.step(5,4000);refresh()
