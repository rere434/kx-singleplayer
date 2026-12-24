extends VBoxContainer
## Original cultivation window is not in this sample. A compact local peach/brown page.
## No interactive tabs for unimplemented disciplines, no copied costume/portrait.
signal back_requested
signal changed
signal master_requested
const B=preload("res://game/breeder_policy.gd")
const Hatch=preload("res://game/egg_hatch.gd")
const Art=preload("res://app/breeder_art.gd")
const INK=Color("#583525")
const PALE=Color("#f2d2a0")
var profile:Dictionary
var threshold:int
var writer:Callable
var source="";
var pending={}
var level_label:Label
var state_label:Label
var progress:ProgressBar
var effect:Label
var explanation:Label
var notice:Label
var request:BaseButton
var exit_request:BaseButton
var approve:Button
var cancel_btn:Button
var policy:Dictionary
func frame(color_:Color)->StyleBoxFlat:
	var s=StyleBoxFlat.new();s.bg_color=color_;s.border_color=Color("#a7744f");s.set_border_width_all(1);s.set_corner_radius_all(4)
	for side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]:s.set_content_margin(side,9)
	return s
func line(p:Node,text_:String,px:int=15)->Label:
	var l=Label.new();l.text=text_;l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;l.add_theme_color_override("font_color",INK);l.add_theme_font_size_override("font_size",px);p.add_child(l);return l
func panel(p:Node,bg:Color)->VBoxContainer:
	var box=PanelContainer.new();box.size_flags_horizontal=SIZE_EXPAND_FILL;box.add_theme_stylebox_override("panel",frame(bg));p.add_child(box)
	var v=VBoxContainer.new();v.add_theme_constant_override("separation",6);box.add_child(v);return v
func text_btn(p:Node,text_:String,call:Callable)->Button:
	var b=Button.new();b.text=text_;b.custom_minimum_size.y=32
	b.add_theme_stylebox_override("normal",frame(Color("#ddad75")));b.add_theme_stylebox_override("hover",frame(PALE));b.add_theme_stylebox_override("pressed",frame(Color("#ce9761")));b.add_theme_stylebox_override("disabled",frame(Color("#d9bf9a")))
	for k in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:b.add_theme_color_override(k,INK)
	b.add_theme_color_override("font_disabled_color",Color("#8e705a"));b.add_theme_font_size_override("font_size",14)
	b.pressed.connect(call);p.add_child(b);return b
func setup(p:Dictionary,root:String,level_xp:int,sink:Callable)->void:
	profile=p;source=root;threshold=level_xp;writer=sink;policy=B.rules()
	size_flags_horizontal=SIZE_EXPAND_FILL;size_flags_vertical=SIZE_EXPAND_FILL
	var center=CenterContainer.new();center.size_flags_vertical=SIZE_EXPAND_FILL;add_child(center)
	var shell=PanelContainer.new();shell.custom_minimum_size.x=394;shell.add_theme_stylebox_override("panel",frame(Color("#c59465")));center.add_child(shell)
	var page=VBoxContainer.new();page.add_theme_constant_override("separation",7);shell.add_child(page)
	var head=panel(page,Color("#e5b77e"));var title=line(head,"修  行  ·  保育员",21);title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var tabs=HBoxContainer.new();head.add_child(tabs);text_btn(tabs,"保育员",func():pass).disabled=true
	var master=Art.control(source,"Nazarite_FeedPetBtn","data/interface/nazarite/feedpetbtn","养宠大师");tabs.add_child(master);master.name="PetMasterTab";master.custom_minimum_size=Vector2(108,30);master.pressed.connect(func():master_requested.emit())
	var who=panel(page,Color("#f5ddb3"));var columns=HBoxContainer.new();who.add_child(columns)
	var tile=panel(columns,Color("#e9bb80"));tile.custom_minimum_size=Vector2(112,86);tile.size_flags_horizontal=SIZE_SHRINK_BEGIN
	var badge=line(tile,"保育员",22);badge.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	state_label=line(tile,"未进入",15);state_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var info=VBoxContainer.new();info.size_flags_horizontal=SIZE_EXPAND_FILL;columns.add_child(info)
	level_label=line(info,"等级 0");progress=ProgressBar.new();progress.custom_minimum_size.y=20
	progress.add_theme_stylebox_override("background",frame(Color("#e4c69a")));progress.add_theme_stylebox_override("fill",frame(Color("#9ca673")));progress.add_theme_color_override("font_color",INK);info.add_child(progress)
	effect=line(info,"新蛋效果",15)
	explanation=line(page,"",14)
	var acts=HBoxContainer.new();acts.alignment=BoxContainer.ALIGNMENT_CENTER;page.add_child(acts)
	request=Art.control(source,"Nazarite_IntoStateBtn","data/interface/nazarite/intostatebtn","进入保育员");request.name="BreederEnter";request.custom_minimum_size=Vector2(122,32);request.pressed.connect(ask.bind(true));acts.add_child(request)
	exit_request=Art.control(source,"Nazarite_CancelStateBtn","data/interface/nazarite/cancelstatebtn","退出保育员");exit_request.name="BreederStop";exit_request.custom_minimum_size=Vector2(122,32);exit_request.pressed.connect(ask.bind(false));acts.add_child(exit_request)
	approve=text_btn(acts,"确认切换",apply);approve.name="BreederConfirm";cancel_btn=text_btn(acts,"取消",cancel);cancel_btn.name="BreederCancel"
	notice=line(page,"单机状态；不改变其它修行、原服衣装或战斗数值。",13)
	text_btn(page,"返回人物装备",func():pending={};back_requested.emit())
	refresh()
func refresh():
	var s=B.status(profile,threshold,policy);var state=B.state(profile)
	var yes=s.get("ok",false) and s.get("enabled",false)
	var running=not state.is_empty() and state.active
	state_label.text="修行中" if running else "未进入"
	level_label.text="等级  %d  ·  经验 %d / %d"%[s.get("level",0),s.get("xp",0),s.get("threshold",threshold)] if s.ok else "状态未核实"
	progress.max_value=maxi(1,int(s.get("threshold",threshold)));progress.value=mini(int(s.get("xp",0)),int(s.get("threshold",threshold)))
	var config=Hatch.rules();var delay=B.duration(profile,int(config.get("seconds",0)),policy)
	effect.text="新蛋 %d秒 → %d秒"%[int(config.seconds),int(delay.seconds)] if delay.ok else "新蛋时长不可核对"
	explanation.text="普通野外胜利：人物经验全部转为保育员经验，与人物升级使用同一档本机升级经验。每级新蛋缩短%d秒（下限%d秒，不增加原基准）；已购蛋时间保持。任务、试炼、演武不转入。"%[int(policy.get("seconds_per_level",9)),int(policy.get("min_seconds",1))]
	if not s.ok or not yes:notice.text=str(s.get("message","规则不可用"))
	request.visible=pending.is_empty() and not running;request.disabled=not yes or not writer.is_valid()
	exit_request.visible=pending.is_empty() and running;exit_request.disabled=not s.ok or not writer.is_valid()
	approve.visible=not pending.is_empty();cancel_btn.visible=not pending.is_empty()
func ask(wanted:bool)->void:
	var s=B.status(profile,threshold,B.rules())
	if not s.ok or (wanted and not s.enabled) or s.active==wanted:return
	pending={"target":wanted,"before":profile.duplicate(true),"policy":B.rules()}
	notice.text="确认后普通胜利不再增加人物经验，改为保育员经验。" if wanted else "确认退出后恢复人物经验，已获得的保育员等级保留。"
	refresh();cancel_btn.grab_focus()
func cancel()->void:
	pending={};notice.text="已取消，修行状态不变。";refresh()
func apply()->void:
	var q=pending;pending={};policy=B.rules()
	if q.is_empty() or q.before!=profile or (q.target and q.policy!=policy):
		notice.text="状态已变化，未保存。";refresh();return
	var result=B.change(profile,q.target,writer);notice.text=result.message
	refresh()
	if result.ok:changed.emit()
func _unhandled_key_input(event):
	if is_visible_in_tree() and not pending.is_empty() and event.is_action_pressed("ui_cancel"):cancel();get_viewport().set_input_as_handled()
