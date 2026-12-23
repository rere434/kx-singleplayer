extends Control
const Model=preload("res://game/double_experience_potion.gd")
const Benefits=preload("res://game/blessing_experience.gd")
var app;var w;var h
var plan
var icon:TextureRect
var caption:Label
var popup:Control
var panel:Control
var desc:Label
var confirm:Button
var opened=false
var owner_stamp=[]
var refresh_at=0
var original_status=false
func _ready():mouse_filter=MOUSE_FILTER_IGNORE
func setup(hud,world,host):
	name="DoubleExperienceHost";h=hud;w=world;app=host;set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	owner_stamp=[app.source,app.SLOT,Model.Rest.owner(app.profile)]
	plan=Model.new()
	if app.profile.get(Model.KEY) is Dictionary:plan.prepare(app.source,str(app.profile[Model.KEY].get("item",Model.ID)))
	icon=TextureRect.new();icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;icon.mouse_filter=MOUSE_FILTER_IGNORE;add_child(icon)
	icon.texture=w._s.texture(w._s.locate(Model.STATUS))
	original_status=icon.texture!=null
	caption=h._label(13,Color("#ffdd99"));caption.name="DoubleExperienceTime";add_child(caption)
	h.resized.connect(layout);layout();refresh()
func layout():
	if not is_instance_valid(h):return
	h._bounds(icon,h.size.x-365,142,24,24);h._bounds(caption,h.size.x-338,143,140,22)
	if is_instance_valid(panel):
		panel.size=Vector2(minf(415,size.x-18),maxf(150,panel.get_combined_minimum_size().y));panel.position=(size-panel.size)*.5
func context()->bool:
	return is_instance_valid(w) and app.world_view==w and app.screen=="world" and not app.training and not app.block_save and app.scan_result.get("ok",false) and [app.source,app.SLOT,Model.Rest.owner(app.profile)]==owner_stamp and owner_stamp[-1]!="" and w.state().external and not w.state().tour and not w.state().engaged and not w.is_jumping() and w.state().steps_left==0
func refresh():
	var present=app.profile.has(Model.KEY)
	if present and app.profile[Model.KEY] is Dictionary and not opened:
		var id=str(app.profile[Model.KEY].get("item",Model.ID))
		if id!=plan.item_id:plan.prepare(app.source,id)
	var s=plan.status(app.profile,Model.Rest.now()) if present else {"ok":true,"remain":0}
	var daily={"ok":true,"active":false,"remain":0}
	if app.profile.has(Benefits.KEY):
		var m=Benefits.cached(app.source)
		daily=m.status(app.profile,Model.Rest.now()) if m!=null else {"ok":false,"active":false,"remain":0}
	var medicine_visible=present and (not s.ok or s.remain>0)
	var daily_visible=app.profile.has(Benefits.KEY) and (not daily.ok or daily.active)
	caption.visible=medicine_visible or daily_visible
	icon.visible=caption.visible and original_status
	if caption.visible:
		var d=s if medicine_visible else daily;var sec=int(d.get("remain",0))
		caption.text=("双倍药水 " if medicine_visible else "祝福双倍 ")+("%02d:%02d"%[floori(sec/60.),sec%60] if d.ok else "待核")
func dialog(id:String=Model.ID):
	if opened or not context():return
	if not Benefits.permit_potion(app.profile,app.source,Model.Rest.now()):app.tell("当前祝福每日双倍已生效或收据未核，大小瓶药不叠。");return
	var existing=app.profile.get(Model.KEY,{})
	if app.profile.has(Model.KEY):
		if not existing is Dictionary or not plan.prepare(app.source,str(existing.get("item",Model.ID))):app.tell("原双倍药状态未核。");return
		var a=plan.status(app.profile,Model.Rest.now())
		if not a.ok or a.remain>0:app.tell("已有双倍药或者状态未核，不叠加。");return
	if not plan.prepare(app.source,id):app.tell(plan.why);refresh();return
	var s={"ok":true,"remain":0}
	if not s.ok:app.tell(s.message);return
	if s.remain>0:app.tell("当前已有双倍经验药水，不叠时。");return
	opened=true;popup=Control.new();popup.name="DoubleExpDialog";popup.mouse_filter=MOUSE_FILTER_STOP;add_child(popup);popup.set_anchors_and_offsets_preset(PRESET_FULL_RECT);popup.z_index=110
	panel=PanelContainer.new();panel.add_theme_stylebox_override("panel",h._style(Color("#c4935dfa"),Color("#f4d4a4"),7));popup.add_child(panel)
	var stack=VBoxContainer.new();panel.add_child(stack)
	var title=h._label(19,Color("#fff0bb"));title.text="使用"+plan.item_name;stack.add_child(title)
	desc=h._label(15,Color("#5f3028"));desc.remove_theme_constant_override("outline_size");desc.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;desc.custom_minimum_size=Vector2(345,69);stack.add_child(desc)
	desc.text="消耗原药水×1，%d秒内野外人物经验+%d%%%s。与精神焕发按未加成经验各自相加（本机规则）。"%[plan.duration,plan.settings.bonus_pct,"；实际出阵幻兽也享受" if plan.settings.apply_pet else ""]
	var bar=HBoxContainer.new();bar.alignment=BoxContainer.ALIGNMENT_CENTER;stack.add_child(bar)
	confirm=h._button("确定",commit);confirm.name="ConfirmDoubleExperience";bar.add_child(confirm);bar.add_child(h._button("取消",close));layout()
func close():
	opened=false
	if is_instance_valid(popup):popup.hide();popup.queue_free()
	popup=null;panel=null
func commit():
	if not opened or not context() or not app._wild_slot_current():return
	var q=plan.use(app.profile,Model.Rest.now())
	if not q.ok:desc.text=q.message;return
	var r=app._commit_world_shop(q.profile,w,app.profile,app.source,app.SLOT)
	if not r.get("ok",false):desc.text="保存失败，不扣药也不生效。";return
	app.profile.clear();app.profile.merge(q.profile,true);close();refresh();app.tell("原双倍药已生效。")
func _process(_dt):
	if opened and not context():close()
	if Time.get_ticks_msec()>=refresh_at:refresh_at=Time.get_ticks_msec()+500;refresh()
func _input(ev:InputEvent):
	if opened and ev is InputEventKey:
		if ev.pressed and not ev.echo and ev.keycode==KEY_ESCAPE:close()
		get_viewport().set_input_as_handled()
