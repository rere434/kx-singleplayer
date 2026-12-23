extends Control
## Same historical task list skin; local tracked field leg of 3551.
const Follow=preload("res://quests/glowcat/followup.gd")
const Q=preload("res://quests/glowcat/quest.gd")
const Role=preload("res://game/role_creation.gd")
var journal
var app
var world
var q
var follow
var win:Window
var board:Control
var text:RichTextLabel
var bag:Label
var icon:TextureRect
var hint:Label
var stages:Label
var go:Button
var action:Button
var contacted=false
var route_pending=false
var toast=""
func setup(host,a):
	name="GlowcatBottleQuest";journal=host;app=a;world=journal.world;mouse_filter=Control.MOUSE_FILTER_IGNORE
	q=Q.new()
func alive()->bool:
	return is_instance_valid(app) and is_instance_valid(world) and app.screen=="world" and app.world_view==world and not app.training and not app.block_save and Role.opening_mode(app.profile)=="adventure"
func read()->void:
	if not alive():return
	if follow!=null and follow.readiness=="ready" and follow.fresh():return
	if follow!=null and follow.readiness=="checking" and q.current():return
	q.load_local(app.source)
	var phase=q.status(app.profile).get("phase",0)
	if int(phase)>=2:
		follow=Follow.new();follow.start(q,app.supplement,journal.story_level_step)
func _put(n:Control,x:int,y:int,w:int,h:int):
	board.add_child(n);n.position=Vector2(x,y);n.size=Vector2(w,h)
func _lab(t:String,x:int,y:int,w:int,h:int,fs:int)->Label:
	var l=Label.new();l.text=t;l.add_theme_font_size_override("font_size",fs);l.add_theme_color_override("font_color",Color("#45271d"));l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;_put(l,x,y,w,h);return l
func _btn(t:String,x:int,y:int,w:int,fn:Callable)->Button:
	var b=Button.new();b.text=t;b.add_theme_font_size_override("font_size",15);_put(b,x,y,w,34);b.pressed.connect(fn);return b
func create():
	if is_instance_valid(win):return
	win=Window.new();win.name="GlowcatBottleWindow";win.title="任务委托 · 萤火瓶";win.borderless=true;win.transient=true;win.exclusive=true;win.visible=false;win.min_size=Vector2i(335,245);win.content_scale_size=Vector2i(670,490);win.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS;win.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP;add_child(win)
	win.close_requested.connect(win.hide)
	win.window_input.connect(func(ev):if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode==KEY_ESCAPE:win.hide())
	board=Control.new();win.add_child(board);board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg=ColorRect.new();bg.color=Color("#dcaf77");bg.mouse_filter=Control.MOUSE_FILTER_IGNORE;_put(bg,0,0,670,490)
	var tx=journal.skin.image("missionbg1")
	if tx!=null:
		var im=TextureRect.new();im.texture=tx;im.mouse_filter=Control.MOUSE_FILTER_IGNORE;im.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;_put(im,0,0,670,439)
	_lab("原修真委托",43,49,220,27,18)
	stages=_lab("",43,90,220,115,17)
	_lab("随身任务袋",43,274,205,26,16);icon=TextureRect.new();icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;icon.mouse_filter=Control.MOUSE_FILTER_IGNORE;_put(icon,43,305,46,46);bag=_lab("空",95,305,170,48,16)
	_lab("当前任务目标",287,49,345,25,18)
	text=RichTextLabel.new();text.bbcode_enabled=false;text.scroll_active=true;text.selection_enabled=true;text.add_theme_color_override("default_color",Color("#45271d"));text.add_theme_font_size_override("normal_font_size",15);_put(text,288,79,340,285)
	go=_btn("走到目标",43,385,125,navigate);go.name="GlowcatNavigate"
	action=_btn("受领原委托",281,385,210,act);action.name="GlowcatAction"
	_btn("关闭",534,385,95,win.hide);hint=_lab("",18,438,630,48,15)
func context_route()->bool:
	return alive() and q.world_ok(world.state())
func refresh():
	if not is_instance_valid(win):return
	var s=q.status(app.profile);var phase=int(s.get("phase",0))
	if phase>=2 and follow!=null:_refresh_follow(s);return
	stages.text=("◆ 3550 已交付" if q.predecessor(app.profile) else "◇ 3550 未交付／待核")+"\n"+("◆ 3551 已取瓶（未交付）" if phase==2 else ("◆ 3551 进行中" if phase==1 else "◇ 3551 萤火瓶"))+"\n◇ 3552 金缕玉衣（锁定）"
	icon.texture=q.icon if phase==2 else null
	bag.text="萤火瓶 ×1" if phase==2 else "空"
	go.disabled=true;action.disabled=true
	if not s.ok:
		text.text=s.message;hint.text=toast;return
	if phase==0:
		text.text="向原落难强盗（52，46）受领3551。原表要求先完成3550、原人物等级87～300，本机最低等级按可配规则。\n原任务要把洞内荧光猫携带的萤火瓶交给沙漠金镶玉。现先办理可验证的取瓶段，不把缺图交付当完成。"
		action.text="当面受领任务";go.disabled=s.blocked!="" or not context_route();action.disabled=go.disabled or not contacted or not q.at_npc(world.state())
	elif phase==1:
		text.text="走到原荧光猫猎场（52，42），击败两只原目标。猎场来自原3556任务定位、并非3551原刷点证据；本机掉瓶概率 %.2f%%。\n目前胜 %d 场。%s\n真正胜利且写入存档才得唯一瓶。"%[float(q.rules.drop_chance_bp)/100.,s.wins,"已核对原骨骼模型。" if q.facts.native else "本样本缺原猫模型，战斗显示该原猫头像。"]
		go.disabled=s.blocked!="" or not context_route();action.text="挑战荧光猫";action.disabled=go.disabled or not q.at_target(world.state())
	else:
		text.text="已取得唯一萤火瓶。下一步原2080沙漠金镶玉（75，66）。\n当前源图交付、转场未开放；保存此物并等待后续。不会提前领取金缕玉衣或人物经验。\n原人物/元婴经验 %d / %d（本阶段均未发）。"%[q.facts.hero,q.facts.yuan]
		action.text="等待跨图交付"
	hint.text=toast if toast!="" else s.blocked
func open():
	if not alive():return
	read();create();contacted=false;toast="";refresh();show_window()
func show_window():
	var v=get_viewport().get_visible_rect().size;var k=minf(1.,minf((v.x-18.)/670.,(v.y-18.)/490.));var size_=Vector2i(maxi(335,roundi(670*k)),maxi(245,roundi(490*k)))
	win.popup(Rect2i(Vector2i(8,maxi(8,int(v.y)-size_.y-9)),size_))
func navigate():
	if not alive():return
	var s=q.status(app.profile)
	if s.get("phase",0)>=2 and follow!=null:
		if not follow.route(world,app.profile):toast="无法从当前原域前往目标或本机路线站。";refresh();return
		route_pending=true;contacted=false;toast="";win.hide();return
	if not s.ok or s.blocked!="" or not q.route(world,app.profile):toast="原路标或目标不可达；尚未写入。";refresh();return
	route_pending=s.phase==0;contacted=false;toast="";win.hide()
	if s.phase==1:app.tell("到原荧光猫猎场后，重新打开本任务，确认挑战。")
func contact(logical:String,npc:String,cell:Vector2i)->bool:
	if alive() and route_pending and follow!=null and q.status(app.profile).get("phase",0)>=2:
		if follow.contact(world,app.profile,logical,npc,cell):
			create();contacted=true;route_pending=false;toast="";refresh();show_window();return true
	if not alive() or not route_pending or logical!=Q.MAP or npc!=Q.NPC or cell!=Q.CELL or not q.at_npc(world.state()) or not world.can_talk_source_quest():return false
	var s=q.status(app.profile)
	if not s.ok or s.blocked!="" or s.phase!=0:return false
	open();contacted=true;route_pending=false;refresh();return true
func act():
	if not alive() or not is_instance_valid(win) or not win.visible:return
	var s=q.status(app.profile)
	if s.get("phase",0)>=2 and follow!=null:
		_act_follow();return
	if not s.ok or s.blocked!="":return
	if s.phase==0 and contacted and q.at_npc(world.state()) and world.can_talk_source_quest():
		var r=q.accept(app.profile,world.state(),journal.depot_writer);toast=str(r.message);if r.ok:contacted=false
		refresh();journal._sync(true)
	elif s.phase==1 and q.at_target(world.state()):
		win.hide();journal.hunt_start_requested.emit(q)
func overview_row(o)->Dictionary:
	var p=app.profile
	if not q.predecessor(p):return o._r("glowcat","3551 · 萤火瓶","check","原修真 · 本机实玩","耳环之后的续段。","完成三段真实3550收据后开放。","先取唯一任务物，未发原奖励。",Q.PHYSICAL)
	var s=q.status(p)
	if not s.ok:return o._r("glowcat","3551 · 萤火瓶","check","原修真 · 本机实玩",s.message,"打开专页核对原资料。","先取瓶，不提前交付。",Q.PHYSICAL)
	if s.phase>=2:
		var st=follow.status(p) if follow!=null else {}
		var cat="done" if st.get("done",false) else ("active" if st.get("ok",false) and st.get("blocked","") == "" else "check")
		var d=st.get("destination",{})
		var goal="持瓶；原沙漠金镶玉（75，66）" if d.is_empty() else "%s · %s (%d,%d)"%[("沙漠" if d.map=="2080" else "古洞"),d.name,d.cell[0],d.cell[1]]
		var r="glowcat" if cat=="active" and follow._world(world.state()) else ""
		var note=str(st.get("blocked",st.get("message","打开专页核查原地图。")))
		return o._r("glowcat","3551–3553 · 古洞续段",cat,"原修真 · 本机实玩","原瓶交付、原衣和口信；实际原地图不足时锁定。",goal,"本机人物经验按原表独立折算；元婴不发。",world.state().map,r,note)
	var cat="check" if s.blocked!="" else ("available" if s.phase==0 else "active")
	var target=["原强盗（52，46）","荧光猫原猎场（52，42）","持瓶等待原2080沙漠金镶玉（75，66）"][s.phase]
	return o._needs_map(o._r("glowcat","3551 · 萤火瓶",cat,"原修真 · 本机实玩","已有原任务前序、真猫和原NPC证据；后跨图暂锁。",target,"唯一萤火瓶×%d；原交付经验未发。"%int(s.bag.get(Q.ITEM,0)),Q.PHYSICAL,"glowcat" if s.blocked=="" else "",str(s.blocked)))


func _refresh_follow(base:Dictionary):
	var s=follow.status(app.profile);var phase=int(s.get("phase",0))
	go.disabled=true;action.disabled=true
	bag.text="萤火瓶 ×1" if phase==0 and base.phase==2 else ("金缕玉衣 ×1" if phase==2 else "空")
	icon.texture=q.icon if phase==0 and base.phase==2 else (follow.item_icon if phase==2 else null)
	stages.text="◆ 3550 已交付\n"+("◆ 3551 已交付" if phase>=1 else "◆ 3551 已取瓶（未交付）")+"\n"+("◆ 3552 已交付" if phase>=3 else ("◆ 3552 进行中" if phase==2 else "◇ 3552 金缕玉衣"))+"\n"+("◆ 3553 已交付" if phase==5 else ("◆ 3553 进行中" if phase==4 else "◇ 3553 口信"))
	if not s.ok:
		text.text="原沙漠金镶玉（75，66）是下一位原NPC。\n"+s.message
		hint.text=toast if toast!="" else s.message;return
	if s.done:
		text.text="已现场完成原3551、3552、3553。\n人物经验收据 "+str(s.receipts.map(func(x):return x.xp))+"；不发元婴经验。"
		action.text="已交付三段";hint.text=toast;return
	var d=s.destination;var names=["交付萤火瓶","受领金缕玉衣","交付金缕玉衣","接受花花口信","报告强盗"]
	text.text="当前：%s\n"%names[phase]
	if not d.is_empty():text.text+="原NPC %s（%d，%d） · 原域%s\n"%[d.name,d.cell[0],d.cell[1],d.map]
	text.text+="原出入口记录不能互证，若换图须本人走到本机剧情行旅站并确认。原NPC、原地形和实际原目标皆不可代替。\n"+s.blocked
	hint.text=toast if toast!="" else s.blocked
	action.text=names[phase]
	if s.blocked!="" or not follow._world(world.state()):return
	go.disabled=false
	if follow.at_station(world,app.profile):action.text="确认本机行旅（非原门）";action.disabled=false
	elif contacted and follow._here(world.state(),d):action.disabled=false
func _act_follow():
	var s=follow.status(app.profile)
	if not s.ok or s.done or s.blocked!="":return
	if follow.at_station(world,app.profile):
		if follow.transfer(world,app.profile):
			win.hide();contacted=false;route_pending=false;toast="";app.tell("已明确走本机剧情行旅，原目标和奖励仍须现场办理。")
		else:toast="写档、源地图或安全路线核验失败，仍在原地。";refresh()
	elif contacted:
		var r=follow.commit(world,app.profile,journal.depot_writer);toast=str(r.message)
		if r.ok:contacted=false;route_pending=false
		refresh();journal._sync(true)
func _process(_dt):
	if is_instance_valid(win) and win.visible and follow!=null and follow.readiness=="checking":
		follow.step();refresh()
