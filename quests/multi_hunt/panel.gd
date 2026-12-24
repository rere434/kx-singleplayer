extends Node
const Interaction=preload("res://app/interaction_policy.gd")
const Q=preload("res://quests/multi_hunt/quest.gd")
const S=preload("res://quests/multi_hunt/source.gd")
const Link=preload("res://quests/local_routes/desert_story_link.gd")
const Maps=preload("res://world/map_labels.gd")
var journal
var app
var world
var q
var link
var ids=["3558","3559"]
var selected="3558"
var reading=""
var requested=""
var routing=""
var contacted=false
var worker:Thread
var win:Window
var board:Control
var list:ItemList
var info:RichTextLabel
var counts:Label
var terms:RichTextLabel
var hint:Label
var go:Button
var act:Button
var confirm:ConfirmationDialog
var pending={}
var message=""
var clock=0.
func setup(j,a)->void:
	name="OriginalMultiHunt";journal=j;app=a;world=j.world
func alive()->bool:
	return is_instance_valid(app) and is_instance_valid(world) and app.world_view==world and app.screen=="world" and not app.training and not app.block_save and world.state().get("external",false) and not world.state().get("tour",true)
func _exit_tree()->void:
	if worker!=null:worker.wait_to_finish();worker=null
func cancel()->void:
	routing="";contacted=false;pending.clear()
	if q!=null:q._contact.clear()
	if is_instance_valid(confirm):confirm.hide()
	if is_instance_valid(win):win.hide()
func read(id:String)->void:
	if not alive() or id not in ids:return
	selected=id;requested=id;routing="";contacted=false;pending.clear();message=""
	if reading=="" and worker==null:_begin()
	refresh()
func _begin()->void:
	if not alive() or requested=="" or reading!="":return
	reading=requested;requested="";var allowed=[]
	for id in world._available:
		if app.journey.can_enter(id):allowed.append(id)
	var job=_read.bind(reading,app.source,app.supplement,allowed,journal.story_level_step)
	if OS.has_feature("web") and not OS.has_feature("threads"):call_deferred("_single",job);return
	worker=Thread.new()
	if worker.start(job)!=OK:worker=null;call_deferred("_single",job)
func _read(id:String,root:String,extra:String,allowed:Array,step:int):
	var m=Maps.new();m.scan(root);var admitted={}
	for dom in m.maps:
		if m.maps[dom] in allowed:admitted[dom]=m.maps[dom]
	var next=Q.new();next.load_local(root,extra,id,admitted,step)
	var bridge=null
	var evidence=next.src.readiness()
	if evidence.targets_ready and evidence.entry_ready:
		bridge=Link.new();bridge.prepare(root,extra,admitted,{Link.C:[S.POINT],Link.D:[Vector2i(103,166)]},next.src.terrains)
	return {"quest":next,"link":bridge}
func _single(job:Callable)->void:_ready_read(job.call())
func _ready_read(next)->void:
	q=next.quest;link=next.link;reading=""
	if requested!="":_begin()
	refresh()
func _put(n:Control,x:int,y:int,w:int,h:int)->void:board.add_child(n);n.position=Vector2(x,y);n.size=Vector2(w,h)
func _label(t:String,x:int,y:int,w:int,h:int,fs:int)->Label:
	var n=Label.new();n.text=t;n.add_theme_font_size_override("font_size",fs);n.add_theme_color_override("font_color",Color("#46291d"));n.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;_put(n,x,y,w,h);return n
func _text(x:int,y:int,w:int,h:int)->RichTextLabel:
	var n=RichTextLabel.new();n.bbcode_enabled=false;n.selection_enabled=true;n.add_theme_color_override("default_color",Color("#492b21"));n.add_theme_font_size_override("normal_font_size",15);_put(n,x,y,w,h);return n
func _btn(t:String,x:int,y:int,w:int,f:Callable)->Button:
	var n=Button.new();n.text=t;_put(n,x,y,w,33);n.pressed.connect(f);return n
func create()->void:
	if is_instance_valid(win):return
	win=Window.new();win.name="OriginalMultiHuntWindow";win.title="洞外仙原循环委托";win.visible=false;win.borderless=true;win.transient=true;win.exclusive=true;win.content_scale_size=Vector2i(670,490);win.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS;win.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP;add_child(win)
	win.close_requested.connect(cancel);win.window_input.connect(func(e):if e is InputEventKey and e.keycode==KEY_ESCAPE and e.pressed and not e.echo:cancel())
	board=Control.new();win.add_child(board);board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg=ColorRect.new();bg.color=Color("#dcaf77");bg.mouse_filter=Control.MOUSE_FILTER_IGNORE;_put(bg,0,0,670,490)
	var tx=journal.skin.image("missionbg1")
	if tx!=null:
		var im=TextureRect.new();im.texture=tx;im.mouse_filter=Control.MOUSE_FILTER_IGNORE;im.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;_put(im,0,0,670,439)
	_label("洞外仙原循环委托",42,44,228,28,17);list=ItemList.new();list.name="MultiHuntList";list.add_theme_stylebox_override("panel",StyleBoxEmpty.new());list.add_theme_font_size_override("font_size",15);list.add_theme_color_override("font_color",Color("#45291c"))
	var sel=StyleBoxFlat.new();sel.bg_color=Color("#d88393");list.add_theme_stylebox_override("selected",sel);list.add_theme_stylebox_override("selected_focus",sel);_put(list,41,82,225,137)
	list.add_item("3558 荧光猫＋保镖鸡");list.add_item("3559 鲶鱼精");list.item_selected.connect(func(i):if i in [0,1]:read(ids[i]))
	_label("实际原目标计数",42,235,224,25,16);counts=_label("",42,270,220,100,16)
	_label("原任务目标、受领与地图",285,43,345,26,17);info=_text(285,74,344,196)
	_label("人物经验／本机规则",285,274,345,25,17);terms=_text(285,302,344,73)
	go=_btn("走到目标",42,389,125,navigate);go.name="MultiHuntNavigate"
	_btn("重读",176,389,84,func():read(selected))
	act=_btn("确认",285,389,211,action);act.name="MultiHuntAction"
	_btn("关闭",533,389,95,cancel);hint=_label("",16,440,638,48,14)
	confirm=ConfirmationDialog.new();confirm.title="本机普通行旅";confirm.ok_button_text="确认换图";confirm.cancel_button_text="取消";win.add_child(confirm);confirm.confirmed.connect(_transfer);confirm.canceled.connect(func():pending.clear())
func show_window():
	var v=get_viewport().get_visible_rect().size;var k=minf(1.,minf((v.x-16.)/670.,(v.y-16.)/490.));var dim=Vector2i(maxi(335,roundi(670*k)),maxi(245,roundi(490*k)))
	win.popup(Rect2i(Vector2i(8,maxi(8,int(v.y)-dim.y-8)),dim))
func open()->void:
	if not alive():return
	journal._track_hunt=false;journal._track_story=false;journal.story_routing=false;journal.npc_dispatch.cancel();journal.local_routes.on_other_tab();journal.page.hide();journal.overview.hide()
	create();routing="";contacted=false;pending.clear();message=""
	var a=app.profile.get(Q.KEY,{})
	if a is Dictionary:
		for id in ids:
			if a.get(id,{}) is Dictionary and a.get(id,{}).get("accepted",false):selected=id;break
	list.select(ids.find(selected))
	if q!=null and q.id==selected and link!=null and q.current() and link.fresh() and reading=="" and requested=="":refresh()
	else:read(selected)
	show_window()
func _state()->Dictionary:return q.status(app.profile) if q!=null and q.id==selected else {}
func refresh()->void:
	if not alive() or not is_instance_valid(win):return
	act.disabled=true;go.disabled=true;go.text="走到目标";act.text="确认";counts.text=""
	if reading!="" or requested!="":info.text="核对原任务、两个原地图、原怪物模板及外观。";terms.text="没有受领或支付。";hint.text="只检查选中原任务。";return
	var s=_state()
	if s.is_empty() or not s.get("ok",false):info.text=str(s.get("message","尚未核验。"));terms.text="不发原未证奖励。";hint.text=message;return
	info.text=str(q.src.data.row.intentiondesp)+"\n原猎场10089（51,61）。原洞外仙2080（103,166）受领并交付。"
	for d in q.src.targets:
		counts.text+=str(d.enemy)+"  %d/20\n"%int(s.counts.get(d.template,0))
	info.text+="\n"+("已核敌人本体及实际古洞地表。" if s.targets_ready else "原目标未完全核对。")+("\n原交付端已核实际图。" if s.entry_ready else "\n原受领/交付端或正常本机入口缺证。")
	terms.text="原人物 %d、元婴 %d；本机人物 +%d；元婴不发。" %[q.src.data.hero_xp,q.src.data.yuan_xp,s.award]
	if s.blocked!="":info.text+="\n"+s.blocked;hint.text=s.blocked;return
	var w=world.state();var field=s.mode=="hunt";var dest=S.FIELD if field else S.DESERT;var domain=S.CAVE if field else S.NPC.map
	if Link.needs(w,domain):
		var choice=link.decision(world,domain) if link!=null else {"mode":"blocked","ok":false,"reason":"本机剧情行旅未通过。"}
		go.text={"walk":"走到本机剧情行旅站","cross":"确认本机剧情行旅","via_cave":"先到古洞正常入口"}.get(choice.mode,"原域路线未核")
		go.disabled=not choice.ok
		info.text+="\n原跨域锚点编号不互指；本机确认行旅，不假称原服R门。"
		if not choice.ok:info.text+="\n"+choice.get("reason","当前行旅入口未允许。")
	elif w.map!=dest:
		go.text="前往目标图";go.disabled=not app.journey.can_enter(dest) or w.engaged or w.steps_left!=0
	elif q.src.match_domain(w,domain,dest):
		go.disabled=not world.is_reachable_cell(S.POINT if field else Vector2i(103,166))
	else:info.text+="\n同实体地形多个原域，须从可验证路径明确进入目标域；不能按地景猜。"
	act.text=("挑战原"+str(s.next.enemy)) if field else ("当面受领" if s.mode=="offer" else "当面复命")
	act.disabled=not (q.at_target(w) and world._loaded_dmap==q.src.source.fingerprints.get("map/map/"+S.FIELD+".dmap","")) if field else not(contacted and q.at_npc(w) and world.can_talk_source_quest(false))
	hint.text=message if message!="" else "真实击败两种目标分别登记数量；不把近似物种、召唤物或另一委托胜利计入。"
func navigate()->void:
	if not alive() or not win.visible or go.disabled:return
	var s=_state()
	if not s.get("ok",false) or s.blocked!="" or not q.current():message="源件、规则或阶段已变化；请重读。";refresh();return
	var w=world.state();var dest=S.FIELD if s.mode=="hunt" else S.DESERT
	contacted=false;routing=""
	var domain=S.CAVE if s.mode=="hunt" else S.NPC.map
	if Link.needs(w,domain):
		if link==null or not link.fresh():message="原本机行旅来源/配置变化，未移动。";refresh();return
		var choice=link.decision(world,domain)
		if not choice.ok:message=str(choice.get("reason","行旅入口不允许。"));refresh();return
		if choice.mode=="walk":
			if link.route(world,domain):
				win.hide();app.tell("正在步行到本机剧情行旅站；到站后重新打开本任务确认。")
			else:message="原站位或步行路线变化，未移动。";refresh()
			return
		if choice.mode in ["cross","via_cave"]:
			pending={"id":selected,"from":w.map,"to":choice.to,"cell":w.cell.duplicate(),"source":app.source,"slot":app.SLOT,"local_link":choice.mode,"domain":domain,"phase":s.mode}
			confirm.dialog_text="本机剧情行旅（非原服传送）："+("先到原古洞普通入口，再走原锚附近本机站位。" if choice.mode=="via_cave" else "已实际步行到原锚附近站位，明确进入目标逻辑域。不代领、计数或发奖励。")
			confirm.popup_centered(Vector2i(470,175));return
		return
	if w.map!=dest:
		pending={"id":selected,"from":w.map,"to":dest,"cell":w.cell.duplicate(),"source":app.source,"slot":app.SLOT}
		var review=Interaction.review("none",0,["ordinary_transfer"])
		if review.confirm:confirm.dialog_text="前往原物理图 "+dest+"，不代领/不自动计数，也不是原服传送。 "+review.reason;confirm.popup_centered(Vector2i(440,155))
		else:_transfer()
		return
	if q.route(world,app.profile):
		routing=selected if s.mode!="hunt" else "";win.hide()
		if s.mode=="hunt":app.tell("到原目标格后再打开此页，确认实际挑战。")
	else:message="原格或原域不可验证；没有移动。";refresh()
func _transfer()->void:
	var t=pending;pending={};var s=_state()
	if t.is_empty() or not alive() or not win.visible or t.id!=selected or not s.get("ok",false) or s.blocked!="" or not q.current():return
	var w=world.state();var dest=S.FIELD if s.mode=="hunt" else S.DESERT
	if w.cell!=t.cell or w.map!=t.from or w.steps_left!=0 or w.engaged or app.source!=t.source or app.SLOT!=t.slot or not app.journey.can_enter(t.to):return
	if t.has("local_link"):
		var domain=S.CAVE if s.mode=="hunt" else S.NPC.map
		if link==null or s.mode!=t.phase or domain!=t.domain or not link.fresh():return
		var now=link.decision(world,domain)
		if not now.ok or now.mode!=t.local_link or now.get("to")!=t.to:return
		var success=app.select_world_map(t.to) if t.local_link=="via_cave" else link.transfer(world,domain)
		message="已确认本机剧情行旅；前往原目标现场，不自动计数。" if success else "原图或本机写档拒绝；原状态保留。"
		refresh();return
	if dest!=t.to:return
	if app.select_world_map(dest):message="已明确换物理图；仍要原域与现场。";refresh()
func from_here(logical:String,npc:String,cell:Vector2i)->bool:
	if not alive() or routing!=selected or q==null or not q.contact(app.profile,world,logical,npc,cell):return false
	routing="";contacted=true;message="";refresh();show_window();return true
func action()->void:
	if not alive() or not win.visible or act.disabled:return
	var s=_state()
	if not s.get("ok",false) or s.blocked!="":return
	if s.mode=="hunt":
		if not q.at_target(world.state()) or not q.current() or world._loaded_dmap!=q.src.source.fingerprints.get("map/map/"+S.FIELD+".dmap",""):return
		win.hide();journal.hunt_start_requested.emit(q);return
	var r=q.confirm(app.profile,world,journal.depot_writer);message=str(r.message)
	if r.ok:contacted=false
	refresh()
func overview_row(o)->Dictionary:
	var s=_state();var ready=selected!="" and s.get("ok",false) and s.get("blocked","")==""
	return o._r("multi_hunt","洞外仙原循环（2条）","guide","原任务 · 条件适配","3558荧光猫和保镖鸡各20；3559鲶鱼精20。分别验证实际原怪及原受领场景。",("当前所选 #"+selected+"，仍需实际原域/到站。") if ready else "缺原图时仅展示源证明，不领取。","按原表单机比例折算人物经验，元婴不发。","","走向所选原任务" if ready else "")
func _process(dt):
	if worker!=null and not worker.is_alive():
		var result=worker.wait_to_finish();worker=null;_ready_read(result)
	clock+=dt
	if clock>.3:
		clock=0.
		if is_instance_valid(win) and win.visible:refresh()
