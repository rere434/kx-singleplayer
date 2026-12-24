extends Window
## One paper task index; existing quest systems retain all gates, routes, writes and rewards.
## Viewing/picking any row is deliberately read-only. No client scripts/online quest flags.
const Story=preload("res://game/story_contract.gd")
const Trial=preload("res://quests/bamboo_trial/trial.gd")
const Survey=preload("res://quests/fieldlog/route.gd")
const Interaction=preload("res://app/interaction_policy.gd")
const Role=preload("res://game/role_creation.gd")
const INK=Color("#43281b")
const RED=Color("#8b351e")
const TITLES={"active":"已接 · 正在办","ready":"可交 · 仍须到场","available":"可接 · 需本人确认","done":"已完成","check":"待核/未开放","guide":"指引与无奖原资料"}
const ORDER=["active","ready","available","done","check","guide"]
var journal
var app
var world
var skin
var board:Control
var tree:Tree
var heading:Label
var info:RichTextLabel
var goal:RichTextLabel
var prize:RichTextLabel
var status:Label
var open_btn:Button
var route_btn:Button
var tabs={}
var filter="all"
var selected=""
var rows=[]
var objects={}
var stamp=""
var loading=false
var clock=0.0
var checking=""
var prepare_ids=[]
var prepare_delay=0.0
var changing=false
var travel_confirm:ConfirmationDialog
var pending_map={}
var route_epoch=0
func _at(n:Control,x:float,y:float,w:float,h:float):
	board.add_child(n);n.position=Vector2(x,y);n.size=Vector2(w,h)
func paper(col:Color,rim:Color)->StyleBoxFlat:
	var s=StyleBoxFlat.new();s.bg_color=col;s.border_color=rim;s.set_border_width_all(1);s.set_corner_radius_all(4);return s
func _label(t:String,x:int,y:int,w:int,h:int,px:int=15)->Label:
	var n=Label.new();n.text=t;n.add_theme_color_override("font_color",INK);n.add_theme_font_size_override("font_size",px);n.mouse_filter=Control.MOUSE_FILTER_IGNORE;n.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS;_at(n,x,y,w,h);return n
func _body(x:int,y:int,w:int,h:int)->RichTextLabel:
	var n=RichTextLabel.new();n.bbcode_enabled=false;n.selection_enabled=true;n.scroll_active=true;n.add_theme_color_override("default_color",INK);n.add_theme_font_size_override("normal_font_size",15);n.add_theme_stylebox_override("normal",StyleBoxEmpty.new());_at(n,x,y,w,h);return n
func _sprite(key:String,x:int,y:int,w:int,h:int)->bool:
	var tx=skin.image(key)
	if tx==null:return false
	var n=TextureRect.new();n.texture=tx;n.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;n.stretch_mode=TextureRect.STRETCH_SCALE;n.mouse_filter=Control.MOUSE_FILTER_IGNORE;_at(n,x,y,w,h);return true
func _button(t:String,x:int,y:int,w:int,h:int,action:Callable,stem:String="")->Button:
	var b=Button.new();b.text=t;b.accessibility_name=t;b.tooltip_text=t;b.add_theme_font_size_override("font_size",14);b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	for state in ["normal","hover","pressed","disabled"]:
		if stem!="" and skin.image(stem)!=null:
			var style=StyleBoxTexture.new();style.texture=skin.image(stem)
			if state=="disabled":style.modulate_color=Color(.72,.72,.72)
			b.add_theme_stylebox_override(state,style);b.text=""
		else:b.add_theme_stylebox_override(state,paper(Color("#f3cb93") if state!="disabled" else Color("#bda689"),Color("#a67045")))
		b.add_theme_color_override("font_color" if state=="normal" else "font_"+state+"_color",INK)
	_at(b,x,y,w,h);b.pressed.connect(action);return b
func setup(h,a):
	name="MainTaskLog";journal=h;app=a;world=h.world;skin=h.skin
	title="任务列表 · 本机总览";visible=false;borderless=true;exclusive=true;transient=true;unresizable=false
	size=Vector2i(676,503);min_size=Vector2i(338,252);content_scale_size=Vector2i(676,503);content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS;content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
	close_requested.connect(hide)
	window_input.connect(func(ev):
		if ev is InputEventKey and ev.pressed and not ev.echo and (ev.keycode==KEY_ESCAPE or (ev.keycode==KEY_Q and ev.alt_pressed)):
			hide();set_input_as_handled())
	board=Control.new();add_child(board);board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg=ColorRect.new();bg.color=Color("#cb965a");bg.mouse_filter=Control.MOUSE_FILTER_IGNORE;_at(bg,0,0,676,503)
	if not _sprite("missionbg1",15,0,647,458):
		_label("任务列表",286,7,230,32,21)
		for rect in [Rect2(42,51,222,351),Rect2(279,51,360,115),Rect2(279,170,360,117),Rect2(279,291,360,112)]:
			var panel=Panel.new();panel.mouse_filter=Control.MOUSE_FILTER_IGNORE;panel.add_theme_stylebox_override("panel",paper(Color("#ddae77"),Color("#b98455")));_at(panel,rect.position.x,rect.position.y,rect.size.x,rect.size.y)
	_sprite("missionbg2",661,0,15,458)
	_label("本机总览",49,36,213,25,15)
	tabs.all=_button("全部",43,8,82,27,set_filter.bind("all"))
	tabs.active=_button("已接",0,58,29,78,set_filter.bind("active"),"currentnormal")
	tabs.available=_button("可接",0,139,29,78,set_filter.bind("available"),"acceptablenormal")
	tabs.done=_button("完成",0,220,29,78,set_filter.bind("done"),"completebtnnormal")
	tabs.guide=_button("指引资料",133,8,112,27,set_filter.bind("guide"))
	_button("原表资料",538,8,97,27,func():_dispatch("archive",false))
	tree=Tree.new();tree.name="TaskTree";tree.hide_root=true;tree.columns=1;tree.select_mode=Tree.SELECT_SINGLE
	tree.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	for key in ["selected","selected_focus","hovered_selected","hovered_selected_focus"]:
		tree.add_theme_stylebox_override(key,paper(Color("#d88393"),Color("#fff2cc")))
	tree.add_theme_stylebox_override("hovered",paper(Color("#edbc8e"),Color("#d79e6b")))
	tree.add_theme_color_override("font_color",INK);tree.add_theme_color_override("font_selected_color",INK);tree.add_theme_color_override("font_hovered_selected_color",INK);tree.add_theme_color_override("font_hovered_color",INK);tree.add_theme_font_size_override("font_size",15);tree.add_theme_constant_override("v_separation",4);tree.add_theme_constant_override("item_margin",9)
	_at(tree,49,65,217,331);tree.item_selected.connect(_choose)
	heading=_label("◆  任务介绍",284,50,340,25,17);heading.add_theme_color_override("font_color",RED)
	_label("◆  当前目标",284,169,320,25,17).add_theme_color_override("font_color",RED)
	_label("◆  任务奖励",284,287,320,25,17).add_theme_color_override("font_color",RED)
	info=_body(285,77,339,76);goal=_body(285,196,339,79);prize=_body(285,316,339,74)
	_label("仅按本地真实进度",43,410,219,30,13)
	open_btn=_button("打开办理",281,412,115,32,func():_dispatch(selected,false));open_btn.name="TaskOpen"
	route_btn=_button("前往目标",400,412,151,32,func():_dispatch(selected,true));route_btn.name="TaskRoute"
	_button("关闭",563,413,69,30,hide)
	status=_label("",12,458,650,42,14);status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;status.text_overrun_behavior=TextServer.OVERRUN_NO_TRIMMING
	travel_confirm=ConfirmationDialog.new();travel_confirm.name="TaskMapConfirm";travel_confirm.title="前往任务地图";travel_confirm.ok_button_text="确认前往";travel_confirm.cancel_button_text="留在这里";add_child(travel_confirm)
	travel_confirm.confirmed.connect(_travel);travel_confirm.canceled.connect(func():pending_map={})
	visibility_changed.connect(func():
		if not visible:pending_map={};travel_confirm.hide();prepare_ids.clear();checking="";loading=false)
func _alive()->bool:
	return is_instance_valid(app) and is_instance_valid(world) and app.screen=="world" and app.world_view==world and not app.training and not app.block_save and world.state().external and not world.state().tour and not world.state().engaged
func open():
	route_epoch+=1
	if not _alive():return
	prepare_ids=["story","3603","glowcat"]+journal.hunt_ids()+["survey"];loading=true;checking="";prepare_delay=.08
	refresh(true)
	var v=get_parent().get_viewport().get_visible_rect().size
	var k=minf(1.,minf((v.x-14.)/676.,(v.y-14.)/503.));var target=Vector2i(maxi(338,roundi(676*k)),maxi(252,roundi(503*k)))
	popup(Rect2i(Vector2i(8,maxi(7,int(v.y)-target.y-8)),target))
func _prepare_step():
	# One existing reader per pass, after repainting its status. No suspended coroutine
	# to resume after this world/window has been removed by a battle or map exit.
	if checking!="":
		var id=checking;checking=""
		if id=="story":journal._ensure_story()
		elif id=="3603":journal._ensure_dialogue()
		elif id=="glowcat":
			if is_instance_valid(journal.glowcat) and journal.glowcat.q.predecessor(app.profile):journal.glowcat.read()
		elif id=="survey":
			var survey=world.get_node_or_null("SouthgateSurvey")
			if survey!=null and not survey.loaded and Survey.eligible(app.profile):survey.read()
		else:journal.hunt_for(id)
		refresh(true);prepare_delay=.08;return
	while not prepare_ids.is_empty():
		var id=str(prepare_ids.pop_front())
		if id=="story" and journal.story!=null:continue
		if id in journal._hunts and not journal.is_collection(id):continue
		var survey=world.get_node_or_null("SouthgateSurvey")
		if id=="survey" and (survey==null or survey.loaded or not Survey.eligible(app.profile)):continue
		checking=id;refresh(true);prepare_delay=.08;return
	loading=false;refresh(true)
func _process(dt):
	if not visible:return
	if not _alive():hide();return
	clock+=dt
	if clock>=.3:clock=0.;refresh()
	if loading:
		prepare_delay-=dt
		if prepare_delay<=0.0:_prepare_step()
func set_filter(key:String):
	filter=key;selected="";refresh(true)
func _r(id:String,title_:String,cat:String,origin:String,desc:String,target:String,reward:String,map_:String="",route:String="",note:String="")->Dictionary:
	return {"id":id,"title":title_,"cat":cat,"origin":origin,"info":desc,"goal":target,"prize":reward,"map":map_,"route":route,"note":note}
func _row(source:Array,id:String)->Dictionary:
	for r in source:
		if r.id==id:return r
	return {}
func _map_label(m:String)->String:return str(world.LABELS.get(m,m)).split(" · ")[0]
func _needs_map(r:Dictionary)->Dictionary:
	if r.map!="" and r.cat not in ["done","guide","check"]:
		var e=app.journey.entry_status(r.map)
		if not e.ok:
			if r.cat=="available":r.cat="check"
			r.route="";r.note=str(e.message)
	return r
func _where(map_:String,cell:Array,name_:String)->String:
	return _map_label(map_)+" · "+name_+"（%d,%d）"%[int(cell[0]),int(cell[1])] if cell.size()==2 else _map_label(map_)+" · "+name_
func _journey()->Dictionary:
	var s=app.journey.summary();var cat={"idle":"available","seek":"active","battle":"active","ready":"ready","complete":"done"}.get(s.status,"check")
	var reward=s.reward;var prize="当前站银两 +%d"%int(reward.get("gold",0))
	if reward.get("item_id","")!="":prize+="、"+str(reward.get("item_name","物品"))+" ×"+str(int(reward.get("count",1)))
	if s.status=="complete":prize="四站报酬已登记。"
	var row=_r("journey","四境传笺",cat,"单机原创",str(s.stage_title)+" · "+str(s.story),str(s.message)+("\n"+_where(str(s.current_map),s.target_cell,str(s.stage_title)) if s.target_cell.size()==2 else ""),prize,str(s.current_map),"journey" if s.status in ["seek","battle","ready"] else "", "第%d/%d站；由既有右栏接取、挑战与领赏。"%[mini(int(s.stage_count),int(s.stage_index)+1),int(s.stage_count)])
	if s.missing_map:row.cat="check";row.route=""
	return _needs_map(row)
func _story()->Dictionary:
	var q=journal.story
	if q==null:return _r("story","洞窟耳环剧情链","check","原任务 · 本机有奖","3548 / 3549 / 3550","等待核对三段原表与耳环物品。","本机人物经验；原元婴奖励不发。","5topure05-01")
	var s=q.status(app.profile)
	if not s.ok:return _r("story","洞窟耳环剧情链","check","原任务 · 本机有奖",s.message,"原资料或角色不符；不得替代。","—","5topure05-01")
	if s.done:return _r("story","洞窟耳环剧情链","done","原任务 · 本机有奖","三段原委托已交付。","已经办理三段。","3张本机结算收据，不再发放。","5topure05-01")
	var d=s.destination;var row=s.row
	var cat="check" if str(s.get("blocked",""))!="" else ("available" if s.accept else "ready")
	return _needs_map(_r("story","洞窟耳环剧情链",cat,"原任务 · 本机有奖","第%d/3段 · %s\n%s"%[int(s.stage)/2+1,row.name,journal.model.clean_goal(row.intentiondesp)],("受领：" if s.accept else "交付：")+_where(Story.PHYSICAL,d.cell,d.name),"本段实得：人物经验 +%d\n原表：人物 %d，元婴 %d（本机不发元婴）。"%[int(row.actual_xp),int(row.orig_xp),int(row.orig_yuan)],Story.PHYSICAL,"story" if cat!="check" else "",str(s.get("blocked","前往后须本人按 F；不在总览里领取。"))))
func _dialogue()->Dictionary:
	var q=journal.dialogue
	if q==null:return _r("3603","啰嗦的落难强盗","check","原任务 · 本机有奖","原对话3603","待核原旗标与原对话。","—","5topure05-01")
	var st=q.status(app.profile)
	if not st.ok:return _r("3603","啰嗦的落难强盗","check","原任务 · 本机有奖",st.message,"原材料或收据不符。","—","5topure05-01")
	var r=st.row;var award=int(st.receipts[0].xp) if st.done else int(r.actual_xp)
	var cat="done" if st.done else ("check" if st.has("blocked") else ("available" if st.accept else "ready"))
	var dest="已完结，不重复结算。" if st.done else ("受领：" if st.accept else "再次当面对话：")+_where(q.PHYSICAL,r.start.cell,r.start.name)
	return _needs_map(_r("3603","啰嗦的落难强盗",cat,"原任务 · 本机有奖",r.name+" · 3603\n"+journal.model.clean_goal(r.intentiondesp),dest,"本机人物经验 +%d。\n原表人物 %d／元婴 %d（本机不发元婴）。"%[award,r.orig_xp,r.orig_yuan],q.PHYSICAL,"dialogue" if cat in ["available","ready"] else "",str(st.get("blocked","现场两次F对话；未恢复前置3546/原服务端旗标。"))))
func _hunt(id:String)->Dictionary:
	var title_=journal.hunt_title(id)
	var h=journal._hunts.get(id)
	if h==null:return _r(id,title_,"check","原任务 · 本机有奖","原任务 "+id,"等待核对原物种、目标与报酬。","不预设未核实的奖励。","5topure05-01")
	var s=h.status(app.profile)
	if not s.ok:return _r(id,title_,"check","原任务 · 本机有奖",s.message,"原材料或进度不匹配。","—","5topure05-01")
	var d=h.src.data;var r=d.row
	var cat={"offer":"available","hunt":"active","turnin":"ready","done":"done"}.get(s.mode,"check")
	if str(s.get("blocked",""))!="":cat="check"
	var pt=d.npc.cell if s.mode!="hunt" else [d.target.x,d.target.y]
	var progress="%d/%d"%[int(s.quantity),int(d.needed)]
	var label_="受领："+str(d.npc.name) if s.mode=="offer" else ("交付："+str(d.npc.name) if s.mode=="turnin" else ("目标："+str(d.enemy) if s.mode=="hunt" else "已交付"))
	return _needs_map(_r(id,title_,cat,"原任务 · 本机有奖",str(r.name)+" · "+id+"\n"+journal.model.clean_goal(str(r.intentiondesp)),progress+" · "+_where(str(d.physical),pt,label_),"本机人物经验 +%d；已交付 %d 次。\n原表人物 %d／元婴 %d（本机不发元婴）。"%[int(s.award),int(s.completed),int(d.hero_xp),int(d.yuan_xp)],str(d.physical),"hunt" if cat in ["available","active","ready"] else "",str(s.get("blocked","")) if cat=="check" else "须现场受领、真实战斗、当面交付。"))
func _trial()->Dictionary:
	var n=world.get_node_or_null("BambooTrialJournal")
	if n==null:return _r("trial","竹境试炼","check","单机原创","前阵＋树妖首领。","当前人物不可办理。","—","bamboo")
	var s=n.guide_state()
	if not s.ok:return _r("trial","竹境试炼","check","单机原创",s.message,"无法核对。","—","bamboo")
	var proof=n.plan.status(app.profile) if n.plan!=null else {}
	var source_ready=proof.get("ok",false) and proof.get("ready",false)
	var cat="done" if s.complete else ("check" if not s.eligible or not source_ready else ("active" if int(s.stage)>0 else "available"))
	var dest="两阵已经通关。" if s.complete else _where("bamboo",Trial.PHASES[int(s.stage)].cell,Trial.PHASES[int(s.stage)].title)
	var reward=n.guide_policy.get("values",{}).get("rewards",{})
	return _needs_map(_r("trial","竹境试炼",cat,"单机原创","已经普通胜利%d/%d。前阵后可以整备再挑战首领。"%[int(s.wins),int(s.min_wins)],dest,"首次通关：银两 +%d、人物经验 +%d、天雷护腕×1。"%[int(reward.get("first_silver",0)),int(reward.get("first_xp",0))],"bamboo","trial" if cat in ["active","available"] else "",str(s.message)+(" 已核对本地试炼源件。" if source_ready else " 原战场、原敌人须由试炼页进一步核对。")))
func _survey()->Dictionary:
	var n=world.get_node_or_null("SouthgateSurvey")
	var outcome=Survey.phase(app.profile)
	if n==null or not Survey.eligible(app.profile):
		return _r("survey","南门兽踪簿","check","单机原创","真实两处普通遭遇、两位原旗标守将。","先完成四境第一站竹简。","交簿时人物经验；不计作原服奖励。")
	var cat={0:"available",1:"active",2:"active",3:"active",4:"ready",5:"done"}.get(outcome,"check")
	if not n.loaded or n.logic.facts.is_empty() or not n.logic.same_route(app.profile):cat="check"
	var dest=["接下手记，在竹林辨踪","竹林两种敌人普通胜利","到南门第一位守门天将核签","南门两种敌人普通胜利","到第二位守门天将交回","已经归档"][clampi(outcome,0,5)]
	var map_="bamboo" if outcome<2 else "southgate"
	var saved=app.profile.get(Survey.KEY,{})
	var award=int(saved.get("xp",n.logic.xp))
	if outcome in [2,4] and n.loaded and not n.logic.facts.is_empty():
		var gi=0 if outcome==2 else 1
		dest=_where("southgate",n.logic.facts.guards[gi],dest)
	return _needs_map(_r("survey","南门兽踪簿",cat,"单机原创","四境第一站后开放；不以自编、委托或撤退代替普通胜。",dest,"单机人物经验 +%d；完成后不再发。"%award,map_,"survey" if cat in ["active","ready"] else "",n.logic.issue if n.loaded and n.logic.issue!="" else "按既有兽踪簿打开现场办理。"))
func _guide()->Array:
	var formal=not Role.get_role(app.profile).is_empty()
	var out=[_r("first","本机首程","guide","单机指引","本人冒险开局，指向首胜、实际获取幻兽、出征和试炼。","现有普通胜场：%d。打开首程查看自己的下一步。"%int(app.profile.get("wins",0)),"指引本身不发原奖，不自动建档。","","","仅本人正式角色可打开。" if not formal else "按已取得个体及本机资源指引。"),
		_r("clues","耳环线索（无奖）","guide","原任务 · 无奖重演","原任务3548/3549的本机走访，与有奖剧情是不同记录。","两段线索阶段 %d/4。"%maxi(0,int(journal.model.phase())),"无报酬；不改变有奖任务。"),
		_r("routes","图上委托","guide","原任务 · 无奖传话","本机两份任务表按实际地点和原NPC核验。","可按编号查找；现场传话，不代领。","本机走访收据，不发原奖。"),
		_r("beginner","原作新手接引","guide","原资料 · 现场走访","原任务3752及首程有关资料；不能用其他地图冒充仙隐城。","打开专页核对原地形、接引人和路标。","不发原新手奖励。"),
		_r("archive","原任务表资料","guide","只读原资料","查看原任务说明、目标与原表奖励。","资料不等于可以接取，也不会改在线任务。","只预览，不发放。")]
	return out
func collect()->Array:
	var all=[_journey(),_story(),_dialogue()]
	if is_instance_valid(journal.glowcat):all.append(journal.glowcat.overview_row(self))
	if is_instance_valid(journal.npc_dispatch):all.append(journal.npc_dispatch.overview_row(self))
	if is_instance_valid(journal.multi_hunt):all.append(journal.multi_hunt.overview_row(self))
	if is_instance_valid(journal.cultivation_story):all.append(journal.cultivation_story.overview_row(self))
	if is_instance_valid(journal.school_hearts):all.append(journal.school_hearts.overview_row(self))
	if is_instance_valid(journal.cultivation_followup):all.append(journal.cultivation_followup.overview_row(self))
	if is_instance_valid(journal.tower_entry):all.append(journal.tower_entry.overview_row(self))
	if is_instance_valid(journal.school_park):all.append(journal.school_park.overview_row(self))
	if is_instance_valid(_prop(journal,"bulk_quests")):all.append(journal.bulk_quests.overview_row(self))
	for id in journal.hunt_ids():all.append(_hunt(id))
	all.append(_trial());all.append(_survey());all.append_array(_guide());return all
func refresh(force:bool=false):
	if not _alive():return
	var next=collect();var k=JSON.stringify([next,filter,checking])
	if not force and stamp==k:return
	stamp=k;rows=next;objects.clear();changing=true;tree.clear();var root_item=tree.create_item()
	var allowed=ORDER if filter=="all" else (["active","ready"] if filter=="active" else [filter])
	for cat in allowed:
		var group:TreeItem=null
		for r in rows:
			if r.cat!=cat:continue
			if group==null:
				group=tree.create_item(root_item);group.set_text(0,str(TITLES[cat]));group.set_selectable(0,false);group.set_custom_color(0,RED)
			var item=tree.create_item(group);item.set_text(0,r.title);item.set_metadata(0,r.id);item.set_tooltip_text(0,r.origin+" · "+str(TITLES[r.cat]));objects[r.id]=item
	if not objects.has(selected):
		selected=""
		for key in objects:selected=key;break
	if objects.has(selected):objects[selected].select(0)
	changing=false
	for key in tabs:tabs[key].modulate=Color(1.12,1.04,.95) if key==filter else Color(.91,.86,.82)
	_detail()
func _choose():
	if changing:return
	var item=tree.get_selected()
	if item!=null and item.get_metadata(0) is String:selected=item.get_metadata(0);_detail()
func _detail():
	var r=_row(rows,selected)
	if r.is_empty():
		heading.text="◆  任务介绍";info.text="本栏暂无记录。";goal.text="可查看其它分类。";prize.text="—";open_btn.disabled=true;route_btn.disabled=true;status.text="";return
	heading.text="◆  "+r.title;info.text=r.origin+" · "+TITLES[r.cat]+"\n"+r.info;goal.text=r.goal;prize.text=r.prize
	open_btn.text="看右栏委托" if r.id=="journey" else ("查看专线" if r.cat not in ["done","guide"] else "查看记录");open_btn.disabled=r.id=="first" and Role.get_role(app.profile).is_empty()
	route_btn.disabled=r.route=="";route_btn.text="前往目标图" if r.map!="" and world.state().map!=r.map else "走到目标"
	if r.id=="journey" and r.map==world.state().map and r.route!="" and app.journey.summary().status in ["battle","ready"]:route_btn.disabled=true
	if r.id=="survey" and r.map==world.state().map and r.route!="" and Survey.phase(app.profile) in [1,3]:route_btn.text="步行至遭遇点"
	status.text=(("正在核对其它原任务… " if checking!="" else "")+r.note).strip_edges()
func _dispatch(id:String,route:bool):
	if not visible or not _alive():return
	route_epoch+=1
	var r=_row(collect(),id)
	if r.is_empty():return
	if route:
		if r.route=="" or world.state().steps_left!=0:return
		if r.map!="" and r.map!=world.state().map:
			var e=app.journey.entry_status(r.map);if not e.ok:return
			pending_map={"id":id,"from":world.state().map,"cell":world.state().cell.duplicate(),"domain":world.state().get("known_travel_domain",""),"to":r.map,"source":app.source,"slot":app.SLOT,"profile":app.profile.duplicate(true)}
			# Ordinary map selection is reversible, not an original R door or
			# a paid/irreversible route. The explicit "前往目标图" is sufficient.
			var review=Interaction.review("none",0,["ordinary_transfer"])
			if review.confirm:
				travel_confirm.dialog_text="前往"+_map_label(r.map)+"。到图后仍须亲自走到NPC或目标，未领取、未开战。 "+review.reason;travel_confirm.popup_centered(Vector2i(410,165))
			else:_travel()
			return
	hide()
	if id in journal.hunt_ids():
		journal.hunt_id=id;journal._ensure_hunt();journal.open_hunt_journal()
		if route:journal._hunt_go()
		return
	match id:
		"journey":
			if route and app.journey.summary().status=="seek":app.journey_action()
			else:
				# Do not press the receipt/accept/fight button on the player's behalf.
				app.tell("请使用右侧四境传笺当前办理按钮；不在总览中代接、代战或代领。")
		"story":
			journal.open_story_journal()
			if route:journal._story_go()
		"glowcat":
			_open_special(journal.glowcat,route,"navigate","go",false)
		"tower_entry":
			_open_special(journal.tower_entry,route,"go","nav",false)
		"cultivation_followup":
			_open_special(journal.cultivation_followup,route,"go","nav",false)
		"cultivation_story":
			_open_special(journal.cultivation_story,route,"go","nav",false)
		"school_hearts":
			_open_special(journal.school_hearts,route,"go","nav",false)
		"school_park":
			_open_special(_prop(journal,"school_park"),route,"overview_walk","overview_route_button",false)
		"bulk_native":
			if is_instance_valid(_prop(journal,"bulk_quests")):journal.bulk_quests.open()
		"multi_hunt":
			_open_special(journal.multi_hunt,route,"navigate","go",true)
		"npc_dispatch":
			_open_special(journal.npc_dispatch,route,"go","nav",true)
		"3603":
			journal.open_dialogue_journal()
			if route:journal._story_go()
		"trial":
			var n=world.get_node_or_null("BambooTrialJournal")
			if n!=null:
				n.open()
				if route and not n.approach.disabled:n._go()
		"survey":
			var n=world.get_node_or_null("SouthgateSurvey")
			if n!=null and Survey.eligible(app.profile):
				n.open()
				var step=Survey.phase(app.profile)
				if route and n.win.visible and not n.primary.disabled and step in [1,2,3,4] and (step in [1,3] or not n.can_talk_here()):n.act()
			else:app.tell("先领取四境传笺第一站竹简，再开启南门兽踪簿。")
		"first":
			var n=world.get_node_or_null("ArrivalGuide")
			if n!=null:n.open()
		"clues":journal.open_clues()
		"routes":journal.open_clues();journal.local_routes.open_catalog()
		"beginner":journal.open_newplayer()
		"archive":journal.open_clues();journal.page.select_tab("archive")
# A real task panel can be checking its private source in a worker. Keep
# the user's explicitly requested walking action pending, not any contract
# acceptance or settlement. Do not act if its window/role/target changes.
func _prop(o,key:String,default_=null):
	if not is_instance_valid(o):return default_
	for row in o.get_property_list():
		if str(row.name)==key:return o.get(key)
	return default_
func _open_special(panel,route:bool,method:String,button_key:String,choose_group:bool):
	if not is_instance_valid(panel):return
	var goal=str(_prop(panel,"selected",""))
	var wstate=world.state()
	var request={"epoch":route_epoch,"root":app.source,"extra":app.supplement,"slot":app.SLOT,"owner":app.profile,"profile":app.profile.duplicate(true),"map":wstate.map,"domain":wstate.get("known_travel_domain",""),"cell":wstate.cell.duplicate(),"goal":goal}
	panel.open()
	if not route:return
	# Multi-row groups may not choose a different/default contract for the
	# player; only a previously selected, now still same exact task.
	if choose_group and (goal=="" or str(_prop(panel,"selected",""))!=goal):return
	var win_=_prop(panel,"win")
	if not is_instance_valid(win_) or not win_.visible:return
	var stop={"closed":false}
	var closed=func():
		if not is_instance_valid(win_) or not win_.visible:stop.closed=true
	win_.visibility_changed.connect(closed)
	var listing=_prop(panel,"listing",_prop(panel,"list"))
	var selected_now=func(_i):stop.closed=true
	if listing is ItemList:listing.item_selected.connect(selected_now)
	_await_special(panel,win_,listing,closed,selected_now,stop,request,method,button_key,choose_group)
func _special_current(win_,request:Dictionary,stop:Dictionary)->bool:
	if stop.closed or not is_instance_valid(win_) or not win_.visible or route_epoch!=request.epoch or not _alive() or app.source!=request.root or app.supplement!=request.extra or app.SLOT!=request.slot or not is_same(app.profile,request.owner) or not Trial.same_data(app.profile,request.profile):return false
	var st=world.state()
	return st.map==request.map and st.get("known_travel_domain","")==request.domain and st.cell==request.cell and st.steps_left==0 and not st.engaged and not st.tour
func _await_special(panel,win_,listing,closed:Callable,selected_now:Callable,stop:Dictionary,request:Dictionary,method:String,button_key:String,choose_group:bool):
	var deadline=Time.get_ticks_msec()+90000
	while is_instance_valid(panel) and is_instance_valid(win_) and win_.visible and not stop.closed and route_epoch==request.epoch and _alive() and Time.get_ticks_msec()<deadline:
		var busy=bool(_prop(panel,"scanning",false)) or _prop(panel,"worker")!=null or str(_prop(panel,"reading",""))!="" or str(_prop(panel,"requested",""))!=""
		if not busy:break
		await get_tree().create_timer(.15).timeout
	if is_instance_valid(win_) and win_.visibility_changed.is_connected(closed):win_.visibility_changed.disconnect(closed)
	if is_instance_valid(listing) and listing.item_selected.is_connected(selected_now):listing.item_selected.disconnect(selected_now)
	if not is_instance_valid(panel) or not _special_current(win_,request,stop) or Time.get_ticks_msec()>=deadline:return
	if choose_group and str(_prop(panel,"selected",""))!=request.goal:return
	var b=_prop(panel,button_key)
	if is_instance_valid(b) and not b.disabled and panel.has_method(method):panel.call(method)

func _travel():
	var q=pending_map;pending_map={}
	if q.is_empty() or not visible or not _alive():return
	var st=world.state();var r=_row(collect(),q.id)
	if r.is_empty() or r.route=="" or r.map!=q.to or st.map!=q.from or st.cell!=q.cell or st.get("known_travel_domain","")!=q.domain or st.steps_left!=0 or app.source!=q.source or app.SLOT!=q.slot or not Trial.same_data(app.profile,q.profile) or not app.journey.can_enter(q.to):return
	if app.select_world_map(q.to):refresh(true)
