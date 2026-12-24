extends Node
## Existing historical mission skin, current source-specific flow. Future
## chapters are source inspection only, no server flag interpretation.
const S=preload("res://quests/tower_entry/source.gd")
const K=preload("res://quests/tower_entry/contract.gd")
const Recovery=preload("res://game/local_rebirth.gd")
const Send=preload("res://quests/tower_entry/npc_transfer.gd")
var journal
var app
var world
var rules=K.new()
var worker:Thread
var scanning=false
var win:Window
var board:Control
var listing:ItemList
var info:RichTextLabel
var reward:RichTextLabel
var hint:Label
var nav:Button
var act:Button
var read_button:Button
var travel:Button
var quote:ConfirmationDialog
var pending=false
var resend_pending=false
var quote_kind=""
var selected=""
var note=""
var tick=0.
func setup(j,a):
	name="OriginalTowerEntry";journal=j;app=a;world=j.world
func alive()->bool:
	return is_instance_valid(app) and is_instance_valid(world) and app.world_view==world and app.screen=="world" and not app.training and not app.block_save and not Recovery.locked(app.profile) and world.state().get("external",false) and not world.state().get("tour",true) and not (world.has_method("market_visitor_domain") and world.market_visitor_domain()!="")
func _exit_tree():
	if worker!=null:worker.wait_to_finish();worker=null
func cancel():
	pending=false;resend_pending=false;quote_kind="";rules.cancel()
	if is_instance_valid(quote):quote.hide()
	if is_instance_valid(win):win.hide()
func _read(s:String,e:String):
	var t=S.new();t.prepare(s,e);return t
func read_():
	if not alive() or scanning:return
	pending=false;resend_pending=false;quote_kind="";rules.cancel();scanning=true;note=""
	var job=_read.bind(app.source,app.supplement)
	worker=Thread.new()
	if worker.start(job)!=OK:worker=null;call_deferred("_single",job)
	refresh()
func _single(job:Callable):_ready_source(job.call())
func _ready_source(s):
	rules.set_source(s,journal.story_level_step)
	selected="";scanning=false;refresh()
func _put(n:Control,x:int,y:int,w:int,h:int):
	board.add_child(n);n.position=Vector2(x,y);n.size=Vector2(w,h)
func _label(t:String,x:int,y:int,w:int,h:int,fs:int)->Label:
	var n=Label.new();n.text=t;n.add_theme_color_override("font_color",Color("#512d20"));n.add_theme_font_size_override("font_size",fs);n.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;_put(n,x,y,w,h);return n
func _rich(x:int,y:int,w:int,h:int)->RichTextLabel:
	var n=RichTextLabel.new();n.bbcode_enabled=false;n.selection_enabled=true;n.scroll_active=true;n.add_theme_font_size_override("normal_font_size",15);n.add_theme_color_override("default_color",Color("#512d20"));_put(n,x,y,w,h);return n
func _btn(t:String,x:int,y:int,w:int,cb:Callable)->Button:
	var n=Button.new();n.text=t;_put(n,x,y,w,32);n.pressed.connect(cb);return n
func create():
	if is_instance_valid(win):return
	win=Window.new();win.name="TowerEntryWindow";win.title="原45级法器之巅";win.borderless=true;win.transient=true;win.exclusive=true;win.visible=false;win.content_scale_size=Vector2i(670,490);win.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS;win.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP;add_child(win)
	win.close_requested.connect(cancel);win.window_input.connect(func(e):
		if e is InputEventKey and e.keycode==KEY_ESCAPE and e.pressed and not e.echo:cancel())
	board=Control.new();win.add_child(board);board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg=ColorRect.new();bg.color=Color("#dcaf77");bg.mouse_filter=Control.MOUSE_FILTER_IGNORE;_put(bg,0,0,670,490)
	var tx=journal.skin.image("missionbg1")
	if tx!=null:
		var im=TextureRect.new();im.texture=tx;im.mouse_filter=Control.MOUSE_FILTER_IGNORE;im.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;_put(im,0,0,670,439)
	_label("原45级法器之巅 · 初段",39,43,230,32,16)
	listing=ItemList.new();listing.name="TowerEntryList";listing.add_theme_stylebox_override("panel",StyleBoxEmpty.new());listing.add_theme_font_size_override("font_size",14);listing.add_theme_color_override("font_color",Color("#512d20"));_put(listing,39,76,228,294)
	listing.item_selected.connect(func(i):selected=listing.get_item_metadata(i);refresh())
	_label("原任务介绍／实际目标",285,43,345,28,16);info=_rich(285,75,345,176)
	_label("原奖励／真实任务签",285,252,345,25,16);reward=_rich(285,278,345,100)
	nav=_btn("走向原目标",40,389,125,go);nav.name="TowerEntryGo"
	read_button=_btn("重读本机",172,389,99,read_)
	act=_btn("当面确认",284,389,145,apply);act.name="TowerEntryConfirm"
	travel=_btn("本机行旅",438,389,93,travel_go)
	_btn("关闭",539,389,87,cancel);hint=_label("",16,440,640,48,14)
	quote=ConfirmationDialog.new();quote.title="明确本机跨图（不是原R门）";quote.ok_button_text="本人确认换图";quote.cancel_button_text="取消";win.add_child(quote);quote.confirmed.connect(cross);quote.canceled.connect(func():rules.transfer_proof={};rules.npc_proof={};quote_kind="")
func show_():
	if not alive():return
	var v=get_viewport().get_visible_rect().size;var f=minf(1.,minf((v.x-16.)/670.,(v.y-16.)/490.));var dim=Vector2i(maxi(335,roundi(670*f)),maxi(245,roundi(490*f)))
	win.popup(Rect2i(Vector2i(8,maxi(8,int(v.y)-dim.y-8)),dim));refresh()
func open():
	if not alive():return
	for panel in [journal.cultivation_story,journal.cultivation_followup,journal.npc_dispatch,journal.multi_hunt]:
		if is_instance_valid(panel):panel.cancel()
	journal._track_hunt=false;journal._track_story=false;journal.story_routing=false
	if is_instance_valid(journal.local_routes):journal.local_routes.on_other_tab()
	journal.page.hide();journal.overview.hide();create();show_()
	if not scanning and (rules.source.root!=app.source or rules.source.extra!=app.supplement or rules.config!=K.policy() or not rules.source.source_ok):read_()
func refresh():
	if not alive() or not is_instance_valid(win):return
	nav.disabled=true;act.disabled=true;travel.disabled=true;read_button.disabled=scanning
	var q=rules.status(app.profile);var s=rules.source;listing.clear()
	var active=str(q.get("id","6175"))
	if selected=="":selected=active
	for id in ["6175","6182","6184","6185","6186","6160","6161"]:
		var a:Dictionary=s.quests.get(id,{})
		var prefix="当前 " if id==active else "原资料 "
		if q.get("ok",false) and id in S.LIVE_IDS and (q.done or (id=="6175" and q.phase>=2) or (id=="6182" and q.phase>=5)):prefix="完成 "
		if id=="6185":prefix="试炼锁 "
		listing.add_item(prefix+id+" "+str(a.get("name","")));var ix=listing.item_count-1;listing.set_item_metadata(ix,id)
		if selected==id:listing.select(ix)
	if scanning:info.text="正在核实原表、原PUL/ANI、原箱坐标，不会写档。";reward.text="等待实际原资料。";hint.text="5670独立45级入口；不是旧版40级门槛。";return
	if not s.source_ok:info.text="来源未通过："+"；".join(s.gaps);reward.text="不自动发奖。";hint.text=note;return
	var a:Dictionary=s.quests.get(selected,{})
	info.text=journal.model.clean(str(a.row.content)).replace("\\n","\n") if not a.is_empty() else ""
	reward.text="原奖励：经验%d／金币%d"%[int(a.get("xp",0)),int(a.get("gold",0))]
	if selected in ["6160","6161"]:reward.text+="\n原同门派武器技能书小礼盒。PUX缺证，暂不授。"
	if not q.ok:hint.text=q.message;hint.tooltip_text=hint.text;return
	if selected!=q.id or q.done:
		if q.done:info.text+="\n三条真实结算，6185八宝赤莲潜力试炼缺源严格锁；不自动授资格或贡献。"
		hint.text="旧资料说明与当前实际可办理阶段分开。";return
	info.text+="\n当前："+q.title+" —— "+q.target.name+"（原域"+q.target.map+" "+str(q.target.cell)+"）"
	if q.phase==4:reward.text+="\n已真持通灵宝签×1（独立任务袋）。"
	if q.phase==3:act.text="点击原箱抽签"
	elif q.phase==6:act.text="确认浮云本机转送"
	elif q.phase in [1,4,7]:act.text="当面完整领奖"
	else:act.text="本人接取"
	if q.blocked=="":
		nav.disabled=false;travel.disabled=false
		nav.text="走向原目标" if rules.logical(world.state())==q.target.map else "前往原目标域"
		act.disabled=not rules.here(world,q.target) or rules.contact_proof.get("phase",-1)!=q.phase
	hint.text=note if note!="" else (q.blocked if q.blocked!="" else "本机任务只按5670真实45级原行；历史40级与旧前置未混用。没有额外渡劫奖励。")
	hint.tooltip_text=hint.text
func go():
	if not alive() or scanning:return
	var q=rules.status(app.profile)
	if not q.ok or q.done or q.blocked!="" or selected!=q.id:return
	if rules.logical(world.state())!=q.target.map:travel_go();return
	if rules.route(app.profile,world):
		pending=true;win.hide();app.tell("实际走到原目标脚格后按F，当前是"+q.target.name+"。")
	else:note="真实脚格、地图或源资料未通过。";refresh()
func pending_at()->bool:
	if not alive() or (not pending and not resend_pending):return false
	var q=rules.status(app.profile)
	if not q.get("ok",false) or q.done or q.blocked!="":return false
	if resend_pending:return q.phase==7 and rules.here(world,S.CLOUD)
	return rules.here(world,q.target)
func from_here(dom:String,id:String,cell:Vector2i)->bool:
	if not alive():return false
	if resend_pending:
		if not rules.npc_resend_contact(app.profile,world,dom,id,cell):return false
		resend_pending=false;note="实际再次联系浮云NPC；同一已签落点重送，不发新标。";show_();npc_send_go();return true
	if not pending or not rules.contact(app.profile,world,dom,id,cell):return false
	pending=false;note="实际原目标位置F接触；还须本人确认。";show_();return true
func apply():
	if not alive() or scanning or act.disabled:return
	var q=rules.status(app.profile)
	if not q.ok or q.done or selected!=q.id:return
	if q.phase==6:npc_send_go();return
	var r=rules.confirm(app.profile,world,journal.depot_writer);note=r.message;app.tell(note)
	if r.ok:selected=""
	refresh()
func travel_go():
	if not alive() or scanning:return
	var q=rules.status(app.profile)
	if not q.ok or q.done or selected!=q.id:return
	if rules.logical(world.state())=="":
		note="请先用普通地图选择进入实际封灵岛（唯一原域2050）；这不是原服传送，不从此处直接跳金龙塔共享场景。";refresh();return
	if q.phase==7 and rules.logical(world.state())=="2060":
		if rules.npc_resend_route(app.profile,world):resend_pending=true;win.hide();app.tell("真实回浮云真人处再次F确认，同一已签NPC落点重送。")
		else:note="原浮云NPC重送要求真实现场、原资料及本机NPC转送选项。";refresh()
		return
	var r=rules.travel_request(app.profile,world);note=str(r.get("message","原地表无效。"))
	if r.ok:
		if r.mode=="walk":win.hide();app.tell(note)
		else:quote_kind="station";quote.title="明确本机跨图（不是原R门）";quote.dialog_text=note+" 目标域："+r.to;quote.popup_centered(Vector2i(500,190))
	else:refresh()
func npc_send_go():
	var r=rules.npc_quote(app.profile,world);note=r.message
	if r.ok:
		quote_kind="npc";quote.title="本人确认浮云真人本机送塔顶";quote.dialog_text=note;quote.popup_centered(Vector2i(500,190))
	else:refresh()
func cross():
	if not alive() or not win.visible:return
	var mode=quote_kind;quote_kind=""
	if mode=="npc":
		var validator=func(a:Dictionary,b:Dictionary,c:Dictionary,d:Dictionary):return Send.validate_transition(a,b,c,d)
		var writer=app._persist_validated_quest_landing.bind(world,app.profile,app.source,app.SLOT,K.KEY,validator)
		var r=rules.npc_send_confirm(app.profile,world,writer);note=r.message
	else:note="本人本机换真实金龙塔逻辑域；不自动领任务。" if rules.travel_confirm(app.profile,world) else "源/场景/人物/站位变化，没有跨图。"
	refresh()
func overview_row(o)->Dictionary:
	return o._r("tower_entry","原45级法器之巅（6175／6182／6184）","guide","原5670 · 独立等级入口","独立45级原入口、真实通灵宝箱一次抽签及浮云本机转送精确塔顶；历史旧40级另说明。","原封灵岛2050/金龙塔2060／塔顶10080真实标准PUL；本机站/NPC转送分别明确开启。","按原任务经验金币实际单机折算；不授资格、贡献，后续试炼未开放。","","核对并走向当前原目标")
func _process(dt):
	if worker!=null and not worker.is_alive():
		var s=worker.wait_to_finish();worker=null;_ready_source(s)
	tick+=dt
	if tick>.3:
		tick=0.
		if is_instance_valid(win) and win.visible:refresh()
