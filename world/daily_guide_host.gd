extends Control
## Original information panel geometry from GUI.ini. Only local proven consumers can be launched.
const Source=preload("res://game/daily_guide.gd")
const Balloon=preload("res://game/local_balloon.gd")
const Practice=preload("res://game/online_practice.gd")
const Bless=preload("res://game/blessing_experience.gd")
const Mall=preload("res://game/local_spirit_shop.gd")
const Role=preload("res://game/role_creation.gd")
const WH=Vector2(751,512)
const TAB_NAMES=["今日推荐","当前可选","任务活动","帮助指引"]
const INK=Color("#582b17")
const WINE=Color("#8d291b")
var h;var w;var app;var model
var own_slot="";var own_role={};var source=""
var opened=false;var tab=0;var page=-1
var shade:ColorRect
var panel:Control
var body:Control
var tabs=[]
var balloon_model
var practice_model
var title_note:Label
var balloon_note:Label
var practice_note:Label
var daily_note:Label
var spirit_note:Label
var balloon_btn:Button
var practice_btn:Button
var daily_btn:Button
var source_keys=[]
var list:ItemList
var detail:Label
var list_action:Button
var selected_key=""
var tick_after=0
var native_skin=0
func setup(hud,world,owner):
	name="DailyGuideHost";h=hud;w=world;app=owner;own_slot=app.SLOT;own_role=Role.get_role(app.profile).duplicate(true);source=app.source
	mouse_filter=MOUSE_FILTER_IGNORE;set_anchors_and_offsets_preset(PRESET_FULL_RECT);z_index=114
	shade=ColorRect.new();shade.color=Color(.19,.10,.06,.40);shade.mouse_filter=MOUSE_FILTER_STOP;add_child(shade);shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT);shade.hide()
	resized.connect(_layout)
func context()->bool:
	return is_instance_valid(app) and is_instance_valid(w) and app.screen=="world" and app.world_view==w and not w.is_queued_for_deletion() and not app.training and not app.block_save and app.scan_result.get("ok",false) and app.source==source and app.SLOT==own_slot and Role.get_role(app.profile)==own_role and not own_role.is_empty() and w.state().external and not w.state().tour and not w.state().engaged and not w.is_jumping() and w.state().steps_left==0
func _art(rel:String)->Texture2D:
	if rel.is_empty():return null
	var img=w._s.decode_image(w._s.locate(rel))
	if img==null or img.is_empty() or img.get_width()>4096 or img.get_height()>4096:return null
	var rect=img.get_used_rect()
	if rect.size.x<1 or rect.size.y<1:return null
	return ImageTexture.create_from_image(img.get_region(rect))
func _art_key(key:String)->Texture2D:
	var rel=str(w._s._ani("ani/control.ani").get(key.to_lower(),""))
	return _art(rel) if rel.begins_with("data/interface/") else null
func picture(p:Control,texture:Texture2D,x:int,y:int,ww:int,hh:int)->void:
	if texture==null:return
	var a=TextureRect.new();a.texture=texture;a.mouse_filter=MOUSE_FILTER_IGNORE;a.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;a.stretch_mode=TextureRect.STRETCH_SCALE;p.add_child(a);h._bounds(a,x,y,ww,hh);native_skin+=1
func pair(p:Control,a:Texture2D,b:Texture2D,ww:int,hh:int)->void:
	if a==null or b==null or a.get_width()+b.get_width()!=ww or a.get_height()!=hh or b.get_height()!=hh:return
	picture(p,a,0,0,a.get_width(),hh);picture(p,b,a.get_width(),0,b.get_width(),hh)
func box(p:Control,x:int,y:int,ww:int,hh:int,bg:String,edge:String)->Panel:
	var n=Panel.new();n.mouse_filter=MOUSE_FILTER_IGNORE;n.add_theme_stylebox_override("panel",h._style(Color(bg),Color(edge),4));p.add_child(n);h._bounds(n,x,y,ww,hh);return n
func txt(p:Control,s:String,x:int,y:int,ww:int,hh:int,px:int=14,col:Color=INK)->Label:
	var l=Label.new();l.mouse_filter=MOUSE_FILTER_IGNORE;l.text=s;l.add_theme_color_override("font_color",col);l.add_theme_font_size_override("font_size",px);l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;p.add_child(l);h._bounds(l,x,y,ww,hh);return l
func btn(p:Control,t:String,x:int,y:int,ww:int,hh:int,cb:Callable,id:String="")->Button:
	var b=h._button(t,cb)
	if id!="":b.name=id
	p.add_child(b);h._bounds(b,x,y,ww,hh)
	for k in ["font_color","font_hover_color","font_pressed_color"]:b.add_theme_color_override(k,INK)
	b.add_theme_color_override("font_disabled_color",Color("#855e48"))
	b.add_theme_stylebox_override("normal",h._style(Color("#f0c88e"),Color("#b07c4b"),4));b.add_theme_stylebox_override("hover",h._style(Color("#fff1b5"),Color("#b8704b"),4));b.add_theme_stylebox_override("disabled",h._style(Color("#d1ad90"),Color("#b89170"),4))
	return b
func toggle()->void:
	if opened:close();return
	if not context():return
	if is_instance_valid(app.local_auto_patrol) and app.local_auto_patrol.active:app.local_auto_patrol.stop("查看今日推荐")
	if is_instance_valid(h.balloon_host) and h.balloon_host.opened:return
	var ph=w.find_child("OnlinePracticeHost",true,false)
	if ph!=null and ph.opened:return
	model=Source.new()
	if not model.prepare(source):app.tell(model.error);return
	balloon_model=Balloon.new();balloon_model.prepare(source)
	practice_model=Practice.new();practice_model.prepare(source)
	opened=true;native_skin=0;shade.show();panel=Control.new();panel.name="DailyInformationPanel";panel.size=WH;panel.mouse_filter=MOUSE_FILTER_STOP;shade.add_child(panel)
	box(panel,0,0,751,512,"#d4a171","#905033");box(panel,9,7,733,497,"#dfb38b","#a96e49")
	# Existing ANI has two half-plates; exact matching DDS, if present, are used only if decoded.
	var p1=_art_key("Info_Info1BG");var p2=_art_key("Info_Info2BG")
	pair(panel,p1,p2,751,512)
	var title=txt(panel,"游戏信息综合",241,8,266,27,19);title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	btn(panel,"×",713,11,28,24,close,"CloseDailyGuide")
	tabs=[]
	for i in TAB_NAMES.size():
		var b=btn(panel,TAB_NAMES[i],9+i*183,36,181,27,_select.bind(i),"DailyTab"+str(i));tabs.append(b)
	body=Control.new();body.mouse_filter=MOUSE_FILTER_STOP;panel.add_child(body);h._bounds(body,14,65,726,436)
	_select(0);_layout()
func _layout()->void:
	if not opened or not is_instance_valid(panel):return
	var scale_=minf(1.,minf((size.x-12)/WH.x,(size.y-12)/WH.y))
	panel.scale=Vector2.ONE*maxf(.1,scale_);panel.position=(size-WH*panel.scale)*.5
func _clear_body():
	for c in body.get_children():
		body.remove_child(c);c.queue_free()
	title_note=null;balloon_note=null;practice_note=null;daily_note=null;spirit_note=null;balloon_btn=null;practice_btn=null;daily_btn=null;list_action=null;list=null;detail=null;source_keys=[];selected_key=""
func _select(i:int)->void:
	if not opened or not model.fresh():close();return
	tab=i;_clear_body()
	for j in tabs.size():tabs[j].disabled=j==i
	box(body,0,0,726,436,"#edcaa4","#ad7650")
	var key=["Info_TodayCommend","Info_Now","Info_Task",""][i]
	if key!="":
		var a=_art_key(key+"1BG");var b=_art_key(key+"2BG")
		pair(body,a,b,726,436)
	match i:
		0:_today()
		1:_current()
		2:_events()
		3:_help()
func _today():
	# Original left five strips and right update column. The right column is explicit local state, not a fake server feed.
	for v in [[28,"挑战任务"],[110,"经验任务"],[192,"玩家福利"],[273,"小游戏"],[345,"强烈推荐"]]:
		txt(body,v[1],6,v[0],155,23,16)
		box(body,4,v[0]+23,452,57 if v[0]!=345 else 63,"#f4d7b2","#ba865b")
	txt(body,"原任务／副本仅查阅；可玩挑战从本机实际地图进入。",11,54,294,48,13,WINE);btn(body,"当前可选",319,66,129,28,_select.bind(1))
	practice_note=txt(body,"",11,135,298,51,13,WINE);practice_btn=btn(body,"在线练功",319,145,129,29,_launch_practice,"GuidePractice")
	daily_note=txt(body,"",11,217,298,51,13,WINE);daily_btn=btn(body,"祝福每日双倍",319,226,129,29,_launch_practice,"GuideDailyDouble")
	balloon_note=txt(body,"",11,297,298,47,13,WINE);balloon_btn=btn(body,"打气球",319,303,129,29,_launch_balloon,"GuideBalloon")
	var guide=ScrollContainer.new();body.add_child(guide);h._bounds(guide,10,371,438,54);guide.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	var rec=Label.new();rec.text=model.recommendation(int(app.profile.level));rec.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;rec.custom_minimum_size=Vector2(416,0);rec.size_flags_horizontal=Control.SIZE_EXPAND_FILL;rec.add_theme_color_override("font_color",WINE);rec.add_theme_font_size_override("font_size",13);guide.add_child(rec)
	txt(body,"本机进度  /  非原服公告",469,8,245,23,16)
	box(body,463,32,256,397,"#f1d1ad","#b6845a")
	title_note=txt(body,"",474,40,234,106,14)
	spirit_note=txt(body,"",474,156,234,100,14)
	btn(body,"本机灵石商店",484,265,214,32,_launch_mall,"GuideSpiritMall")
	btn(body,"已接任务手册",484,305,214,32,_launch_journal,"GuideJournal")
	btn(body,"仙元大作战／仙缘奇瓶",484,345,214,32,_launch_immortal,"GuideImmortal")
	txt(body,"原日历只查阅，未接不发奖。",476,386,231,36,13,WINE)
	_refresh()
func _make_list(x:int,y:int,ww:int,hh:int):
	list=ItemList.new();list.name="DailySourceList";list.add_theme_font_size_override("font_size",14);list.add_theme_color_override("font_color",INK);list.add_theme_color_override("font_selected_color",WINE)
	list.add_theme_stylebox_override("panel",h._style(Color("#f9dfb8"),Color("#b38459"),3))
	list.add_theme_stylebox_override("selected",h._style(Color("#efad91"),Color("#bb815e"),2))
	list.add_theme_stylebox_override("selected_focus",h._style(Color("#ffc5a6"),Color("#995f44"),2))
	body.add_child(list);h._bounds(list,x,y,ww,hh);list.item_selected.connect(_selected)
func add_row(key:String,caption:String):
	list.add_item(caption);source_keys.append(key)
func _current():
	txt(body,"任务名称  ·  类型／门槛",12,3,360,24,14)
	txt(body,"任务简介及真实接入状态",449,3,265,24,14)
	_make_list(7,29,434,396)
	for key in model.order:
		var r=model.rows[key]
		if r.group=="tasktoday":continue
		var matches=model.eligible(r,app.profile)
		if not matches:continue
		var kind={"Taskprogress":"日常","Flashgame":"小游戏","Well-being":"福利"}[r.group]
		add_row(key,"%s  /  %s Lv%s%s"%[r.Name,kind,r.Level," · 本机可玩" if key in ["F1","W1","p17"] else " · 待接"])
	if source_keys.is_empty():txt(body,"原表未列当前门槛项目。",18,45,396,27)
	detail=txt(body,"点击左侧原任务。",454,33,264,331,14)
	list_action=btn(body,"未接入",463,386,242,33,_launch_current,"GuideListAction");list_action.disabled=true
	if not source_keys.is_empty():list.select(0);_selected(0)
func _events():
	var dt=Time.get_datetime_dict_from_unix_time(int(Time.get_unix_time_from_system())+8*3600)
	txt(body,"%04d年%02d月%02d日 · 北京时间，仅对照旧表"%[dt.year,dt.month,dt.day],12,5,430,24,14)
	var chooser=OptionButton.new();chooser.add_item("原每周／历史活动");chooser.add_item("原副本及活动奖励预览");body.add_child(chooser);h._bounds(chooser,9,32,430,30)
	_make_list(7,68,434,359)
	detail=txt(body,"选择来源条目。",452,7,263,413,14)
	chooser.item_selected.connect(_event_list);_event_list(0)
func _event_list(kind:int):
	list.clear();source_keys=[];selected_key=""
	if kind==0:
		for key in model.order:
			var r=model.rows[key]
			if r.group=="tasktoday":add_row(key,"%s · %s"%[r.Name,r.Time])
	else:
		for r in model.activities:add_row(r.key,"%s / %s · Lv%d"%[r.name,"副本" if r.group=="raid" else "活动",r.level])
	if not source_keys.is_empty():list.select(0);_selected(0)
func _selected(index:int):
	if index<0 or index>=source_keys.size():return
	var key=source_keys[index];selected_key=key
	if model.rows.has(key):
		var r=model.rows[key]
		if r.group=="tasktoday":
			detail.text="%s\n%s\n原日期：%s\n原时段：%s\n%s\n\n%s\n\n旧表仅供查阅。未接入；不会因本机时刻或相同任务号自动领取。"%[r.Name,key,r.Date,r.Time,Source.scheduled(r,int(Time.get_unix_time_from_system())),r.Tipshow]
		else:
			var task_num=str(r.get("Tasknum",""))
			var count_note="原次数：未列" if task_num in ["","0","99999"] else "原次数： "+task_num
			detail.text="%s\n等级 %s · %s\n原位置：地图%s (%d,%d)\n%s\n\n%s\n\n%s"%[r.Name,r.Level,count_note,r.map,r.cell.x,r.cell.y,key,r.Tipshow,"本机真实小游戏入口；原仙隐城缺图时不假传送。" if key=="F1" else ("正式仙元活动／炼妖瓶本机真实消费者；不假传送仙隐城。" if key in ["W1","p17"] else "原位置不是本机可用任务证明。尚未接入，不导航或发奖。")]
		if is_instance_valid(list_action):
			list_action.text="打开打气球" if key=="F1" else ("打开仙元活动" if key in ["W1","p17"] else "尚未接入");list_action.disabled=key not in ["F1","W1","p17"]
	else:
		for r in model.activities:
			if r.key==key:
				detail.text="%s\n来源键 %s / ID %s\n等级%d%s\n原活动时间：%s\n\n%s\n\n无服务器触发及验证敌群，仍只读。"%[r.name,r.key,r.id,r.level," / 仙阶"+str(r.rank) if r.group=="raid" else "",r.time,model.prize_summary(r)];break
func _help():
	txt(body,"本机玩法入口说明",16,9,695,28,20)
	txt(body,"只需在地图内使用，本面板不独立改存档、不增加奖励。\n\n打气球：原今日推荐20级，正式一次按原+8日界已存；练习无奖励。\n在线练功：原祝福真实消费后，只有实际游戏运行才积点。\n祝福双倍：与经验药共状态1，UTC日一次；奖励由既有正式接口领取。\n灵石：本机普通战真实赚取，无充值。\n\n历史时刻、活动目录和奖励栏仅是5670资料，不等于现行原服或单机已完整实现。原图皮肤在完整本机资源存在才显示；缺图时采用旧暖棕布局，非原截图复刻。",17,46,693,325,15)
	btn(body,"任务手册",18,382,190,34,_launch_journal);btn(body,"灵石商店",225,382,190,34,_launch_mall);btn(body,"返回今日推荐",433,382,266,34,_select.bind(0))
func _refresh():
	if tab!=0 or not is_instance_valid(title_note):return
	var now=int(Time.get_unix_time_from_system());var q=balloon_model.availability(app.profile,now) if balloon_model.fresh() else {"ok":false,"message":"原小游戏源或规则未核。"}
	var eligible=model.eligible(model.rows.F1,app.profile)
	balloon_btn.disabled=not eligible or not balloon_model.fresh()
	var receipt=balloon_model.ledger(app.profile)
	var result="今日正式可用" if q.ok else ("今日已使用 · 可练习；上次实得"+str(receipt.get("xp",0))+"经验" if receipt.get("state") in ["started","finished"] and receipt.get("day",-1)==Balloon.day(now) else str(q.get("message","不可用")))
	balloon_note.text="原推荐20级："+(result if eligible else "当前等级不足；原推荐入口关闭。")+"\n原位置：仙隐城乐陶陶。"
	var p=practice_model.inspect(app.profile,now) if practice_model.fresh() else {"ok":false}
	practice_btn.disabled=not p.ok
	practice_note.text=("本机实际练功点 %d / 100。%s"%[int(p.get("points",0)),"可领取" if p.get("points",0)>=100 else "祝福有效" if p.get("active",false) else "无有效祝福"]) if p.ok else "原祝福来源未核。"
	var b=Bless.cached(source)
	var d=b.status(app.profile,now) if b!=null else {"ok":false}
	var av=b.available(app.profile,now) if b!=null else {"ok":false,"message":"原来源未核。"}
	daily_btn.disabled=b==null or not d.ok
	daily_note.text="今日祝福双倍："+("剩余%d秒，已领"%int(d.remain) if d.get("active",false) else str(av.message))
	title_note.text="%s · Lv%d\n实际普通胜场 %d\n原等级建议见左下。\n本机地图：%s"%( [own_role.name,app.profile.level,app.profile.get("wins",0),w.state().map] )
	var a=Mall.ledger(app.profile);var cfg=Mall.config()
	spirit_note.text=("本机灵石余 %d\nUTC今日所得 %d / %d\n只从实际普通胜场赚取。"%[a.balance,a.daily if a.day==int(now/86400) else 0,cfg.daily_cap]) if not a.is_empty() and not cfg.is_empty() else "灵石账本或规则未核。"
func _route_ok()->bool:return opened and context() and model.fresh() and app._wild_slot_current()
func _launch_balloon():
	if not _route_ok() or not model.balloon_source() or not model.eligible(model.rows.F1,app.profile) or not balloon_model.fresh():return
	if tab==1 and selected_key!="F1":return
	var b=h.balloon_host
	if not is_instance_valid(b) or b.opened:return
	close();b.toggle()
func _launch_current():
	if selected_key=="F1":_launch_balloon()
	elif selected_key in ["W1","p17"]:_launch_immortal()
func _launch_immortal():
	if not _route_ok():return
	var h_=w.find_child("ImmortalVesselHost",true,false)
	if h_==null or h_.opened:return
	close();h_.open()
func _launch_practice():
	if not _route_ok():return
	var p=w.find_child("OnlinePracticeHost",true,false)
	if p==null or p.opened:return
	close();p.open()
func _launch_mall():
	if not _route_ok():return
	close();app.spirit_page()
func _launch_journal():
	if not _route_ok():return
	var q=w.find_child("QuestJournalHost",true,false)
	if q==null:return
	close();q.open_main_journal()
func close():
	opened=false
	if is_instance_valid(shade):shade.hide()
	if is_instance_valid(panel):panel.hide();panel.queue_free()
	panel=null
func _input(ev:InputEvent):
	if opened and ev is InputEventKey:
		if ev.pressed and not ev.echo and ev.keycode==KEY_ESCAPE:close()
		get_viewport().set_input_as_handled()
func _process(_dt):
	if not opened:return
	if not context() or not model.fresh():close();return
	if Time.get_ticks_msec()<tick_after:return
	tick_after=Time.get_ticks_msec()+1000;_refresh()
