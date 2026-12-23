extends Window
## Labels/text are native controls; local DDS is the visual skin. No remote actions are performed here.
signal navigate(id:String)
signal open_story
signal other_tab_entered
signal open_hunt
signal hunt_route
signal hunt_picked(id:String)
signal hunt_act
var hunt_entries=preload("res://quests/hunt3557/registry.gd").all_hunts(preload("res://quests/hunt3557/registry.gd").load_rows())
var hunt_go:Button
var hunt_action:Button
var hunt_title:Button
const INK=Color("#402516")
const RED=Color("#822b12")
var model
var skin
var tab="available"
var selected:Dictionary={}
var sections:Dictionary={}
var pages:Dictionary={}
var controls:Control
var listing:ItemList
var quest_name:Label
var info:RichTextLabel
var goal:RichTextLabel
var prize:RichTextLabel
var footer:Label
var accept_go:Button
var continue_go:Button
var go:Button
var code:Label
var data_btn:Button
var status_note:Label
var hover_note:=""
var can_route:Callable
var _choices:Array=[]
func _place(n:Control,x:float,y:float,w:float,h:float)->void:
	controls.add_child(n);n.position=Vector2(x,y);n.size=Vector2(w,h)
func _paper(fill:Color,rim:Color,margin_:int=0)->StyleBoxFlat:
	var s=StyleBoxFlat.new();s.bg_color=fill;s.border_color=rim;s.set_border_width_all(1);s.set_corner_radius_all(5)
	s.content_margin_left=margin_;s.content_margin_right=margin_;return s
func _ink(t:Control)->void:
	t.add_theme_color_override("font_color",INK);t.add_theme_color_override("default_color",INK);t.add_theme_font_size_override("font_size",16);t.add_theme_font_size_override("normal_font_size",16)
func _sprite(stem:String,x:int,y:int,w:int,h:int)->bool:
	var tx=skin.image(stem)
	if tx==null:return false
	var n=TextureRect.new();n.mouse_filter=Control.MOUSE_FILTER_IGNORE;n.texture=tx;n.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;n.stretch_mode=TextureRect.STRETCH_SCALE;_place(n,x,y,w,h);return true
func _txt(title_:String,x:int,y:int,w:int,h:int,font_:int=16)->Label:
	var n=Label.new();n.text=title_;_ink(n);n.add_theme_font_size_override("font_size",font_);n.mouse_filter=Control.MOUSE_FILTER_IGNORE
	n.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS;_place(n,x,y,w,h);return n
func _button(t:String,x:int,y:int,w:int,h:int,call_:Callable,stem:String="")->Button:
	var b=Button.new();b.text=t;b.accessibility_name=t;b.tooltip_text=t;b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	for k in ["normal","hover","pressed","disabled"]:
		b.add_theme_stylebox_override(k,_paper(Color("#e9bb80") if k!="hover" else Color("#f9d99b"),Color("#a06444")))
		b.add_theme_color_override("font_color" if k=="normal" else "font_"+k+"_color",INK)
	if stem!="" and skin.image(stem)!=null:
		b.text=""
		for k in ["normal","hover","pressed","disabled"]:
			var sb=StyleBoxTexture.new();sb.texture=skin.image(stem);b.add_theme_stylebox_override(k,sb)
			if k=="pressed":sb.modulate_color=Color(.84,.86,.88)
			if k=="hover":sb.modulate_color=Color(1.07,1.07,1.07)
			if k=="disabled":sb.modulate_color=Color(.78,.78,.78,.78)
	_place(b,x,y,w,h);b.pressed.connect(call_);return b
func _body(x:int,y:int,w:int,h:int)->RichTextLabel:
	var r=RichTextLabel.new();r.bbcode_enabled=false;r.scroll_active=true;r.selection_enabled=true;r.add_theme_stylebox_override("normal",StyleBoxEmpty.new());_ink(r);_place(r,x,y,w,h);return r
func setup(m,s,route:Callable)->void:
	model=m;skin=s;can_route=route
	title="任务列表 · 本机线索";size=Vector2i(676,503);min_size=Vector2i(318,236);borderless=true;visible=false;exclusive=true;transient=true;unresizable=false
	content_scale_size=Vector2i(676,503);content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS;content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
	close_requested.connect(hide)
	window_input.connect(func(ev):
		if ev is InputEventKey and ev.pressed and not ev.echo and (ev.keycode==KEY_ESCAPE or (ev.keycode==KEY_Q and ev.alt_pressed)):
			hide();set_input_as_handled())
	controls=Control.new();add_child(controls);controls.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var paper=ColorRect.new();paper.color=Color("#cb965a");paper.mouse_filter=Control.MOUSE_FILTER_IGNORE;_place(paper,0,0,676,503)
	var has_bg=_sprite("missionbg1",15,0,647,458);_sprite("missionbg2",661,0,15,458)
	if not has_bg:
		_txt("任务列表 · 缺少原底板",250,0,350,34,23)
		for rect in [Rect2(42,51,222,351),Rect2(279,51,360,115),Rect2(279,170,360,117),Rect2(279,291,360,112)]:
			var p=Panel.new();p.mouse_filter=Control.MOUSE_FILTER_IGNORE;p.add_theme_stylebox_override("panel",_paper(Color("#ddae77"),Color("#b98455")));_place(p,rect.position.x,rect.position.y,rect.size.x,rect.size.y)
	for st in [["active","已接","currentnormal"],["available","可接","acceptablenormal"],["done","完成","completebtnnormal"]]:
		var y=58+pages.size()*81
		var b=_button(st[1],0,y,29,78,select_tab.bind(st[0]),st[2]);pages[st[0]]=b;b.tooltip_text="本机线索 · "+st[1]
	var story_btn=_button("剧情委托·有奖",43,8,126,27,func():open_story.emit());story_btn.name="OpenRewardingStory";story_btn.add_theme_font_size_override("font_size",14)
	hunt_title=_button("洞窟狩猎",179,8,94,27,func():open_hunt.emit());hunt_title.name="OpenFishHunt";hunt_title.add_theme_font_size_override("font_size",14)
	data_btn=_button("查资料",538,8,85,27,select_tab.bind("archive"));data_btn.add_theme_font_size_override("font_size",13);data_btn.tooltip_text="查看本地图相关原表任务；不能在此接取"
	listing=ItemList.new();listing.name="QuestTitles";listing.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	var on=_paper(Color("#dc8791"),Color("#fff1ce"));listing.add_theme_stylebox_override("selected",on);listing.add_theme_stylebox_override("selected_focus",on)
	listing.add_theme_color_override("font_color",INK);listing.add_theme_color_override("font_selected_color",INK);listing.add_theme_font_size_override("font_size",15)
	_place(listing,49,65,217,331);listing.item_selected.connect(_choose)
	code=_txt("本机线索",50,38,213,25,15)
	quest_name=_txt("◆  任务介绍",284,50,321,25);quest_name.add_theme_color_override("font_color",RED)
	_txt("◆  任务目标",284,169,278,25).add_theme_color_override("font_color",RED)
	_txt("◆  任务奖励",284,287,278,25).add_theme_color_override("font_color",RED)
	info=_body(285,77,339,76);goal=_body(285,196,339,79);prize=_body(285,316,339,73)
	footer=_txt("",43,410,217,32,14)
	continue_go=_button("继续任务",281,412,114,32,_go,"continuebtnnormal");continue_go.name="QuestNavigate"
	accept_go=_button("前往委托人",281,412,114,32,_go,"accepttaskbtnnormal");accept_go.name="QuestApproachIssuer"
	accept_go.tooltip_text="前往委托人；抵达后按 F，不在日志内接取"
	go=continue_go
	hunt_go=_button("走到目标",281,412,112,32,func():hunt_route.emit());hunt_go.name="FishRoute";hunt_go.hide()
	hunt_action=_button("确认",399,412,153,32,func():hunt_act.emit());hunt_action.name="FishAction";hunt_action.hide()
	var close=_button("关闭",564,413,67,29,hide);close.add_theme_font_size_override("font_size",14)
	status_note=_txt("",10,458,653,42,14);status_note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
func show_journal()->void:
	hover_note=""
	var f=int(model.phase())
	select_tab("available" if f==0 or f==2 else ("done" if f==4 else ("active" if f>=0 else "archive")))
	# The checked 2009 client screen docks the journal at the lower left, not mid-screen.
	var usable=get_parent().get_viewport().get_visible_rect().size
	var k=minf(1.,minf((usable.x-14.)/676.,(usable.y-14.)/503.))
	var target=Vector2i(maxi(320,roundi(676*k)),maxi(238,roundi(503*k)))
	popup(Rect2i(Vector2i(8,maxi(7,int(usable.y)-target.y-8)),target))
func select_tab(key:String)->void:
	if key not in ["active","available","done","archive"]:return
	other_tab_entered.emit()
	hunt_go.hide();hunt_action.hide()
	tab=key;go=accept_go if tab=="available" else continue_go
	accept_go.visible=tab=="available";continue_go.visible=not accept_go.visible
	_choices=model.rows_for(tab);listing.clear();selected={};hover_note=""
	for k in pages:pages[k].modulate=Color(1.1,1.05,.96) if k==tab else Color(.8,.79,.8)
	code.text={"active":"已接 · 仅本机线索","available":"可接 · 仅本机线索","done":"完成 · 仅本机线索","archive":"原表资料 · 不可接取"}[tab]
	for r in _choices:listing.add_item(str(r.name))
	footer.text=("资料记录：%d" if tab=="archive" else "线索条目：%d")%_choices.size()
	if _choices.size()>0:listing.select(0);_choose(0)
	else:
		quest_name.text="◆  任务介绍";info.text="此栏暂无记录。";goal.text="可查看其他页签或原表资料。";prize.text="—";go.disabled=true
		status_note.text="服务器任务是否接取或完成不可知。本页只记本机线索。"
func _choose(i:int)->void:
	if tab=="hunt":
		if i>=0 and i<listing.item_count:hunt_picked.emit(str(listing.get_item_metadata(i)))
		return
	if i<0 or i>=_choices.size():return
	selected=_choices[i]
	var r=selected
	quest_name.text="◆  "+str(r.name)
	info.text=model.clean(str(r.get("content","未提供")))
	var dest=model.destination() if tab!="archive" and tab!="done" and model.current_id()==r.id else {}
	goal.text=model.clean_goal(str(r.get("intentiondesp","目标未列"))) if dest.is_empty() else "下一步：%s　(%d, %d)\n须走近并亲自交谈。"%[dest.name,dest.cell[0],dest.cell[1]]
	prize.text=model.clean(str(r.get("prize","未列奖励")))+"\n原表预览，本机不发。"
	go.disabled=dest.is_empty() or not can_route.call()
	status_note.text=("资料预览 · 原表等级 %s～%s，前置 %s｜不可在资料页接取或发奖。"%[r.get("lv_min","未列"),r.get("lv_max","未列"),r.get("prequest","未列")]) if tab=="archive" else ("线索重演不等于原版解锁。"+("先从地图选择可达的同一场景，不能跨图代传。" if not dest.is_empty() and not can_route.call() else ("按钮只领路，抵达后按 F 与委托人交谈。" if tab=="available" else "“继续”只寻路，抵达后按 F。")))
func _go()->void:
	if not selected.is_empty() and not go.disabled and tab in ["active","available"]:
		navigate.emit(str(selected.id))

## A native-style entry in the existing mission journal. Does not create a second Window.
func show_hunt_data(st:Dictionary,source,w:Dictionary,here:bool,target:bool,can_walk:bool,can_start:bool,msg:String="")->void:
	tab="hunt";selected={};_choices.clear();listing.clear()
	for k in pages:pages[k].modulate=Color(.8,.79,.8)
	continue_go.hide();accept_go.hide();hunt_go.show();hunt_action.show()
	hunt_go.disabled=not can_walk;hunt_action.disabled=true
	var selected_id=str(source.contract.get("id",""));var short_=str(source.contract.get("short","任务材料"))
	for v in hunt_entries:
		var ix=listing.add_item(v.get("label",v.title),source.item_icon if selected_id==v.id else null)
		listing.set_item_metadata(ix,v.id);if selected_id==v.id:listing.select(ix)
	code.text="原图战斗委托";footer.text="无双古洞 · 任务 "+selected_id
	if not st.ok:
		quest_name.text="◆  "+short_+"委托";info.text=str(st.message);goal.text="不生成没有原目标或身份的假任务。";prize.text="—";hunt_action.text="未开放";status_note.text="";return
	var d:Dictionary=source.data;var r:Dictionary=d.row

	quest_name.text="◆  "+str(r.name)
	info.text=str(r.intentiondesp)+"\n"+("使用外观%s原模型。"%d.look if d.presentation=="model" else "战斗用原表外观%s的头像；本样本缺该模型和动作。"%d.look)
	if source.tracked() and d.presentation=="portrait":info.text+="\n原Face%s明确指向%s；原主体/动作未齐。"%[d.look,str(d.face_ref).get_file()]
	if str(source.contract.species)!=str(d.enemy):info.text+="\n本地怪物名「%s」→物种表名「%s」（%s）。"%[d.enemy,source.contract.species,d.type]
	if selected_id in ["3606","3607"]:
		_patrol_view(st,d,here,target,can_start,msg);return
	if str(st.mode)=="offer":goal.text="到%s（%d,%d）身边受领。"%[d.npc.name,int(d.npc.cell[0]),int(d.npc.cell[1])];hunt_action.text="受领委托";hunt_action.disabled=not here or not str(st.blocked).is_empty()
	elif str(st.mode)=="turnin":goal.text="%s 5/5；回%s（%d,%d）当面交付。"%[short_,d.npc.name,int(d.npc.cell[0]),int(d.npc.cell[1])];hunt_action.text="交付5份"+short_;hunt_action.disabled=not here or not str(st.blocked).is_empty()
	else:goal.text="%s %d/5。走到原目标格（%d,%d）后点「挑战%s」。"%[short_,int(st.quantity),int(d.target.x),int(d.target.y),d.enemy];hunt_action.text="挑战"+str(d.enemy);hunt_action.disabled=not target or not can_start
	prize.text="每次交付人物经验 +%d。已完成 %d 次。\n原表经验 %d、元婴经验 %d；本机缩放人物经验，不发元婴。"%[int(st.award),int(st.completed),int(d.hero_xp),int(d.yuan_xp)]
	status_note.text=msg if not msg.is_empty() else (str(st.blocked) if not str(st.blocked).is_empty() else "原前置 %s、等级 %s～%s。%s；双敌、难度和每胜%d份是单机规则。"%[r.prequest,r.lv_min,r.lv_max,"离线可直接受领" if st.policy=="local_entry" else "按配置检查门槛",int(st.scales_per_victory)])


func _patrol_view(st:Dictionary,d:Dictionary,here:bool,target:bool,can_start:bool,msg:String)->void:
	var n:Dictionary=d.npc;var qty=int(st.quantity)
	match st.mode:
		"offer":
			goal.text="到%s（%d,%d）身边受领。"%[n.name,int(n.cell[0]),int(n.cell[1])]
			hunt_action.text="受领本段";hunt_action.disabled=not here or not str(st.blocked).is_empty()
		"hunt":
			goal.text="击退%s %d/24 · 前往（%d,%d），再挑战。"%[d.enemy,qty,d.target.x,d.target.y]
			hunt_action.text="挑战"+str(d.enemy);hunt_action.disabled=not target or not can_start or not str(st.blocked).is_empty()
		"turnin":
			goal.text="已击退24只；回%s（%d,%d）复命。"%[n.name,int(n.cell[0]),int(n.cell[1])]
			hunt_action.text="当面复命";hunt_action.disabled=not here or not str(st.blocked).is_empty()
		"done":
			goal.text="已当面复命，不可重复领取。"+(" 左栏可选②保镖鸡。" if d.quest_id=="3606" else " 两段均已完成。")
			hunt_action.text="已完成";hunt_action.disabled=true
	prize.text="本机交付 +%d 人物经验，不发元婴。\n原表：经验 %d，元婴 %d。"%[int(st.award),int(d.hero_xp),int(d.yuan_xp)]
	var note="原93～300级；本地试玩首段放宽3605/等级，第二段必须先交付第一段。" if st.policy=="local_demo" else "严格按原等级；未核实的3605前置不开放。"
	var visible_msg=msg if msg!="" else str(st.blocked)
	status_note.text=visible_msg if visible_msg!="" else note+" 胜利按实际本体计数；撤退/落败不计。"
	status_note.tooltip_text=note+" 双敌和难度是本机配置；不共享供应、捕捉或普通奖励。"
