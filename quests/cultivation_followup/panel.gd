extends Node
## Historical original mission skin; no new original complete window asserted.
const S=preload("res://quests/cultivation_followup/source.gd")
const K=preload("res://quests/cultivation_followup/contract.gd")
const P=preload("res://quests/cultivation_story/source.gd")
const PC=preload("res://quests/cultivation_story/contract.gd")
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
var hint:Label
var nav:Button
var act:Button
var reread:Button
var quote:ConfirmationDialog
var pending=false
var note=""
var selected=""
var tick=0.
func setup(j,a):
	name="CultivationFollowup";journal=j;app=a;world=j.world
func alive()->bool:
	return is_instance_valid(app) and is_instance_valid(world) and app.screen=="world" and app.world_view==world and not app.training and not app.block_save and not PC.sealed(app.profile) and world.state().get("external",false) and not world.state().get("tour",true) and not (world.has_method("market_visitor_domain") and world.market_visitor_domain()!="")
func _exit_tree():
	if worker!=null:worker.wait_to_finish();worker=null
func cancel():
	pending=false;rules.clear_contact()
	if is_instance_valid(quote):quote.hide()
	if is_instance_valid(win):win.hide()
func _read(s:String,e:String):
	var t=S.new();t.prepare(s,e)
	var old=P.new();old.prepare(s,e)
	return {"source":t,"old":old}
func read_():
	if not alive() or scanning:return
	pending=false;rules.clear_contact();scanning=true;note=""
	var job=_read.bind(app.source,app.supplement)
	worker=Thread.new()
	if worker.start(job)!=OK:worker=null;call_deferred("_single",job)
	refresh()
func _single(job:Callable):_ready_source(job.call())
func _ready_source(r:Dictionary):
	var old=PC.new();old.set_source(r.old,journal.story_level_step)
	rules.set_sources(r.source,old,app.growth.initials,journal.story_level_step)
	scanning=false;selected="";refresh()
func _put(n:Control,x:int,y:int,w:int,h:int):
	board.add_child(n);n.position=Vector2(x,y);n.size=Vector2(w,h)
func _label(t:String,x:int,y:int,w:int,h:int,fs:int)->Label:
	var n=Label.new();n.text=t;n.add_theme_color_override("font_color",Color("#512d20"));n.add_theme_font_size_override("font_size",fs);n.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;_put(n,x,y,w,h);return n
func _text(x:int,y:int,w:int,h:int)->RichTextLabel:
	var n=RichTextLabel.new();n.bbcode_enabled=false;n.selection_enabled=true;n.scroll_active=true;n.add_theme_font_size_override("normal_font_size",15);n.add_theme_color_override("default_color",Color("#512d20"));_put(n,x,y,w,h);return n
func _btn(t:String,x:int,y:int,w:int,cb:Callable)->Button:
	var n=Button.new();n.text=t;_put(n,x,y,w,32);n.pressed.connect(cb);return n
func create():
	if is_instance_valid(win):return
	win=Window.new();win.title="原修真主线·后段";win.name="CultivationFollowupWindow";win.borderless=true;win.transient=true;win.exclusive=true;win.visible=false;win.content_scale_size=Vector2i(670,490);win.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS;win.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP;add_child(win)
	win.close_requested.connect(cancel);win.window_input.connect(func(e):
		if e is InputEventKey and e.keycode==KEY_ESCAPE and e.pressed and not e.echo:cancel())
	board=Control.new();win.add_child(board);board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg=ColorRect.new();bg.color=Color("#dcaf77");bg.mouse_filter=Control.MOUSE_FILTER_IGNORE;_put(bg,0,0,670,490)
	var tx=journal.skin.image("missionbg1")
	if tx!=null:
		var im=TextureRect.new();im.texture=tx;im.mouse_filter=Control.MOUSE_FILTER_IGNORE;im.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;_put(im,0,0,670,439)
	_label("原修真主线（6133–6142）",40,43,230,32,16)
	listing=ItemList.new();listing.name="CultivationFollowupList";listing.add_theme_stylebox_override("panel",StyleBoxEmpty.new());listing.add_theme_font_size_override("font_size",14);listing.add_theme_color_override("font_color",Color("#512d20"));_put(listing,39,76,230,295)
	listing.item_selected.connect(func(i):selected=str(listing.get_item_metadata(i));refresh())
	_label("原任务说明 与 本机实际办理",285,43,345,28,16);body=_text(285,75,345,170)
	_label("原奖 / 实际任务袋",285,250,345,26,16);reward=_text(285,277,345,101)
	nav=_btn("走向当前目标",40,389,125,go);nav.name="CultivationFollowupGo"
	reread=_btn("重读本机",172,389,99,read_);reread.name="CultivationFollowupRead"
	act=_btn("本人当面确认",284,389,145,apply);act.name="CultivationFollowupConfirm"
	_btn("本机行旅",438,389,93,travel_go);_btn("关闭",539,389,87,cancel)
	hint=_label("",16,440,640,48,14)
	quote=ConfirmationDialog.new();quote.title="明确本机修真行旅（不是原R门）";quote.ok_button_text="本人确认换图";quote.cancel_button_text="取消";win.add_child(quote);quote.confirmed.connect(cross);quote.canceled.connect(func():rules._travel={})
func show_():
	if not alive():return
	var v=get_viewport().get_visible_rect().size;var f=minf(1.,minf((v.x-16.)/670.,(v.y-16.)/490.));var dim=Vector2i(maxi(335,roundi(670*f)),maxi(245,roundi(490*f)))
	win.popup(Rect2i(Vector2i(8,maxi(8,int(v.y)-dim.y-8)),dim));refresh()
func open():
	if not alive():return
	for panel in [journal.cultivation_story,journal.tower_entry,journal.npc_dispatch,journal.multi_hunt]:
		if is_instance_valid(panel):panel.cancel()
	journal._track_hunt=false;journal._track_story=false;journal.story_routing=false
	if is_instance_valid(journal.local_routes):journal.local_routes.on_other_tab()
	journal.page.hide();journal.overview.hide();create();show_()
	if not scanning and (rules.source.root!=app.source or rules.source.extra!=app.supplement or rules.config!=K.policy() or not rules.source.source_ok):read_()
func refresh():
	if not alive() or not is_instance_valid(win):return
	nav.disabled=true;act.disabled=true;reread.disabled=scanning
	var s=rules.source;var q=rules.status(app.profile);listing.clear()
	var current=str(q.get("id","6133"))
	if selected=="":selected=current
	for i in range(6133,6143):
		var id=str(i);var row=s.quests.get(id,{})
		var prefix="当前 " if id==current else ("完成 " if q.get("ok",false) and i<int(current) else "前置 ")
		if i==6141:prefix="冲突锁 "
		listing.add_item(prefix+id+" "+str(row.get("name","")));var idx=listing.item_count-1;listing.set_item_metadata(idx,id)
		if selected==id:listing.select(idx)
	if scanning:body.text="正在核真原表/原主体/地图和前置两条，尚未写档。";reward.text="等待原资料。";hint.text="未知原R门及掉落机制不自动打开。";return
	if not s.source_ok:
		body.text="原后段来源未通过："+ "；".join(s.gaps)
		reward.text="不领取、不给宠、不自动跳前置。";hint.text=note;return
	var a:Dictionary=s.quests.get(selected,{})
	body.text=journal.model.clean(str(a.row.content)).replace("\\n","\n") if not a.is_empty() else ""
	var loot=[]
	for id in a.get("gear",[]):loot.append(s.items[id].name+" #"+id)
	if a.get("pet_stars",0)==10:loot.append("任务承诺10星秘色狐")
	reward.text="原经验%d / 金币%d\n%s"%[int(a.get("xp",0)),int(a.get("gold",0)),"、".join(loot)]
	if not a.is_empty() and a.item!="":body.text+="\n原任务物：%s ×%d（独立任务袋）"%[s.items[a.item].name,int(a.quantity)]
	if not q.ok:
		hint.text=q.message+"；"+"；".join(s.gaps);hint.tooltip_text=hint.text;return
	if selected!=q.id:
		body.text+="\n仅查看历史/未来原说明，不操作其他阶段。"
		hint.text="本人实际当前："+q.id;return
	if q.task.item!="":reward.text+="\n已取得 %d / %d"%[q.ledger.bag.size(),int(q.task.quantity)]
	if q.mode=="turnin" and rules.here(world,q.target):act.text="现场完整领奖"
	elif q.mode=="hunt":act.text="真实原体任务战"
	else:act.text="本人当面确认"
	body.text+="\n当前目标：%s（原域%s，%s）"%[q.target.name,q.target.map,str(q.target.cell)]
	if q.blocked=="":
		nav.disabled=false;nav.text="走向当前目标" if K.logical(world.state())==q.target.map else "本机行旅至原目标域"
		act.disabled=not rules.here(world,q.target) or (q.mode!="hunt" and rules._contact.get("id")!=q.id)
	hint.text=note if note!="" else (q.blocked if q.blocked!="" else "必须本人真实F／实际原体胜利；原掉率、原门无证，本机独立策略。")
	hint.tooltip_text=hint.text
func go():
	if not alive() or scanning:return
	var q=rules.status(app.profile)
	if not q.ok or q.blocked!="" or selected!=q.id:return
	if K.logical(world.state())!=q.target.map:travel_go();return
	note=""
	if rules.route(app.profile,world):
		pending=q.mode!="hunt";win.hide();app.tell("沿原地图实际步行，"+("到目标后重开任务确认本机战局。" if q.mode=="hunt" else "到原NPC处按F。"))
	else:note="原图有效脚格/人物/路径未通过。";refresh()
func pending_at()->bool:
	if not alive() or not pending:return false
	var q=rules.status(app.profile)
	return q.get("ok",false) and q.mode!="hunt" and q.blocked=="" and rules.here(world,q.target)
func from_here(dom:String,npc:String,point:Vector2i)->bool:
	if not alive() or not pending or not rules.contact(app.profile,world,dom,npc,point):return false
	pending=false;note="真实原NPC现场F；本人确认才提交。";show_();return true
func apply():
	if not alive() or scanning or act.disabled:return
	var q=rules.status(app.profile)
	if not q.ok or q.blocked!="" or selected!=q.id:return
	if q.mode=="hunt":
		if not rules.here(world,q.target):return
		win.hide();journal.hunt_start_requested.emit(rules);return
	var r=rules.confirm(app.profile,world,journal.depot_writer)
	note=str(r.get("message","未提交。"));app.tell(note)
	if r.ok:selected=""
	refresh()
func travel_go():
	if not alive() or scanning:return
	var q=rules.status(app.profile)
	if not q.ok or selected!=q.id:return
	var a=rules.travel_request(app.profile,world);note=str(a.get("message","未核本机路线。"))
	if a.ok:
		if a.mode=="walk":win.hide();app.tell(note)
		else:quote.dialog_text=note+" 目标原域："+a.to;quote.popup_centered(Vector2i(500,190))
	else:refresh()
func cross():
	if not alive() or not win.visible:return
	note="实际独立本机转场完成，仍须原NPC/目标现场。" if rules.travel_confirm(app.profile,world) else "转场资料、角色或实际站位变化；未提交。"
	refresh()
func overview_row(o)->Dictionary:
	return o._r("cultivation_followup","原修真后段（6133–6142）","guide","原任务 · 条件性","本人真实6132后，按原任务顺序收集独立任务物、交接及原奖。6141原来源冲突严格锁。","原图百灵山/晶霞洞及实际原狐、龙女、熊；缺件不借。","6133原10星狐（单机基础数值可配），其余原任务奖励照实；本机原体战/行旅明确开启。","","核对并走向当前原目标")
func _process(dt):
	if worker!=null and not worker.is_alive():
		var r=worker.wait_to_finish();worker=null;_ready_source(r)
	tick+=dt
	if tick>.3:
		tick=0.
		if is_instance_valid(win) and win.visible:refresh()
