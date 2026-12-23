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
	row.add_child(step_btn);step_btn.pressed.connect(func():_route(model.current_id(),false))
	track=Label.new();track.mouse_filter=Control.MOUSE_FILTER_IGNORE;track.add_theme_font_size_override("font_size",13);track.add_theme_constant_override("outline_size",3);track.add_theme_color_override("font_outline_color",Color("#281b15"));track.add_theme_color_override("font_color",Color("#fff3c3"));track.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS;add_child(track)
	page=Page.new();page.name="OriginalQuestJournal";page.visible=false;add_child(page);page.setup(model,skin,can_route)
	page.navigate.connect(func(id:String):_route(id,true))
	if world.has_signal("quest_journal_requested") and not world.quest_journal_requested.is_connected(open_journal):world.quest_journal_requested.connect(open_journal)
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
	var f=int(model.phase());var can=can_route();var k=str([f,can,_warn])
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
