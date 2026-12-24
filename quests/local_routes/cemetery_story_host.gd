extends Node
const Plan=preload("res://quests/local_routes/cemetery_story_link.gd")
const Disk=preload("res://app/persistence.gd")
const Contract=preload("res://quests/bulk_native/contract.gd")
const Move=preload("res://game/cargo_movement.gd")
var bulk
var app
var w
var plan
var worker:Thread
var pane:Window
var note:Label
var opt:CheckButton
var go:Button
var confirm:Button
var ticket={}
var msg=""
func setup(owner):
	bulk=owner;app=owner.app;w=owner.world
	w.map_changed.connect(func(_id):close())
func _exit_tree():
	if worker!=null:worker.wait_to_finish();worker=null
func formal()->bool:
	return is_instance_valid(bulk) and bulk.alive() and Contract.owner_valid(app.profile) and app._wild_slot_current()
func create():
	if is_instance_valid(pane):return
	pane=Window.new();pane.title="陨仙墓 · 本机剧情行旅";pane.name="CemeteryStoryLink";pane.transient=true;pane.exclusive=true;pane.min_size=Vector2i(420,250);pane.hide();bulk.win.add_child(pane);pane.close_requested.connect(close)
	var m=MarginContainer.new();pane.add_child(m);m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for k in ["left","right","top","bottom"]:m.add_theme_constant_override("margin_"+k,12)
	var col=VBoxContainer.new();m.add_child(col)
	bulk.label(col,"原2110 ↔ 原2120。原路线编号不互签；此为可选本机路径，并非原R门。须等级120–300、空货、两张主根真DMAP完整且实际走到本机站。")
	opt=CheckButton.new();opt.text="启用本机墓地行旅（默认关）";col.add_child(opt);opt.toggled.connect(set_opt)
	note=bulk.label(col,"");note.custom_minimum_size.y=100
	var row=HBoxContainer.new();col.add_child(row)
	go=bulk.button(row,"CemeteryLinkWalk","核对两原图",step_)
	confirm=bulk.button(row,"CemeteryLinkConfirm","本人确认转场",commit)
	bulk.button(row,"CemeteryLinkClose","返回",close)
func open():
	if not formal():app.tell("须正式本人未变化的实际存档。");return
	create();ticket={};msg="";opt.set_pressed_no_signal(Plan.config().get("enabled",false));pawn_refresh();pane.popup_centered_clamped(Vector2i(560,300),.93)
func set_opt(v:bool):
	if not formal() or worker!=null:return
	var c=Plan.config()
	if c.is_empty():msg="配置损坏，请检查原本机参数文件；未覆盖。";pawn_refresh();return
	c.enabled=v;c.erase("schema")
	var r=Disk.write_json(Plan.LOCAL,c)
	msg=r.message;ticket={};plan=null;pawn_refresh()
func prepare(root:String,extra:String):
	var p=Plan.new();p.prepare(root,extra);return p
func step_():
	if not formal() or worker!=null or not Plan.config().get("enabled",false):return
	var from=Plan.domain(w.state())
	if from=="":
		# Unique physical map selection uses the ordinary authorized entry.
		# Never assign a shared domain from the name of cemetery.
		if not Move.status(app.profile).ok or Move.status(app.profile).cargo!=0 or w.state().steps_left!=0 or w.state().engaged or w.state().sword_flying or w.auxiliary_move_reason("local_story")!="" or not Contract.number(app.profile.get("level"),120,300) or w._travel_key!="":
			msg="须真实本人120级、站定空货，不能借此绕过移动限制。";pawn_refresh();return
		if w.state().map==Plan.PHYSICAL[Plan.U]:msg="该实际图域有冲突，请重新从正常地图入口进入。";pawn_refresh();return
		if not app.select_world_map(Plan.PHYSICAL[Plan.U]):msg="唯一原2110普通入口未通过。";pawn_refresh();return
		close();bulk.cancel();app.tell("已选择正常唯一原2110地图；重新打开本机墓地行旅核对。");return
	if plan==null or not plan.ready or plan.root!=app.source or plan.extra!=app.supplement or plan.policy!=Plan.config():
		msg="后台逐块核两张实际原地表、方向站点及根任务脚格…";worker=Thread.new()
		if OS.has_feature("web") and not OS.has_feature("threads") or worker.start(prepare.bind(app.source,app.supplement))!=OK:
			worker=null;single.call_deferred(app.source,app.supplement)
		pawn_refresh();return
	if plan.world_ok(w,from,true):
		ticket=plan.quote(w,app.profile,app.SLOT);msg="双原图与本人站位核对；明确确认转场，不产生奖励。" if ticket.ok else ticket.message
		if not ticket.ok:ticket={}
		pawn_refresh();return
	var r=plan.walk(w,app.profile);msg=r.message
	if r.ok:close();bulk.cancel();app.tell(msg)
	else:
		plan=null;pawn_refresh()
func single(root:String,extra:String):
	plan=prepare(root,extra);pawn_refresh()
func commit():
	if not formal() or ticket.is_empty() or plan==null or not pane.visible:return
	var t=ticket;ticket={};var r=plan.transfer(w,app.profile,app.SLOT,t)
	msg=r.message
	if r.ok:close();bulk.cancel();app.tell(msg)
	else:pawn_refresh()
func pawn_refresh():
	if not is_instance_valid(pane):return
	var enabled=Plan.config().get("enabled",false);var from=Plan.domain(w.state())
	opt.disabled=worker!=null;go.disabled=worker!=null or not enabled;confirm.disabled=true
	go.text="选择普通唯一原2110图" if from=="" else "核对双原图"
	note.text=msg if msg!="" else ("先从唯一2110原图进入，实际走到本站。" if from=="" else "原源域 "+from+"；先核对两图。")
	if plan!=null and plan.ready and from!="":
		var q=plan.proof[from];note.text+="\n原域%s站(%d,%d) ↔ %s，双地图及根任务脚格通过。"%[from,q.station.x,q.station.y,Plan.target(from)]
		var at=plan.world_ok(w,from,true)
		go.text="核对本次转场" if at else "步行到本机站"
		confirm.disabled=not at or ticket.is_empty() or not enabled
	elif plan!=null:note.text+="\n"+plan.why
func close():
	if is_instance_valid(pane):pane.hide()
	ticket={};msg=""
func _process(_dt):
	if worker!=null and not worker.is_alive():
		plan=worker.wait_to_finish();worker=null;msg=plan.why
		if not formal():close()
		else:pawn_refresh()
