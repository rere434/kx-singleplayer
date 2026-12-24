extends VBoxContainer
## Small source-quest tracker, suitable for world HUD. Independent of the authored four-region quest.
signal hunt_start_requested(quest)
var hunt
const Registry=preload("res://quests/hunt3557/registry.gd")
var collections:Array=[]
var hunt_entries:Array=[]
func hunt_ids()->Array:return hunt_entries.map(func(r):return r.id)
func is_collection(id:String)->bool:return collections.any(func(r):return r.id==id)
func hunt_title(id:String)->String:
	for r in hunt_entries:
		if r.id==id:return r.title
	return id
var hunt_id:="3557"
var _hunts:Dictionary={}
var local_routes
var newplayer
var _track_hunt=false
var _hunt_msg=""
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
var dialogue
var dialogue_page
var story_kind="story"
func _active_story():return dialogue if story_kind=="3603" else story
func _active_story_page():return dialogue_page if story_kind=="3603" else story_page
var overview
var glowcat
var npc_dispatch
var multi_hunt
var cultivation_story
var school_hearts
var cultivation_followup
var tower_entry
var school_park
var bulk_quests
var story_writer:Callable
var depot_writer:Callable
var story_level_step:int=100
var story_routing=false
var _track_story=false
var _story_here={"map":"","npc":"","cell":Vector2i(-1,-1)}
func setup(local_source:String,p:Dictionary,w,clue=null)->void:
	world=w;skin.root=local_source;model.setup(local_source,p,clue)
	collections=Registry.load_rows();hunt_entries=Registry.all_hunts(collections)
	name="QuestJournalHost";mouse_filter=Control.MOUSE_FILTER_IGNORE;add_theme_constant_override("separation",0)
	var row=HBoxContainer.new();row.mouse_filter=Control.MOUSE_FILTER_IGNORE;row.add_theme_constant_override("separation",4);add_child(row)
	_title=Button.new();_title.name="OpenQuestJournal";_title.text="任务追踪";_title.tooltip_text="打开任务列表［Alt+Q］";_title.accessibility_name="打开任务列表";_title.flat=true
	var tx=skin.image("tasktrackingtitle")
	if tx!=null:
		_title.text="";_title.icon=tx;_title.expand_icon=true;_title.icon_alignment=HORIZONTAL_ALIGNMENT_LEFT
	_title.custom_minimum_size=Vector2(94,25);row.add_child(_title);_title.pressed.connect(open_main_journal)
	step_btn=Button.new();step_btn.name="TrackContinue";step_btn.text="继续";step_btn.accessibility_name="继续任务寻路";step_btn.custom_minimum_size=Vector2(45,23);step_btn.tooltip_text="在当前地图步行到目标，不远程交付"
	tx=skin.image("mcontinuebtnnormal")
	if tx!=null:
		step_btn.text="";step_btn.icon=tx;step_btn.flat=true;step_btn.expand_icon=true
	row.add_child(step_btn);step_btn.pressed.connect(func():
		if _track_hunt:_hunt_go()
		elif _track_story and _active_story()!=null:_story_go()
		else:_route(model.current_id(),false))
	track=Label.new();track.mouse_filter=Control.MOUSE_FILTER_IGNORE;track.add_theme_font_size_override("font_size",13);track.add_theme_constant_override("outline_size",3);track.add_theme_color_override("font_outline_color",Color("#281b15"));track.add_theme_color_override("font_color",Color("#fff3c3"));track.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS;add_child(track)
	page=Page.new();page.name="OriginalQuestJournal";page.visible=false;add_child(page);page.setup(model,skin,can_route)
	page.hunt_picked.connect(_pick_hunt);page.open_hunt.connect(open_hunt_journal);page.hunt_route.connect(_hunt_go);page.hunt_act.connect(_hunt_act)
	page.open_story.connect(open_story_journal)
	page.navigate.connect(func(id:String):_route(id,true))
	local_routes=preload("res://quests/local_routes/tab.gd").new();local_routes.name="LocalRoutes";add_child(local_routes);local_routes.setup(self,page);page.other_tab_entered.connect(local_routes.on_other_tab)
	newplayer=preload("res://quests/newplayer/page.gd").new();newplayer.name="BeginnerRoutes";add_child(newplayer);newplayer.setup(self,page)
	if world.has_signal("quest_journal_requested") and not world.quest_journal_requested.is_connected(open_main_journal):world.quest_journal_requested.connect(open_main_journal)
	# Restore the rewarding trail's tracker on reload only when the player actually accepted it.
	if model.profile.has("source_story_contract"):
		_ensure_story();_track_story=true
	var dlg=model.profile.get("native_dialogue_3603",{})
	if dlg is Dictionary and dlg.get("phase")==1:
		_ensure_dialogue();story_kind="3603";_track_story=true;story_routing=true
	var preferred="";var restore=hunt_ids();restore.reverse()
	for id in restore:
		var saved=model.profile.get(("native_patrol_" if id in ["3606","3607"] else "native_hunt_")+id,{})
		if saved is Dictionary and saved.get("accepted")==true:
			hunt_id=id;_ensure_hunt()
			if preferred.is_empty():preferred=id
			if not hunt.src.data.is_empty():
				var xy:Vector2i=hunt.src.data.target
				if world.state().get("cell",[])==[xy.x,xy.y]:preferred=id;break
	if not preferred.is_empty() and not story_routing:hunt_id=preferred;_ensure_hunt();_track_hunt=true
	_sync(true)
func attach_task_overview(app)->void:
	glowcat=preload("res://quests/glowcat/panel.gd").new();add_child(glowcat);glowcat.setup(self,app)
	npc_dispatch=preload("res://quests/handoff/panel.gd").new();add_child(npc_dispatch);npc_dispatch.setup(self,app)
	multi_hunt=preload("res://quests/multi_hunt/panel.gd").new();add_child(multi_hunt);multi_hunt.setup(self,app)
	cultivation_story=preload("res://quests/cultivation_story/panel.gd").new();add_child(cultivation_story);cultivation_story.setup(self,app)
	school_hearts=preload("res://quests/school_hearts/panel.gd").new();add_child(school_hearts);school_hearts.setup(self,app)
	cultivation_followup=preload("res://quests/cultivation_followup/panel.gd").new();add_child(cultivation_followup);cultivation_followup.setup(self,app)
	tower_entry=preload("res://quests/tower_entry/panel.gd").new();add_child(tower_entry);tower_entry.setup(self,app)
	school_park=preload("res://quests/school_park/panel.gd").new();add_child(school_park);school_park.setup(self,app)
	bulk_quests=preload("res://quests/bulk_native/panel.gd").new();add_child(bulk_quests);bulk_quests.setup(self,app)
	overview=preload("res://app/task_overview.gd").new();add_child(overview);overview.setup(self,app)
	var back=page._button("任务总览",12,459,120,32,func():page.hide();open_main_journal())
	back.name="BackToTaskOverview";page.status_note.position.x=140;page.status_note.size.x=520
func open_main_journal()->void:
	if is_instance_valid(npc_dispatch):npc_dispatch.cancel()
	if is_instance_valid(multi_hunt):multi_hunt.cancel()
	if is_instance_valid(cultivation_story):cultivation_story.cancel()
	if is_instance_valid(school_hearts):school_hearts.cancel()
	if is_instance_valid(cultivation_followup):cultivation_followup.cancel()
	if is_instance_valid(tower_entry):tower_entry.cancel()
	if is_instance_valid(school_park):school_park.cancel()
	if is_instance_valid(bulk_quests):bulk_quests.cancel()
	if not is_instance_valid(overview):open_journal();return
	if get_viewport().gui_get_focus_owner() is LineEdit:return
	if overview.visible:overview.hide();return
	if page.visible:page.hide()
	if is_instance_valid(story_page):story_page.hide()
	if is_instance_valid(dialogue_page):dialogue_page.hide()
	overview.open()
func open_clues()->void:
	if is_instance_valid(npc_dispatch):npc_dispatch.cancel()
	if is_instance_valid(multi_hunt):multi_hunt.cancel()
	if is_instance_valid(cultivation_story):cultivation_story.cancel()
	if is_instance_valid(school_hearts):school_hearts.cancel()
	if is_instance_valid(cultivation_followup):cultivation_followup.cancel()
	if is_instance_valid(tower_entry):tower_entry.cancel()
	if is_instance_valid(school_park):school_park.cancel()
	if is_instance_valid(bulk_quests):bulk_quests.cancel()
	_track_hunt=false;_track_story=false;story_routing=false;_last=""
	page.show_journal();_sync(true)
func can_route()->bool:
	if not is_instance_valid(world) or model.current_id().is_empty() or not world.has_method("navigate_source_quest"):return false
	var w:Dictionary=world.state()
	return w.get("external",false) and w.get("source","")==skin.root and w.get("map","")==model.logic.cfg.get("physical_map") and not w.get("engaged",false)
func open_journal()->void:
	if not is_instance_valid(page) or not is_inside_tree():return
	if get_viewport().gui_get_focus_owner() is LineEdit:return
	if page.visible:page.hide()
	elif _track_hunt:open_hunt_journal()
	else:page.show_journal()
func _route(id:String,from_page:bool)->void:
	if id.is_empty() or id!=model.current_id() or not can_route():return
	_track_hunt=false;_track_story=false;story_routing=false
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
	if _track_hunt and hunt!=null:
		_hunt_sync();return
	var f=int(model.phase());var can=can_route();var logic=_active_story();var state:Dictionary=logic.status(model.profile) if _track_story and logic!=null else {}
	var k=str([f,can,_warn,state.get("stage"),_track_story,story_kind])
	if not state.is_empty():
		if not force and k==_last:return
		_last=k;step_btn.disabled=not _story_can_route();var d:Dictionary=state.get("destination",{})
		track.text=("强盗对话" if story_kind=="3603" else "剧情")+(" · 已结算" if state.get("done",false) else (" · %s（%d,%d）"%[d.name,d.cell[0],d.cell[1]] if not d.is_empty() else " · 原资料未就绪"))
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
		open_main_journal();get_viewport().set_input_as_handled()


func _ensure_story()->void:
	if story!=null:return
	story=preload("res://game/story_contract.gd").new();story.load_local(skin.root,story_level_step)
	story_page=preload("res://app/story_contract_page.gd").new();story_page.name="RewardingStory";story_page.visible=false;add_child(story_page)
	story_page.setup(story,model.profile,skin,_story_can_route,_story_at_npc)
	var back=story_page._btn("任务总览",172,385,100,func():story_page.hide();open_main_journal());back.name="StoryBackOverview"
	story_page.route.connect(_story_go);story_page.confirm.connect(_story_confirm)
func _ensure_dialogue()->void:
	if dialogue!=null:
		if not dialogue.current():dialogue.load_local(skin.root,story_level_step)
		return
	dialogue=preload("res://quests/dialogue/robber.gd").new();dialogue.load_local(skin.root,story_level_step)
	dialogue_page=preload("res://app/story_contract_page.gd").new();dialogue_page.name="RewardingRobberDialogue";dialogue_page.visible=false;add_child(dialogue_page)
	dialogue_page.setup(dialogue,model.profile,skin,_story_can_route,_story_at_npc)
	var back=dialogue_page._btn("任务总览",172,385,100,func():dialogue_page.hide();open_main_journal());back.name="DialogueBackOverview"
	dialogue_page.route.connect(_story_go);dialogue_page.confirm.connect(_story_confirm)
func _choose_story(kind:String)->void:
	if is_instance_valid(npc_dispatch):npc_dispatch.cancel()
	if is_instance_valid(multi_hunt):multi_hunt.cancel()
	if is_instance_valid(cultivation_story):cultivation_story.cancel()
	if is_instance_valid(school_hearts):school_hearts.cancel()
	if is_instance_valid(cultivation_followup):cultivation_followup.cancel()
	if is_instance_valid(tower_entry):tower_entry.cancel()
	if is_instance_valid(school_park):school_park.cancel()
	if is_instance_valid(bulk_quests):bulk_quests.cancel()
	if is_instance_valid(local_routes):local_routes.on_other_tab()
	_track_hunt=false;_track_story=true;story_kind=kind
	_story_here={"map":"","npc":"","cell":Vector2i(-1,-1)}
	if is_instance_valid(story_page):story_page.hide()
	if is_instance_valid(dialogue_page):dialogue_page.hide()
	if kind=="3603":_ensure_dialogue()
	else:_ensure_story()
	page.hide();_sync(true)
func open_dialogue_journal()->void:
	_choose_story("3603");story_routing=false;dialogue_page.open(false)
func open_story_journal()->void:
	_choose_story("story");story_routing=false;story_page.open(false)
func open_story_here(map_id:String,npc:String,cell:Vector2i,kind:String="story")->void:
	_choose_story(kind);_story_here={"map":map_id,"npc":npc,"cell":cell}
	_active_story_page().open(true)
func show_story_if_routed(map_id:String,npc:String,cell:Vector2i)->bool:
	var logic=_active_story()
	if not story_routing or logic==null:return false
	var st=logic.status(model.profile)
	if not st.ok or st.done or st.destination.id!=npc or st.destination.map!=map_id or st.destination.cell!=[cell.x,cell.y]:return false
	open_story_here(map_id,npc,cell,story_kind);return true
func _story_can_route()->bool:
	var logic=_active_story()
	if logic==null or not is_instance_valid(world):return false
	var s=logic.status(model.profile);var w:Dictionary=world.state()
	return s.ok and not s.done and not s.has("blocked") and w.get("external",false) and w.get("source","")==skin.root and w.get("map","")==logic.PHYSICAL and not w.get("engaged",false)
func _story_at_npc()->bool:
	if not _story_can_route() or not world.can_talk_source_quest():return false
	var d:Dictionary=_active_story().status(model.profile).destination;var w:Dictionary=world.state()
	return _story_here.map==d.map and _story_here.npc==d.id and _story_here.cell==Vector2i(d.cell[0],d.cell[1]) and w.get("poi_domain","")==d.map and w.get("poi_npc_id","")==d.id and w.get("poi_cell",[])==d.cell
func _story_go()->void:
	if not _story_can_route():return
	var logic=_active_story();var pg=_active_story_page()
	if story_kind=="3603" and not logic.current():
		pg.toast="原资料或规则已变化；重新打开该委托核验。";pg.refresh();return
	var d:Dictionary=logic.status(model.profile).destination
	if not world.navigate_source_quest(d.map,d.id,Vector2i(d.cell[0],d.cell[1])):
		pg.toast="原图NPC路标不一致、未就绪或无可达路径，没有移动。";pg.refresh();return
	story_routing=true;pg.hide()
func _story_confirm(phase:int)->void:
	var logic=_active_story();var pg=_active_story_page()
	if not is_instance_valid(pg) or not pg.visible or not _story_at_npc():
		if is_instance_valid(pg):pg.toast="需要本人到达对应NPC身边。";pg.refresh()
		return
	var r=logic.advance(model.profile,world.state(),_story_here.map,_story_here.npc,_story_here.cell,phase,story_writer)
	pg.toast=r.message;_sync(true)
	if r.ok:
		# Both halves of 3603 are independent visible F contacts, even at the same NPC.
		story_routing=story_kind=="3603" and phase==0
		if story_kind=="3603":
			_story_here={"map":"","npc":"","cell":Vector2i(-1,-1)};pg.at_desk=false
	pg.refresh()

func hunt_for(id:String):
	if id not in hunt_ids():return null
	if not _hunts.has(id):
		var q=preload("res://quests/cave_patrol/quest.gd").new(id) if id in ["3606","3607"] else preload("res://quests/hunt3557/quest.gd").new(id);q.load_local(skin.root,story_level_step);_hunts[id]=q
	elif is_collection(id) and not _hunts[id].current() and _hunts[id]._active==null:
		_hunts[id].load_local(skin.root,story_level_step)
	return _hunts[id]
func _ensure_hunt()->void:
	if hunt_id not in hunt_ids():
		var ids=hunt_ids();hunt_id=ids[0] if not ids.is_empty() else ""
	hunt=hunt_for(hunt_id)
func _pick_hunt(id:String)->void:
	if id not in hunt_ids():return
	hunt_id=id;_ensure_hunt();_hunt_msg="";_last="";_hunt_sync()
func open_hunt_journal()->void:
	if is_instance_valid(npc_dispatch):npc_dispatch.cancel()
	if is_instance_valid(multi_hunt):multi_hunt.cancel()
	if is_instance_valid(cultivation_story):cultivation_story.cancel()
	if is_instance_valid(school_hearts):school_hearts.cancel()
	if is_instance_valid(cultivation_followup):cultivation_followup.cancel()
	if is_instance_valid(tower_entry):tower_entry.cancel()
	if is_instance_valid(school_park):school_park.cancel()
	if is_instance_valid(bulk_quests):bulk_quests.cancel()
	if is_instance_valid(local_routes):local_routes.on_other_tab()
	_ensure_hunt();_track_hunt=true;story_routing=false
	if not page.visible:page.show_journal()
	page.tab="hunt";_hunt_msg="";_last="";_hunt_sync()
func show_hunt_here(logical:String,npc:String,cell:Vector2i)->bool:
	if logical=="10089" and npc=="4176":
		# This NPC also serves the pearl story. Only handle F when a patrol route is selected.
		if story_routing or not _track_hunt or hunt_id not in ["3606","3607"] or not is_instance_valid(world) or not world.can_talk_source_quest():return false
		_ensure_hunt()
		if hunt.src.data.is_empty() or not hunt.at_npc(world.state()) or hunt.src.data.npc.cell!=[cell.x,cell.y]:return false
		open_hunt_journal();return true
	if logical!="10089" or npc!="4180" or not is_instance_valid(world) or not world.can_talk_source_quest():return false
	var previous=hunt_id;var choices=[]
	if is_collection(previous):choices.append(previous)
	# Explicitly selected collection comes first. Otherwise present the player's
	# already accepted collection, followed by ordinary available entries.
	# Never treat an enemy at the shared (51,61) site as another contract.
	for item in collections:
		var id=item.id
		var st=model.profile.get("native_hunt_"+id,{})
		if st is Dictionary and st.get("accepted")==true and id not in choices:choices.append(id)
	for item in collections:
		var id=item.id
		if id not in choices:choices.append(id)
	for id in choices:
		hunt_id=id;_ensure_hunt()
		if not hunt.src.data.is_empty() and hunt.at_npc(world.state()) and hunt.src.data.npc.cell==[cell.x,cell.y]:
			open_hunt_journal();return true
	hunt_id=previous;_ensure_hunt();return false
func _hunt_sync()->void:
	if hunt==null or not is_instance_valid(world):return
	var w:Dictionary=world.state();var st:Dictionary=hunt.status(model.profile)
	var can_walk=st.ok and st.mode!="done" and str(st.get("blocked","")).is_empty() and hunt._world_ok(w) and world.is_reachable_cell(hunt.src.data.target)
	var atnpc=hunt.at_npc(w) and world.can_talk_source_quest();var atsite=hunt.at_target(w)
	track.text=("%s · %d/%d · %s"%[hunt._short(),int(st.quantity),int(hunt.src.data.needed),hunt.src.data.npc.name if st.mode!="hunt" else hunt.src.data.enemy]) if st.ok else "洞窟任务 · 原资料缺失"
	track.tooltip_text=track.text;step_btn.disabled=not can_walk
	if page.visible and page.tab=="hunt":
		var key=str([hunt_id,st,w.map,can_walk,atnpc,atsite,_hunt_msg,hunt_start_requested.has_connections()])
		if key!=_last:_last=key;page.show_hunt_data(st,hunt.src,w,atnpc,atsite,can_walk,hunt_start_requested.has_connections(),_hunt_msg)
func _hunt_go()->void:
	if hunt==null or not is_instance_valid(world):return
	if hunt.route(world,model.profile):page.hide();_hunt_msg=""
	else:_hunt_msg="先到对应洞窟；未知地图或不可达格不寻路。";_last="";_hunt_sync()
func _hunt_act()->void:
	if hunt==null or not is_instance_valid(world) or not page.visible or page.tab!="hunt" or page.hunt_action.disabled:return
	var w:Dictionary=world.state();var st:Dictionary=hunt.status(model.profile)
	if not st.ok:return
	if st.mode=="done" or not str(st.get("blocked","")).is_empty():return
	if st.mode=="hunt":
		if hunt.at_target(w) and hunt_start_requested.has_connections():
			page.hide();hunt_start_requested.emit(hunt)
		return
	if not world.can_talk_source_quest():return
	var r=hunt.talk(model.profile,w,st.mode,story_writer);_hunt_msg=str(r.message);_last="";_hunt_sync()

func show_local_route_here(map_id:String,npc:String,cell:Vector2i)->bool:
	return is_instance_valid(local_routes) and local_routes.from_here(map_id,npc,cell)

func open_newplayer()->void:
	if is_instance_valid(npc_dispatch):npc_dispatch.cancel()
	if is_instance_valid(multi_hunt):multi_hunt.cancel()
	if is_instance_valid(cultivation_story):cultivation_story.cancel()
	if is_instance_valid(school_hearts):school_hearts.cancel()
	if is_instance_valid(cultivation_followup):cultivation_followup.cancel()
	if is_instance_valid(tower_entry):tower_entry.cancel()
	if is_instance_valid(school_park):school_park.cancel()
	if is_instance_valid(bulk_quests):bulk_quests.cancel()
	if is_instance_valid(newplayer):newplayer.open_guide()
func show_newplayer_here(logical:String,npc:String,cell:Vector2i)->bool:
	return is_instance_valid(newplayer) and newplayer.here(logical,npc,cell)
