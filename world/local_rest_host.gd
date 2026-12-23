extends Control
## Source menu icon, local voluntary countdown; deliberately retain normal scene pose.
const Rest=preload("res://game/local_rest.gd")
const Role=preload("res://game/role_creation.gd")
var h;var w;var app
var own_slot="";var own_role={}
var model
var opened=false
var mode=""
var own_world_pause=false
var textures:Array[Texture2D]=[]
var shade:ColorRect
var prompt:Panel
var note:Label
var icon:TextureRect
var begin_btn:Button
var cancel_btn:Button
var chip:Label
var chip_icon:TextureRect
var trigger:Button
var checked=0
func context()->bool:
	return is_instance_valid(app) and is_instance_valid(w) and app.screen=="world" and app.world_view==w and not w.is_queued_for_deletion() and not app.training and not app.block_save and app.scan_result.get("ok",false) and w.state().external and not w.state().tour and not w.state().engaged and app.SLOT==own_slot and Role.get_role(app.profile)==own_role
func stationary()->bool:return context() and w.state().steps_left==0
func style(bg:String,line:String)->StyleBoxFlat:
	var s=StyleBoxFlat.new();s.bg_color=Color(bg);s.border_color=Color(line);s.set_corner_radius_all(5);s.set_border_width_all(2);return s
func label(t:String,px:int)->Label:
	var n=Label.new();n.text=t;n.mouse_filter=MOUSE_FILTER_IGNORE;n.add_theme_font_size_override("font_size",px);n.add_theme_color_override("font_color",Color("#ffdf95"));n.add_theme_constant_override("outline_size",2);n.add_theme_color_override("font_outline_color",Color("#43231c"));n.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;return n
func button(n:String,t:String,cb:Callable)->Button:
	var b=Button.new();b.name=n;b.text=t;b.focus_mode=FOCUS_NONE;b.add_theme_font_size_override("font_size",15);b.add_theme_stylebox_override("normal",style("#7d482e","#c7a36b"));b.add_theme_stylebox_override("hover",style("#ac7447","#f0d28a"));b.pressed.connect(cb);return b
func image()->TextureRect:
	var n=TextureRect.new();n.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;n.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;n.mouse_filter=MOUSE_FILTER_IGNORE;return n
func setup(hud,world,owner):
	name="LocalRestHost";h=hud;w=world;app=owner;own_slot=app.SLOT;own_role=Role.get_role(app.profile).duplicate(true);mouse_filter=MOUSE_FILTER_IGNORE;set_anchors_and_offsets_preset(PRESET_FULL_RECT);z_index=94
	shade=ColorRect.new();shade.color=Color(0.14,.09,.08,.12);shade.mouse_filter=MOUSE_FILTER_STOP;add_child(shade);shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT);shade.hide()
	prompt=Panel.new();prompt.name="RestPrompt";prompt.add_theme_stylebox_override("panel",style("#76482de9","#e1ac78"));shade.add_child(prompt);prompt.size=Vector2(356,174)
	icon=image();prompt.add_child(icon);icon.position=Vector2(7,6);icon.size=Vector2(54,54)
	note=label("",16);note.name="RestStatus";prompt.add_child(note);note.position=Vector2(65,8);note.size=Vector2(281,109)
	begin_btn=button("BeginLocalRest","开始休息",_start);prompt.add_child(begin_btn);begin_btn.position=Vector2(15,126);begin_btn.size=Vector2(156,36)
	cancel_btn=button("CancelLocalRest","取消",close);prompt.add_child(cancel_btn);cancel_btn.position=Vector2(183,126);cancel_btn.size=Vector2(158,36)
	chip_icon=image();add_child(chip_icon);chip_icon.size=Vector2(32,32)
	chip=label("",16);chip.name="RestBuff";add_child(chip);chip.size=Vector2(200,28)
	chip.hide();chip_icon.hide()
	h.resized.connect(_layout);w.map_changed.connect(func(_id):close());_prepare();_layout()
func _prepare():
	model=Rest.new();model.prepare(app.source);textures=[]
	for f in model.frames:textures.append(w._s.texture(w._s.locate(f)))
	icon.texture=textures[0] if not textures.is_empty() else null
	chip_icon.texture=icon.texture;_badge()
func attach_trigger(b:Button):
	trigger=b
	if not textures.is_empty():trigger.icon=textures[0];trigger.expand_icon=true;trigger.add_theme_constant_override("icon_max_width",23)
func _layout():
	prompt.position=Vector2(maxf(0,size.x-prompt.size.x-18),maxf(0,size.y-prompt.size.y-92))
	chip_icon.position=Vector2(maxf(0,size.x*.5-90),7);chip.position=chip_icon.position+Vector2(34,2)
func _fmt(t:int)->String:return "%d:%02d"%[t/60,t%60]
func _badge():
	if model==null:return
	var s=model.status(app.profile,Rest.now());var active=s.get("ok",false) and s.get("remain",0)>0
	chip.visible=active;chip_icon.visible=active and chip_icon.texture!=null
	if active:chip.text="精神焕发 %s"%_fmt(int(s.remain))
	if is_instance_valid(trigger):
		trigger.text="精神焕发 "+_fmt(int(s.remain)) if active else "休息 · 精神焕发"
func toggle():
	if opened:close();return
	if not stationary():return
	_prepare();opened=true;mode="entry";shade.show();begin_btn.show();begin_btn.text="开始休息";cancel_btn.text="取消";_entry()
func _entry():
	var s=model.status(app.profile,Rest.now());begin_btn.disabled=not s.get("ok",false) or s.get("wait",0)>0
	if not s.get("ok",false):note.text=str(s.get("message","缺休息资源。"));return
	if s.remain>0:note.text="精神焕发还有 %s\n普通本人经验 +%d%%\n本机冷却 %s"%[_fmt(s.remain),s.bonus_pct,_fmt(s.wait)]
	elif s.wait>0:note.text="还需休息间隔 %s\n不重复领取。"%_fmt(s.wait)
	else:note.text="%s自愿休息 %d秒\n完成后普通人物经验 +%d%%，持续 %d秒。\n原床/睡姿尚缺，不作伪。"%["重新" if s.pending else "",model.settings.rest_seconds,model.settings.bonus_pct,model.settings.buff_seconds]
func _commit(candidate:Dictionary)->Dictionary:
	if not stationary() or not app._wild_slot_current():return {"ok":false,"message":"人物、档位或地图已经变化，未写入。"}
	var saved=app._commit_world_shop(candidate,w,app.profile,app.source,own_slot)
	if saved.get("ok",false):app.profile.clear();app.profile.merge(candidate,true)
	return saved
func _start():
	if mode=="retry":_finish();return
	if not stationary() or mode!="entry":return
	var t=Rest.now();var reserve=model.reserve(app.profile,t)
	if not reserve.ok:note.text=reserve.message;return
	var saved=_commit(reserve.profile)
	if not saved.get("ok",false):note.text=str(saved.get("message","未写入。"));return
	if not model.begin(app.profile,t,reserve.nonce):note.text="尚未开始，重新打开休息。";return
	mode="resting";begin_btn.hide();cancel_btn.position.x=98;cancel_btn.text="中止（无奖励）";own_world_pause=w.is_processing()
	if own_world_pause:w.set_process(false)
	_tick()
func _tick():
	var left=maxi(0,ceili(float(model.settings.rest_seconds*1000-model.elapsed())/1000.0))
	note.text="本机休息中  %d\n保持原地图；缺原床/睡姿。\n退出须重新计时。"%left
	if textures.size()==8:icon.texture=textures[int(model.elapsed()/125)%8]
func _finish():
	var r=model.finish(app.profile,Rest.now())
	if r.ok:
		var saved=_commit(r.profile)
		if saved.get("ok",false):
			app.tell("精神焕发：普通人物经验 +%d%%，持续%d秒。"%[model.settings.bonus_pct,r.remain]);close();_badge();return
		r=saved
	mode="retry";note.text=str(r.get("message","奖励没有写入，可重试。"));begin_btn.show();begin_btn.disabled=false;begin_btn.text="重试保存";cancel_btn.position.x=183;cancel_btn.text="取消"
func close():
	if own_world_pause and is_instance_valid(w) and not w.is_queued_for_deletion():w.set_process(true)
	own_world_pause=false;opened=false;mode="";shade.hide();cancel_btn.position.x=183
	if model!=null:model.cancel()
func _process(_dt):
	if Rest.now()!=checked:checked=Rest.now();_badge()
	if not opened:return
	if not stationary():close();return
	if mode=="resting":
		if model.elapsed()>=model.settings.rest_seconds*1000 and Rest.now()>=model.receipt.started_at+model.settings.rest_seconds:_finish()
		else:_tick()
func _input(ev:InputEvent):
	if opened and ev is InputEventKey:
		if ev.pressed and not ev.echo and ev.keycode==KEY_ESCAPE:close()
		get_viewport().set_input_as_handled()
