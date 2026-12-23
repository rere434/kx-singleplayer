extends Node
## Mounts in the existing paper journal; does not create a different task window or an economy.
const Catalog=preload("res://quests/local_routes/catalog.gd")
const Progress=preload("res://quests/local_routes/progress.gd")
const FILTERS=["practice","missing","other","owned","candidate"]
const TITLES=["可走·仅试玩","缺原资料","只读·其余","已有专线","候选·待证"]
var journal
var page
var cat=Catalog.new()
var progress=Progress.new()
var ready_catalog=false
var worker:Thread
var toggle:CheckBox
var group:OptionButton
var query:LineEdit
var nav:Button
var act:Button
var refresh_btn:Button
var launch:Button
var shown:Array=[]
var selected:=""
var routing:=""
var contact:Dictionary={}
var message:=""
var initialized=false
var clock=0.0
func setup(j,p)->void:
	journal=j;page=p;progress.load_policy()
	launch=p._button("图上委托",445,8,84,27,open_catalog);launch.name="OpenLocalRoutes";launch.add_theme_font_size_override("font_size",13)
	group=OptionButton.new();group.name="RouteGroups";p._place(group,47,36,153,28)
	for s in TITLES:group.add_item(s)
	group.item_selected.connect(func(_i):_list())
	refresh_btn=p._button("重读",204,36,61,27,rescan)
	query=LineEdit.new();query.name="RouteSearch";query.placeholder_text="查编号或任务名";p._place(query,50,379,213,29);query.text_changed.connect(func(_v):_list())
	toggle=CheckBox.new();toggle.name="OptInRoute";toggle.text="本地试玩（无原奖）";p._ink(toggle);p._place(toggle,46,412,220,28);toggle.toggled.connect(func(on):
		if not on:routing="";contact.clear()
		_detail())
	nav=p._button("走到NPC",281,412,112,32,go);act=p._button("现场对话",399,412,153,32,advance)
	nav.name="RouteGo";act.name="RouteAction"
	page.listing.item_selected.connect(func(i):
		if page.tab=="routes" and i>=0 and i<shown.size():
			selected=shown[i];contact.clear();routing="";message="";_detail())
	initialized=true;on_other_tab();set_process(true)
func on_other_tab()->void:
	if not initialized:return
	for c in [group,query,nav,act,refresh_btn,toggle]:c.hide()
	page.listing.size=Vector2(217,331);page.code.show();page.footer.show()
	contact.clear();routing=""
func _exit_tree()->void:
	if worker!=null:worker.wait_to_finish();worker=null
func rescan()->void:
	if worker!=null:return
	routing="";contact.clear();ready_catalog=false;message="正在只读整理两份任务表、地图和NPC。"
	cat=Catalog.new();progress.load_policy()
	_list()
	if OS.has_feature("web") and not OS.has_feature("threads"):
		call_deferred("_read_single");return
	worker=Thread.new()
	if worker.start(cat.read_local.bind(journal.skin.root))!=OK:
		worker=null;call_deferred("_read_single")
func _read_single()->void:
	if not is_instance_valid(journal):return
	cat.read_local(journal.skin.root);_ready_data()
func _ready_data()->void:
	ready_catalog=true
	message=""
	if not cat.warnings.is_empty():message="资料提示："+str(cat.warnings[0])
	if is_instance_valid(page) and page.tab=="routes":_list()
func open_catalog()->void:
	journal._track_hunt=false;journal._track_story=false;journal.story_routing=false
	if not page.visible:page.show_journal()
	page.tab="routes";page.selected={};page._choices.clear()
	for c in [page.code,page.footer,page.accept_go,page.continue_go,page.hunt_go,page.hunt_action]:c.hide()
	for c in [group,query,nav,act,refresh_btn,toggle]:c.show()
	page.listing.size=Vector2(217,307)
	for k in page.pages:page.pages[k].modulate=Color(.8,.79,.8)
	if not ready_catalog and worker==null:rescan()
	else:_list()
func _list()->void:
	if not initialized or page.tab!="routes":return
	page.listing.clear();shown.clear()
	if not ready_catalog:
		page.quest_name.text="◆  本机原图委托";page.info.text="正在读本机原表……";page.goal.text="";page.prize.text="";page.status_note.text=message;nav.disabled=true;act.disabled=true;return
	var which:int=group.selected;var key=FILTERS[which];var needle=query.text.strip_edges().to_lower()
	for i in TITLES.size():group.set_item_text(i,"%s %d"%[TITLES[i],int(cat.metrics.get(FILTERS[i],0))])
	for id in cat.by_status.get(key,[]):
		var r:Dictionary=cat.rows[id]
		if not needle.is_empty() and not (id.contains(needle) or str(r.name).to_lower().contains(needle)):continue
		shown.append(id);var ph:int=progress.phase(journal.model.profile,r) if key=="practice" else 0
		page.listing.add_item(("%s "%["✓" if ph==2 else ("●" if ph==1 else "!")]) +id+" "+r.name if ph!=0 else id+" "+r.name)
	if selected not in shown:selected=shown[0] if not shown.is_empty() else ""
	if selected!="":page.listing.select(shown.find(selected));page.listing.ensure_current_is_visible()
	_detail()
func row()->Dictionary:return cat.rows.get(selected,{}) if ready_catalog else {}
func _dest(r:Dictionary)->Dictionary:
	var ph:int=progress.phase(journal.model.profile,r)
	return r.start if ph==0 else (r.end if ph==1 else {})
func _world_here(r:Dictionary,n:Dictionary)->bool:
	return not n.is_empty() and journal.world.can_talk_source_quest() and progress.at(r,progress.phase(journal.model.profile,r),journal.world.state(),journal.skin.root,n)
func _detail()->void:
	if not initialized or page.tab!="routes" or not ready_catalog:return
	var r=row();nav.disabled=true;act.disabled=true;act.text="现场对话"
	var totals="本机共 %d 项；两端可核验 %d 条。"%[int(cat.metrics.get("distinct",0)),int(cat.metrics.get("practice",0))]
	if r.is_empty():
		page.quest_name.text="◆  没有匹配委托";page.info.text="可切换分类或修改编号/名称搜索。";page.goal.text="";page.prize.text="";page.status_note.text=message if message!="" else totals;return
	page.quest_name.text="◆  "+r.name;page.info.text=journal.model.clean(r.body)
	page.goal.text=journal.model.clean_goal(r.goal)+"\n"+r.reason;page.prize.text=journal.model.clean(r.prize)+"\n原表参考，本地路线不发经验、元婴、金钱或物品。"
	if r.status!="practice":page.status_note.text=str(r.book)+" · "+r.id+" · "+str(r.reason);return
	var ph:int=progress.phase(journal.model.profile,r);var dest:Dictionary=_dest(r);var w:Dictionary=journal.world.state()
	if not dest.is_empty():
		var live=bool(w.get("external")) and w.get("map")==r.physical and not w.get("engaged") and w.get("source")==journal.skin.root
		var ok=progress.policy_error=="" and progress.policy.enabled and toggle.button_pressed
		nav.disabled=not live or not ok or not journal.world.is_reachable_cell(Vector2i(dest.cell[0],dest.cell[1]))
		act.disabled=not ok or contact!=dest or not _world_here(r,dest)
		act.text="当面接话" if ph==0 else "当面传话"
		page.goal.text=journal.model.clean_goal(r.goal)+"\n下一站：%s（%d,%d），逻辑图 %s／%s；普通步行到场按 F。"%[dest.name,dest.cell[0],dest.cell[1],dest.map,r.physical]
	elif ph==2:page.goal.text="此路线已在本机传过话，下次打开不会再结算。"
	else:page.goal.text="任务表或存档记录已变化，旧收据保留但不推进。"
	var limit="原表 %s～%s 级、前置 %s、服务器标志4979未核验，仅可显式重走。"%[r.min,r.max,r.pre]
	page.status_note.text=message if message!="" else (progress.policy_error if not progress.policy_error.is_empty() else (totals+" "+limit))
func go()->void:
	var r=row();if r.is_empty() or nav.disabled or page.tab!="routes":return
	var d=_dest(r);if d.is_empty():return
	contact.clear();routing=""
	if journal.world.navigate_source_quest(d.map,d.id,Vector2i(d.cell[0],d.cell[1])):
		routing=r.id;page.hide()
	else:message="原格当前不可达或原 NPC 无法核正。";_detail()
func from_here(map:String,npc:String,cell:Vector2i)->bool:
	if not initialized or not ready_catalog or routing.is_empty() or routing!=selected or not toggle.button_pressed:return false
	var r=row();if r.is_empty():return false
	var d=_dest(r)
	if d.is_empty() or d.map!=map or d.id!=npc or d.cell!=[cell.x,cell.y] or not _world_here(r,d):return false
	var keep=selected
	open_catalog();selected=keep;routing=keep;contact=d.duplicate(true);_detail();return true
func advance()->void:
	var r=row();if not page.visible or page.tab!="routes" or r.is_empty() or act.disabled or not _world_here(r,contact):return
	if not cat.is_current(r):
		message="原资料已经变化，请重读资料再到场；旧进度未改。";routing="";contact.clear();_detail();return
	var ph:int=progress.phase(journal.model.profile,r)
	message=progress.advance(journal.model.profile,r,journal.world.state(),journal.skin.root,contact,ph,toggle.button_pressed,journal.story_writer)
	contact.clear();routing="";_list()
func _process(dt:float)->void:
	if worker!=null and not worker.is_alive():
		worker.wait_to_finish();worker=null;_ready_data()
	clock+=dt
	if clock>.35:
		clock=0.
		if ready_catalog and page.visible and page.tab=="routes":_detail()
