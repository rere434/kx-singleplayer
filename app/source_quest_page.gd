extends Window
## A genuine map visit is still required; inspecting text does not grant story rewards.
signal changed
const Art=preload("res://app/npc_dialog_art.gd")
var art=Art.new()
var _logic
var _profile:Dictionary={}
var _writer:Callable
var _world
var _map:=""
var _npc:=""
var _cell:=Vector2i(-1,-1)
var _phase:=-1
var _title:Label
var _summary:Label
var _goal:Label
var _source:Label
var _commit:Button
var _hint:Label
var _panel:Panel
var _back:TextureRect
var _details:ScrollContainer
var _more:Button
var _story:Button
var _close:Button
var _body:Control
var _row:HBoxContainer
var _compact:=false
var _design_size:=Vector2i(870,185)
func _label(sz:int,col:String)->Label:
	var n=Label.new();n.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;n.add_theme_font_size_override("font_size",sz);n.add_theme_color_override("font_color",Color(col));return n
func _button(text_:String,node:String,fn:Callable)->Button:
	var n=Button.new();n.text=text_;n.name=node;n.flat=true;n.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND;n.pressed.connect(fn)
	for key in ["font_color","font_focus_color","font_hover_color","font_pressed_color"]:n.add_theme_color_override(key,Color("#833e32") if key=="font_color" else Color("#b64436"))
	n.add_theme_color_override("font_disabled_color",Color("#88735f"));n.add_theme_font_size_override("font_size",14);n.add_theme_constant_override("icon_max_width",19);return n
func _ready()->void:
	title="NPC 交谈";visible=false;exclusive=true;transient=true;borderless=true;unresizable=true;transparent=true;transparent_bg=true
	close_requested.connect(hide);window_input.connect(func(e):
		if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_ESCAPE:hide())
	_panel=Panel.new();add_child(_panel);_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var paper=StyleBoxFlat.new();paper.bg_color=Color("#f3e1c2");paper.border_color=Color("#cd9077");paper.set_border_width_all(2);paper.set_corner_radius_all(12);_panel.add_theme_stylebox_override("panel",paper)
	_back=TextureRect.new();_back.name="SourceDialogFrame";_back.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;_back.stretch_mode=TextureRect.STRETCH_SCALE;_back.mouse_filter=Control.MOUSE_FILTER_IGNORE;_panel.add_child(_back);_back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_body=Control.new();_body.mouse_filter=Control.MOUSE_FILTER_IGNORE;_panel.add_child(_body);_body.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	size_changed.connect(_layout_frame)
	_title=_label(21,"#9a452f");_title.autowrap_mode=TextServer.AUTOWRAP_OFF;_title.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS;_title.size_flags_horizontal=Control.SIZE_EXPAND_FILL;_body.add_child(_title)
	_summary=_label(13,"#7f5950");_summary.autowrap_mode=TextServer.AUTOWRAP_OFF;_summary.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT;_body.add_child(_summary)
	_goal=_label(17,"#773f29");_goal.size_flags_vertical=Control.SIZE_EXPAND_FILL;_body.add_child(_goal)
	_hint=_label(13,"#805846");_body.add_child(_hint)
	_details=ScrollContainer.new();_details.visible=false;_details.size_flags_vertical=Control.SIZE_EXPAND_FILL;_details.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;_body.add_child(_details)
	_source=_label(15,"#663c2d");_source.size_flags_horizontal=Control.SIZE_EXPAND_FILL;_details.add_child(_source)
	_row=HBoxContainer.new();_row.add_theme_constant_override("separation",9);_body.add_child(_row)
	_commit=_button("继续","AdvanceClue",_act);_row.add_child(_commit)
	_story=_button("剧情委托 · 有奖励","OpenRewardStory",_open_story);_row.add_child(_story)
	_more=_button("原表详情","ShowSource",_toggle);_row.add_child(_more)
	_close=_button("×","CloseTalk",hide);_close.accessibility_name="关闭交谈";_close.tooltip_text="回到地图［Esc］";_panel.add_child(_close);_close.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT);_close.offset_left=-33;_close.offset_right=-4;_close.offset_top=4;_close.offset_bottom=30
func _art()->void:
	art.setup(str(_world.state().get("source","")))
	_back.texture=art.tex("bg",3 if _details.visible else 1)
	_commit.icon=art.tex("next");_story.icon=art.tex("task");_more.icon=art.tex("chat");_close.icon=art.tex("close");_close.text="" if _close.icon!=null else "×"
	# No verified portrait key in these NPC records. Never substitute another role's face.
func _place(first:bool)->void:
	var owner_win=get_parent().get_window()
	var v:Vector2i=owner_win.size
	# Headless has no native OS surface; use the existing game viewport design size.
	if v.x<50 or v.y<50:v=Vector2i(1280,760)
	var sz=Vector2i(maxi(260,mini(870,v.x-24)),mini(v.y-24,380 if _details.visible else (215 if v.x<720 else 185)))
	var origin=Vector2i((v.x-sz.x)/2,v.y-sz.y-maxi(8,mini(46,roundi(v.y*0.043))))
	if not owner_win.gui_embed_subwindows:origin+=owner_win.position
	_design_size=sz
	if first:popup(Rect2i(origin,sz))
	else:size=sz;position=origin
	_compact=v.x<720
	_layout_frame()
func _box(node:Control,x:float,y:float,width:float,height:float)->void:
	node.position=Vector2(x,y);node.size=Vector2(maxf(1,width),maxf(1,height))
func _layout_frame()->void:
	if _row==null:return
	var w:float=_design_size.x;var h:float=_design_size.y;var left:=22.0 if w<600 else 52.0
	var right:=left;var avail:=w-right-left
	_summary.visible=w>=660
	var sep:=240.0 if _summary.visible else 0.0
	_box(_title,left,18,avail-sep,31)
	_box(_summary,w-right-sep,18,maxf(1,sep),28)
	_box(_goal,left,48,avail,44 if w>=630 else 62)
	_box(_hint,left,90 if w>=630 else 111,avail,32)
	if _details.visible:_box(_details,left,128,avail,h-185)
	_box(_row,left,h-47,avail,33)
func _toggle()->void:
	_details.visible=not _details.visible;_more.text="收起详情" if _details.visible else "原表详情";_art();_place(false)
func open_for(logic,profile:Dictionary,world,logical_id:String,npc_id:String,original_cell:Vector2i,persist:Callable=Callable())->void:
	_writer=persist;_logic=logic;_profile=profile;_world=world;_map=logical_id;_npc=npc_id;_cell=original_cell;_hint.text=""
	_details.visible=false;_more.text="原表详情";_art();_refresh();_place(true)
func _identity()->Dictionary:
	if not is_instance_valid(_world) or not _world.can_talk_source_quest() or _logic==null:return {}
	var w:Dictionary=_world.state()
	if _map!="10089" or w.get("map","")!="5topure05-01" or w.get("poi_domain","")!=_map or w.get("poi_npc_id","")!=_npc or w.get("poi_cell",[])!=[_cell.x,_cell.y]:return {}
	for r in _logic.rows.values():
		for key in ["start","end"]:
			var o:Dictionary=r.get(key,{})
			if o.get("id","")==_npc and o.get("map","")==_map and o.get("cell",[])==[_cell.x,_cell.y]:return o
	return {}
func _open_story()->void:
	if _identity().is_empty():return
	var j=_world.find_child("QuestJournalHost",true,false)
	if j!=null and j.has_method("open_story_here"):
		hide();j.open_story_here(_map,_npc,_cell)
func _view()->Dictionary:
	if not is_instance_valid(_world) or not _world.has_method("state") or not _world.has_method("is_reachable_cell") or not _world.is_reachable_cell(_cell):
		return {"ok":false,"code":"world","message":"地图不可用或原格不可达，回到地图后重试。"}
	return _logic.describe(_profile,_world.state(),_map,_npc,_cell)
func _refresh()->void:
	var r=_view();var ident=_identity()
	_story.visible=not ident.is_empty() and _world.find_child("QuestJournalHost",true,false)!=null
	_commit.disabled=not r.ok or not _writer.is_valid();_phase=int(r.get("phase",-1));_commit.text=r.get("button","无可推进线索")
	_summary.text="外观未收录 · 未核实对应立绘或模型"
	_title.text=ident.get("name","原图 NPC")
	if _phase<0:
		_goal.text=str(r.message);_hint.text="地图 %s · (%d, %d)  |  未新建对话或发奖。"%[_map,_cell.x,_cell.y]
		_source.text="未到正确环节，不显示其他人物的任务原文。";return
	_title.text="%s  ·  %s"%[r.npc,r.title]
	_goal.text=str(r.goal)
	_source.text="任务叙述（本机原表，不是逐句NPC台词）：\n%s\n\nQuestinfo.dat · %s · 等级 %d～%d，前置任务 %s。当前等级 %d。\n目标检查：%s\n原表奖励：%s（无奖线索不发放）。"%[r.description,r.quest_id,r.level_min,r.level_max,r.prerequisite,int(_profile.get("level",0)),r.check,r.prize]
	if _hint.text.is_empty():
		_hint.text=r.message if _phase==4 else "无奖线索 %d/4 · 线索耳环 %d 件；与有奖委托独立。"%[mini(4,_phase+1),int(r.earring)]
func _act()->void:
	if _phase<0 or _commit.disabled:return
	var current=_view()
	if not current.ok or current.phase!=_phase:_refresh();return
	var candidate=_profile.duplicate(true)
	var r=_logic.step(candidate,_world.state(),_map,_npc,_cell,_phase)
	_hint.text=str(r.message)
	if r.get("changed",false):
		var saved=_writer.call(candidate) if _writer.is_valid() else {"ok":false}
		if not saved is Dictionary or not saved.get("ok",false):
			_hint.text="线索未存入，原进度未改变，可重试。"+str(saved.get("message","") if saved is Dictionary else "")
			_refresh();return
		_profile.assign(candidate);changed.emit()
	if r.get("next",{}).get("id","")!=_npc and r.get("changed",false):
		_commit.disabled=true;_commit.text="下一位："+str(r.next.name)
		_goal.text=str(r.message)+"\n请回到地图，标出该NPC并实际走过去交谈。"
		# Dialog evidence still describes the step the player just witnessed.
		return
	_refresh()
