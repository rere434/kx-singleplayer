extends Control
## Real time independent local mini-game. The original NPC placement and Flash art are not simulated as originals.
const Logic=preload("res://game/local_balloon.gd")
const Field=preload("res://world/balloon_field.gd")
const Role=preload("res://game/role_creation.gd")
const Sound=preload("res://audio/external_audio.gd")
var h;var w;var app;var model
var own_slot="";var own_role={}
var shade:ColorRect
var canvas:Control
var entry:Panel
var arena:Panel
var result:Panel
var header:Label
var note:Label
var target_icon:TextureRect
var entry_target:TextureRect
var summary:Label
var stats:Array[Label]=[]
var target_name:Label
var start_btn:Button
var practice_btn:Button
var result_close:Button
var field
var audio
var mode=""
var opened=false
var pending_close=false
var own_world_pause=false
var ended={}
func context()->bool:
	return is_instance_valid(app) and is_instance_valid(w) and app.screen=="world" and app.world_view==w and not w.is_queued_for_deletion() and not app.training and not app.block_save and app.scan_result.get("ok",false) and w.state().external and not w.state().tour and not w.state().engaged and app.SLOT==own_slot and Role.get_role(app.profile)==own_role
func stationary()->bool:return context() and w.state().steps_left==0
func style(bg:String,line:String)->StyleBoxFlat:
	var s=StyleBoxFlat.new();s.bg_color=Color(bg);s.border_color=Color(line);s.set_corner_radius_all(7);s.set_border_width_all(3);s.shadow_color=Color(0.26,.13,.09,.40);s.shadow_size=4;return s
func bounds(n:Control,at:Vector2,sz:Vector2)->Control:n.position=at;n.size=sz;return n
func txt(parent:Control,t:String,at:Vector2,sz:Vector2,px:int=18,color:String="#713326",center:bool=false)->Label:
	var l=Label.new();l.text=t;l.mouse_filter=MOUSE_FILTER_IGNORE;l.add_theme_font_size_override("font_size",px);l.add_theme_color_override("font_color",Color(color));l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT;l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER;parent.add_child(l);bounds(l,at,sz);return l
func btn(parent:Control,n:String,t:String,at:Vector2,sz:Vector2,call:Callable)->Button:
	var b=Button.new();b.name=n;b.text=t;b.focus_mode=Control.FOCUS_NONE;b.add_theme_font_size_override("font_size",17);b.add_theme_color_override("font_color",Color("#743020"));b.add_theme_color_override("font_hover_color",Color("#743020"));b.add_theme_stylebox_override("normal",style("#ffdfa4","#bc7448"));b.add_theme_stylebox_override("hover",style("#fff0b6","#d28949"));b.pressed.connect(call);parent.add_child(b);bounds(b,at,sz);return b
func art(key:String)->Texture2D:
	var rel=str(w._s._ani("ani/control.ani").get(key.to_lower(),""))
	return w._s.texture(w._s.locate(rel)) if rel.begins_with("data/interface/") else null
func close_btn(parent:Control,x:float):
	var native=art("Public_CloseBtn")
	if native!=null:
		var b=TextureButton.new();b.name="BalloonClose";b.texture_normal=native;b.ignore_texture_size=true;b.stretch_mode=TextureButton.STRETCH_KEEP_ASPECT_CENTERED;b.focus_mode=FOCUS_NONE;parent.add_child(b);bounds(b,Vector2(x,8),Vector2(32,30));b.pressed.connect(close)
	else:btn(parent,"BalloonClose","×",Vector2(x,6),Vector2(32,30),close)
func band(parent:Control,at:Vector2,sz:Vector2,bg:String,line:String)->Panel:
	var p=Panel.new();p.mouse_filter=MOUSE_FILTER_IGNORE;p.add_theme_stylebox_override("panel",style(bg,line));parent.add_child(p);bounds(p,at,sz);return p
func box(parent:Control,n:String,wh:Vector2)->Panel:
	var p=Panel.new();p.name=n;p.add_theme_stylebox_override("panel",style("#c99062","#955338"));p.mouse_filter=MOUSE_FILTER_STOP;parent.add_child(p);bounds(p,(Vector2(800,600)-wh)*.5,wh);return p
func picture(parent:Control,at:Vector2,sz:Vector2)->TextureRect:
	var p=TextureRect.new();p.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;p.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;p.mouse_filter=MOUSE_FILTER_IGNORE;parent.add_child(p);bounds(p,at,sz);return p
func setup(hud,world,owner):
	name="LocalBalloonHost";h=hud;w=world;app=owner;own_slot=app.SLOT;own_role=Role.get_role(app.profile).duplicate(true);mouse_filter=MOUSE_FILTER_IGNORE;set_anchors_and_offsets_preset(PRESET_FULL_RECT);z_index=95
	shade=ColorRect.new();shade.color=Color(0.15,.09,.08,.48);shade.mouse_filter=MOUSE_FILTER_STOP;add_child(shade);shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT);shade.hide()
	canvas=Control.new();canvas.mouse_filter=MOUSE_FILTER_IGNORE;shade.add_child(canvas);canvas.size=Vector2(800,600)
	entry=box(canvas,"BalloonEntry",Vector2(480,390));band(entry,Vector2(8,5),Vector2(464,43),"#a86543","#dfac77");txt(entry,"休闲小游戏  ·  打气球",Vector2(25,9),Vector2(430,35),23,"#ffe3ac",true);close_btn(entry,440)
	var instructions=txt(entry,"操作方式：鼠标左键点击同图案气球。\n30秒；打对加10分，打错扣8分。\n连续命中20次的原版规则另有奖励。\n每日正式1局，开始即记录次数。",Vector2(22,50),Vector2(436,114),17)
	instructions.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	note=txt(entry,"",Vector2(22,171),Vector2(436,78),15);note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	entry_target=picture(entry,Vector2(382,251),Vector2(50,50));txt(entry,"本局打击目标  →",Vector2(22,252),Vector2(340,50),17)
	start_btn=btn(entry,"BalloonStart","开始游戏",Vector2(35,314),Vector2(188,40),_start.bind(false))
	practice_btn=btn(entry,"BalloonPractice","练习（不领奖）",Vector2(241,314),Vector2(204,40),_start.bind(true))
	txt(entry,"原规则 · 独立本机实现，气球/天空重绘",Vector2(24,359),Vector2(432,23),14,"#713326",true)
	arena=box(canvas,"BalloonArena",Vector2(800,600));band(arena,Vector2(5,3),Vector2(790,32),"#a96644","#dcaa77");band(arena,Vector2(7,36),Vector2(156,47),"#dfad7e","#b67b52");header=txt(arena,"开心打气球",Vector2(155,2),Vector2(490,32),23,"#ffdda0",true);close_btn(arena,760)
	var help=art("Public_HelpBtn");var logo=picture(arena,Vector2(8,6),Vector2(34,28));logo.texture=help
	target_icon=picture(arena,Vector2(8,36),Vector2(50,48));target_name=txt(arena,"打击目标",Vector2(58,35),Vector2(105,48),16)
	var x=172.
	for key in ["剩余时间","连击","正确","错误","总分"]:
		band(arena,Vector2(x,36),Vector2(112,47),"#dfad7e","#b67b52")
		var st=txt(arena,key,Vector2(x,35),Vector2(116,47),17,"#71281e",true);stats.append(st);x+=116.
	field=Field.new();arena.add_child(field);bounds(field,Vector2(0,88),Logic.FIELD);field.popped.connect(_pop)
	result=box(canvas,"BalloonResult",Vector2(450,298));band(result,Vector2(8,5),Vector2(434,47),"#a86543","#e1ab79");txt(result,"游戏结束",Vector2(16,9),Vector2(418,39),26,"#ffe5a9",true)
	summary=txt(result,"",Vector2(22,55),Vector2(406,166),19);summary.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	result_close=btn(result,"BalloonResultClose","关闭",Vector2(141,238),Vector2(168,40),_result_action)
	audio=Sound.new();add_child(audio)
	h.resized.connect(_layout);w.map_changed.connect(func(_id):close());_layout()
func _layout():
	var s=minf((size.x-30)/800.,(size.y-30)/600.);s=clampf(s,.15,1.)
	canvas.scale=Vector2.ONE*s;canvas.position=(size-Vector2(800,600)*s)*.5
func _visible(z:String):
	mode=z;entry.visible=z=="entry";arena.visible=z=="playing";result.visible=z=="result"
func toggle():
	if opened:close();return
	if not stationary():return
	model=Logic.new();opened=true;shade.show();_visible("entry");pending_close=false;ended={}
	var ok=model.prepare(app.source)
	if ok:
		field.setup(model,w._s);entry_target.texture=field.motifs[model.preview_target]
		var refs={}
		for ref in ["sound/Object_Click.wav","sound/Choice.wav","sound/General_close.wav"]:
			var real=w._s.locate(ref)
			if real!="":refs[ref.to_lower()]="sound/"+real.get_file()
		audio.setup(app.source,refs)
	note.text=(model.reason+"\n今日正式轮次可用。" if ok and model.availability(app.profile,int(Time.get_unix_time_from_system())).ok else model.reason+"\n"+(model.availability(app.profile,int(Time.get_unix_time_from_system())).message if ok else "无法启动。"))
	if ok and field.original_count<Logic.TYPES:note.text+="\n原图标缺失时显示本机图案。"
	start_btn.disabled=not ok or not model.availability(app.profile,int(Time.get_unix_time_from_system())).ok
	practice_btn.disabled=not ok or model.ledger(app.profile).is_empty();_layout()
func _commit(candidate:Dictionary)->Dictionary:
	if not stationary() or not app._wild_slot_current():return {"ok":false,"message":"档位或场景已变，未写入。"}
	var saved=app._commit_world_shop(candidate,w,app.profile,app.source,own_slot)
	if saved.get("ok",false):app.profile.clear();app.profile.merge(candidate,true)
	return saved
func _start(practice:bool):
	if not stationary() or mode!="entry" or not model.fresh() or not app._wild_slot_current():return
	var now=int(Time.get_unix_time_from_system());var token=""
	if not practice:
		var reserve=model.reserve(app.profile,now)
		if not reserve.ok:note.text=reserve.message;return
		var saved=_commit(reserve.profile)
		if not saved.get("ok",false):note.text=str(saved.get("message","未存入。"));return
		token=reserve.nonce
	if not model.begin(app.profile,now,practice,token):note.text="无法开始；若正式轮次已登记，今天不能重发。";return
	own_world_pause=w.is_processing()
	if own_world_pause:w.set_process(false)
	field.drawn=[];_visible("playing");header.text="开心打气球"+("  ·  练习（无奖励）" if practice else "  ·  今日正式")
	target_icon.texture=field.motifs[model.target];target_name.text="打击目标\n"+["蓝色圆纹","橙色圆纹","粉紫圆纹","青色圆纹"][model.target]
	audio.play("sound/Choice.wav",-15.);_tick()
func _pop(r:int):
	if mode!="playing" or r==0:return
	audio.play("sound/Object_Click.wav",-14. if r>0 else -22.);_tick()
func _tick():
	model.advance();field.queue_redraw()
	stats[0].text="剩余时间\n%d"%ceili(float(Logic.DURATION-model.elapsed())/1000.)
	stats[1].text="Combo\n×%d"%model.combo;stats[2].text="正确\n%d"%model.correct;stats[3].text="错误\n%d"%model.wrong;stats[4].text="总分\n%d"%model.score()
func _finish():
	_visible("result");ended={}
	if model.practice:
		ended={"ok":true,"xp":0};model.active=false
	else:_settle()
	_show_result()
func _settle():
	var r=model.settle(app.profile,int(Time.get_unix_time_from_system()),int(app.book.values.level_xp))
	if not r.ok:ended=r;return
	var saved=_commit(r.profile)
	if not saved.get("ok",false):ended={"ok":false,"message":str(saved.get("message","写入未成功。"))};return
	ended={"ok":true,"xp":r.xp};model.active=false;app.tell("正式打气球结算：本机人物经验 +%d"%r.xp)
func _show_result():
	var a=model.award()
	# Actual original screenshots show XP-ball fractions; conversion here is local, not those formulas.
	summary.text="总分：%d　正确：%d　错误：%d\n最高 Combo：%d\n"%[model.score(),model.correct,model.wrong,model.best]
	if model.practice:summary.text+="练习完成，不发奖励。"
	else:
		summary.text+="本机经验折算 %d + 连击 %d（上限%d）\n"%[a.base,a.bonus,model.settings.xp_cap]
		summary.text+=("已入人物存档：+%d 经验"%ended.xp if ended.get("ok",false) else "未写入："+str(ended.get("message","未知错误")))
	result_close.text="关闭" if ended.get("ok",false) else "重试存入"
func _result_action():
	if not ended.get("ok",false):_settle();_show_result()
	else:close()
func close():
	if opened and mode=="playing" and model!=null and model.active and not model.practice and stationary() and model.elapsed()<Logic.DURATION and not pending_close:
		pending_close=true;header.text="退出将失去今日奖励，再按一次×确认";return
	if own_world_pause and is_instance_valid(w) and not w.is_queued_for_deletion():w.set_process(true)
	own_world_pause=false;audio.shutdown();opened=false;shade.hide();mode="";pending_close=false
	if model!=null:model.active=false
func _process(_dt):
	if not opened:return
	if not stationary():
		pending_close=true;close();return
	if mode=="playing":
		if model.elapsed()>=Logic.DURATION:_finish()
		else:_tick()
func _input(ev:InputEvent):
	if not opened:return
	if ev is InputEventKey:
		if ev.pressed and not ev.echo and ev.keycode==KEY_ESCAPE:close()
		get_viewport().set_input_as_handled()
