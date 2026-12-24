extends Control
const Interaction=preload("res://app/interaction_policy.gd")
const Compare=preload("res://quests/bamboo_trial/trial.gd")
## Local optional field notebook. All movements begin with a player's action.
const R=preload("res://quests/fieldlog/route.gd")
var logic=R.new()
var app
var world
var p
var source=""
var slot=""
var writer:Callable
var toggle:Button
var win:Window
var ask:ConfirmationDialog
var heading:Label
var narrative:Label
var record:Label
var status:Label
var stage_lines=[]
var primary:Button
var reread:Button
var loaded=false
var prompted=false
var token={}
var art=preload("res://app/quest_journal_skin.gd").new()
var clock=0.
var response=""
func label_(v:Control,s:String,sz:int,col:String)->Label:
	var n=Label.new();n.text=s;n.add_theme_font_size_override("font_size",sz);n.add_theme_color_override("font_color",Color(col));n.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;v.add_child(n);return n
func btn_(v:Control,s:String,cb:Callable)->Button:
	var b=Button.new();b.text=s;v.add_child(b);b.pressed.connect(cb)
	for style in [["normal","#c29464","#99673c"],["hover","#f1ca91","#99673c"],["pressed","#c9894b","#8f5935"],["disabled","#c4b3a4","#a69b86"]]:
		var box=StyleBoxFlat.new();box.bg_color=Color(style[1]);box.border_color=Color(style[2]);box.set_border_width_all(1);box.set_corner_radius_all(4);box.content_margin_left=10;box.content_margin_right=10;box.content_margin_top=4;box.content_margin_bottom=4;b.add_theme_stylebox_override(style[0],box)
		b.add_theme_color_override("font_color" if style[0]=="normal" else "font_"+style[0]+"_color",Color("#38251d"))
	return b
func setup(a,w)->void:
	app=a;world=w;p=a.profile;source=a.source;slot=a.SLOT;art.root=source
	name="SouthgateSurvey";mouse_filter=MOUSE_FILTER_IGNORE;set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	writer=app._commit_world_shop.bind(world,p,source,slot)
	toggle=btn_(self,"兽踪簿",open);toggle.name="TrackFieldNotes";toggle.focus_mode=Control.FOCUS_NONE;toggle.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT);toggle.offset_left=-196;toggle.offset_right=-10;toggle.offset_top=304;toggle.offset_bottom=335
	win=Window.new();win.title="南门兽踪簿 · 单机短篇";win.name="FieldNotebook";win.visible=false;win.transient=true;win.exclusive=true;add_child(win);win.close_requested.connect(close)
	var bg=ColorRect.new();bg.color=Color("#efe0bd");win.add_child(bg);bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var scroll=ScrollContainer.new();bg.add_child(scroll);scroll.set_anchors_and_offsets_preset(PRESET_FULL_RECT);scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	var pad=MarginContainer.new();scroll.add_child(pad);pad.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	for k in ["left","top","right","bottom"]:pad.add_theme_constant_override("margin_"+k,15)
	var v=VBoxContainer.new();pad.add_child(v);v.add_theme_constant_override("separation",7)
	var title_row=HBoxContainer.new();v.add_child(title_row)
	var emblem=art.image("circle1pic")
	if emblem!=null:
		var ic=TextureRect.new();ic.texture=emblem;ic.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;ic.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;ic.custom_minimum_size=Vector2(26,26);ic.mouse_filter=Control.MOUSE_FILTER_IGNORE;title_row.add_child(ic)
	heading=label_(title_row,"南门兽踪簿",22,"#5f3829");heading.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	narrative=label_(v,"",15,"#3b3027");v.add_child(HSeparator.new())
	for _i in 3:stage_lines.append(label_(v,"",15,"#523d2a"))
	record=label_(v,"",14,"#22493c");status=label_(v,"",14,"#7b4232")
	var buttons=HBoxContainer.new();v.add_child(buttons);primary=btn_(buttons,"",act);primary.name="ScoutNext";reread=btn_(buttons,"重读资料",rescan);btn_(buttons,"合上",close)
	ask=ConfirmationDialog.new();ask.title="将前往另一张地图";ask.get_ok_button().text="确认前往";ask.get_cancel_button().text="留在这里";win.add_child(ask);ask.confirmed.connect(travel);ask.canceled.connect(func():token={})
	sync()
func valid()->bool:
	return is_instance_valid(app) and is_instance_valid(world) and not world.is_queued_for_deletion() and app.world_view==world and app.screen=="world" and not app.training and not app.block_save and app.source==source and app.SLOT==slot and is_same(p,app.profile)
func _process(dt:float)->void:
	clock+=dt;if clock<.25:return
	clock=0.;sync()
func sync()->void:
	toggle.visible=valid() and R.eligible(p)
	if not toggle.visible:
		if win.visible:close()
		return
	var step=R.phase(p)
	toggle.text=["新委托 · 兽踪簿","兽踪簿 · 竹林辨踪","兽踪簿 · 去南门","兽踪簿 · 南门辨踪","兽踪簿 · 交回手记","兽踪簿 · 已交回"][clampi(step,0,5)] if step>=0 else "兽踪簿 · 待核对"
	if win.visible:refresh()
func close()->void:
	token={};prompted=false
	if is_instance_valid(ask):ask.hide()
	if is_instance_valid(win):win.hide()
func open()->void:
	if not valid() or not R.eligible(p):return
	if not loaded:read()
	win.popup_centered(Vector2i(mini(595,int(size.x)-26),mini(430,int(size.y)-26)));refresh()
func read()->void:
	loaded=true;logic=R.new();logic.inspect(source)
func rescan()->void:
	if not valid():return
	token={};response="";read();refresh()
func refresh()->void:
	var step=R.phase(p);var f:Dictionary=logic.facts;primary.disabled=true
	heading.text="南门兽踪簿  ·  "+("两地巡查完成" if step==5 else "单机支线")
	narrative.text="竹简上的兽印并非同一种。先记下竹林成对出没的敌人，再到南门，请守将核对另一组。原图和原敌来自本机；委托、敌群地点和报酬是单机设计。"
	var pair=["竹林普通双敌","南门普通双敌"] if f.is_empty() else ["／".join(f.names[0]),"／".join(f.names[1])]
	stage_lines[0].text=("✓ " if step>=2 else "① ")+"竹林辨踪　"+pair[0]+"；亲赢一场普通遭遇。"
	stage_lines[1].text=("✓ " if step>=4 else "② ")+"南门勘验　第一守将核签后，辨认"+pair[1]+"。"
	stage_lines[2].text=("✓ " if step==5 else "③ ")+"交回手记　将两张实战记录当面交给另一位守将。"
	var reward=int(p.get(R.KEY,{}).get("xp",logic.xp)) if p.get(R.KEY,{}) is Dictionary else logic.xp
	record.text="本簿：%d / 2 条实战记录　｜　交回奖励：人物经验 +%d（单机）"%[clampi(0 if step<2 else (1 if step<4 else 2),0,2),reward]
	if f.is_empty():status.text=logic.issue;primary.text="本机资料不足";return
	record.text+="\n南门地表引用 %d / %d%s"%[f.found,f.total,"；背景不完整，正常探索按原格走。" if f.found<f.total else "。"]
	if not R.permitted_now():status.text="本地规则已暂停或损坏，已有记录保留。";primary.text="本机规则暂停";return
	if step<0 or not logic.same_route(p):status.text="来源或旧收据不符，保留已有存档，不重复发奖。";primary.text="本簿未匹配";return
	var ws:Dictionary=world.state();var dom=str(ws.get("known_travel_domain",""))
	if ws.map=="southgate" and dom not in ["","100"]:status.text="当前是另一逻辑图域，不用共享画面代替南门守将。";primary.text="并非南门100";return
	if not ws.external or ws.tour or ws.engaged or int(ws.steps_left)!=0:status.text="请在正常探索停稳后操作。";primary.text="等待停稳";return
	status.text=response;primary.disabled=false
	if step==0:primary.text="接下兽踪簿" if ws.map=="bamboo" else "先回竹林（到图接取）"
	elif step in [1,3]:primary.text="步行至普通遭遇点" if ws.map==R.ROUTE[0 if step==1 else 1] else "前往目标图并走向遭遇点"
	elif step in [2,4]:
		var g=0 if step==2 else 1
		primary.text=("请天将核验" if step==2 else "交簿并领经验") if logic.at(p,ws,g) else ("去第一位守门天将" if step==2 else "去第二位守门天将")
		if status.text=="":status.text="目标图域100 · 原旗标 #%s（%d,%d）。只在该 NPC 原格进行单机交接。"%[R.GUARDS[g],f.guards[g][0],f.guards[g][1]]
	else:primary.text="已领，不重复";primary.disabled=true
func act()->void:
	if not valid() or not win.visible or ask.visible or primary.disabled or not logic.same_route(p):return
	var step=R.phase(p);var dest="bamboo" if step<2 else "southgate";var ws:Dictionary=world.state()
	if ws.map!=dest:
		token={"from":ws.map,"at":ws.cell.duplicate(),"step":step,"to":dest,"domain":ws.get("known_travel_domain",""),"profile":p.duplicate(true)}
		var review=Interaction.review("none",0,["ordinary_transfer"])
		if review.confirm:ask.dialog_text="前往"+("竹林" if dest=="bamboo" else "南门")+"。这是本机导航，不是原服传送；到达后仍须亲自交谈或战斗。 "+review.reason;ask.popup_centered(Vector2i(410,155))
		else:travel()
		return
	perform(step)
func travel()->void:
	var q=token;token={}
	if q.is_empty() or not valid() or not win.visible or R.phase(p)!=q.step:return
	var ws:Dictionary=world.state()
	if ws.map!=q.from or ws.cell!=q.at or ws.get("known_travel_domain","")!=q.domain or not Compare.same_data(p,q.profile) or ws.engaged or int(ws.steps_left)!=0 or not app.journey.can_enter(q.to):return
	if not app.select_world_map(q.to):response="该地图不能进入，没有推进。";refresh();return
	ask.hide()
	if not world.has_viewable_source_terrain():response="原地表未能显示，委托不推进；可返回当前已玩的其他图。";refresh();return
	# Map travel is never an implicit quest acceptance or an already-on-grid
	# settlement. Even if the native landing happened to be the NPC cell,
	# show the relevant task action instead of writing it.
	if q.step==0 or (q.step in [2,4] and logic.at(p,world.state(),0 if q.step==2 else 1)):
		refresh();return
	perform(q.step)
func perform(step:int)->void:
	if not valid() or not win.visible or not R.eligible(p) or step!=R.phase(p) or not logic.same_route(p):return
	var ws:Dictionary=world.state()
	if ws.engaged or ws.tour or not ws.external or int(ws.steps_left)>0 or not world.has_viewable_source_terrain():return
	if step==0 or (step in [2,4] and logic.at(p,ws,0 if step==2 else 1)):
		var result=logic.save_step(p,step,ws,writer,int(app.book.values.level_xp));response=str(result.message);refresh();return
	if step in [1,3] and ws.map==R.ROUTE[0 if step==1 else 1]:
		close();world.approach_encounter();return
	if step in [2,4] and ws.map=="southgate" and ws.known_travel_domain in ["","100"] and logic.fresh_guards():
		var g=0 if step==2 else 1;var xy=logic.facts.guards[g];var cell=Vector2i(xy[0],xy[1])
		if world.is_reachable_cell(cell) and world.move_to_cell(cell):
			world._apply_poi("100",cell,"守门天将 [F]",R.GUARDS[g]);close()
			world.notice.emit("沿蓝标走到原守门天将的脚格后按 F 核对。只有本机委托，不把原地图图标假装成原剧情。");return
		response="当前连通区不能抵达这位原守门天将；没有代为交接。";refresh()
func can_talk_here()->bool:
	if not loaded or not valid() or not R.eligible(p):return false
	var step=R.phase(p);return step in [2,4] and logic.at(p,world.state(),0 if step==2 else 1)
func talk_here()->bool:
	if not can_talk_here():return false
	open();return true
