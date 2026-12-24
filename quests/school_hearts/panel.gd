extends Node
## Existing historical task window skin, no fabricated original exchange art.
const S=preload("res://quests/school_hearts/source.gd")
const K=preload("res://quests/school_hearts/contract.gd")
const H=preload("res://game/school_heart_ledger.gd")
var app
var journal
var world
var rules=K.new()
var worker:Thread
var scanning=false
var win:Window
var board:Control
var body:RichTextLabel
var bag:Label
var hint:Label
var nav:Button
var city:Button
var act:Button
var unpack:Button
var choice:OptionButton
var exchange:Button
var quote:ConfirmationDialog
var intent={}
var pending={}
var note=""
var model
func setup(j,a):journal=j;app=a;world=j.world;name="OriginalSchoolHearts"
func alive()->bool:
	return is_instance_valid(app) and is_instance_valid(world) and app.screen=="world" and app.world_view==world and not app.training and not app.block_save and not K.Seal.sealed(app.profile) and world.state().get("external",false) and not world.state().get("tour",true) and not (world.has_method("market_visitor_domain") and world.market_visitor_domain()!="")
func _exit_tree():
	if worker!=null:worker.wait_to_finish();worker=null
func cancel():
	pending={};intent={};rules.cancel()
	if is_instance_valid(quote):quote.hide()
	if is_instance_valid(win):win.hide()
func load_source(r:String,e:String,s:int):
	var t=S.new();t.prepare(r,e,s);return t
func read_():
	if not alive() or scanning:return
	rules.cancel();intent={};scanning=true;note="";model=null
	var job=load_source.bind(app.source,app.supplement,H.school(app.profile))
	if OS.has_feature("web") and not OS.has_feature("threads"):call_deferred("single",job)
	else:
		worker=Thread.new();if worker.start(job)!=OK:worker=null;call_deferred("single",job)
	refresh()
func single(job:Callable):finish(job.call())
func finish(s):
	scanning=false;rules.set_source(s,journal.story_level_step)
	if not pending.is_empty() and alive():rules.contact(app.profile,world,pending.map,pending.id,Vector2i(pending.cell[0],pending.cell[1]))
	pending={};refresh()
func _put(n:Control,x:int,y:int,w:int,h:int):board.add_child(n);n.position=Vector2(x,y);n.size=Vector2(w,h)
func label(t:String,x:int,y:int,w:int,h:int,sz:int)->Label:
	var l=Label.new();l.text=t;l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;l.add_theme_font_size_override("font_size",sz);l.add_theme_color_override("font_color",Color("#512d20"));_put(l,x,y,w,h);return l
func btn(t:String,x:int,y:int,w:int,cb:Callable)->Button:
	var b=Button.new();b.text=t;_put(b,x,y,w,32);b.pressed.connect(cb);return b
func create():
	if is_instance_valid(win):return
	win=Window.new();win.name="NativeSchoolHeartWindow";win.title="师门的教诲 · 蛋宠之心";win.borderless=true;win.transient=true;win.exclusive=true;win.visible=false;win.content_scale_size=Vector2i(670,490);win.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS;win.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP;add_child(win)
	win.close_requested.connect(cancel);win.window_input.connect(func(e):
		if e is InputEventKey and e.keycode==KEY_ESCAPE and e.pressed and not e.echo:cancel())
	board=Control.new();win.add_child(board);board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg=ColorRect.new();bg.color=Color("#dcaf77");bg.mouse_filter=Control.MOUSE_FILTER_IGNORE;_put(bg,0,0,670,490)
	var im=journal.skin.image("missionbg1")
	if im!=null:
		var n=TextureRect.new();n.texture=im;n.mouse_filter=Control.MOUSE_FILTER_IGNORE;n.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;_put(n,0,0,670,439)
	label("原门派修真 · 50级",42,43,226,32,17);label("一、师门的教诲\n二、蛋宠之心的兑换\n必须本人走至对应原NPC。",40,92,224,115,15)
	bag=label("",40,220,224,100,15);unpack=btn("使用原心包",43,324,116,unpack_preview);unpack.name="SchoolHeartUnpack";btn("重读",168,324,89,read_)
	label("当前原任务与本机实际办理",284,43,335,28,17)
	body=RichTextLabel.new();body.bbcode_enabled=false;body.selection_enabled=true;body.scroll_active=true;body.add_theme_font_size_override("normal_font_size",15);body.add_theme_color_override("default_color",Color("#512d20"));_put(body,285,78,345,238)
	choice=OptionButton.new();choice.name="SchoolHeartTradeChoice";choice.add_item("椰子熊原蛋宠礼包");choice.set_item_metadata(0,"2001219");choice.add_item("海贼羊原蛋宠礼包");choice.set_item_metadata(1,"2001235");_put(choice,284,324,205,32)
	exchange=btn("核对兑换",497,324,130,trade_preview);exchange.name="SchoolHeartTrade"
	nav=btn("走向当前目标",40,389,124,go);nav.name="SchoolHeartNavigate";city=btn("走向益悠",172,389,99,go_city);act=btn("当面确认任务",284,389,145,quest_confirm);act.name="SchoolHeartConfirm";btn("关闭",539,389,88,cancel)
	hint=label("",16,440,640,48,14)
	quote=ConfirmationDialog.new();quote.title="本人确认实物交易";quote.ok_button_text="确认";quote.cancel_button_text="取消";win.add_child(quote);quote.confirmed.connect(write_intent);quote.canceled.connect(func():intent={})
func show_():
	create();var v=get_viewport().get_visible_rect().size;var f=minf(1.,minf((v.x-16.)/670.,(v.y-16.)/490.));var dim=Vector2i(maxi(335,roundi(670*f)),maxi(245,roundi(490*f)))
	win.popup(Rect2i(Vector2i(8,maxi(8,int(v.y)-dim.y-8)),dim));refresh()
func open():
	if not alive():return
	for n in [journal.npc_dispatch,journal.multi_hunt,journal.cultivation_story]:
		if is_instance_valid(n):n.cancel()
	journal._track_hunt=false;journal._track_story=false;journal.story_routing=false;journal.page.hide();journal.overview.hide();show_()
	if not scanning and (rules.source.root!=app.source or rules.source.extra!=app.supplement or rules.source.active!=H.school(app.profile) or rules.source.policy!=S.config() or not rules.source.source_ok):read_()
func target_candidates()->Array:
	if not alive():return []
	var p=app.profile;var d=H.inspect(p);var s=H.school(p);if d.is_empty() or not H.int_(p.get("level"),50,300):return []
	var phase=int(d.record.phase);var out=[]
	if phase<2:out.append(S.target(s,phase==0))
	if phase==3 and s!=5 and d.record.trades.values().any(func(r):return r.opened):out.append(S.target(s,false))
	if phase>=2:out.append(S.CITY)
	return out
func pending_at()->bool:
	if not alive():return false
	var v=world.state()
	for n in target_candidates():
		if v.get("poi_domain")==n.map and v.get("poi_npc_id")==n.id and v.get("poi_cell")==n.cell:return world.can_talk_source_quest(false)
	return false
func from_here(dom:String,id:String,p:Vector2i)->bool:
	for n in target_candidates():
		if n.map!=dom or n.id!=id or n.cell!=[p.x,p.y] or not pending_at():continue
		open()
		if scanning:pending=n.duplicate(true)
		elif not rules.contact(app.profile,world,dom,id,p):note="当前原图或原NPC来源未核；不远程办事。"
		refresh();return true
	return false
func refresh():
	if not is_instance_valid(win) or not alive():return
	var p=app.profile;var d=H.inspect(p);var q=rules.status(p);var state_={};if q.ok:state_=q
	var title="正在核对原表/实体地图…" if scanning else str(q.get("message",""));var extra=""
	if not state_.is_empty():
		var phase=int(q.phase);var school=int(q.school);var original=rules.source.rows[H.quest_id(school,phase>=2 and phase!=4)]
		title="原任务：%s · 人物50～300级\n%s\n"%[H.quest_id(school,phase>=2 and phase!=4),str(original.intentiondesp)]
		if phase==0:title+="实际走至原导师、F领任务。"
		elif phase==1:title+="实际向传令使复命，奖原300经验＋心包1份（本机经验折算）。"
		elif phase==4:title="已实际完成原师门与兑换两份奖励；剩余真实蛋心仍可使用。"
		elif phase==2:title+="先右键拆真实心包→5心，再到原仙隐1000益悠兑换实际礼包。"
		else:title+="已发生实际兑换；拆包为原蛋后向同传令使复命，第二奖原750经验＋心包1份。"
		if q.locked_second:title+="\n望月3780原前置3880未核，绝不按3860发第二奖；已得蛋心可兑换。"
		if q.target.has("map"):title+="\n当前目标 %s · 原域%s (%d,%d)"%[q.target.name,q.target.map,q.target.cell[0],q.target.cell[1]]
		if q.blocked!="":title+="\n"+q.blocked
		extra="\n本机明示兑换价：椰子熊%d心、海贼羊%d心；原表两种最低代币2、最低金币400000不等于原最终价。不扣任何金币。"%[rules.source.policy.bear_hearts,rules.source.policy.sheep_hearts]
		if not rules.source.policy.local_minimum_exchange:extra+=" 本机兑换关闭。"
		elif mini(rules.source.policy.bear_hearts,rules.source.policy.sheep_hearts)>5 and phase<3:extra+=" 两种本机价均超过首包5心；该配置会限制当前第二段。"
	body.text=title+extra
	bag.text="真实五行心包 %d\n蛋宠之心 %d\n未拆椰子熊 %d · 海贼羊 %d"%[d.get("packs",0),d.get("hearts",0),d.get("boxes",{}).get("2001219",0),d.get("boxes",{}).get("2001235",0)] if not d.is_empty() else "原实物账未核。"
	var enabled=not scanning and q.ok
	unpack.disabled=not enabled or d.get("packs",0)!=1
	nav.disabled=not enabled or q.get("target",{}).is_empty();city.disabled=not enabled or int(q.get("phase",0))<2
	act.disabled=not enabled or rules.contact_witness.is_empty() or rules.contact_witness.get("n",{})==S.CITY
	exchange.disabled=not enabled or rules.contact_witness.get("n",{})!=S.CITY or not rules.source.policy.local_minimum_exchange
	hint.text=note if note!="" else "原学校图可从已开放真实地图进入；仙隐需真实1000域（原门或实际回城卷），列表不会直接传送。"
func go():
	if rules.route(app.profile,world,rules.goal(app.profile)):win.hide();app.tell("沿原地图步行到当前任务NPC，站定后F。")
	else:note="未核当前图域、原NPC或实际可达路线；不传送。";refresh()
func go_city():
	if rules.route(app.profile,world,S.CITY):win.hide();app.tell("沿实际原仙隐地表到益悠，站定后F。")
	else:note="请先实际进入原仙隐1000域，确认原地表；不能从其他图远程兑换。";refresh()
func quest_confirm():
	if not alive() or scanning:return
	var q=rules.quest_confirm(app.profile,world,journal.depot_writer);note=q.message;app.tell(note);refresh()
func unpack_preview():
	if not alive() or scanning:return
	var q=K.pack_quote(app.profile,rules.source)
	if not q.ok:note=q.message;refresh();return
	intent={"kind":"unpack","q":q};quote.dialog_text=q.message;quote.popup_centered(Vector2i(460,174))
func trade_preview():
	if not alive() or scanning:return
	if model==null or not model.fresh():model=K.Eggs.source(app.source,app.growth.initials)
	var q=rules.trade_quote(app.profile,world,model,str(choice.get_item_metadata(choice.selected)))
	if not q.ok:note=q.message;refresh();return
	intent={"kind":"trade","q":q};quote.dialog_text=q.message;quote.popup_centered(Vector2i(520,220))
func write_intent():
	if not alive() or intent.is_empty() or not journal.depot_writer.is_valid():return
	var q=intent;intent={};var result={}
	if q.kind=="trade":result=rules.trade_confirm(app.profile,world,model,q.q,journal.depot_writer)
	else:
		result=K.pack_open(app.profile,rules.source,q.q)
		if result.ok:result=rules.saved(app.profile,result.profile,journal.depot_writer,result.message)
	note=result.message;app.tell(note);refresh()
func _process(_dt:float):
	if worker!=null and not worker.is_alive():var t=worker.wait_to_finish();worker=null;finish(t)
func overview_row(o)->Dictionary:
	var d=H.inspect(app.profile);var phase=int(d.get("record",{}).get("phase",0));var s=H.school(app.profile)
	var validated=rules.status(app.profile)
	var cat="done" if validated.get("ok",false) and phase==4 else ("active" if phase>0 and not d.is_empty() else ("available" if validated.get("ok",false) and validated.blocked=="" else "check"))
	var dest=""
	if s>0 and phase<2:dest=S.physical(S.BRANCH[s][0])
	elif validated.get("ok",false) and validated.get("target",{}).has("map") and validated.target.map!=S.CITY.map:dest=S.physical(validated.target.map)
	var route="走向当前原NPC" if s>0 and phase<4 else ""
	return o._r("school_hearts","师门的教诲 · 50级",cat,"原任务 · 本机实物合同","六门各自导师与传令使；真实原地表及到场后才发心包。", "原"+(H.quest_id(s,phase>=2) if s>0 else "50级")+" · 到原NPC，真实兑换后回传令使。", "原300／750经验，各1份心包→5心；本机折算经验与明确最低代币定价。",dest,route,"原望月3880前置未核，第二段严格锁；原图不齐不代办。")
