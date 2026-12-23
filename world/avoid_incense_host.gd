extends Control
const Model=preload("res://game/avoid_incense.gd")
const Role=preload("res://game/role_creation.gd")
var app;var w;var h
var plan
var icon:BaseButton
var lower:BaseButton
var caption:Label
var popup:Control
var confirm:Button
var desc:Label
var opened=false
var mode=""
var owner_stamp=[]
var refresh_at=0
var native_status=false
func _ready():mouse_filter=MOUSE_FILTER_IGNORE
func setup(hud,world,host):
	name="AvoidIncenseHost";h=hud;w=world;app=host;set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	owner_stamp=[app.source,app.SLOT,Model.Rest.owner(app.profile)]
	plan=Model.new()
	# Keep the normal world boot simple when the player hasn't ever obtained this status.
	if app.profile.has(Model.KEY):plan.prepare(app.source)
	var source_icon=w._s.texture(w._s.locate(Model.STATUS))
	var btn=w._s.texture(w._s.locate(Model.BUTTON))
	native_status=source_icon!=null
	icon=make_button(source_icon if native_status else btn,"香");icon.name="AvoidIncenseStatus";icon.pressed.connect(func():dialog("extinguish"));add_child(icon)
	lower=make_button(btn,"熄香");lower.name="ExtinguishIncense";lower.pressed.connect(func():dialog("extinguish"));add_child(lower)
	caption=h._label(12,h.GOLD);caption.name="AvoidIncenseTime";add_child(caption)
	h.resized.connect(layout);refresh();layout()
func make_button(tex:Texture2D,txt:String)->BaseButton:
	if tex==null:return h._button(txt,func():pass)
	var b=TextureButton.new();b.texture_normal=tex;b.ignore_texture_size=true;b.stretch_mode=TextureButton.STRETCH_KEEP_ASPECT_CENTERED;b.focus_mode=FOCUS_NONE;return b
func layout():
	if not is_instance_valid(h):return
	h._bounds(icon,h.size.x-365,112,25,25);h._bounds(caption,h.size.x-337,113,120,22)
	h._bounds(lower,h.size.x-52,h.size.y-151,43,39)
	if is_instance_valid(popup):
		var box=popup.get_node("ConfirmPanel");var target=Vector2(minf(410,size.x-18),maxf(145,box.get_combined_minimum_size().y))
		box.size=target;box.position=(size-target)*.5
func context()->bool:
	return is_instance_valid(w) and app.world_view==w and app.screen=="world" and not app.training and not app.block_save and app.scan_result.get("ok",false) and [app.source,app.SLOT,Model.Rest.owner(app.profile)]==owner_stamp and owner_stamp[-1]!="" and w.state().external and not w.state().tour and not w.state().engaged and not w.is_jumping() and w.state().steps_left==0
func refresh():
	var present=app.profile.has(Model.KEY)
	var s=plan.status(app.profile,Model.Rest.now()) if present else {"ok":true,"remain":0}
	var visible_status=present and (not s.ok or s.remain>0)
	icon.visible=visible_status;lower.visible=visible_status;caption.visible=visible_status
	if visible_status:
		var sec=int(s.get("remain",0))
		var clock="%02d:%02d"%[floori(sec/60.),sec%60] if s.ok else "资料待核"
		caption.text="避魔香 "+clock
		var tip="避魔香状态 · "+clock+"\n保护免受自动遇敌；原敌等级差条件须核。"
		if not native_status:tip+="\n状态专图缺失，显示同一原功能按钮。"
		icon.tooltip_text=tip;lower.tooltip_text=tip+"\n点击确认熄灭，不退还物品。"
func dialog(which:String):
	if opened or not context():return
	if not plan.prepare(app.source):app.tell(plan.why);refresh();return
	var s=plan.status(app.profile,Model.Rest.now())
	if not s.ok:app.tell(s.message);return
	if which=="use" and s.remain>0:app.tell("已有有效避魔香，不重复消耗。");return
	if which=="extinguish" and s.remain<=0:return
	mode=which;opened=true
	popup=Control.new();popup.name="IncenseDialog";popup.mouse_filter=MOUSE_FILTER_STOP;add_child(popup);popup.set_anchors_and_offsets_preset(PRESET_FULL_RECT);popup.z_index=110
	var box=PanelContainer.new();box.name="ConfirmPanel";box.add_theme_stylebox_override("panel",h._style(Color("#c4935dfb"),Color("#f5d5a3"),7));popup.add_child(box)
	var v=VBoxContainer.new();box.add_child(v)
	var title=h._label(19,Color("#fff0bb"));title.text="使用避魔香" if mode=="use" else "熄灭避魔香？";v.add_child(title)
	desc=h._label(15,Color("#5f3028"));desc.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;desc.custom_minimum_size=Vector2(340,65);desc.remove_theme_constant_override("outline_size");v.add_child(desc)
	desc.text="消耗避魔香 ×1，生效%d秒。仅暂停自动遭遇；明确手动斗法照常。"%int(plan.settings.duration_seconds) if mode=="use" else "熄灭后停止保护，不退还已用的香。是否确定？"
	var row=HBoxContainer.new();row.alignment=BoxContainer.ALIGNMENT_CENTER;v.add_child(row)
	confirm=h._button("确定",commit);confirm.name="ConfirmIncense";row.add_child(confirm);row.add_child(h._button("取消",close))
	layout()
func close():
	opened=false;mode=""
	if is_instance_valid(popup):popup.hide();popup.queue_free()
	popup=null
func commit():
	if not opened or not context() or not app._wild_slot_current():return
	var now=Model.Rest.now()
	var result=plan.use(app.profile,now) if mode=="use" else plan.extinguish(app.profile,now)
	if not result.ok:desc.text=result.message;return
	var save=app._commit_world_shop(result.profile,w,app.profile,app.source,app.SLOT)
	if not save.get("ok",false):desc.text="保存失败，不消耗也不改变香的状态。";return
	app.profile.clear();app.profile.merge(result.profile,true)
	if mode=="use":
		if is_instance_valid(app.local_auto_patrol) and app.local_auto_patrol.active:app.local_auto_patrol.stop("已点燃避魔香")
		var marker=h.get_node_or_null("LocalPatrol")
		if marker!=null and marker.enabled:
			marker.enabled=false;marker.generation+=1;marker.busy=false;marker.clear_mark();marker.reset_steps();marker.write_session();marker.refresh()
		app.tell("避魔香已生效，原敌等级未证时暂缓自动遭遇；手动挑战不受影响。")
	else:app.tell("避魔香已熄灭。")
	close();refresh()
func _process(_dt):
	if opened and not context():close()
	if Time.get_ticks_msec()<refresh_at:return
	refresh_at=Time.get_ticks_msec()+500;refresh()
func _input(ev:InputEvent):
	if not opened:return
	if ev is InputEventKey:
		if ev.pressed and not ev.echo and ev.keycode==KEY_ESCAPE:close()
		get_viewport().set_input_as_handled()
