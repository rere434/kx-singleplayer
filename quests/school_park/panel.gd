extends Node
## Original task skin and historical guardian's two-step dialogue reference.
## No source media, body, ground, or raw server transport is synthesized.
const S=preload("res://quests/school_park/source.gd")
const R=preload("res://game/school_park_rules.gd")
const State=preload("res://game/school_park_state.gd")
const K=preload("res://quests/school_park/contract.gd")
const Interaction=preload("res://app/interaction_policy.gd")
const Compare=preload("res://quests/bamboo_trial/trial.gd")
var rules=K.new()
var journal
var app
var world
var worker:Thread
var scanning=false
var win:Window
var board:Control
var body:RichTextLabel
var hint:Label
var nav:Button
var guard_nav:Button
var overview_route_button:Button
var action:Button
var visit:Button
var confirm:ConfirmationDialog
var pending={}
var intent={}
var note=""
var expected={}
var walked=0
var last_cell=Vector2i(-1,-1)
var queued={}
func setup(j,a):
	journal=j;app=a;world=j.world;name="OriginalSchoolPark"
	if world.has_signal("manual_walked"):world.manual_walked.connect(_walk)
	if world.has_signal("map_changed"):world.map_changed.connect(_map_changed)
	var prior=app.school_park_source
	if prior!=null and prior.root==app.source and prior.extra==app.supplement and prior.active==R.school(app.profile) and prior.policy==R.config() and prior.source_ok:rules.set_source(prior,journal.story_level_step)
	if State.active(app.profile) and stale():read_.call_deferred()
func _map_changed(_map=null):
	cancel();walked=0;expected={};queued={};last_cell=Vector2i(-1,-1)
func alive()->bool:
	return is_instance_valid(app) and is_instance_valid(world) and app.screen=="world" and app.world_view==world and not app.training and not app.block_save and not K.Seal.sealed(app.profile) and world.state().get("external",false) and not world.state().get("tour",true) and not (world.has_method("market_visitor_domain") and world.market_visitor_domain()!="")
func _exit_tree():
	if worker!=null:worker.wait_to_finish();worker=null
func cancel():
	pending={};intent={};rules.cancel()
	if is_instance_valid(confirm):confirm.hide()
	if is_instance_valid(win):win.hide()
func load_source(path:String,extra:String,s:int):
	var q=S.new();q.prepare(path,extra,s);return q
func stale()->bool:
	return rules.source.root!=app.source or rules.source.extra!=app.supplement or rules.source.active!=R.school(app.profile) or rules.source.policy!=R.config() or not rules.source.source_ok
func read_():
	if not alive() or scanning:return
	rules.cancel();intent={};scanning=true;note=""
	var job=load_source.bind(app.source,app.supplement,R.school(app.profile))
	if OS.has_feature("web") and not OS.has_feature("threads"):call_deferred("single",job)
	else:
		worker=Thread.new();if worker.start(job)!=OK:worker=null;call_deferred("single",job)
	refresh()
func single(job:Callable):finish(job.call())
func finish(s):
	scanning=false;rules.set_source(s,journal.story_level_step)
	if is_instance_valid(app) and s.root==app.source and s.extra==app.supplement and s.active==R.school(app.profile) and s.source_ok:app.school_park_source=s
	if not pending.is_empty() and alive():rules.contact(app.profile,world,pending.map,pending.id,Vector2i(pending.cell[0],pending.cell[1]))
	pending={};refresh()
func _put(n:Control,x:int,y:int,w:int,h:int):
	board.add_child(n);n.position=Vector2(x,y);n.size=Vector2(w,h)
func label(t:String,x:int,y:int,w:int,h:int,sz:int)->Label:
	var l=Label.new();l.text=t;l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;l.add_theme_font_size_override("font_size",sz);l.add_theme_color_override("font_color",Color("#512d20"));_put(l,x,y,w,h);return l
func btn(t:String,x:int,y:int,w:int,cb:Callable)->Button:
	var b=Button.new();b.text=t;_put(b,x,y,w,32);b.pressed.connect(cb);return b
func create():
	if is_instance_valid(win):return
	win=Window.new();win.name="NativeSchoolParkWindow";win.title="后山抓宠 · 后山守护使";win.borderless=true;win.transient=true;win.exclusive=true;win.visible=false;win.content_scale_size=Vector2i(650,472);win.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS;win.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP;add_child(win)
	win.close_requested.connect(cancel);win.window_input.connect(func(e):
		if e is InputEventKey and e.keycode==KEY_ESCAPE and e.pressed and not e.echo:cancel())
	board=Control.new();win.add_child(board);board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg=ColorRect.new();bg.color=Color("#dcaf77");bg.mouse_filter=Control.MOUSE_FILTER_IGNORE;_put(bg,0,0,650,472)
	var im=journal.skin.image("missionbg1")
	if im!=null:
		var n=TextureRect.new();n.texture=im;n.mouse_filter=Control.MOUSE_FILTER_IGNORE;n.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;_put(n,0,0,650,418)
	label("本门后山 · 原抓宠域",32,43,240,33,17)
	label("了解本门原生宠\n当面进入后山\n沿原图走路遭遇\n护宠师返回师门\n\n每日一次，10次／真神祝15。",37,91,220,175,16)
	guard_nav=btn("走向守护使／护宠师",35,301,225,go_guard);guard_nav.name="ParkGuardNavigate"
	nav=btn("走向当前原任务NPC",35,340,225,go_task);nav.name="ParkTaskNavigate"
	body=RichTextLabel.new();body.bbcode_enabled=false;body.selection_enabled=true;body.scroll_active=true;body.add_theme_font_size_override("normal_font_size",15);body.add_theme_color_override("default_color",Color("#512d20"));_put(body,276,48,336,271)
	action=btn("当面确认原任务",280,340,153,task_preview);action.name="ParkTaskConfirm"
	visit=btn("进入后山／返回师门",280,380,170,visit_preview);visit.name="ParkVisitConfirm"
	btn("重读",464,380,64,read_);btn("离开对话",536,380,85,cancel)
	hint=label("",13,421,624,49,14)
	confirm=ConfirmationDialog.new();confirm.title="本人实际确认";confirm.ok_button_text="确认";confirm.cancel_button_text="取消";win.add_child(confirm);confirm.confirmed.connect(write_);confirm.canceled.connect(func():intent={})
func open():
	if not alive():return
	for n in [journal.npc_dispatch,journal.multi_hunt,journal.cultivation_story,journal.school_hearts]:
		if is_instance_valid(n):n.cancel()
	journal._track_hunt=false;journal._track_story=false;journal.story_routing=false;journal.page.hide();journal.overview.hide();create()
	var v=get_viewport().get_visible_rect().size;var f=minf(1.,minf((v.x-16.)/650.,(v.y-16.)/472.));var dim=Vector2i(maxi(325,roundi(650*f)),maxi(236,roundi(472*f)))
	win.popup(Rect2i(Vector2i(8,maxi(8,int(v.y)-dim.y-8)),dim))
	if not scanning and stale():read_()
	refresh()
# Map overview can mark only the current proven meaningful encounter
# or active park exit; it does not invent a general anonymous NPC route.
func verified_marker(dom:String,id:String,p:Vector2i)->bool:
	if not alive() or scanning or rules.state(app.profile).is_empty() or not rules.normal(world,dom,false) or not world.is_reachable_cell(p):return false
	for n in K.targets(app.profile):
		if n.map==dom and n.id==id and n.cell==[p.x,p.y]:return rules.source.current(dom)
	return false
func pending_at()->bool:
	if not alive():return false
	var v=world.state()
	for n in K.targets(app.profile):
		if v.get("poi_domain")==n.map and v.get("poi_npc_id")==n.id and v.get("poi_cell")==n.cell:return world.can_talk_source_quest(false)
	return false
func from_here(dom:String,id:String,p:Vector2i)->bool:
	for n in K.targets(app.profile):
		if n.map!=dom or n.id!=id or n.cell!=[p.x,p.y] or not pending_at():continue
		open()
		if scanning:pending=n.duplicate(true)
		elif not rules.contact(app.profile,world,dom,id,p):note="原地表、NPC、实际域或已领回执未核；不远程代办。"
		refresh();return true
	return false
func refresh():
	if not is_instance_valid(win) or not alive():return
	var p=app.profile;var d=State.state(p);var s=R.school(p);var src=rules.source
	var text_="正在核对原始表与全部地表……" if scanning else "后山原始数据尚未核。"
	if not d.is_empty():
		text_="%s · %s\n原独立抓宠域%s / 实体 %s。\n"%( [R.PARK[s][0],R.PARK[s][5],R.PARK[s][1],R.PARK[s][2]])
		var phase=int(d.tutorial.phase)
		if not S.exact_guard(s):text_+="原教诲NPC旗标与任务点冲突，严格不领取该原任务奖励；独立本机后山访问另外核验。\n"
		elif phase>=6:text_+="三项原教诲已按实际回执完成。\n"
		else:text_+="原任务%s · "%State.Q[s][int(phase/2)]+["导师领后山抓宠","守护使复命","领幻兽捕手（新捕最低1）","实际捕捉后向守护使复命","领幻化之道【壹】","实际前往仙隐1000李乙"][phase]+"\n"
		if State.active(p):
			var v=d.visit;var t=R.Rest.now();text_+="本机日票有效状态：第%d战 · 已见原生%d · 成功%d / 尝试%d。\n冻结口径：%s；每6战至少出现1只，实际真祝福另增至15。\n"%[v.battles,v.seen,v.successes,v.attempts,"只计捕获成功" if v.policy.quota_mode=="success" else "每次实际尝试"]
			if State.day(t)!=int(d.day):text_+="已跨日：请实际返回师门，不能累积次数。\n"
		else:text_+="本机一次入园明确补路，不是已证明的原服传送。\n"
	if not scanning and src.source_ok:
		if not src.media.get("ready",false):text_+="\n原生宠模型/动作：未齐或未通过；锁进入与捕捉。"
		for domain in src.gaps:
			if domain in ["source","media"] or domain.begins_with("tutorial"):continue
			text_+="\n"+domain+"："+str(src.gaps[domain])
		if src.media.get("ready",false):text_+="\n原生宠实际多部件／动作核验通过。"
	elif src.gaps.has("source"):text_+="\n"+str(src.gaps.source)
	text_+="\n原红/蓝/蛋概率、原敌群和伤害曲线未证；仅本机普通形态、参数化对战，不发普通胜场、银两或掉落。"
	body.text=text_
	var enabled=not scanning and src.source_ok and not d.is_empty()
	nav.disabled=not enabled or rules.tutorial_goal(p).is_empty()
	guard_nav.disabled=not enabled
	overview_route_button=guard_nav if State.active(p) or rules.tutorial_goal(p).is_empty() else nav
	action.disabled=not enabled or rules.witness.is_empty() or rules.witness.get("n")!=rules.tutorial_goal(p)
	visit.disabled=not enabled or rules.witness.is_empty() or rules.witness.get("n")!=S.point(s,"exit" if State.active(p) else "guardian")
	visit.text="返回师门" if State.active(p) else "我要进入后山"
	hint.text=note if note!="" else "当前实际NPC站定后按F；可选明确单机路线，源不齐不传、不扣、不赠。"
func overview_walk():
	# Shared overview waits for source readiness and same profile/slot.
	# A recorded active ticket must guide toward its exit, not next quest.
	if State.active(app.profile) or rules.tutorial_goal(app.profile).is_empty():go_guard()
	else:go_task()
func go_task():
	if rules.route(app.profile,world,rules.tutorial_goal(app.profile)):cancel();app.tell("沿实际原图走至当前任务NPC，站定按F。")
	else:note="当前实际原NPC或站点未核；先进入正确实体和逻辑域。";refresh()
func go_guard():
	if rules.route(app.profile,world,S.point(R.school(app.profile),"exit" if State.active(app.profile) else "guardian")):cancel();app.tell("沿真实原地表到当前守护／护宠师，站定后F。")
	else:note="当前原图域或原NPC可达性未核；不传送。";refresh()
func task_preview():
	if not alive() or scanning:return
	var q=rules.tutorial_quote(app.profile,world)
	if not q.ok:note=q.message;refresh();return
	intent={"kind":"quest","q":q}
	# The real onsite F plus explicit quest button suffices for free
	# acceptance/settlement. This merely removes duplicate UI consent.
	var review=Interaction.review("none",0,["claim"])
	if review.confirm:confirm.dialog_text=q.message+" "+review.reason;confirm.popup_centered(Vector2i(480,170))
	else:write_()
func visit_preview():
	if not alive() or scanning:return
	var q=rules.cross_quote(app.profile,world,not State.active(app.profile),R.Rest.now())
	if not q.ok:note=q.message;refresh();return
	intent={"kind":"visit","q":q};confirm.dialog_text=q.message;confirm.popup_centered(Vector2i(500,184))
func landing_writer(candidate:Dictionary,destination:Dictionary,w,p:Dictionary,root_:String,key:String,validator:Callable)->Dictionary:
	if not alive() or not app.has_method("_persist_validated_quest_landing"):return R.no("共享真实地图事务桥未就绪；不传、不发票。")
	return app._persist_validated_quest_landing(candidate,destination,w,p,root_,app.SLOT,key,validator)
func write_():
	if not alive() or scanning or intent.is_empty():return
	var q=intent;intent={}
	var r=rules.tutorial_confirm(app.profile,world,q.q,R.Rest.now(),journal.depot_writer) if q.kind=="quest" else rules.cross(app.profile,world,q.q,R.Rest.now(),landing_writer)
	note=r.message;app.tell(note)
	if r.ok and q.kind=="visit":cancel()
	else:refresh()
func overview_row(o)->Dictionary:
	var d=State.state(app.profile);var s=R.school(app.profile);var phase=int(d.get("tutorial",{}).get("phase",0))
	var cat="done" if phase==6 else ("active" if phase>0 or State.active(app.profile) else "check")
	return o._r("school_park","后山抓宠 · 本门原生宠",cat,"六门原任务／明确单机入园","真实本门后山、原生物种及新捕获回执；先核源。","原"+(State.Q[s][mini(2,int(phase/2))] if State.Q.has(s) else "30～70级")+" · 后山守护使；原教诲依序。","原教诲3600/3600/1500经验、末3000金币，本机明确折算；入园每日一次，无普通战奖。","","核对并走向当前守护／护宠师" if State.active(app.profile) else "核对并走向当前原任务NPC","原图/多部件身体缺失严格锁；原蓬莱/修罗任务旗标冲突。")
func _walk(cell:Vector2i):
	if not alive() or scanning or not queued.is_empty() or not State.allowed_world(app.profile,str(world.state().get("known_travel_domain","")),str(world.state().get("map",""))) or (is_instance_valid(win) and win.visible):return
	if stale():read_();return
	var d=rules.state(app.profile);if d.is_empty() or not rules.normal(world,d.visit.domain,false) or cell==last_cell:return
	var t=R.Rest.now();var q=State.plan(app.profile,t,rules.source.policy)
	if not q.ok:return
	if not Compare.same_data(q,expected):expected=q;walked=0
	last_cell=cell;walked+=1
	if walked<int(q.steps):return
	# This is emitted only after a genuine manually walked cell arrival. Stop
	# the remaining manual route at that exact real cell, before next step.
	world._route.clear();world._route_manual=false
	queued={"plan":q,"cell":[cell.x,cell.y]};launch.call_deferred()
func launch():
	if not alive() or queued.is_empty():queued={};return
	var q=queued.duplicate(true)
	if world.state().get("cell")!=q.cell or not app.has_method("_start_school_park"):queued={};return
	var ok=app._start_school_park(self,q)
	queued={}
	if ok:walked=0;expected={}
	else:walked=0 # another full manual threshold, no fresh RNG plan or day ticket
func _process(_dt:float):
	if worker!=null and not worker.is_alive():var z=worker.wait_to_finish();worker=null;finish(z)
