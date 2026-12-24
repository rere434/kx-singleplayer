extends Node
## Uses historical task-list skin and real original F contact, never an
## immediate reward from opening a list or choosing a destination map.
const S=preload("res://quests/cultivation_story/source.gd")
const K=preload("res://quests/cultivation_story/contract.gd")
var journal
var app
var world
var rules=K.new()
var worker:Thread
var scanning=false
var win:Window
var board:Control
var listing:ItemList
var body:RichTextLabel
var reward:RichTextLabel
var bag:Label
var hint:Label
var nav:Button
var act:Button
var travel:Button
var reread:Button
var quote:ConfirmationDialog
var route_pending=false
var use_pending=false
var travel_pending=false
var note=""
var tick=0.
func setup(j,a):
	name="OriginalCultivationStory";journal=j;app=a;world=j.world
func alive()->bool:
	return is_instance_valid(app) and is_instance_valid(world) and app.screen=="world" and app.world_view==world and not app.training and not app.block_save and not K.sealed(app.profile) and world.state().get("external",false) and not world.state().get("tour",true) and not (world.has_method("market_visitor_domain") and world.market_visitor_domain()!="")
func _exit_tree():
	if worker!=null:worker.wait_to_finish();worker=null
func cancel():
	route_pending=false;use_pending=false;travel_pending=false;rules.cancel()
	if is_instance_valid(quote):quote.hide()
	if is_instance_valid(win):win.hide()
func _source(s:String,e:String):
	var t=S.new();t.prepare(s,e);return t
func read_():
	if not alive() or scanning:return
	rules.cancel();route_pending=false;use_pending=false;travel_pending=false;scanning=true;note=""
	var job=_source.bind(app.source,app.supplement)
	if OS.has_feature("web") and not OS.has_feature("threads"):call_deferred("_single",job)
	else:
		worker=Thread.new()
		if worker.start(job)!=OK:worker=null;call_deferred("_single",job)
	refresh()
func _single(job:Callable):
	rules.set_source(job.call(),journal.story_level_step);scanning=false;refresh()
func _put(n:Control,x:int,y:int,w:int,h:int):
	board.add_child(n);n.position=Vector2(x,y);n.size=Vector2(w,h)
func _label(t:String,x:int,y:int,w:int,h:int,size_:int)->Label:
	var n=Label.new();n.text=t;n.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;n.add_theme_font_size_override("font_size",size_);n.add_theme_color_override("font_color",Color("#512d20"));_put(n,x,y,w,h);return n
func _text(x:int,y:int,w:int,h:int)->RichTextLabel:
	var n=RichTextLabel.new();n.bbcode_enabled=false;n.selection_enabled=true;n.scroll_active=true;n.add_theme_font_size_override("normal_font_size",15);n.add_theme_color_override("default_color",Color("#512d20"));_put(n,x,y,w,h);return n
func _btn(s:String,x:int,y:int,w:int,cb:Callable)->Button:
	var b=Button.new();b.text=s;_put(b,x,y,w,32);b.pressed.connect(cb);return b
func create():
	if is_instance_valid(win):return
	win=Window.new();win.name="OriginalCultivationStoryWindow";win.title="原修真主线（15级）";win.borderless=true;win.transient=true;win.exclusive=true;win.visible=false;win.content_scale_size=Vector2i(670,490);win.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS;win.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP;add_child(win)
	win.close_requested.connect(cancel);win.window_input.connect(func(e):
		if e is InputEventKey and e.keycode==KEY_ESCAPE and e.pressed and not e.echo:cancel())
	board=Control.new();win.add_child(board);board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg=ColorRect.new();bg.color=Color("#dcaf77");bg.mouse_filter=Control.MOUSE_FILTER_IGNORE;_put(bg,0,0,670,490)
	var tx=journal.skin.image("missionbg1")
	if tx!=null:
		var im=TextureRect.new();im.texture=tx;im.mouse_filter=Control.MOUSE_FILTER_IGNORE;im.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;_put(im,0,0,670,439)
	_label("原修真主线",41,43,225,25,17)
	listing=ItemList.new();listing.name="CultivationStoryList";listing.add_theme_stylebox_override("panel",StyleBoxEmpty.new());listing.add_theme_font_size_override("font_size",15);listing.add_theme_color_override("font_color",Color("#512d20"));listing.mouse_filter=Control.MOUSE_FILTER_IGNORE;_put(listing,39,79,228,180)
	_label("随身任务袋（独立）",39,268,218,25,16)
	bag=_label("空",39,300,221,76,15);bag.mouse_filter=Control.MOUSE_FILTER_STOP;bag.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_RIGHT and e.pressed and rules.status(app.profile).get("phase",-1)==3:apply())
	_label("任务介绍与现场目标",284,43,336,25,17);body=_text(285,76,345,170)
	_label("原奖 / 本机实得",284,255,335,23,16);reward=_text(285,283,345,94)
	nav=_btn("走向当前目标",40,389,125,go);nav.name="CultivationStoryGo"
	reread=_btn("重读本机",172,389,99,read_);reread.name="CultivationStoryRead"
	act=_btn("当面确认",284,389,125,apply);act.name="CultivationStoryConfirm"
	travel=_btn("修真行旅",417,389,115,travel_go);travel.name="CultivationStoryTravel"
	_btn("关闭",539,389,87,cancel);hint=_label("",16,440,640,48,14)
	quote=ConfirmationDialog.new();quote.title="明确本机修真行旅（不是原R门）";quote.ok_button_text="本人确认换图";quote.cancel_button_text="取消";win.add_child(quote);quote.confirmed.connect(cross);quote.canceled.connect(func():rules.transition={})
func show_():
	if not alive() or not is_instance_valid(win):return
	var v=get_viewport().get_visible_rect().size;var f=minf(1.,minf((v.x-16.)/670.,(v.y-16.)/490.));var dim=Vector2i(maxi(335,roundi(670*f)),maxi(245,roundi(490*f)))
	win.popup(Rect2i(Vector2i(8,maxi(8,int(v.y)-dim.y-8)),dim));refresh()
func open():
	if not alive():return
	if is_instance_valid(journal.cultivation_followup):journal.cultivation_followup.cancel()
	if is_instance_valid(journal.tower_entry):journal.tower_entry.cancel()
	if is_instance_valid(journal.npc_dispatch):journal.npc_dispatch.cancel()
	if is_instance_valid(journal.multi_hunt):journal.multi_hunt.cancel()
	journal._track_hunt=false;journal._track_story=false;journal.story_routing=false
	if is_instance_valid(journal.local_routes):journal.local_routes.on_other_tab()
	journal.page.hide();journal.overview.hide();create();show_()
	if not scanning and (rules.source.root!=app.source or rules.source.extra!=app.supplement or rules.source.policy!=S.config() or not rules.source.source_ok):read_()
func explain_domain()->String:
	var w=world.state();var d=K.logical(w)
	if d!="":return "原当前图域 "+d+"。"
	return "尚非真实仙隐1000／百灵山2000域。若起始在竹林，背包杂货店按实际资料付费买并使用回城卷；或用已核原门进入。普通同景选图不能证明1000。"
func refresh():
	if not alive() or not is_instance_valid(win):return
	nav.disabled=true;act.disabled=true;travel.disabled=true;reread.disabled=scanning;act.text="须原F到场";nav.text="走向当前目标";travel.text="修真行旅";bag.text="空"
	var q=rules.status(app.profile);var s=rules.source
	listing.clear()
	var phase=int(q.get("phase",-1))
	listing.add_item(("完成 " if phase>=2 else "当前 ")+"6131 修真之路")
	listing.add_item(("完成 " if phase==5 else ("当前 " if phase>=2 else "前置 "))+"6132 收集灵气")
	listing.add_item("后段另页 6133 凝神吐纳")
	if phase>=0 and phase<5:listing.select(0 if phase<2 else 1)
	if scanning:body.text="正在核对真实原图、原任务NPC、两任务物及四原饰品；尚未写档。";reward.text="等待源资料。";hint.text=explain_domain();return
	if not q.ok:
		body.text="两条已审原修真主线。\n"+str(q.message)+"\n地图来源、目标树不足不得发奖。";reward.text="6131原经验1000／金币3000+两饰品；6132原经验5000／金币3000+两饰品。"
		hint.text=note if note!="" else explain_domain();return
	if q.done:
		body.text="两段原主线已按顺序结算。任务总览另有原6133后段；真实前置、原图和原狐齐才进入，不跳过或预发10星宠。"
		reward.text="已领取原四饰品及各阶段本机报酬；独立任务发放签名保留。不追加旧UID或重领。"
	else:
		var r=s.facts[q.id];var t=q.target
		body.text=journal.model.clean(str(r.content)).replace("\\n","\n")+"\n目标："+q.title+"："+t.name+"（原域"+t.map+" "+str(t.cell)+"）"
		var offered=rules.reward_quote(app.profile,q.id)
		var items=[]
		for id in S.ITEMS[q.id]:items.append(S.GEAR[id]+" #"+id+"×1")
		reward.text="原经验%d、金币%d：本机除数%d/%d。\n%s\n"%( [S.XP[q.id],S.GOLD,s.policy.hero_xp_divisor,s.policy.silver_divisor,"、".join(items)] )
		if offered.ok:reward.text+="当前拟发经验%d / 银%d。"%( [offered.xp,offered.silver] )
		else:reward.text+="领奖时须处理冲突："+offered.message
		for id in q.bag:bag.text=("空的聚灵宝瓶" if id==S.EMPTY else "满的聚灵宝瓶")+"×1（原任务袋）"
		var here_=rules.here(world,t)
		if q.blocked=="":nav.disabled=false;act.disabled=not here_ or (q.phase!=3 and rules.contact_proof.get("phase",-1)!=q.phase)
		act.text="使用空瓶（右键）" if q.phase==3 else ("现场确认领奖" if q.phase in [1,4] else "本人当面接取")
		if K.logical(world.state())!=t.map:nav.text="前往原目标域"
	var v=rules.travel_info(app.profile,world)
	if v.ok:
		travel.disabled=false;travel.text=("确认本机换图" if v.mode=="cross" else ("寻找原R门" if v.mode=="native" else "走至本机站"))
	var extra=explain_domain()
	if not v.ok:extra+=" "+str(v.message)
	if q.blocked!="":extra=q.blocked+" "+extra
	hint.text=note if note!="" else extra;hint.tooltip_text=hint.text
func go():
	if not alive() or scanning:return
	note="";var q=rules.status(app.profile)
	if not q.ok or q.done or q.blocked!="":refresh();return
	if K.logical(world.state())!=q.target.map:travel_go();return
	if rules.route(app.profile,world):
		route_pending=q.phase!=3;use_pending=q.phase==3;travel_pending=false;win.hide()
		app.tell("沿真实原图步行，"+("到灵泉后使用空瓶。" if use_pending else "到原任务NPC后按 F。"))
	else:note="原地点/源/前置变动，不能开展路线。";refresh()
func pending_at()->bool:
	if not alive() or not route_pending:return false
	var q=rules.status(app.profile)
	return q.get("ok",false) and not q.done and q.phase!=3 and rules.here(world,q.target)
func from_here(dom:String,npc:String,point:Vector2i)->bool:
	if not alive() or not route_pending or not rules.contact(app.profile,world,dom,npc,point):return false
	route_pending=false;use_pending=false;travel_pending=false;note="已在真实原NPC处F接触。请本人确认；不自动发奖。";show_();return true
func apply():
	if not alive() or scanning:return
	var q=rules.status(app.profile)
	var r=rules.use_bottle(app.profile,world,journal.depot_writer) if q.get("phase",-1)==3 else rules.confirm(app.profile,world,journal.depot_writer)
	note=r.message;app.tell(note);refresh()
func travel_go():
	if not alive() or scanning:return
	note="";var q=rules.travel_info(app.profile,world)
	if not q.ok:note=q.message;refresh();return
	if q.mode=="cross":
		var offer=rules.travel_quote(app.profile,world)
		if not offer.ok:note=offer.message;refresh();return
		quote.dialog_text="原域 %s → %s；路线只有原域互列线索，不是原R门。当前真实两张原地表及本站可达点已核，无运输货。确认仅本机换图，不领取任务／赠物。"%[q.from,q.to];quote.popup_centered(Vector2i(490,220));return
	if rules.travel_walk(app.profile,world):
		route_pending=false;use_pending=false;travel_pending=q.mode!="native";win.hide()
		app.tell("请沿真实地图步行："+("原门到格按 R。" if q.mode=="native" else "本机修真站到格后本人确认，非原R门。"))
	else:note="本站、原表或角色状态变化，未移动。";refresh()
func cross():
	if not alive():return
	if rules.travel_confirm(app.profile,world):note="已明确本机修真行旅换图；无任务奖励，不写原R门记录。"
	else:note="原域、站位、货物或存档发生变化；未转场。"
	app.tell(note);refresh()
func overview_row(panel)->Dictionary:
	var d=app.profile.get(K.KEY,{})
	var phase=-1
	if d is Dictionary and d.get("owner","")!="" and d.get("phase",0) in [1,2,3,4,5]:phase=int(d.phase)
	var validated=rules.status(app.profile)
	var cat="check"
	if validated.get("ok",false):
		phase=validated.phase
		cat="done" if phase==5 else ("active" if phase>0 else ("available" if validated.blocked=="" else "check"))
	var title="原修真主线 6131–6132"
	var goal="本人正式Lv15后，仙隐引路仙子→百灵山灵隐道人→灵泉收集→回交。未核地形不可领奖。"
	if phase>0:goal="现有本机任务收据（打开窗口核实） · "+K.TITLES[phase]
	return panel._r("cultivation_story",title,cat,"原任务 · 本机有限合同","原两任务实际NPC/任务瓶/固定两饰品；原路线不互签仍可显式开启独立本机行旅。",goal,"原1000+5000经验、3000+3000金币、四件原饰品；本机折算/现场确认。","","沿当前原任务路线" if phase!=5 else "","原图缺失与原R门未核都标注；没有自动传送或越过前置。")
func _process(dt:float):
	if worker!=null and not worker.is_alive():
		var result=worker.wait_to_finish();worker=null;scanning=false
		rules.set_source(result,journal.story_level_step);refresh()
	tick+=dt;if tick<.45:return
	tick=0.
	if not alive():cancel();return
	if use_pending and rules.here(world,S.SPRING):use_pending=false;note="已真实抵达灵泉；点使用空瓶或右键任务袋，未领奖。";show_()
	if travel_pending and rules.travel_info(app.profile,world).get("mode","")=="cross":travel_pending=false;note="已抵达真实安全本机站，请本人确认换图。";show_()
	if is_instance_valid(win) and win.visible:refresh()
