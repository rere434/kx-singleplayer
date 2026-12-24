extends Window
## Character/Yuan operation following verified guide text and existing original
## source controls. Body-specific 02_1/05_1 images could not be recovered.
signal updated(message:String,kind:String)
const Body=preload("res://game/body_expball.gd")
const Yuan=preload("res://game/yuan_ying.gd")
const Role=preload("res://game/role_creation.gd")
const Avatar=preload("res://units/unit_avatar.gd")
const Art=preload("res://app/breeder_art.gd")
const INK=Color("#573728")
const Interaction=preload("res://app/interaction_policy.gd")
const Compare=preload("res://quests/bamboo_trial/trial.gd")
var model=Body.new()
var profile:Dictionary={}
var writer:Callable
var source=""
var tab="person"
var pending={}
var shown_plans={}
var shown_before={}
var shown_tab=""
var busy=false
var hero_tab:Button
var yuan_tab:Button
var target_label:Label
var state_label:Label
var count_label:Label
var stock:Label
var preview_label:Label
var warning:Label
var progress:ProgressBar
var buy:Button
var use:Button
var approve:Button
var cancel:Button
var hero_actor
var yuan_face:TextureRect
var original_hero=false
var closed=false
func style(bg:Color,edge:Color,pad:int=5)->StyleBoxFlat:
	var b=StyleBoxFlat.new();b.bg_color=bg;b.border_color=edge;b.set_border_width_all(1);b.set_corner_radius_all(4);b.set_content_margin_all(pad);return b
func line(text_:String,p:Node,pt:int=15,wrap:bool=false)->Label:
	var n=Label.new();n.text=text_;n.add_theme_font_size_override("font_size",pt);n.add_theme_color_override("font_color",INK);n.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART if wrap else TextServer.AUTOWRAP_OFF;p.add_child(n);return n
func btn(s:String,p:Node,cb:Callable)->Button:
	var b=Button.new();b.text=s;b.custom_minimum_size.y=31;b.pressed.connect(cb);b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.add_theme_stylebox_override("normal",style(Color("#f6dfb0"),Color("#b68251")))
	b.add_theme_stylebox_override("hover",style(Color("#fff1c9"),Color("#cf9d6c")))
	b.add_theme_stylebox_override("pressed",style(Color("#ae7650"),Color("#f4d9a6")))
	b.add_theme_stylebox_override("disabled",style(Color("#c6b59c"),Color("#ab957a")))
	for token in ["font_color","font_hover_color","font_focus_color"]:b.add_theme_color_override(token,INK)
	b.add_theme_color_override("font_pressed_color",Color("#fff4d9"));b.add_theme_color_override("font_disabled_color",Color("#866f59"))
	var focus=style(Color(0,0,0,0),Color("#9a532f"),2);focus.set_border_width_all(2);b.add_theme_stylebox_override("focus",focus)
	p.add_child(b);return b
func row(p:Node)->HBoxContainer:
	var h=HBoxContainer.new();h.add_theme_constant_override("separation",7);p.add_child(h);return h
func inset(p:Node)->VBoxContainer:
	var box=PanelContainer.new();box.add_theme_stylebox_override("panel",style(Color("#f0ce9d"),Color("#b3815c"),8));p.add_child(box);box.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var v=VBoxContainer.new();v.add_theme_constant_override("separation",5);box.add_child(v);return v
func open(p:Dictionary,base:String,values:Dictionary,sink:Callable)->void:
	name="BodyExpBallWindow";title="经验值球 · 人物／元婴";size=Vector2i(566,438);min_size=Vector2i(530,410);unresizable=true;transient=true;exclusive=true;close_requested.connect(close)
	profile=p;writer=sink;source=base;model.setup(base,values)
	var pad=MarginContainer.new();pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for e in ["left","right","top","bottom"]:pad.add_theme_constant_override("margin_"+e,9)
	add_child(pad)
	var frame=PanelContainer.new();frame.add_theme_stylebox_override("panel",style(Color("#ddb88a"),Color("#ad7951"),9));pad.add_child(frame)
	var v=VBoxContainer.new();v.add_theme_constant_override("separation",7);frame.add_child(v)
	var tabs=row(v);hero_tab=btn("人物",tabs,choose.bind("person"));yuan_tab=btn("元婴",tabs,choose.bind("yuan"))
	for b in [hero_tab,yuan_tab]:b.toggle_mode=true;b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var cards=row(v);var left=inset(cards);var right=inset(cards);left.get_parent().custom_minimum_size.x=185;right.get_parent().custom_minimum_size.x=270
	var who_view=Control.new();who_view.clip_contents=true;who_view.custom_minimum_size=Vector2(145,104);left.add_child(who_view)
	var who=Role.get_role(p)
	hero_actor=Avatar.new();who_view.add_child(hero_actor);hero_actor.position=Vector2(68,101)
	if not who.is_empty() and hero_actor.configure(base,str(who.avatar),"idle",""):
		hero_actor.set_height_px(102);original_hero=true
	else:hero_actor.hide()
	yuan_face=TextureRect.new();yuan_face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);yuan_face.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;yuan_face.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;yuan_face.texture=Yuan.texture(base,"data/playerface/92.dds");who_view.add_child(yuan_face);yuan_face.hide()
	target_label=line("",left,17,true);target_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;state_label=line("",left,13,true)
	progress=ProgressBar.new();progress.show_percentage=false;progress.custom_minimum_size.y=11;left.add_child(progress)
	var heading=line("普通经验值球",right,18)
	var ar=model.source_model.icon(Body.ITEM)
	# The actual specialized original ball image is declared separately in Control.Ani.
	var dedicated=Art.frame(base,"AttributeM_ExpBallPic",0,"data/interface/AttributeMetamorphosed/ExpBallPic.dds")
	if not model.source_model.ball_row.is_empty() and dedicated!=null:ar={"texture":dedicated,"note":"实际原经验球使用界面图"}
	var item=row(right);var graphic=TextureRect.new();graphic.custom_minimum_size=Vector2(55,55);graphic.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;graphic.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;graphic.texture=ar.texture;item.add_child(graphic);graphic.visible=ar.texture!=null;heading.tooltip_text=ar.note
	stock=line("",item,14,true);stock.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	preview_label=line("",right,14,true);preview_label.custom_minimum_size.y=45
	var ops=row(right);buy=btn("补给一颗",ops,request.bind("buy"));buy.name="BuyOneBodyBall";use=btn("使用经验球",ops,request.bind("use"));use.name="UseOneBodyBall"
	for b in [buy,use]:b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	count_label=line("",v,15,true)
	line("人物本职与当前保育修行合计10次；元婴另10次。宠物仍在各自喂食页独立计数。",v,13,true)
	line("原普通球29灵石；此窗用单机银两补给与经验折算，只影响明确显示的目标，不更换参战体。",v,13,true)
	warning=line("请选择目标和操作。",v,14,true);warning.custom_minimum_size.y=43;warning.size_flags_vertical=Control.SIZE_EXPAND_FILL
	var actions=row(v);approve=btn("确认操作",actions,commit);approve.name="ConfirmBodyBallRisk";cancel=btn("取消",actions,discard);cancel.name="CancelBodyBallRisk";var spacer=Control.new();spacer.size_flags_horizontal=Control.SIZE_EXPAND_FILL;actions.add_child(spacer);btn("返回背包",actions,close)
	refresh();popup_centered()
func choose(k:String):
	if busy or k not in ["person","yuan"]:return
	model.cancel();pending={};tab=k;warning.text="请选择目标和操作。";refresh()
func refresh():
	var selected=model.target(profile,tab);var other=model.target(profile,"person")
	hero_tab.text="人物 · 保育修行" if other.get("body","")=="breeder" else "人物"
	hero_tab.set_pressed_no_signal(tab=="person");yuan_tab.set_pressed_no_signal(tab=="yuan")
	yuan_face.visible=tab=="yuan" and selected.get("ok",false) and yuan_face.texture!=null
	hero_actor.visible=tab=="person" and original_hero
	target_label.text="%s · Lv.%d"%[selected.name,selected.level] if selected.get("ok",false) else ("元婴尚未凝结或未核源" if tab=="yuan" else "本人状态不可核")
	state_label.text="经验 %d/%d"%[selected.xp,selected.step] if selected.get("ok",false) else str(selected.get("message",""))
	progress.max_value=maxi(1,int(selected.get("step",1)));progress.value=int(selected.get("xp",0))
	stock.text="背包 ×%s\n本机 %d 银两/颗\n余额 %s"%[profile.get("inventory",{}).get(Body.ITEM,0),model.price(),profile.get("gold","—")]
	var forecast=model.preview_growth(profile,selected) if selected.ok and not model.cfg.is_empty() else {}
	preview_label.text="本机实际XP +%d\nLv.%d → %d，经验余%d/%d"%[forecast.added,selected.level,forecast.level,forecast.xp,forecast.step] if forecast.get("ok",false) else str(forecast.get("message","选定有效目标后显示预览。"))
	var day=model.daily(profile)
	count_label.text="本职＋保育 %d/%d（保育%d/%d）　·　元婴 %d/%d"%[day.get("human",0),model.cfg.get("human_limit",10),day.get("breeder",0),model.cfg.get("breeder_limit",10),day.get("yuan",0),model.cfg.get("yuan_limit",10)] if not day.is_empty() else "主人或日期限额状态未核。"
	var b=model.check(profile,tab,"buy");var u=model.check(profile,tab,"use")
	var buy_risk=Interaction.review("silver",model.price(),["ordinary_buy"])
	var use_risk=Interaction.review("none",0,["stack_use"])
	buy.text="补给一颗 · %d银"%model.price() if model.price()>=0 else "补给未核"
	use.text="使用1颗 · "+("元婴" if tab=="yuan" else ("保育修行" if selected.get("body","")=="breeder" else "人物"))
	buy.disabled=not b.ok or not buy_risk.valid or not pending.is_empty() or busy;buy.tooltip_text=b.message
	use.disabled=not u.ok or not use_risk.valid or not pending.is_empty() or busy;use.tooltip_text=u.message
	approve.visible=not pending.is_empty();cancel.visible=approve.visible;approve.disabled=pending.is_empty();cancel.disabled=pending.is_empty()
	if pending.is_empty():
		shown_before=profile.duplicate(true);shown_tab=tab
		shown_plans={"buy":{"q":b.duplicate(true),"risk":buy_risk},"use":{"q":u.duplicate(true),"risk":use_risk}}
	if model.why!="":warning.text=model.why
	elif warning.text=="请选择目标和操作。" and not u.ok:warning.text=u.message
func _expired()->void:
	model.cancel();pending={};refresh();warning.text="实际目标、库存、日限或价格已变化，请核对新的报价；未操作。"
func request(kind:String)->void:
	var control=buy if kind=="buy" else use if kind=="use" else null
	if busy or not pending.is_empty() or control==null or control.disabled:return
	var shown=shown_plans.get(kind,{})
	if shown.is_empty() or not shown.q.get("ok",false) or not shown.risk.get("valid",false) or tab!=shown_tab or not Compare.same_data(profile,shown_before):
		_expired();return
	var risk=Interaction.review("silver",model.price(),["ordinary_buy"]) if kind=="buy" else Interaction.review("none",0,["stack_use"])
	if risk!=shown.risk:_expired();return
	var result=model.quote(profile,tab,kind)
	if not result.get("ok",false):model.cancel();pending={};refresh();warning.text=result.message;return
	# Quote includes the exact prospective target/daily/after in the retained
	# model. Reject day or source/amount drift even before the usual commit CAS.
	for k in ["target","daily","after","message","kind"]:
		if not Compare.same_data(model.pending.get(k),shown.q.get(k)):_expired();return
	if not Compare.same_data(model.pending.get("office_return",{}),shown.q.get("office_return",{})):_expired();return
	pending=result;pending.kind=kind
	if risk.confirm:
		warning.text=result.message+" "+str(risk.reason);refresh();return
	commit()
func discard()->void:
	model.cancel();pending={};warning.text="已取消，未消耗。";refresh()
func commit()->void:
	if busy or pending.is_empty():return
	var token=pending.token;var kind=str(pending.kind);pending={}
	busy=true
	var r=model.commit(profile,token,writer)
	busy=false;warning.text=r.message;refresh()
	if r.ok:updated.emit(r.message,kind)
func close():
	if closed:return
	closed=true;model.cancel();pending={};hide();queue_free()
