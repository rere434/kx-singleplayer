extends Control
## Physical walk, continuous work, separate stationary processing. The node marker is a
## clearly labelled local worksite, not a recovered ore/tree model or original placement.
const Logic=preload("res://game/raw_collection.gd")
const Inter=preload("res://game/gather_interruption.gd")
const Reader=preload("res://world/source_reader.gd")
const Audit=preload("res://world/map_terrain_check.gd")
const Role=preload("res://game/role_creation.gd")
var h;var w;var app
var model
var audit
var page:PanelContainer
var note:Label
var title:Label
var loaded=false
var opened=false
var source_map=""
var selected="121"
var chooser:OptionButton
var blocker:CheckButton
var go:Button
var go_process:Button
var buy_pick:Button
var buy_axe:Button
var buy_cart:Button
var refine_btn:Button
var refine_enabled=false
var tool_upgrade:Button
var task_tools={}
var encounter_plan={}
var resume_row:HBoxContainer
var resume_btn:Button
var abandon_btn:Button
var work_btn:Button
var process_btn:Button
var permit_btn:Button
var status:Label
var profession_line:Label
var inventory:Label
var cargo_notice:Label
var icon:TextureRect
var meter:ProgressBar
var sign:Button
var processor_sign:Button
var ground_health:ProgressBar
var nodes={}
var worker:=Vector2i(-1,-1)
var shop:=Vector2i(-1,-1)
var task=""
var walk_target=""
var walk_intent={}
var task_key=""
var task_when=0
var task_ms=0
var own_slot=""
var own_role={}
var stamp=""
var layout_ready=false
var message=""
var icons={}
var last_tick=-1
func context()->bool:
	return is_instance_valid(app) and is_instance_valid(w) and app.screen=="world" and app.world_view==w and not w.is_queued_for_deletion() and not app.training and not app.block_save and app.scan_result.get("ok",false) and w.state().external and not w.state().tour and not w.state().engaged and app.SLOT==own_slot and Role.get_role(app.profile)==own_role
func style(bg:String,edge:String)->StyleBoxFlat:
	var s=StyleBoxFlat.new();s.bg_color=Color(bg);s.border_color=Color(edge);s.set_border_width_all(2);s.set_corner_radius_all(6)
	for k in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]:s.set_content_margin(k,5)
	return s
func text_(t:String,px:int=14,dark:bool=true)->Label:
	var l=Label.new();l.text=t;l.add_theme_font_size_override("font_size",px);l.add_theme_color_override("font_color",Color("#60271d") if dark else Color("#ffedbb"));return l
func btn(n:String,t:String,action:Callable)->Button:
	var b=Button.new();b.name=n;b.text=t;b.focus_mode=Control.FOCUS_NONE;b.add_theme_color_override("font_color",Color("#6d281a"));b.add_theme_color_override("font_hover_color",Color("#6d281a"));b.add_theme_stylebox_override("normal",style("#ebbd86","#a75e41"));b.add_theme_stylebox_override("hover",style("#ffd88b","#a75e41"));b.pressed.connect(action);return b
func setup(hud,world,host):
	name="RawCollectionHost";h=hud;w=world;app=host;own_slot=app.SLOT;own_role=Role.get_role(app.profile).duplicate(true)
	mouse_filter=MOUSE_FILTER_IGNORE;set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	sign=h._button("◇ 采集 · 本机",_sign);sign.name="RawWorkSign";sign.hide();add_child(sign)
	processor_sign=h._button("◇ 加工 · 本机",_proc_sign);processor_sign.name="RawProcessorSign";processor_sign.hide();add_child(processor_sign)
	ground_health=ProgressBar.new();ground_health.name="RawGroundHealth";ground_health.mouse_filter=MOUSE_FILTER_IGNORE;ground_health.custom_minimum_size=Vector2(90,9);ground_health.max_value=100;ground_health.show_percentage=false;ground_health.add_theme_stylebox_override("fill",style("#dfb529","#895429"));ground_health.add_theme_stylebox_override("background",style("#77543a","#492c20"));ground_health.hide();add_child(ground_health)
	page=PanelContainer.new();page.name="RawCollectionWindow";page.z_index=31;page.mouse_filter=MOUSE_FILTER_STOP;page.add_theme_stylebox_override("panel",style("#d9a778","#995039"));add_child(page);page.hide()
	var outer=VBoxContainer.new();page.add_child(outer)
	var header=HBoxContainer.new();outer.add_child(header)
	title=text_("生产工具背包  /  挖矿与伐木",20);title.size_flags_horizontal=SIZE_EXPAND_FILL;header.add_child(title)
	var production_trip=preload("res://world/production_travel_host.gd").new();add_child(production_trip);production_trip.setup(app,w,self)
	header.add_child(btn("OpenProductionTravel","生产行旅",production_trip.open));header.add_child(btn("RawClose","×",close))
	# Keep the explicit resume/abandon choices visible above a bounded vertical
	# scroller. Compact viewports must not clip the only way to continue a job.
	resume_row=HBoxContainer.new();outer.add_child(resume_row);resume_row.hide()
	resume_btn=btn("RawResumeGather","继续原采集",_resume);resume_row.add_child(resume_btn)
	abandon_btn=btn("RawAbandonGather","放弃剩余工作",_abandon);resume_row.add_child(abandon_btn)
	var scroll=ScrollContainer.new();scroll.name="RawWorkScroll";scroll.size_flags_vertical=SIZE_EXPAND_FILL;scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;outer.add_child(scroll)
	var root=VBoxContainer.new();root.size_flags_horizontal=SIZE_EXPAND_FILL;scroll.add_child(root)
	note=text_("读取原资料…",13);note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;note.custom_minimum_size=Vector2(470,45);root.add_child(note)
	profession_line=text_("双采集职业原资料待核",13);profession_line.name="HarvestProfessionStatus";profession_line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;profession_line.custom_minimum_size=Vector2(470,52);root.add_child(profession_line)
	var row=HBoxContainer.new();root.add_child(row)
	chooser=OptionButton.new();chooser.name="RawType";chooser.size_flags_horizontal=SIZE_EXPAND_FILL;chooser.item_selected.connect(_select);row.add_child(chooser)
	go=btn("RawWalk","走到资源点",_walk.bind(false));row.add_child(go)
	go_process=btn("RawWalkProcessor","走到加工点",_walk.bind(true));row.add_child(go_process)
	var spec=HBoxContainer.new();root.add_child(spec)
	icon=TextureRect.new();icon.custom_minimum_size=Vector2(38,38);icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;icon.hide();spec.add_child(icon)
	status=text_("",13);status.custom_minimum_size=Vector2(420,42);status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;spec.add_child(status)
	meter=ProgressBar.new();meter.name="RawProgress";meter.custom_minimum_size=Vector2(450,18);meter.max_value=100;meter.show_percentage=false;meter.add_theme_stylebox_override("fill",style("#e2b72f","#9a7038"));meter.add_theme_stylebox_override("background",style("#725042","#593925"));root.add_child(meter)
	var shopping=HBoxContainer.new();root.add_child(shopping)
	buy_pick=btn("RawBuyPick","购铁镐",_buy.bind("811010"));shopping.add_child(buy_pick)
	buy_axe=btn("RawBuyAxe","购铁斧",_buy.bind("812010"));shopping.add_child(buy_axe)
	buy_cart=btn("RawBuyCart","购运输车",_buy.bind("840010"));shopping.add_child(buy_cart)
	tool_upgrade=btn("RawToolUpgrade","工具升级",_open_tools);shopping.add_child(tool_upgrade)
	refine_btn=btn("RawMineralRefine","本机提纯",_open_refine);shopping.add_child(refine_btn)
	var acts=HBoxContainer.new();root.add_child(acts)
	work_btn=btn("RawGather","开始采集",_start.bind("gather"));acts.add_child(work_btn)
	process_btn=btn("RawProcess","加工车载原料",_start.bind("process"));acts.add_child(process_btn)
	permit_btn=btn("RawPermit","兑换小居建造令",_exchange);acts.add_child(permit_btn)
	inventory=text_("",13);inventory.custom_minimum_size=Vector2(470,86);inventory.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;root.add_child(inventory)
	cargo_notice=text_(" ",13);cargo_notice.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;root.add_child(cargo_notice)
	var m=text_("原品质1成品会入实际背包；本机完成采集、运输、加工及令牌兑换；探索地图菜单可登记本机房屋，不冒称已建原宅。",12);m.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;m.custom_minimum_size=Vector2(470,35);root.add_child(m)
	page.resized.connect(_center);h.resized.connect(_layout);w.map_changed.connect(func(_id):close());_layout()
func _center():
	if is_instance_valid(page):page.position=(size-page.size)*.5
func _layout():
	if is_instance_valid(page):page.size=Vector2(minf(570,maxf(500,size.x-40)),minf(470 if _has_pending() else 430,maxf(300,size.y-30)));_center()
func toggle():
	if opened and page.visible:close();return
	if not context():return
	opened=true;page.show();loaded=false;message="";nodes.clear();task="";encounter_plan={};walk_target="";source_map=w.state().map;chooser.clear();audit=null
	if _has_pending():selected=str(app.gather_session.material)
	model=Logic.new();refine_enabled=Logic.Refine.config().get("enabled",false)
	if not model.prepare(app.source):note.text=model.reason;_refresh();return
	var r=Reader.new();r.open(app.source,app.supplement);audit=Audit.new();audit.begin(r,source_map)
	if audit.phase=="failed":note.text=audit.why
	else:note.text="原地图地面实解中；资料未齐时不开放采集。"
	_refresh()
func close():
	var refine_window=get_node_or_null("MineralRefiningWindow");if refine_window!=null:refine_window.queue_free()
	var panel=get_node_or_null("ProductionToolWindow")
	if panel!=null:panel.queue_free()
	if opened and _has_pending():_abandon()
	opened=false;loaded=false;task="";encounter_plan={};walk_intent={};page.hide();sign.hide();processor_sign.hide();ground_health.hide()
func _points()->Array:
	var st=w.state();var origin=Vector2i(st.spawn[0],st.spawn[1]);var q=[origin];var seen={origin:0};var results=[];var j=0
	while j<q.size() and results.size()<8:
		var p:Vector2i=q[j];j+=1
		var candidate=seen[p]>=4 and [p.x,p.y]!=st.portal and [p.x,p.y]!=st.quest_cell and [p.x,p.y]!=st.get("poi_cell",[])
		for old in results:
			if p.distance_to(old)<2: candidate=false;break
		if candidate:results.append(p)
		if seen[p]>=15:continue
		for d in [Vector2i.UP,Vector2i.LEFT,Vector2i.RIGHT,Vector2i.DOWN]:
			var at=p+d
			if not seen.has(at) and w.is_reachable_cell(at):seen[at]=seen[p]+1;q.append(at)
	return results
func _prepare():
	var real_domain=(source_map==model.zone and str(w.state().known_travel_domain)==model.domain)
	# A direct physical map picker can establish this specific domain only if unique.
	if source_map==model.zone and str(w.state().known_travel_domain)=="":
		# The current source index method preserves all aliases; use direct authoritative table for exact domain.
		var gs=preload("res://game/wild_drill_sites.gd").new()._sections(model._source_text("ini/GameMap.dat"))
		var domains=[]
		for r in gs:
			if not r.invalid and str(r.get("file","")).replace("\\","/").to_lower()=="map/map/"+model.zone+".dmap":domains.append(r.name)
		real_domain=domains==[model.domain]
	if not real_domain and not model.settings.allow_local_sites:note.text="当前不是已确定的原采集区；本机练习点关闭。";close_signs();return
	var all=_points()
	if all.size()!=8:note.text="当前连通区没有八个互相分离的合法本机采集/加工格。";close_signs();return
	var ids=model.raw.keys();ids.sort_custom(func(a,b):return int(a)<int(b))
	var i=0
	for id in ids:
		nodes[id]=all[i];chooser.add_item(model.raw[id].name+" · 原型"+id);chooser.set_item_metadata(i,id)
		if id==selected:chooser.select(i)
		i+=1
	shop=all[7];worker=nodes[selected];icons=w._s._ani("ani/itemminicon.ani")
	stamp=FileAccess.get_sha256(model.reader.locate("map/map/"+source_map+".dmap"));loaded=true
	note.text=("原采集区图域 "+model.domain+"；资源落点/加工为本机编排。" if real_domain else "本机练习采集点（原采集区 "+model.domain+" / "+model.zone+" 未在此图）。") + "\n按官网矿石/树木血量和原工具效果工作；缺原演员不造替代图。"
	_refresh()
func close_signs():
	loaded=false;sign.hide();processor_sign.hide();_refresh()
func _select(i:int):
	if not loaded or task!="" or _has_pending():return
	selected=str(chooser.get_item_metadata(i));worker=nodes[selected];walk_intent={};message="";_refresh()
func _at(p:Vector2i)->bool:
	var st=w.state();return context() and loaded and st.map==source_map and st.steps_left==0 and st.cell==[p.x,p.y]
func _walk(process_:bool):
	if not loaded or not context() or not task.is_empty() or _has_pending():return
	var pt=shop if process_ else worker
	if w.move_to_cell(pt,false,false):
		walk_target="process" if process_ else "gather"
		walk_intent={"kind":walk_target,"cell":[pt.x,pt.y],"map":source_map,"selected":selected,"slot":app.SLOT,"source":app.source,"role":own_role.duplicate(true)}
		page.hide();app.tell("实际到该工作格后自动打开操作页，仍由本人点击开始。")
func _sign():
	if not loaded:return
	if _at(worker):page.show();_refresh()
	else:_walk(false)
func _proc_sign():
	if not loaded:return
	if _at(shop):page.show();_refresh()
	else:_walk(true)
func _ground_current()->bool:
	var p=model.reader.locate("map/map/"+source_map+".dmap")
	return audit!=null and audit.phase=="ready" and audit.unchanged() and p!="" and stamp!="" and stamp==w._loaded_dmap and FileAccess.get_sha256(p)==stamp
func _save(result:Dictionary):
	if not result.get("ok",false):message=result.get("message","未完成。");_refresh();return
	var receipt=app._commit_world_shop(result.profile,w,app.profile,app.source,own_slot)
	if not receipt.get("ok",false):message="写入失败；原料/银/令牌不变。"+str(receipt.get("message",""));_refresh();return
	app.profile.clear();app.profile.merge(result.profile,true);message=result.message;app.tell(message);_refresh()
func _buy(item:String):
	if not _at(shop) or task!="" or _has_pending() or not _ground_current() or not app._wild_slot_current():return
	_save(model.buy(app.profile,item))
func _open_tools():
	if not _at(shop) or task!="" or _has_pending() or not model.production_ready or not _ground_current():return
	if get_node_or_null("ProductionToolWindow")!=null:return
	var panel=preload("res://world/production_tool_window.gd").new();add_child(panel);panel.setup(self)
func _open_refine():
	if not _at(shop) or task!="" or _has_pending() or not _ground_current() or not app._wild_slot_current() or model.cargo_total(model.ledger(app.profile))>0:return
	if not Logic.Refine.config().get("enabled",false) or get_node_or_null("MineralRefiningWindow")!=null:return
	var pane=preload("res://world/mineral_refining_window.gd").new();add_child(pane);pane.setup(self)
func _upgrade_paid(q:Dictionary):
	if task!="" or _has_pending() or not _at(shop) or not _ground_current() or not app._wild_slot_current():
		message="角色、工作点或档位变更；没有升级。";return
	_save(model.upgrade(app.profile,q,int(Time.get_unix_time_from_system())))
func _tool_snapshot()->Dictionary:
	return Inter.tool_snapshot(model,app.profile,selected)
func _site()->String:return source_map+"/%d,%d/"%[worker.x,worker.y]+selected
func _has_pending()->bool:
	return is_instance_valid(app) and app.gather_session.get("state")=="ready"
func _abandon():
	if not _has_pending():return
	app.gather_session={};message="未完成采集已放弃，不发新原料。";app.tell(message);_refresh();_layout()
func _resume():
	if not _has_pending() or task!="" or not loaded:return
	var t:Dictionary=app.gather_session
	if not _at(worker) or not _ground_current() or not app._wild_slot_current() or Inter.remaining(t)<=0 or not Inter.match_(t,app.profile,w,model,app.source,app.supplement,app.SLOT,_site(),selected):
		_abandon();message="已离开工作点或来源、工具、货物改变；不能续工。";_refresh();app.tell(message);return
	task="gather";walk_target="gather";task_key=t.site;task_ms=int(t.total_ms);task_when=Time.get_ticks_msec()-int(t.elapsed_ms);task_tools=_tool_snapshot();encounter_plan={};app.gather_session={}
	message="战斗胜利已结算，续原工作剩余 %.1f 秒；本次不再触发采集战。"%((task_ms-int(t.elapsed_ms))/1000.);page.hide();_refresh();_layout()
func _start(kind:String):
	if task!="" or _has_pending() or not loaded or not _at(worker if kind=="gather" else shop) or not _ground_current() or not app._wild_slot_current() or not model.fresh():return
	var state=model.ledger(app.profile)
	if state.is_empty():message="本机采集存档或来源签名不一致。";_refresh();return
	if kind=="gather":
		var e=model.eligibility(app.profile,selected,_site(),int(Time.get_unix_time_from_system()))
		if not e.ok:message=e.message;_refresh();return
	elif state.cargo.is_empty():message="没有待加工原料。";_refresh();return
	task=kind;walk_target=kind;task_key=_site() if kind=="gather" else source_map+"/processor"
	task_tools=_tool_snapshot()
	task_when=Time.get_ticks_msec();task_ms=ceili((model.duration(selected,app.profile) if kind=="gather" else float(model.settings.process_seconds))*1000)
	encounter_plan={}
	if kind=="gather":
		var rng=RandomNumberGenerator.new();rng.randomize()
		encounter_plan=Inter.prepare(app.profile,w,model,app.source,app.supplement,app.SLOT,selected,task_key,task_ms,rng.randi_range(0,99))
	message="工作中，请停在当前格。移动、关闭或离线取消，未完成不发物。";meter.value=0;page.hide();_refresh()
func _exchange():
	if not _at(shop) or task!="" or _has_pending() or not _ground_current() or not app._wild_slot_current():return
	_save(model.exchange(app.profile,int(Time.get_unix_time_from_system())))
func _refresh():
	if not is_instance_valid(work_btn):return
	var ok=loaded and context()
	var pending=_has_pending()
	if resume_row.visible!=pending:resume_row.visible=pending;_layout()
	resume_btn.disabled=not ok or not pending or not _at(worker)
	resume_btn.text="继续原采集 %.1f秒"%(Inter.remaining(app.gather_session)/1000.) if pending else "继续原采集"
	chooser.disabled=not ok or task!="" or pending
	go.disabled=not ok or task!="" or pending or _at(worker);go_process.disabled=not ok or task!="" or pending or _at(shop)
	refine_btn.visible=refine_enabled
	for b in [buy_pick,buy_axe,buy_cart,tool_upgrade,work_btn,process_btn,permit_btn,refine_btn]: b.disabled=true
	if not ok:
		status.text="未开放。";inventory.text="尚无源/地面凭据。";profession_line.text="双采集职业原资料待核";cargo_notice.text="";cargo_notice.hide();return
	var p=app.profile;var l=model.ledger(p);var now=int(Time.get_unix_time_from_system())
	profession_line.text=model.profession_display(p)
	if l.is_empty():status.text="源材料或旧存档不匹配；不进行交易。";cargo_notice.text=preload("res://game/cargo_movement.gd").reason(p);cargo_notice.visible=cargo_notice.text!="";return
	var node=model.raw[selected];var at_shop=_at(shop);var working=task!="" or pending
	var cargo=model.cargo_total(l)
	var left=maxi(0,int(l.until.get(_site(),0))-now)
	var desc="%s · %d生命 · 单人%dms · 原工具效果%d · 本机预计%.1fs"%[node.name,node.hp,model.cooldown,model.tool_info(model.tool_for(selected,p)).effect,model.duration(selected,p)]
	var needed=int(model.tool_info(model.tool_for(selected,p)).req)
	desc+=" · 原%s职业需求Lv%d"%[("矿工" if node.kind==1 else "木工"),needed]
	var qual=model.profession_tool(p,"811" if node.kind==1 else "812",needed)
	if not qual.ok:desc+="\n"+str(qual.get("message","职业条件未核"))
	elif str(qual.get("notice","")).contains("暂无法装备"):desc+="\n"+str(qual.notice)
	if left>0:desc+=" · 恢复%d秒"%left
	if pending:desc+="\n原普通战已胜且结算，继续原工作或放弃；未续不发物。"
	elif working:desc+="\n"+("采集中" if task=="gather" else "加工中")
	if message!="":desc+="\n"+message
	status.text=desc
	for pair in [[buy_pick,"811010"],[buy_axe,"812010"],[buy_cart,"840010"]]:
		var b=pair[0];var id=pair[1];var held=Logic.Production.hold(p,Logic.Production.family(id))
		b.text=("已持有 "+str(model.tool_info(held).get("name","工具")) if held!="" else "购"+str(model.fee(id))+"银 "+model.tools[id].name)
		b.disabled=working or not at_shop or held!="" or p.gold<model.fee(id)
	tool_upgrade.disabled=working or not at_shop or not model.production_ready or cargo>0
	refine_btn.disabled=working or not at_shop or cargo>0 or not refine_btn.visible
	var e=model.eligibility(p,selected,_site(),now)
	work_btn.tooltip_text=str(e.get("message","")) if not e.ok else ""
	work_btn.disabled=working or not _at(worker) or not e.ok;process_btn.disabled=working or not at_shop or cargo==0
	var q=int(model.settings.permit_units);var ore=int(p.inventory.get(model.raw["121"].product,0));var wood=int(p.inventory.get(model.raw["200"].product,0))
	permit_btn.disabled=working or not at_shop or ore<q or wood<q or p.level<model.settings.permit_level or l.permit or p.inventory.get(model.PERMIT,0)!=0
	var parts=[]
	for k in l.cargo:parts.append(model.raw[k].name+"×"+str(l.cargo[k]))
	var processed=[]
	for k in model.raw:
		var it=model.raw[k].product;var cnt=p.inventory.get(it,0)
		if cnt>0:processed.append(model.items[it].name+"×"+str(cnt))
	inventory.text="人物银 %d　原料载重 %d/%d　"%[p.gold,cargo,model.capacity(p)]+("、".join(parts) if not parts.is_empty() else "空")+"\n实际成品："+("、".join(processed) if not processed.is_empty() else "无")+"\n换令：杉木 %d/%d、黄铜矿 %d/%d；Lv.%d开放。"%[wood,q,ore,q,model.settings.permit_level]+(" 已换原建造令；前往本机房屋管理。" if l.permit else "")
	cargo_notice.text=preload("res://game/cargo_movement.gd").reason(p)
	cargo_notice.visible=cargo_notice.text!=""
	var cursor="data/cursor/mine1.dds" if node.kind==1 else "data/cursor/tree1.dds";sign.icon=w._s.texture(w._s.locate(cursor));sign.expand_icon=true;sign.add_theme_constant_override("icon_max_width",18)
	var rel=str(icons.get("item"+node.product,""));icon.texture=w._s.texture(w._s.locate(rel)) if rel.begins_with("data/") else null;icon.visible=icon.texture!=null
	if pending:meter.value=100.*int(app.gather_session.elapsed_ms)/maxf(1.,float(app.gather_session.total_ms))
	elif not working:meter.value=100 if left>0 else 0
func _process(_dt):
	if _has_pending() and not Inter.ready_at(app.gather_session,app.profile,w,app.source,app.supplement,app.SLOT):_abandon()
	if not opened:return
	if not context() or w.state().map!=source_map:close();return
	if not loaded and audit!=null and audit.phase=="checking":
		audit.step(5,4000)
		if audit.phase=="ready":_prepare()
		elif audit.phase=="failed":note.text=audit.why
	if not loaded:return
	if not walk_intent.is_empty():
		var q=walk_intent;var st=w.state();var target=shop if q.kind=="process" else worker
		if task!="" or _has_pending() or q.map!=st.map or q.source!=app.source or q.slot!=app.SLOT or q.selected!=selected or q.role!=own_role or q.cell!=[target.x,target.y]:
			walk_intent={}
		elif st.steps_left==0:
			walk_intent={}
			if _at(target) and _ground_current():
				page.show();message="已真实抵达指定工作格，请本人点击开始；未自动消耗或结算。";_refresh();_layout()
		elif w._route_end!=target:walk_intent={}
	if task!="":
		if not _at(worker if task=="gather" else shop):
			task="";encounter_plan={};message="已移动，未完成工作取消；原料/银未改变。";_refresh()
		else:
			var elapsed=Time.get_ticks_msec()-task_when
			meter.value=clampf(100.*elapsed/maxf(1.,task_ms),0,100)
			if task=="gather" and Inter.freeze(encounter_plan,elapsed):
				var ticket=encounter_plan;encounter_plan={}
				if not _ground_current() or not app._wild_slot_current() or not Inter.match_(ticket,app.profile,w,model,app.source,app.supplement,app.SLOT,task_key,selected):
					task="";page.show();message="采集遭遇前置来源/工作点变更，未完成原料不发。";_refresh();return
				if app.start_gather_encounter(self,ticket):return
				message="当前普通遭遇不可用，继续原工作。"
			if elapsed>=task_ms:
				var action=task;var key=task_key;task="";encounter_plan={};page.show()
				if not _ground_current() or not app._wild_slot_current() or _tool_snapshot()!=task_tools:message="工作期间来源/存档/原生产工具改变，未发物。";_refresh()
				else:
					var now=int(Time.get_unix_time_from_system())
					_save(model.gather(app.profile,selected,key,now) if action=="gather" else model.process_cargo(app.profile,now))
	var wp=w._plane.position+w._xy(worker)*w._camera_scale();var sp=w._plane.position+w._xy(shop)*w._camera_scale()
	h._bounds(sign,wp.x-65,wp.y-40,130,28);h._bounds(processor_sign,sp.x-65,sp.y-40,130,28)
	sign.text="◇ "+model.raw[selected].name+" · 本机";sign.visible=not page.visible and ((walk_target=="gather" and not _at(shop)) or _at(worker));processor_sign.visible=not page.visible and ((walk_target=="process" and not _at(worker)) or _at(shop))
	ground_health.visible=task!="" and not page.visible
	if ground_health.visible:
		var at=wp if task=="gather" else sp;h._bounds(ground_health,at.x-45,at.y-53,90,9);ground_health.value=100-meter.value if task=="gather" else meter.value
	var timestamp=int(Time.get_unix_time_from_system())
	if timestamp!=last_tick:last_tick=timestamp;_refresh()
