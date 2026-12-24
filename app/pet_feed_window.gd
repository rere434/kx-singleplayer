extends Window
## Local unified pet-food window. Based on the two-inset, warm-paper experience
## ball source (jyq_06/07); unsupported hero/Yuan/child tabs are not simulated.
signal updated(message:String)
const Policy=preload("res://app/interaction_policy.gd")
var busy=false;var bound_uid="";var legacy_snapshot={}
const Feed=preload("res://game/pet_feed.gd")
const Distill=preload("res://game/distilled_feeding.gd")
var distill=Distill.new();var distill_tab:Button;var crystal_list:OptionButton;var distill_serve:Button
var distill_box:HBoxContainer;var distill_uid="";var distill_ids=[]
const INK=Color("#573728")
const DULL=Color("#81583b")
const GOLD=Color("#a86b3d")
var service=Feed.new()
var profile:Dictionary={}
var writer:Callable
var key=""
var selected_item=Feed.ITEM
var pending={}
var pet_title:Label
var pet_state:Label
var day_view:Label
var xp_bar:ProgressBar
var held:Label
var growth_note:Label
var item_title:Label
var item_graphic:TextureRect
var item_note:Label
var hint:Label
var purchase:Button
var feed:Button
var ball_purchase:Button
var ball_feed:Button
var crystal_tab:Button
var ball_tab:Button
var crystal_actions:HBoxContainer
var ball_actions:HBoxContainer
var confirm:Button
var cancel:Button
var face:TextureRect
var art={}
var closed=false
func style(bg:Color,edge:Color,pad:int=5)->StyleBoxFlat:
	var b=StyleBoxFlat.new();b.bg_color=bg;b.border_color=edge;b.set_border_width_all(1);b.set_corner_radius_all(4);b.set_content_margin_all(pad);return b
func label(s:String,p:Node,pt:int=15,wrap:bool=false,col:Color=INK)->Label:
	var n=Label.new();n.text=s;n.add_theme_font_size_override("font_size",pt);n.add_theme_color_override("font_color",col)
	n.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART if wrap else TextServer.AUTOWRAP_OFF
	p.add_child(n);return n
func button(s:String,p:Node,cb:Callable)->Button:
	var b=Button.new();b.text=s;b.custom_minimum_size.y=30;b.pressed.connect(cb);b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.add_theme_stylebox_override("normal",style(Color("#f6dfb0"),Color("#b68251")))
	b.add_theme_stylebox_override("hover",style(Color("#fff1c9"),Color("#cf9d6c")))
	b.add_theme_stylebox_override("pressed",style(Color("#ae7650"),Color("#f4d9a6")))
	b.add_theme_stylebox_override("disabled",style(Color("#c6b59c"),Color("#ab957a")))
	for token in ["font_color","font_hover_color","font_focus_color"]:b.add_theme_color_override(token,INK)
	b.add_theme_color_override("font_pressed_color",Color("#fff4d9"));b.add_theme_color_override("font_disabled_color",Color("#866f59"))
	var focus=style(Color(0,0,0,0),Color("#9a532f"),2);focus.set_border_width_all(2);b.add_theme_stylebox_override("focus",focus)
	p.add_child(b);return b
func row(p:Node)->HBoxContainer:
	var h=HBoxContainer.new();h.add_theme_constant_override("separation",8);p.add_child(h);return h
func inset(p:Node)->VBoxContainer:
	var frame=PanelContainer.new();frame.add_theme_stylebox_override("panel",style(Color("#f0ce9d"),Color("#b3815c"),8));p.add_child(frame);frame.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var v=VBoxContainer.new();v.add_theme_constant_override("separation",4);frame.add_child(v);return v
func open(p:Dictionary,id:String,source:String,values:Dictionary,births,save:Callable,portrait:Texture2D)->void:
	name="PetFeedWindow";title="幻兽喂食 · 魔晶 / 经验值球";min_size=Vector2i(530,410);size=Vector2i(568,448)
	transient=true;exclusive=true;unresizable=true;close_requested.connect(close);focus_exited.connect(func():
		if not closed and not pending.is_empty():discard())
	profile=p;key=id;writer=save;service.setup(source,values,births)
	bind_subject()
	if profile.get("inventory",{}).get(Distill.Batch.ITEM,0)>0:distill.setup(service)
	art={Feed.ITEM:service.icon(Feed.ITEM),Feed.BALL:service.icon(Feed.BALL)}
	if distill.batch.sha!="":art[Distill.Batch.ITEM]=service.icon(Distill.Batch.ITEM,distill.batch)
	var pad=MarginContainer.new();pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for e in ["left","right","top","bottom"]:pad.add_theme_constant_override("margin_"+e,10)
	add_child(pad)
	var frame=PanelContainer.new();pad.add_child(frame)
	frame.add_theme_stylebox_override("panel",style(Color("#ddb88a"),Color("#ad7951"),9))
	var v=VBoxContainer.new();v.add_theme_constant_override("separation",7);frame.add_child(v)
	var tabs=row(v)
	crystal_tab=button("圣兽魔晶",tabs,choose.bind(Feed.ITEM));ball_tab=button("经验值球",tabs,choose.bind(Feed.BALL))
	distill_tab=button("装备炼晶",tabs,choose.bind(Distill.Batch.ITEM));distill_tab.visible=not Distill.Batch.inspect(profile).get("pieces",{}).is_empty()
	for b in [crystal_tab,ball_tab,distill_tab]:
		b.toggle_mode=true;b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var top=row(v);var left=inset(top);var right=inset(top)
	left.get_parent().custom_minimum_size.x=168;right.get_parent().custom_minimum_size.x=270
	var pet_header=label("已选本人幻兽",left,13,false,DULL);pet_header.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	face=TextureRect.new();face.custom_minimum_size=Vector2(76,76);face.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;face.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;face.texture=portrait;left.add_child(face)
	pet_title=label("",left,17,true);pet_title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;pet_state=label("",left,13,true)
	xp_bar=ProgressBar.new();xp_bar.custom_minimum_size.y=12;xp_bar.show_percentage=false;left.add_child(xp_bar)
	item_title=label("",right,17,true)
	var cards=row(right)
	item_graphic=TextureRect.new();item_graphic.custom_minimum_size=Vector2(52,52);item_graphic.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;item_graphic.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;cards.add_child(item_graphic)
	var facts=VBoxContainer.new();facts.size_flags_horizontal=Control.SIZE_EXPAND_FILL;cards.add_child(facts)
	held=label("",facts,14,true);item_note=label("",facts,13,true,DULL)
	growth_note=label("",right,14,true);growth_note.custom_minimum_size.y=43
	crystal_actions=row(right);purchase=button("补给一颗",crystal_actions,preview.bind("buy",Feed.ITEM));feed=button("喂食一颗",crystal_actions,preview.bind("feed",Feed.ITEM))
	ball_actions=row(right);ball_purchase=button("补给一颗",ball_actions,preview.bind("buy",Feed.BALL));ball_feed=button("使用经验球",ball_actions,preview.bind("feed",Feed.BALL))
	for b in [purchase,feed,ball_purchase,ball_feed]:b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	distill_box=row(right);crystal_list=OptionButton.new();distill_box.add_child(crystal_list);crystal_list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	crystal_list.item_selected.connect(func(i):distill.cancel();pending={};distill_uid=distill_ids[i];refresh())
	distill_serve=button("喂这颗",distill_box,preview_distill)
	day_view=label("",v,15,true)
	label("魔晶原规则：主人20级、喂前≤主人+3级；经验球的本机等级门槛独立可调。每宠共享5次，魔晶至多2次。",v,13,true,DULL)
	label("银费与XP均为单机规则；此处只接本人幻兽，不冒称原人物/元婴/婴儿功能。",v,13,true,DULL)
	hint=label("普通操作点击明确按钮即执行；高价或高值晶再确认一次。",v,14,true);hint.custom_minimum_size.y=44;hint.size_flags_vertical=Control.SIZE_EXPAND_FILL
	var actions=row(v);confirm=button("确认操作",actions,commit);cancel=button("取消核对",actions,discard)
	var spacer=Control.new();spacer.size_flags_horizontal=Control.SIZE_EXPAND_FILL;actions.add_child(spacer);button("返回出征",actions,close)
	if service.row.is_empty() and not service.ball_row.is_empty() and service.cfg.get("ball_enabled",false):selected_item=Feed.BALL
	refresh();popup_centered()
func choose(id:String)->void:
	if id not in [Feed.ITEM,Feed.BALL,Distill.Batch.ITEM]:return
	if not pending.is_empty():service.cancel();distill.cancel();pending={}
	selected_item=id;hint.text="普通操作点击明确按钮即执行；高价或高值晶再确认一次。";refresh()
func refresh():
	var who=service.subject(profile,key)
	pet_title.text="无有效选择" if who.is_empty() else "%s · Lv.%d\n%s"%[who.name,who.pet.level,who.uid.right(10)]
	var day=service.daily(who)
	var step=preload("res://game/experience_progression.gd").threshold(profile,"pet",int(who.get("pet",{}).get("level",1)),int(service.values.get("pet_level_xp",1)));xp_bar.max_value=maxi(1,step)
	xp_bar.value=0 if who.is_empty() else int(who.pet.xp)
	pet_state.text="主人 Lv.%s　·　经验 %s/%d"%[profile.get("level","?"),who.get("pet",{}).get("xp","—"),step]
	day_view.text="今日魔晶 %d/2　·　共享喂食 %d/5　·　经验球还可用 %d 次"%[int(day.get("crystals",0)),int(day.get("total",0)),Feed.TOTAL-int(day.get("total",0))] if not day.is_empty() else "本个体日限记录未核，不能用药。"
	var dynamic=selected_item==Distill.Batch.ITEM
	distill_box.visible=dynamic;distill_tab.set_pressed_no_signal(dynamic)
	if dynamic:
		crystal_tab.set_pressed_no_signal(false);ball_tab.set_pressed_no_signal(false);crystal_actions.hide();ball_actions.hide()
		var ledger=Distill.Batch.inspect(profile);var pieces=ledger.get("pieces",{})
		distill_ids=pieces.keys();distill_ids.sort_custom(func(a,b):return int(a)<int(b))
		if distill_uid not in distill_ids:distill_uid=distill_ids[0] if not distill_ids.is_empty() else ""
		crystal_list.clear()
		for uid in distill_ids:crystal_list.add_item("#%s · %d能量"%[uid,int(pieces[uid].energy)])
		if distill_uid!="":crystal_list.select(distill_ids.find(distill_uid))
		var q=distill.preview(profile,key,distill_uid)
		var ar=art.get(Distill.Batch.ITEM,{"texture":null,"note":"无本机提炼原物证据"})
		item_title.text="圣兽魔晶 · 装备提炼";item_graphic.texture=ar.texture;item_graphic.visible=ar.texture!=null;item_title.tooltip_text=ar.note
		held.text="有提炼记录 %d 颗；不消耗其他来历同名物。"%pieces.size()
		item_note.text="选择一颗查看实际能量与本宠经验；不从这里购买。"
		growth_note.text=q.message;distill_serve.disabled=not q.ok or not pending.is_empty() or not same_subject();crystal_list.disabled=distill_ids.is_empty() or not pending.is_empty()
		confirm.visible=not pending.is_empty();cancel.visible=not pending.is_empty();confirm.disabled=pending.is_empty();cancel.disabled=pending.is_empty()
		return
	var ball=selected_item==Feed.BALL
	crystal_tab.set_pressed_no_signal(not ball);ball_tab.set_pressed_no_signal(ball)
	crystal_actions.visible=not ball;ball_actions.visible=ball
	var row_=service.item(selected_item)
	item_title.text=Feed.BALL_NAME if ball else Feed.NAME
	held.text="背包 ×%s　·　%s 银两/颗\n余额 %s"%[profile.get("inventory",{}).get(selected_item,0),service.price(selected_item),profile.get("gold","—")]
	var ar=art.get(selected_item,{"texture":null,"note":"未核原图"})
	item_graphic.texture=ar.texture;item_graphic.visible=ar.texture!=null;item_title.tooltip_text=str(ar.note)
	item_note.text=("原物品：29灵石；本机 +%d XP"%service.xp_per(Feed.BALL) if ball else "原1800能量；本机 +%d XP"%service.xp_per()) if not row_.is_empty() else str(service.item_errors.get(selected_item,"原表未核"))
	var plan=Feed.Leveling.preview(who.pet,service.xp_per(selected_item),service.values,profile) if not who.is_empty() and not row_.is_empty() else {}
	growth_note.text="等级 Lv.%d → %d；经验余%d/%d\n战斗生命 +%d，攻击 +%d。"%[who.pet.level,plan.level,plan.xp,plan.need,plan.hp-int(who.pet.attrs.hp),plan.atk-int(who.pet.attrs.atk)] if plan.get("ok",false) else "此原件或个体成长暂未核。"
	var b=service.check(profile,key,"buy",Feed.ITEM);var f=service.check(profile,key,"feed",Feed.ITEM)
	var bb=service.check(profile,key,"buy",Feed.BALL);var bf=service.check(profile,key,"feed",Feed.BALL)
	purchase.text="购一颗（%d银）"%service.price(Feed.ITEM);purchase.disabled=not b.ok or not pending.is_empty() or not same_subject();purchase.tooltip_text=b.message
	feed.disabled=not f.ok or not pending.is_empty() or not same_subject();feed.tooltip_text=f.message
	ball_purchase.text="购一颗（%d银）"%service.price(Feed.BALL);ball_purchase.disabled=not bb.ok or not pending.is_empty() or not same_subject();ball_purchase.tooltip_text=bb.message
	ball_feed.disabled=not bf.ok or not pending.is_empty() or not same_subject();ball_feed.tooltip_text=bf.message
	confirm.visible=not pending.is_empty();cancel.visible=not pending.is_empty();confirm.disabled=pending.is_empty();cancel.disabled=pending.is_empty()
	if service.why!="":hint.text=service.why
	elif hint.text.begins_with("普通操作") and not (bf if ball else f).ok:hint.text=(bf if ball else f).message
func bind_subject():
	var who=service.subject(profile,key)
	bound_uid=str(who.get("uid",""))
	legacy_snapshot=who.get("pet",{}).duplicate(true) if bound_uid.begins_with("legacy:") else {}
func same_subject()->bool:
	var who=service.subject(profile,key)
	return bound_uid!="" and who.get("uid")==bound_uid and (not bound_uid.begins_with("legacy:") or who.pet==legacy_snapshot)
func preview(op:String,id:String=Feed.ITEM):
	if closed or busy or id!=selected_item or not same_subject() or not pending.is_empty():return
	pending=service.quote(profile,key,op,id);hint.text=pending.message
	if not pending.ok:pending={};refresh();return
	var decision=Policy.review("silver" if op=="buy" else "none",pending.silver if op=="buy" else 0,["ordinary_buy" if op=="buy" else "stack_use"])
	if not decision.get("valid",false):service.cancel();pending={};hint.text=decision.reason;refresh();return
	if decision.confirm:
		hint.text+="\n"+decision.reason;refresh()
	else:commit()
func preview_distill()->void:
	if closed or busy or selected_item!=Distill.Batch.ITEM or not same_subject() or not pending.is_empty():return
	pending=distill.quote(profile,key,distill_uid);hint.text=pending.message
	if not pending.ok:pending={};refresh();return
	var decision=Policy.review("none",0,["rare_item"] if int(pending.origin.energy)>=18000 else ["stack_use"])
	if not decision.get("valid",false):distill.cancel();pending={};hint.text=decision.reason;refresh();return
	if decision.confirm:hint.text+="\n"+decision.reason;refresh()
	else:commit()
func discard():
	service.cancel();distill.cancel();pending={};hint.text="已取消，未消费也未增加经验。";refresh()
func commit():
	if closed or busy or pending.is_empty():return
	if not same_subject():discard();hint.text="当前个体已变，未消耗；请关闭重选。";return
	var token=pending.token;pending={};busy=true
	var r=distill.commit(profile,token,writer) if selected_item==Distill.Batch.ITEM else service.commit(profile,token,writer)
	busy=false
	if r.ok:bind_subject()
	hint.text=r.message;refresh()
	if r.ok:updated.emit(r.message)
func close():
	if closed:return
	closed=true;service.cancel();distill.cancel();pending={};hide();queue_free()
