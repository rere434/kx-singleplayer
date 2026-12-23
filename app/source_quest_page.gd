extends AcceptDialog
## Opens only from the original NPC interaction in the world. No independent completion/teleport button.
signal changed
var _logic
var _profile:Dictionary={}
var _world
var _map:=""
var _npc:=""
var _cell:=Vector2i(-1,-1)
var _phase:=-1
var _title:Label
var _summary:Label
var _goal:Label
var _source:TextEdit
var _commit:Button
var _hint:Label

func _label(size_:int,color_:Color)->Label:
	var l=Label.new();l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;l.add_theme_font_size_override("font_size",size_);l.modulate=color_;return l
func _ready()->void:
	title="原版任务线索 · 耳环的下落";exclusive=true;min_size=Vector2i(460,330)
	get_ok_button().text="回到地图"
	var scroll=ScrollContainer.new();scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;add_child(scroll)
	var v=VBoxContainer.new();v.size_flags_horizontal=Control.SIZE_EXPAND_FILL;v.add_theme_constant_override("separation",9);scroll.add_child(v)
	_title=_label(24,Color("#f5d99c"));v.add_child(_title)
	_summary=_label(15,Color("#a0d9c5"));v.add_child(_summary)
	_goal=_label(17,Color.WHITE);v.add_child(_goal)
	_source=TextEdit.new();_source.editable=false;_source.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY;_source.custom_minimum_size.y=136;v.add_child(_source)
	_commit=Button.new();_commit.name="AdvanceClue";_commit.pressed.connect(_act);v.add_child(_commit)
	_hint=_label(14,Color("#d7cbb5"));v.add_child(_hint)

func open_for(logic,profile:Dictionary,world,logical_id:String,npc_id:String,original_cell:Vector2i)->void:
	_logic=logic;_profile=profile;_world=world;_map=logical_id;_npc=npc_id;_cell=original_cell;_hint.text=""
	_refresh()
	popup_centered_clamped(Vector2i(670,510),0.92)

func _view()->Dictionary:
	if not is_instance_valid(_world) or not _world.has_method("state") or not _world.has_method("is_reachable_cell") or not _world.is_reachable_cell(_cell):
		return {"ok":false,"code":"world","message":"地图不可用或原格不可达，回到地图后重试。"}
	return _logic.describe(_profile,_world.state(),_map,_npc,_cell)
func _refresh()->void:
	var r=_view()
	_commit.disabled=not r.ok;_phase=int(r.get("phase",-1));_commit.text=r.get("button","无法推进")
	if _phase<0:
		_title.text="原版线索探索";_summary.text="本次没有记录互动。";_goal.text=r.message;_source.text="";return
	_title.text="%s  ·  %s"%[r.npc,r.title]
	_summary.text="线索重演 %d/4  ·  地图 %s，[%d,%d]  ·  仅限本机"%( [mini(4,_phase+1),_map,_cell.x,_cell.y] )
	_goal.text="当前线索："+r.goal+"\n线索耳环：%d 件（独立剧情物，不进入装备背包）。"%int(r.earring)
	_source.text="本机原表 / Questinfo.dat · quest_id:%s\n原版资格：角色 %d～%d 级，前置任务 %s。当前角色 %d 级；此处只重演线索，不宣称满足前置。\n客户端目标检查：%s\n原表列出的奖励：%s（本次不发）\n\n任务叙述（不是复原的逐句NPC对白）：\n%s"%[r.quest_id,r.level_min,r.level_max,r.prerequisite,int(_profile.get("level",0)),r.check,r.prize,r.description]
	if _phase==4 and _hint.text.is_empty():_hint.text=r.message
	elif _hint.text.is_empty():_hint.text="按下方行动才会记入本地线索；原版服务器判定、对话选项和奖励不作模拟。"

func _act()->void:
	if _phase<0 or _commit.disabled:return
	var current=_view()
	if not current.ok or current.phase!=_phase:_refresh();return
	var r=_logic.step(_profile,_world.state(),_map,_npc,_cell,_phase)
	_hint.text=str(r.message)
	if r.get("changed",false):changed.emit()
	if r.get("next",{}).get("id","")!=_npc and r.get("changed",false):
		_commit.disabled=true;_commit.text="下一位："+str(r.next.name)
		_goal.text=str(r.message)+"\n请回到地图，标出该NPC并实际走过去交谈。"
		# Dialog evidence still describes the step the player just witnessed.
		return
	_refresh()
