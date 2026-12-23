extends Window
## Rewarding offline story, deliberately not the no-rewards clue rehearsal.
signal route
signal confirm(stage:int)
var logic
var player:Dictionary
var route_ok:Callable
var at_npc:Callable
var panel:Control
var names:ItemList
var body:RichTextLabel
var bag:Label
var terms:RichTextLabel
var notice:Label
var nav:Button
var act:Button
var stage=-1
var at_desk=false
var selected=-1
var toast=""
var _skin
func _place(n:Control,x:int,y:int,w:int,h:int)->void:panel.add_child(n);n.position=Vector2(x,y);n.size=Vector2(w,h)
func _text(x:int,y:int,w:int,h:int)->RichTextLabel:
	var n=RichTextLabel.new();n.bbcode_enabled=false;n.scroll_active=true;n.selection_enabled=true
	n.add_theme_color_override("default_color",Color("#492b21"));n.add_theme_font_size_override("normal_font_size",15);_place(n,x,y,w,h);return n
func _label(msg:String,x:int,y:int,w:int,h:int,sz:int)->Label:
	var n=Label.new();n.text=msg;n.add_theme_font_size_override("font_size",sz);n.add_theme_color_override("font_color",Color("#552d1f"));n.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS;_place(n,x,y,w,h);return n
func _btn(msg:String,x:int,y:int,w:int,action:Callable)->Button:
	var n=Button.new();n.text=msg;n.add_theme_font_size_override("font_size",15);n.pressed.connect(action);_place(n,x,y,w,36);return n
func setup(source,profile:Dictionary,s,can_navigate:Callable,onsite:Callable)->void:
	logic=source;player=profile;_skin=s;route_ok=can_navigate;at_npc=onsite
	title="本机剧情委托 · 有奖励";borderless=true;transient=true;exclusive=true;visible=false
	content_scale_size=Vector2i(670,490);content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS;content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
	close_requested.connect(hide)
	window_input.connect(func(ev):
		if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode==KEY_ESCAPE:hide();set_input_as_handled())
	panel=Control.new();add_child(panel);panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg=ColorRect.new();bg.color=Color("#dcaf77");bg.mouse_filter=Control.MOUSE_FILTER_IGNORE;_place(bg,0,0,670,490)
	var tx=_skin.image("missionbg1")
	if tx!=null:
		var t=TextureRect.new();t.texture=tx;t.mouse_filter=Control.MOUSE_FILTER_IGNORE;t.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;_place(t,0,0,670,439)
	_label("剧情委托 · 单机有奖",37,43,215,28,18)
	names=ItemList.new();names.add_theme_stylebox_override("panel",StyleBoxEmpty.new());names.add_theme_font_size_override("font_size",15);names.add_theme_color_override("font_color",Color("#4b2a16"))
	var sel=StyleBoxFlat.new();sel.bg_color=Color("#b86c75");sel.set_corner_radius_all(3);names.add_theme_stylebox_override("selected",sel);names.add_theme_stylebox_override("selected_focus",sel)
	_place(names,39,80,230,193);names.item_selected.connect(_select)
	_label("随身任务袋",40,286,210,24,16);bag=_label("",40,317,215,49,16)
	_label("这一步做什么",287,45,332,25,17)
	body=_text(288,72,344,127)
	_label("原表与本次实得",287,211,326,24,17);terms=_text(288,240,340,134)
	nav=_btn("走到目标",41,385,121,func():route.emit());nav.name="StoryNavigate"
	act=_btn("现场确认",279,385,202,func():confirm.emit(stage));act.name="StoryCommit"
	_btn("关闭",530,385,95,hide);notice=_label("",15,440,637,42,14);notice.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;notice.text_overrun_behavior=TextServer.OVERRUN_NO_TRIMMING
func open(desk:bool)->void:
	at_desk=desk;toast="";selected=-1;refresh()
	var v=get_parent().get_viewport().get_visible_rect().size;var k=minf(1.,minf((v.x-18.)/670.,(v.y-18.)/490.));var size_=Vector2i(maxi(320,roundi(670*k)),maxi(234,roundi(490*k)))
	popup(Rect2i(Vector2i(8,maxi(8,int(v.y)-size_.y-9)),size_))
func _select(i:int)->void:selected=i;refresh(false)
func refresh(choose:bool=true)->void:
	var s:Dictionary=logic.status(player);var ids=logic.IDS
	if not s.ok:
		names.clear();body.text=str(s.message);terms.text="不创建替代任务；不写存档。";bag.text="无可读记录";notice.text=str(s.message);act.disabled=true;nav.disabled=true;return
	stage=int(s.stage);var current=mini(ids.size()-1,floori(stage*.5))
	if choose or selected<0:selected=current
	names.clear()
	for i in ids.size():
		var state="已交付" if i<floori(stage*.5) else ("待受领" if i==current and stage%2==0 else ("进行中" if i==current else "未开放"))
		names.add_item(state+"  "+str(logic.rows[ids[i]].name))
	names.select(selected);var r=logic.rows[ids[selected]];var index=selected*2
	bag.text=(logic.item_name+" ×1") if s.bag.has(logic.ITEM) else "空"
	var loc=r.end if selected==current and stage==index+1 else r.start
	body.text=str(r.intentiondesp)+"\n"+("交付：" if stage==index+1 else "委托人：")+str(loc.name)+"（%d，%d）"%loc.cell
	if selected==0 and logic.item_name!="":body.text+="\n受领领到一件"+logic.item_name+"，交付时从任务袋扣除。"
	if logic.item_name=="":body.text+="\n"+str(r.content).replace("\\n","\n")
	if stage>index+1:body.text+="\n本委托已经结算。"
	var awarded:int=int(r.actual_xp)
	if selected<s.receipts.size():awarded=int(s.receipts[selected].xp)
	terms.text="原表：角色经验 %d、元婴经验 %d。\n本机%s：角色经验 +%d；元婴未实现，不发、不折算。\n原要求 Lv%s～%s、前置 %s。单机关卡最低 Lv%d；从本章起点开始，后两段须上段交付并到场对话。"%[r.orig_xp,r.orig_yuan,("已领" if selected<s.receipts.size() else "实得"),awarded,r.lv_min,r.lv_max,r.prequest,int(logic.rules.local_min_level)]
	if logic.item_name=="":terms.text="原表：人物 %d、元婴 %d。\n本机%s：人物经验 +%d；不发元婴。\n原要求 Lv%s～%s、前置 %s；4979服务端标志未解释。%s"%[r.orig_xp,r.orig_yuan,("已领" if selected<s.receipts.size() else "实得"),awarded,r.lv_min,r.lv_max,r.prequest,"本机允许现场对话替代；受领后再次F确认。" if logic.rules.entry_policy=="local_entry" else "当前按明确本机门槛办理。"]
	var live=not s.done and selected==current and not s.has("blocked");act.text=("受领本段委托" if stage%2==0 else "交付并领取经验") if live else ("已结算" if stage>index else "尚不可受领")
	nav.disabled=not live or not route_ok.call();act.disabled=not live or not at_desk or not at_npc.call()
	notice.text=toast if toast!="" else (s.get("blocked","原委托已交付，经验已入账。" if s.done else ("现场确认后才会写档。" if not act.disabled else "先到相应原地图，点击走到目标；抵达后按 F。")))
