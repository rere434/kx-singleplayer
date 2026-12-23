extends VBoxContainer
## Small source-quest tracker, suitable for world HUD. Independent of the authored four-region quest.
const Model=preload("res://app/quest_journal_model.gd")
const LocalSkin=preload("res://app/quest_journal_skin.gd")
const Page=preload("res://app/quest_journal_window.gd")
var model=Model.new()
var skin=LocalSkin.new()
var page
var world
var step_btn:Button
var track:Label
var _title:Button
var _last:=""
var _clock:=0.0
var _warn:=""
var story
var story_page
var story_writer:Callable
var story_level_step:int=100
var story_routing=false
var _track_story=false
var _story_here={"map":"","npc":"","cell":Vector2i(-1,-1)}
func setup(local_source:String,p:Dictionary,w,clue=null)->void:
	world=w;skin.root=local_source;model.setup(local_source,p,clue)
	name="QuestJournalHost";mouse_filter=Control.MOUSE_FILTER_IGNORE;add_theme_constant_override("separation",0)
	var row=HBoxContainer.new();row.mouse_filter=Control.MOUSE_FILTER_IGNORE;row.add_theme_constant_override("separation",4);add_child(row)
	_title=Button.new();_title.name="OpenQuestJournal";_title.text="任务追踪";_title.tooltip_text="打开任务列表［Alt+Q］";_title.accessibility_name="打开任务列表";_title.flat=true
	var tx=skin.image("tasktrackingtitle")
	if tx!=null:
		_title.text="";_title.icon=tx;_title.expand_icon=true;_title.icon_alignment=HORIZONTAL_ALIGNMENT_LEFT
	_title.custom_minimum_size=Vector2(94,25);row.add_child(_title);_title.pressed.connect(open_journal)
	step_btn=Button.new();step_btn.name="TrackContinue";step_btn.text="继续";step_btn.accessibility_name="继续任务寻路";step_btn.custom_minimum_size=Vector2(45,23);step_btn.tooltip_text="在当前地图步行到目标，不远程交付"
	tx=skin.image("mcontinuebtnnormal")
	if tx!=null:
		step_btn.text="";step_btn.icon=tx;step_btn.flat=true;step_btn.expand_icon=true
	row.add_child(step_btn);step_btn.pressed.connect(func():
		if _track_story and story!=null:_story_go()
		else:_route(model.current_id(),false))
	track=Label.new();track.mouse_filter=Control.MOUSE_FILTER_IGNORE;track.add_theme_font_size_override("font_size",13);track.add_theme_constant_override("outline_size",3);track.add_theme_color_override("font_outline_color",Color("#281b15"));track.add_theme_color_override("font_color",Color("#fff3c3"));track.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS;add_child(track)
	page=Page.new();page.name="OriginalQuestJournal";page.visible=false;add_child(page);page.setup(model,skin,can_route)
	page.open_story.connect(open_story_journal)
	page.navigate.connect(func(id:String):_route(id,true))
	if world.has_signal("quest_journal_requested") and not world.quest_journal_requested.is_connected(open_journal):world.quest_journal_requested.connect(open_journal)
	# Restore the rewarding trail's tracker on reload only when the player actually accepted it.
	if model.profile.has("source_story_contract"):
		_ensure_story();_track_story=true
	_sync(true)
func can_route()->bool:
	if not is_instance_valid(world) or model.current_id().is_empty() or not world.has_method("navigate_source_quest"):return false
	var w:Dictionary=world.state()
	return w.get("external",false) and w.get("source","")==skin.root and w.get("map","")==model.logic.cfg.get("physical_map") and not w.get("engaged",false)
func open_journal()->void:
	if not is_instance_valid(page) or not is_inside_tree():return
	if get_viewport().gui_get_focus_owner() is LineEdit:return
	if page.visible:page.hide()
	else:page.show_journal()
func _route(id:String,from_page:bool)->void:
	if id.is_empty() or id!=model.current_id() or not can_route():return
	_track_story=false;story_routing=false
	var d:Dictionary=model.destination()
	if d.is_empty():return
	var ok:bool=world.navigate_source_quest(str(d.map),str(d.id),Vector2i(d.cell[0],d.cell[1]))
	if not ok:
		_warn="未能核对原格或路径，未移动。"
		if from_page:page.status_note.text=_warn
		_sync(true);return
	_warn=""
	if from_page:page.hide()
	_sync(true)
func _sync(force:bool=false)->void:
	if not is_instance_valid(world):return
	var f=int(model.phase());var can=can_route();var state:Dictionary=story.status(model.profile) if _track_story and story!=null else {}
	var k=str([f,can,_warn,state.get("stage"),_track_story])
	if not state.is_empty():
		if not force and k==_last:return
		_last=k;step_btn.disabled=not _story_can_route();var d:Dictionary=state.get("destination",{})
		track.text="剧情 · %s（%d,%d）"%[d.name,d.cell[0],d.cell[1]] if not d.is_empty() else ("剧情 · 三项已结算" if state.get("done") else "剧情 · 原资料未就绪")
		track.tooltip_text=track.text;return
	if not force and k==_last:return
	_last=k;step_btn.disabled=not can
	var d:Dictionary=model.destination()
	track.text=("线索 · %s（%d,%d）"%[d.name,d.cell[0],d.cell[1]]) if not d.is_empty() else ("本地线索已核完" if f==4 else "原任务表未就绪")
	if _warn!="":track.text=_warn
	track.tooltip_text=track.text
	if is_instance_valid(page) and page.visible and page.tab!="archive":page.select_tab(page.tab)
func _process(dt:float)->void:
	_clock+=dt
	if _clock>=.3 and is_instance_valid(page):_clock=0.;_sync()
func _unhandled_key_input(ev:InputEvent)->void:
	if ev is InputEventKey and ev.keycode==KEY_Q and ev.alt_pressed and ev.pressed and not ev.echo and is_visible_in_tree() and is_instance_valid(page):
		open_journal();get_viewport().set_input_as_handled()


func _ensure_story()->void:
	if story!=null:return
	story=preload("res://game/story_contract.gd").new();story.load_local(skin.root,story_level_step)
	story_page=preload("res://app/story_contract_page.gd").new();story_page.name="RewardingStory";story_page.visible=false;add_child(story_page)
	story_page.setup(story,model.profile,skin,_story_can_route,_story_at_npc)
	story_page.route.connect(_story_go);story_page.confirm.connect(_story_confirm)
func open_story_journal()->void:
	_ensure_story();_track_story=true;_sync(true);page.hide();story_page.open(false)
func open_story_here(map_id:String,npc:String,cell:Vector2i)->void:
	_ensure_story();_track_story=true;_sync(true);_story_here={"map":map_id,"npc":npc,"cell":cell}
	story_page.open(true)
func show_story_if_routed(map_id:String,npc:String,cell:Vector2i)->bool:
	if not story_routing or story==null:return false
	var st=story.status(model.profile)
	if not st.ok or st.done or st.destination.id!=npc or st.destination.map!=map_id or st.destination.cell!=[cell.x,cell.y]:return false
	open_story_here(map_id,npc,cell);return true
func _story_can_route()->bool:
	if story==null or not is_instance_valid(world):return false
	var s=story.status(model.profile);var w:Dictionary=world.state()
	return s.ok and not s.done and not s.has("blocked") and w.get("external",false) and w.get("source","")==skin.root and w.get("map","")==story.PHYSICAL and not w.get("engaged",false)
func _story_at_npc()->bool:
	if not _story_can_route() or not world.can_talk_source_quest():return false
	var d:Dictionary=story.status(model.profile).destination;var w:Dictionary=world.state()
	return _story_here.map==d.map and _story_here.npc==d.id and _story_here.cell==Vector2i(d.cell[0],d.cell[1]) and w.get("poi_domain","")==d.map and w.get("poi_npc_id","")==d.id and w.get("poi_cell",[])==d.cell
func _story_go()->void:
	if not _story_can_route():return
	var d:Dictionary=story.status(model.profile).destination
	if not world.navigate_source_quest(d.map,d.id,Vector2i(d.cell[0],d.cell[1])):
		story_page.toast="原图NPC路标不一致、未就绪或无可达路径，没有移动。";story_page.refresh();return
	story_routing=true;story_page.hide()
func _story_confirm(phase:int)->void:
	if not _story_at_npc():
		story_page.toast="需要本人到达对应NPC身边。";story_page.refresh();return
	var r=story.advance(model.profile,world.state(),_story_here.map,_story_here.npc,_story_here.cell,phase,story_writer)
	story_page.toast=r.message;_sync(true)
	# If pickup and hand-in do not share an NPC, a fresh walk+F is mandatory.
	if r.ok:story_routing=false
	story_page.refresh()
