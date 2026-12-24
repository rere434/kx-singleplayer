extends Node
## Reviewed original NPC handoffs, mounted in the existing historical paper journal.
## Checking a record does not accept it, create a token, set a server flag or pay.
const Interaction=preload("res://app/interaction_policy.gd")
const H=preload("res://quests/handoff/contract.gd")
const Link=preload("res://quests/local_routes/desert_story_link.gd")
const City=preload("res://quests/local_routes/city_story_link.gd")
const Maps=preload("res://world/map_labels.gd")
const Robber=preload("res://quests/dialogue/robber.gd")
const CFG="res://rules/local_npc_dispatch.json"
const LOCAL="user://local_npc_dispatch.local.json"
var journal
var app
var world
var plans=[]
var win:Window
var board:Control
var listing:ItemList
var body:RichTextLabel
var terms:RichTextLabel
var bag:Label
var hint:Label
var nav:Button
var act:Button
var selector:ConfirmationDialog
var selected=""
var routing=""
var contact_phase=-1
var message=""
var transition={}
var checked={}
var links={}
var prior_dialogue
var worker:Thread
var reading=""
var requested=""
var clock=0.0
func setup(j,a)->void:
	name="ReviewedNpcDispatch";journal=j;app=a;world=j.world
	var cfg=JSON.parse_string(FileAccess.get_file_as_string(CFG))
	if cfg is Dictionary and cfg.get("plans") is Array:plans=cfg.plans
func alive()->bool:
	return is_instance_valid(app) and is_instance_valid(world) and app.screen=="world" and app.world_view==world and not app.training and not app.block_save and not world.state().get("tour",true) and world.state().get("external",false)
func cancel()->void:
	routing="";contact_phase=-1;transition.clear()
	if is_instance_valid(selector):selector.hide()
	if is_instance_valid(win):win.hide()
func _exit_tree()->void:
	if worker!=null:worker.wait_to_finish();worker=null
func _plan(id:String)->Dictionary:
	for row in plans:
		if row.get("id")==id:return row
	return {}
func _loaded():
	return checked.get(selected)
func _previous(id:String)->bool:
	if not alive():return false
	if id=="3603":
		return prior_dialogue!=null and prior_dialogue.status(app.profile).get("done",false)
	var old=checked.get(id)
	return old!=null and old.readiness().ok and int(old._phase(app.profile).get("phase",-1))==old.finished_phase() and old._phase(app.profile).get("bag",{})=={} and old._phase(app.profile).get("stamp","")==old._receipt_stamp
func _pre_fresh(c)->bool:
	if c.plan.previous=="0" or (c.policy.entry_policy=="local_entry" and c.plan.get("local_entry_predecessor",false)):return true
	if not _previous(c.plan.previous):return false
	if c.plan.previous=="3603":return prior_dialogue.current()
	return checked[c.plan.previous].fresh()
func _read(id:String,source:String,extra:String,allowed:Array,step:int,prior_ids:Array)->Dictionary:
	# Only scan actual local sources and explicitly selected row, plus earned
	# immediate predecessor. No eager loading of all maps or thousands of tasks.
	var atlas=Maps.new();atlas.scan(source)
	var admitted={}
	for dom in atlas.maps:
		if atlas.maps[dom] in allowed:admitted[dom]=atlas.maps[dom]
	# Keep every original alias of each admitted physical map. A shared file
	# is not evidence of choosing its logical domain on an ordinary map jump.
	var items={};var q=H.new();q.runtime_mounted=true
	q.load_local(source,extra,id,admitted,step,CFG,LOCAL);items[id]=q
	var link=null
	if q.readiness().ok and id in Link.IDS:
		var goals={Link.C:[],Link.D:[]}
		for k in ["start","end","waypoint"]:
			var n=q.facts.get(k,{}).get("npc",{})
			if goals.has(n.get("map")):
				var pt=Vector2i(n.cell[0],n.cell[1])
				if pt not in goals[n.map]:goals[n.map].append(pt)
		link=Link.new();link.prepare(source,extra,admitted,goals,q.checks)
	elif q.readiness().ok and id in City.IDS:
		link=City.new();link.prepare(source,extra,admitted,q.checks)
	var prev=str(q.plan.get("previous",""))
	var robber=null
	if prev=="3603" and prev in prior_ids:
		robber=Robber.new();robber.load_local(source,step)
	elif prev in prior_ids and not _plan(prev).is_empty():
		var p=H.new();p.runtime_mounted=true;p.load_local(source,extra,prev,admitted,step,CFG,LOCAL);items[prev]=p
	return {"rows":items,"prior_dialogue":robber,"link":link,"id":id}
func _begin_read()->void:
	if not alive() or worker!=null or reading!="" or requested=="" or _plan(requested).is_empty():return
	reading=requested;requested="";contact_phase=-1;routing="";transition.clear()
	var available=[]
	for id in world._available:
		if app.journey.can_enter(id):available.append(id)
	var receipt_ids=[]
	var a=app.profile.get(H.KEY,{})
	if a is Dictionary:receipt_ids=a.keys()
	if app.profile.has(Robber.KEY):receipt_ids.append("3603")
	var job=_read.bind(reading,app.source,app.supplement,available,journal.story_level_step,receipt_ids)
	if OS.has_feature("web") and not OS.has_feature("threads"):
		# Single-thread Web builds defer paint first; native Windows worker
		# handles decoding independently while the user reads the panel.
		call_deferred("_single",job);return
	worker=Thread.new()
	if worker.start(job)!=OK:worker=null;call_deferred("_single",job)
func _single(job:Callable)->void:_finish_read(job.call())
func _finish_read(out:Dictionary)->void:
	for k in out.rows:checked[k]=out.rows[k]
	if out.get("link")!=null:links[out.id]=out.link
	else:links.erase(out.id)
	if out.get("prior_dialogue")!=null:prior_dialogue=out.prior_dialogue
	reading="";message=""
	if requested!="":_begin_read()
	refresh()
func request(id:String)->void:
	if not alive() or _plan(id).is_empty():return
	selected=id;requested=id;routing="";contact_phase=-1;transition.clear();message=""
	_begin_read();refresh()
func _put(n:Control,x:int,y:int,w:int,h:int)->void:
	board.add_child(n);n.position=Vector2(x,y);n.size=Vector2(w,h)
func _label(t:String,x:int,y:int,w:int,h:int,fs:int)->Label:
	var n=Label.new();n.text=t;n.add_theme_font_size_override("font_size",fs);n.add_theme_color_override("font_color",Color("#462a20"))
	n.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;_put(n,x,y,w,h);return n
func _text(x:int,y:int,w:int,h:int)->RichTextLabel:
	var n=RichTextLabel.new();n.bbcode_enabled=false;n.selection_enabled=true;n.scroll_active=true
	n.add_theme_color_override("default_color",Color("#492b21"));n.add_theme_font_size_override("normal_font_size",15);_put(n,x,y,w,h);return n
func _btn(t:String,x:int,y:int,w:int,fn:Callable)->Button:
	var b=Button.new();b.text=t;b.add_theme_font_size_override("font_size",14);_put(b,x,y,w,33);b.pressed.connect(fn);return b
func create()->void:
	if is_instance_valid(win):return
	win=Window.new();win.name="OriginalNpcDispatchWindow";win.title="原任务委托 · 传话／交物／使用";win.borderless=true;win.transient=true;win.exclusive=true;win.visible=false;win.content_scale_size=Vector2i(670,490);win.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS;win.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP;add_child(win)
	win.close_requested.connect(cancel)
	win.window_input.connect(func(e):if e is InputEventKey and e.keycode==KEY_ESCAPE and e.pressed and not e.echo:cancel())
	board=Control.new();win.add_child(board);board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg=ColorRect.new();bg.color=Color("#dcaf77");bg.mouse_filter=Control.MOUSE_FILTER_IGNORE;_put(bg,0,0,670,490)
	var tx=journal.skin.image("missionbg1")
	if tx!=null:
		var im=TextureRect.new();im.texture=tx;im.mouse_filter=Control.MOUSE_FILTER_IGNORE;im.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;_put(im,0,0,670,439)
	_label("原任务委托",41,43,225,26,17)
	listing=ItemList.new();listing.name="NpcDispatchList";listing.add_theme_stylebox_override("panel",StyleBoxEmpty.new());listing.add_theme_font_size_override("font_size",15)
	listing.add_theme_color_override("font_color",Color("#462a20"));var sel=StyleBoxFlat.new();sel.bg_color=Color("#d88393");listing.add_theme_stylebox_override("selected",sel);listing.add_theme_stylebox_override("selected_focus",sel)
	_put(listing,40,79,225,191)
	for r in plans:listing.add_item(str(r.id)+" "+str(r.title))
	listing.item_selected.connect(func(i):if i>=0 and i<plans.size():request(str(plans[i].id)))
	_label("随身任务袋",40,278,210,27,16);bag=_label("空",40,309,222,61,15)
	bag.mouse_filter=Control.MOUSE_FILTER_STOP
	bag.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_RIGHT and e.pressed and _state().get("step_kind","")=="use":commit())
	_label("任务介绍与目标",284,44,337,27,17);body=_text(285,75,345,175)
	_label("原表与本机报酬",284,256,336,24,17);terms=_text(285,284,345,93)
	nav=_btn("走到目标",41,389,125,go);nav.name="NpcDispatchGo"
	_btn("重读",174,389,84,func():request(selected))
	act=_btn("现场确认",283,389,210,commit);act.name="NpcDispatchConfirm"
	_btn("关闭",531,389,97,cancel);hint=_label("",16,441,638,46,14)
	selector=ConfirmationDialog.new();selector.title="本机普通地图行旅";selector.ok_button_text="确认换图";selector.cancel_button_text="取消";win.add_child(selector)
	selector.confirmed.connect(_switch);selector.canceled.connect(func():transition.clear())
func _show()->void:
	var v=get_viewport().get_visible_rect().size;var f=minf(1.,minf((v.x-16.)/670.,(v.y-16.)/490.));var dim=Vector2i(maxi(335,roundi(670*f)),maxi(245,roundi(490*f)))
	win.popup(Rect2i(Vector2i(8,maxi(8,int(v.y)-dim.y-8)),dim))
func open()->void:
	if not alive() or plans.is_empty():return
	journal._track_story=false;journal._track_hunt=false;journal.story_routing=false
	if is_instance_valid(journal.local_routes):journal.local_routes.on_other_tab()
	journal.page.hide();journal.overview.hide()
	create();routing="";contact_phase=-1;transition.clear();message=""
	var c=_plan(selected)
	if c.is_empty():
		selected=str(plans[0].id)
		# Resume a real previously accepted row, not a practice receipt.
		var a=app.profile.get(H.KEY,{})
		if a is Dictionary:
			for r in plans:
				var s=a.get(r.id,{})
				if s is Dictionary and (s.get("phase")==1 or (r.kind=="waypoint_swap" and s.get("phase")==2)):selected=str(r.id);break
	listing.select(plans.find(_plan(selected)))
	var old=_loaded();var link=links.get(selected)
	if old!=null and link!=null and old.fresh() and link.fresh() and _pre_fresh(old) and reading=="" and requested=="":refresh()
	else:request(selected)
	_show()
func _state()->Dictionary:
	var c=_loaded()
	return {} if c==null else c.status(app.profile,_previous)
func needs_bridge(w:Dictionary,target:String)->bool:
	return (selected in Link.IDS and Link.needs(w,target)) or (selected in City.IDS and City.needs(w,target))
func city_ready(fresh:bool=false)->bool:
	if selected not in City.IDS:return true
	var bridge=links.get(selected)
	return bridge!=null and bridge.ready and (not fresh or bridge.fresh())
func refresh()->void:
	if not alive() or not is_instance_valid(win):return
	nav.disabled=true;act.disabled=true;act.text="现场确认";nav.text="走到目标";bag.text="空"
	if reading!="" or requested!="":
		body.text="正在核对原任务行、起终原NPC、实际所需地图原地表及真实前序。";terms.text="尚未写档。";hint.text="只在打开选中记录后解码所需原地图。";return
	var c=_loaded()
	if c==null:body.text="请选择原任务。";terms.text="未领取。";hint.text="";return
	var rd=c.readiness();var s=_state();var f=c.facts
	if not f.is_empty():
		var q=f.row;body.text=str(q.content).replace("\\n","\n")+"\n目标："+journal.model.clean_goal(str(q.intentiondesp))+"\n原起点 "+f.start.npc.name+"／域 "+f.start.npc.map+"；原交付 "+f.end.npc.name+"／域 "+f.end.npc.map
		terms.text="原人物 %d、元婴 %d；本机只给人物 +%d。\n原等级 %s～%s，前置 %s。"%( [f.original_hero,f.original_yuan,f.award,q.lv_min,q.lv_max,f.previous] )
	else:body.text="尚未取得适用的原任务记录。";terms.text="没有可核对的原奖励。"
	if not rd.ok:
		hint.text=message if message!="" else "；".join(rd.gaps)
		body.text+="\n"+ "；".join(rd.gaps)+"\n原资料不足：不提前领物或奖励。";return
	if not s.get("ok",false):hint.text=str(s.get("message","无法核对存档。"));return
	if not s.bag.is_empty():
		bag.text=(c.plan.result_name if c.plan.kind=="waypoint_swap" and s.phase==2 else c.plan.item_name)+" ×1（独立任务袋）"
		if s.step_kind=="use":bag.text+="\n右键此任务物品"
	if s.done:
		act.text="已结算";terms.text+="\n已入账人物经验 "+str(c._phase(app.profile).xp)+"。";hint.text="此任务不重复发放。";return
	var n=s.target.npc;var w=world.state()
	body.text+="\n下一站："+str(n.name)+"（%d,%d）／域%s。"%[n.cell[0],n.cell[1],n.map]
	if s.phase==0 and c.plan.kind in ["transfer","waypoint_swap"]:body.text+="\n本人受领后取得原指定任务物品，交付时只扣独立任务袋。"
	if c.plan.kind=="waypoint_swap":
		body.text+="\n原目标格：%s(%d,%d)。空物件→满物件；不会调用原服动作脚本。"%[f.waypoint.npc.name,f.waypoint.npc.cell[0],f.waypoint.npc.cell[1]]
	if s.phase==0 and c.plan.get("local_entry_predecessor",false) and c.policy.entry_policy=="local_entry":terms.text+="\n本机独立开章，不写原前置3546或4979旗标。"
	var blocked=str(s.get("blocked",""))
	if blocked!="":hint.text=blocked;return
	var bridge=links.get(selected);var local_link=needs_bridge(w,n.map);var route_hint=""
	if not city_ready():
		var reason=bridge.why if bridge!=null else "三图本机城区行旅尚未验证。"
		body.text+="\n城区路线尚不齐："+reason+"\n不新受领，已有任务袋保持原样。"
		hint.text=message if message!="" else reason
		return
	if local_link:
		var choice=bridge.decision(world,n.map) if bridge!=null else {"mode":"blocked","ok":false,"reason":"本机剧情行旅未通过。"}
		nav.text={"walk":"走到本机剧情行旅站","cross":"确认本机剧情行旅","via_cave":"先到古洞正常入口"}.get(choice.mode,"原域路线未核")
		nav.disabled=not choice.ok
		body.text+=("\n古洞10089 ↔ 西栖潭2080 ↔ 仙隐城1000：双段本机城区行旅，非原服R门，城市9000不替代1000。" if selected in City.IDS else "\n古洞10089 ↔ 西栖潭2080：原域锚点编号不互指；本机行旅不假称原服R门。")
		if choice.ok:
			route_hint="先在真实地面走到确认站，再重新打开此任务。" if choice.mode=="walk" else ("当前原域不明，需先回唯一古洞正常入图。" if choice.mode=="via_cave" else "已到站，确认这一段本机行旅；到达后仍须现场NPC。")
			if choice.has("target"):body.text+="\n下一程原域 "+str(choice.target)+" / "+str(choice.to)+"。"
		else:route_hint=str(choice.get("reason","目标入口不允许。"));body.text+="\n"+route_hint
	elif w.map!=s.target.physical:
		nav.text="前往目标图";nav.disabled=not app.journey.can_enter(s.target.physical) or w.steps_left!=0 or w.engaged
	elif c._map_matches(w,s.target):
		nav.disabled=w.steps_left!=0 or w.engaged or not world.is_reachable_cell(Vector2i(n.cell[0],n.cell[1]))
	else:body.text+="\n此地形被不同原逻辑域共用。当前进图域未核；须经可证原转场进入指定域，不能按相同地景猜。"
	act.text="使用任务物品" if s.step_kind=="use" else ("当面受领" if s.phase==0 else "交付并结算")
	act.disabled=(s.step_kind!="use" and contact_phase!=s.phase) or not c._here(world,s.target)
	hint.text=message if message!="" else (route_hint if route_hint!="" else ("走到原目标格停下，再打开本页右键空物件或按使用；原目标不是NPC。" if s.step_kind=="use" else "先走到当前原NPC并按F；原任务旗标不执行，仅本机确认与收据。"))
func go()->void:
	if not alive() or not is_instance_valid(win) or not win.visible or nav.disabled:return
	var c=_loaded();var s=_state()
	if not s.get("ok",false) or s.get("done",true) or s.has("blocked") or not c.fresh() or not _pre_fresh(c):message="原资料、规则或前序已经变化，未移动。";refresh();return
	if not city_ready(true):message="三图本机城区来源或规则已变化，未移动/受领；请重开任务核验。";refresh();return
	var w=world.state();var dest=s.target.physical
	contact_phase=-1;routing=""
	if needs_bridge(w,s.target.npc.map):
		var bridge=links.get(selected)
		if bridge==null or not bridge.fresh():message="原本机行旅来源/配置变化，未移动。";refresh();return
		var choice=bridge.decision(world,s.target.npc.map)
		if not choice.ok:message=str(choice.get("reason","本机行旅未核。"));refresh();return
		if choice.mode=="walk":
			if bridge.route(world,s.target.npc.map):
				win.hide();app.tell("正在步行到本机剧情行旅站；到站后重新打开本任务，确认本机跨域行旅。")
			else:message="原站位或步行路线变化，未移动。";refresh()
			return
		if choice.mode in ["cross","via_cave"]:
			transition={"id":selected,"from":w.map,"cell":w.cell.duplicate(),"to":choice.to,"source":app.source,"slot":app.SLOT,"local_link":choice.mode,"domain":s.target.npc.map,"phase":s.phase}
			selector.dialog_text="本机剧情行旅（非原服传送）："+("先选择唯一原古洞，再按任务的本机中转路线继续。" if choice.mode=="via_cave" else "已实际步行到站。确认本段进入原域 "+str(choice.get("target",""))+" / "+str(choice.to)+"；不受领/不交付/不发奖励。")
			selector.popup_centered(Vector2i(480,180));return
		return
	if w.map!=dest:
		if not app.journey.can_enter(dest):message="当前单机入口未放行。";refresh();return
		transition={"id":selected,"from":w.map,"cell":w.cell.duplicate(),"to":dest,"source":app.source,"slot":app.SLOT}
		var review=Interaction.review("none",0,["ordinary_transfer"])
		if review.confirm:selector.dialog_text="前往原物理地图 "+dest+"。仅普通本机行旅，不代办任务或证明原逻辑域。 "+review.reason;selector.popup_centered(Vector2i(450,165))
		else:_switch()
		return
	if c.route(app.profile,world,_previous):
		routing=selected if s.step_kind!="use" else "";win.hide()
		if s.step_kind=="use":app.tell("到达原目标格后再打开任务委托，右键任务物品或按使用。")
	else:message="本机原图、路线或现场不可核；未移动。";refresh()
func _switch()->void:
	var t=transition;transition={};var c=_loaded();var s=_state()
	if t.is_empty() or not alive() or not win.visible or t.id!=selected or not s.get("ok",false) or s.get("done",true) or s.has("blocked") or not c.fresh() or not _pre_fresh(c):return
	var w=world.state()
	if w.map!=t.from or w.cell!=t.cell or w.steps_left!=0 or w.engaged or t.source!=app.source or t.slot!=app.SLOT or not app.journey.can_enter(t.to):return
	if t.has("local_link"):
		var bridge=links.get(selected)
		if bridge==null or s.phase!=t.phase or s.target.npc.map!=t.domain or not bridge.fresh():return
		var now=bridge.decision(world,t.domain)
		if not now.ok or now.mode!=t.local_link or now.get("to")!=t.to:return
		var success=app.select_world_map(t.to) if t.local_link=="via_cave" else bridge.transfer(world,t.domain)
		message="已确认本机行旅；继续原任务步行/现场确认。" if success else "原图或本机写档拒绝；留在原地，不变更任务。"
		refresh();return
	if s.target.physical!=t.to:return
	if app.select_world_map(t.to):message="已选原物理图；仍须核对逻辑域并前往原NPC。";refresh()
func pending_at()->bool:
	if not alive() or selected=="" or routing!=selected:return false
	var c=_loaded();var s=_state()
	return c!=null and s.get("ok",false) and not s.done and not s.has("blocked") and c._here(world,s.target)
func from_here(domain:String,npc:String,cell:Vector2i)->bool:
	if not pending_at() or not city_ready(true):return false
	var c=_loaded()
	if not _pre_fresh(c) or not c.contact(app.profile,world,domain,npc,cell,_previous):return false
	contact_phase=int(_state().phase);routing="";message="";refresh();_show();return true
func commit()->void:
	if not alive() or not win.visible or act.disabled:return
	var c=_loaded()
	if not city_ready(true):message="三图城区路线源变化，保持现有任务袋；未受领/交付。";refresh();return
	if not _pre_fresh(c):message="前置原资料变化，收据保留但不推进。";refresh();return
	var r=c.use_at_point(app.profile,world,_previous,journal.depot_writer) if _state().get("step_kind","")=="use" else c.confirm(app.profile,world,contact_phase,_previous,journal.depot_writer)
	if r.ok:
		contact_phase=-1;routing=""
		if c.plan.kind=="waypoint_swap" and r.phase==2:message="已使用并交换为满物件；返回原NPC交付才有经验。"
		elif r.phase==1 and c.plan.kind in ["transfer","waypoint_swap"]:message="已受领；原物品只在任务袋中。"
		elif r.phase==1:message="已受领口信，请到交付人身边再次确认。"
		else:message="本机人物经验 +%d。原元婴未发，不写原服旗标。"%r.xp
	else:message=str(r.message)
	refresh();journal._sync(true)
func overview_row(o)->Dictionary:
	var c=_loaded();var s=_state() if c!=null else {}
	var label="原传话／交物／使用（%d条）"%plans.size()
	var ready=selected!="" and s.get("ok",false) and not s.get("done",false) and not s.has("blocked")
	var target="所选 #"+selected+" → "+str(s.target.npc.name)+" "+str(s.target.npc.cell) if ready else (("所选 "+selected+" 已结算。") if s.get("done",false) else "打开专页选任务；缺原地图或前置时不领取。")
	return o._r("npc_dispatch",label,"guide","原任务 · 本机有奖","原NPC现场受领、传话、交付或在准确原格使用唯一任务物品。逐条核原表、逻辑域、地形和前序。",target,"人物经验由原表按本机规则换算。元婴、未知奖励不发。","","走向所选原任务" if ready else "")
func _process(dt:float)->void:
	if worker!=null and not worker.is_alive():
		var result=worker.wait_to_finish();worker=null;_finish_read(result)
	clock+=dt
	if clock>.3:
		clock=0.
		if is_instance_valid(win) and win.visible:refresh()
