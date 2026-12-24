extends VBoxContainer
signal back_requested
const M=preload("res://game/pet_master.gd")
const Art=preload("res://app/breeder_art.gd")
var p={};var root_path="";var threshold=100;var writer:Callable
var desc:Label;var status:Label;var msg:Label;var join:BaseButton;var enter:BaseButton;var leave:BaseButton;var conf:ConfirmationDialog;var pending={}
func line(box,text_:String,size_:int)->Label:
	var l=Label.new();l.text=text_;l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;l.add_theme_font_size_override("font_size",size_);box.add_child(l);return l
func button(box,text_:String,cb:Callable)->Button:
	var b=Button.new();b.text=text_;b.pressed.connect(cb);box.add_child(b);return b
func setup(profile_:Dictionary,root_:String,need:int,sink:Callable):
	name="PetMasterPage";p=profile_;root_path=root_;threshold=need;writer=sink
	var center=CenterContainer.new();center.size_flags_vertical=Control.SIZE_EXPAND_FILL;add_child(center)
	var panel=PanelContainer.new();panel.custom_minimum_size.x=490;center.add_child(panel)
	var sb=StyleBoxFlat.new();sb.bg_color=Color("#4a342d");sb.border_color=Color("#b08760");sb.set_border_width_all(2);sb.set_corner_radius_all(7)
	for side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]:sb.set_content_margin(side,15)
	panel.add_theme_stylebox_override("panel",sb)
	var box=VBoxContainer.new();panel.add_child(box);var tab=HBoxContainer.new();box.add_child(tab)
	button(tab,"保育员",func():back_requested.emit());var selected=button(tab,"养宠大师",func():pass);selected.disabled=true
	var info=HBoxContainer.new();box.add_child(info)
	var pic=Art.frame(root_path,"Nazarite_PetInforPic",0,"data/interface/nazarite/petinforpic.dds")
	if pic!=null:
		var im=TextureRect.new();im.texture=pic;im.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;im.custom_minimum_size=Vector2(95,95);im.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;info.add_child(im)
	status=line(info,"",19);status.size_flags_horizontal=Control.SIZE_EXPAND_FILL;desc=line(box,"",15)
	var quest=button(box,"寒云子线索 · 小椰子熊照料",open_course);quest.name="HanyunziCourseOpen"
	var bar=HBoxContainer.new();box.add_child(bar);join=button(bar,"本机简化入职",ask.bind("join"))
	enter=Art.control(root_path,"Nazarite_IntoStateBtn","data/interface/nazarite/intostatebtn","进入养宠大师");bar.add_child(enter);enter.pressed.connect(ask.bind("enter"));enter.custom_minimum_size=Vector2(120,32)
	leave=Art.control(root_path,"Nazarite_CancelStateBtn","data/interface/nazarite/cancelstatebtn","退出养宠大师");bar.add_child(leave);leave.pressed.connect(ask.bind("exit"));leave.custom_minimum_size=Vector2(120,32)
	msg=line(box,"就职、进入和退出是三个不同操作，不会自动切换或扣除已有经验。",13)
	conf=ConfirmationDialog.new();add_child(conf);conf.confirmed.connect(commit);conf.canceled.connect(func():pending={})
	refresh()
func refresh():
	var s=M.state(p);var cfg=M.rules();var real=M.source_ok(root_path);var has=p.has(M.KEY);var on=s.get("active",false)
	var can=not s.is_empty() and real and not cfg.is_empty() and cfg.get("enabled",false) and writer.is_valid()
	status.text="养宠大师 · "+("已进入" if on else ("已就职" if has else "尚未就职"))+("\nLv.%d　经验 %d / %d"%[s.level,s.xp,preload("res://game/experience_progression.gd").threshold(p,"hero",int(s.level),threshold)] if has and s.has("level") else "")
	desc.text="进入专修：普通野外胜利时，人物本应得到的基础经验全部计给本职业。\n退出后（本机分流方案）：可从人物基础经验中分给真正出战且还能获得经验的幻兽，香火、双倍药、任务和存放中的宠物不进这个分流池。\n原资料确认等级越高比例越高，但未给逐级百分比。"
	desc.text+="\n"+("本机估算开关已启用，目前比例 %d%%（非原服数值）。"%M.pct(s,cfg) if cfg.get("use_offline_rates",false) else "本机估算默认关，未取得原比例时不会擅扣人物经验。")
	if not real:desc.text+="\n本机原修行资料缺失或冲突；不可就职、进入。"
	if not has and not cfg.get("allow_local_enrollment",false):desc.text+="\n原任务指向幻境中的寒云子（64,50）；尚无原任务完成凭证。可在调参工具显式开放本机简化入职，绝不自动就职。"
	join.visible=not has;join.disabled=not can or not cfg.get("allow_local_enrollment",false);enter.visible=has and not on;enter.disabled=not can;leave.visible=has and on;leave.disabled=writer.is_null()
func ask(op:String):
	pending={"op":op,"before":p.duplicate(true),"cfg":M.rules()}
	conf.dialog_text={"join":"使用已启用的本机简化入职？这不代表完成寒云子的原任务；原经验和其他修行不变。","enter":"确认专修？普通野外人物基础经验改计入养宠大师。不会同时给人物、保育员或元婴。","exit":"退出专修并保留大师等级和经验？"}[op];conf.popup_centered()
func commit():
	if pending.is_empty() or pending.before!=p or pending.cfg!=M.rules():pending={};msg.text="确认已失效；没有变动。";return
	var op=str(pending.op);pending={};var r=M.change(p,root_path,op,writer);msg.text=r.message;refresh()

func open_course():
	if get_node_or_null("HanyunziCare")!=null:return
	var w=preload("res://app/pet_master_course_window.gd").new();add_child(w);w.setup(p,root_path,writer)
