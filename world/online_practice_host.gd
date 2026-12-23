extends Control
const Model=preload("res://game/online_practice.gd")
const Art=preload("res://app/breeder_art.gd")
const Benefits=preload("res://game/blessing_experience.gd")
var app
var w
var h
var clock
var model
var pane:Control
var bg
var status:Label
var target:OptionButton
var action:BaseButton
var accept:Button
var daily_btn:Button
var benefit_note:Label
var prompt:Label
var item=""
var opened=false
var native_bg=false
var next_refresh=0
func _ready()->void:mouse_filter=MOUSE_FILTER_IGNORE
func setup(hud,world,host)->void:
	name="OnlinePracticeHost";h=hud;w=world;app=host;clock=app.practice_clock;model=clock.model
	set_anchors_and_offsets_preset(PRESET_FULL_RECT);h.resized.connect(layout)
func label_(parent:Control,txt:String,x:int,y:int,wi:int,he:int,fs:int=13)->Label:
	var l=Label.new();l.text=txt;l.add_theme_font_size_override("font_size",fs);l.add_theme_color_override("font_color",Color("#522a20"));l.mouse_filter=MOUSE_FILTER_IGNORE;l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;parent.add_child(l);h._bounds(l,x,y,wi,he);return l
func layout()->void:
	if not is_instance_valid(pane):return
	var f=minf(1.,minf((size.x-16)/300.,(size.y-16)/370.));pane.scale=Vector2.ONE*maxf(.45,f);pane.position=(size-Vector2(300,370)*pane.scale)*.5
func context()->bool:
	return app.screen=="world" and app.world_view==w and clock.allowed(app) and w.state().steps_left==0 and not w.state().engaged and not w.is_jumping() and app._wild_slot_current()
func open(id:String="")->void:
	if opened:close()
	if not context():return
	if is_instance_valid(app.local_auto_patrol) and app.local_auto_patrol.active:app.local_auto_patrol.stop("查看祝福在线练功")
	if not clock.ensure(app.source):app.tell(model.why);return
	item=id;opened=true;pane=Control.new();pane.name="OnlinePracticePanel";add_child(pane);pane.size=Vector2(300,370);pane.mouse_filter=MOUSE_FILTER_STOP;pane.z_index=120
	var raw=w._s.decode_image(w._s.locate(Model.UI));native_bg=raw!=null
	if native_bg:
		var a=TextureRect.new();a.texture=ImageTexture.create_from_image(raw.get_region(raw.get_used_rect()));a.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;a.mouse_filter=MOUSE_FILTER_IGNORE;pane.add_child(a);h._bounds(a,0,0,300,370)
	else:
		var box=Panel.new();box.add_theme_stylebox_override("panel",h._style(Color("#dfb284"),Color("#8c4c37"),7));box.mouse_filter=MOUSE_FILTER_IGNORE;pane.add_child(box);h._bounds(box,0,0,300,370)
		label_(pane,"经验领取 · 本机",77,12,200,30,19)
		label_(pane,"原皮贴图缺失，按原布局文字补足。",21,44,256,25,11)
	var close_btn=h._button("×",close);pane.add_child(close_btn);h._bounds(close_btn,266,8,26,26)
	label_(pane,"祝福状态 / 本机在线练功",19,75,263,24,15)
	status=label_(pane,"",19,102,262,67,13)
	daily_btn=h._button("领取今日1小时双倍",daily_grant);daily_btn.name="ClaimBlessingDailyDouble";pane.add_child(daily_btn);h._bounds(daily_btn,70,169,160,28)
	benefit_note=label_(pane,"",19,199,263,46,12)
	label_(pane,"神之祝福额外经验",20,249,230,19,15)
	target=OptionButton.new();pane.add_child(target);h._bounds(target,20,273,184,27)
	target.add_item("人物 / 当前保育");target.set_item_metadata(0,"hero")
	var yr=Model.Yuan.status(app.profile)
	if yr.ok and yr.get("exists",false):
		target.add_item("元婴");target.set_item_metadata(target.item_count-1,"yuan")
	for key in app.profile.get("pets",{}):
		var p=app.profile.pets[key]
		if p is Dictionary and p.get("deployed",false) and app.growth.initials.inspect(p).ok:
			target.add_item(str(p.get("name",key)));target.set_item_metadata(target.item_count-1,"pet:"+str(key))
	target.select(0)
	action=Art.control(app.source,"EXPReceive_ReceiveBtn","data/interface/expreceive/receivebtn","领取100点");pane.add_child(action);action.name="PracticeClaim";action.pressed.connect(claim);h._bounds(action,211,274,73,26)
	prompt=label_(pane,"",20,302,264,64,12)
	if item!="":
		target.hide();action.hide();daily_btn.hide()
		accept=h._button("确认使用祝福",activate);accept.name="ConfirmPracticeBless";pane.add_child(accept);h._bounds(accept,80,274,144,27)
	layout();refresh()
func refresh()->void:
	if not opened:return
	var q=model.inspect(app.profile,Model.Rest.now())
	if not q.ok:status.text=q.message
	elif not q.exists:status.text="尚无原祝福。可用本机灵石在原商城兑换星／月／神之祝福。"
	else:
		status.text="%s：%s\n练功点 %d/%d · 每%d秒+%d点（仅实际运行），满100可领取。"%[Model.FACTS[q.record.id][0],"剩余 %d秒"%q.remain if q.active else "已到期",q.points,model.cfg.point_cap,model.cfg.minute_seconds,model.cfg.points_per_minute]
	var benefits=Benefits.cached(app.source)
	if benefits==null:
		daily_btn.disabled=true;benefit_note.text="原额外经验来源未核。其他网络权益关闭。"
	else:
		var ready=benefits.available(app.profile,Model.Rest.now());var d=benefits.status(app.profile,Model.Rest.now())
		daily_btn.disabled=not ready.ok or item!=""
		daily_btn.tooltip_text=ready.message
		daily_btn.text="领取今日%d秒双倍"%int(benefits.cfg.daily_duration_seconds) if int(benefits.cfg.daily_duration_seconds)!=3600 else "领取今日1小时双倍"
		benefit_note.text=("人物普通战额外+%d%%"%int(benefits.cfg.battle_pct) if benefits.cfg.enabled and q.get("active",false) else "无有效祝福额外经验")+" · "+("今日双倍余%d秒"%int(d.remain) if d.get("active",false) else "不与大小瓶叠加")+"。其余原网络福利关闭。"
	if item!="":
		var r=model.rows.get(item,{})
		accept.disabled=r.is_empty() or not q.ok or q.active or int(app.profile.get("inventory",{}).get(item,0))<1
		prompt.text="原%s ×1，期限%d天；本机已接经验权益；不冒称全部原特权。"%[r.get("name","祝福"),int(r.get("days",0))]
	else:action.disabled=not q.ok or q.points<Model.CLAIM
func activate()->void:
	if not context() or item=="":return
	var q=model.activate(app.profile,item,Model.Rest.now())
	if not q.ok:prompt.text=q.message;return
	if not write(q.profile):prompt.text="真实存档失败，没有扣祝福。";return
	clock.reset();app.tell(q.message);close()
func daily_grant()->void:
	if not context() or item!="":return
	var m=Benefits.cached(app.source)
	if m==null:prompt.text="原每日双倍未核。";return
	var q=m.grant(app.profile,Model.Rest.now())
	if not q.ok:prompt.text=q.message;return
	if not write(q.profile):prompt.text="真实存档失败，今日双倍未领取。";return
	prompt.text=q.message;app.tell(q.message);refresh()
	var double_host=w.find_child("DoubleExperienceHost",true,false)
	if double_host!=null:double_host.refresh()
func claim()->void:
	if not context() or item!="" or target.selected<0:return
	var id=str(target.get_item_metadata(target.selected));var q=model.claim(app.profile,id,Model.Rest.now(),app.growth)
	if not q.ok:prompt.text=q.message;return
	if not write(q.profile):prompt.text="存档失败，点数与经验不变。";return
	prompt.text=q.message;app.tell(q.message);refresh()
func write(p:Dictionary)->bool:
	app.capture_world()
	var s=app._commit_mode_candidate(p,"world",app.source)
	if not s.get("ok",false):return false
	app.profile.clear();app.profile.merge(p,true);return true
func close()->void:
	opened=false;item=""
	if is_instance_valid(pane):pane.hide();pane.queue_free()
	pane=null
func _process(_dt:float)->void:
	if app.screen!="world" or app.world_view!=w:
		if opened:close()
		return
	if Time.get_ticks_msec()<next_refresh:return
	next_refresh=Time.get_ticks_msec()+500
	var q=model.inspect(app.profile,Model.Rest.now()) if clock.source_ready else {"ok":false}
	for row in h.bottom:
		if row[0].text!="在线练功":continue
		row[2].text="练功 %d"%int(q.get("points",0)) if q.get("ok",false) and q.get("exists",false) else "在线练功"
		row[0].tooltip_text="本机在线练功：已存%d点，满100可领取；不联网。"%int(q.get("points",0))
		break
	if opened:refresh()
func _input(ev:InputEvent)->void:
	if opened and ev is InputEventKey:
		if ev.pressed and not ev.echo and ev.keycode==KEY_ESCAPE:close()
		get_viewport().set_input_as_handled()
