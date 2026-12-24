extends Window
## Actual dedicated original BuyEggType rows, not fabricated EmoneyShop merchandise.
signal purchased(message:String,egg:String)
const Packs=preload("res://game/egg_package.gd")
var profile:Dictionary
var model
var writer:Callable
var selection:ItemList
var balance:Label
var feedback:Label
var preview:Button
var confirm:Button
var cancel:Button
var close_btn:Button
var quote={}
var quantity:SpinBox
var presets={}
var audit_popup:Window
const INK=Color("#593a29")
const EDGE=Color("#ad7950")
static func box(bg:Color,pad:int=5)->StyleBoxFlat:
	var s=StyleBoxFlat.new();s.bg_color=bg;s.border_color=EDGE;s.set_border_width_all(1);s.set_corner_radius_all(5)
	s.content_margin_left=pad;s.content_margin_top=pad;s.content_margin_right=pad;s.content_margin_bottom=pad
	return s
func button(host:Node,label_:String,cb:Callable)->Button:
	var b=Button.new();b.text=label_;b.custom_minimum_size.y=32;host.add_child(b);b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	b.add_theme_color_override("font_color",INK);b.add_theme_color_override("font_hover_color",INK);b.add_theme_color_override("font_pressed_color",INK);b.add_theme_color_override("font_focus_color",INK)
	b.add_theme_stylebox_override("normal",box(Color("#ecd0a2")));b.add_theme_stylebox_override("hover",box(Color("#ffe0ac")));b.add_theme_stylebox_override("pressed",box(Color("#d9b17a")));b.add_theme_stylebox_override("disabled",box(Color("#ceb99b")))
	b.pressed.connect(cb);return b
func open(p:Dictionary,root:String,births,sink:Callable)->void:
	profile=p;writer=sink;model=Packs.source(root,births,true)
	title="原灵石购蛋 · 孵化所";size=Vector2i(540,430);min_size=Vector2i(390,320);transient=true;exclusive=true
	close_requested.connect(queue_free)
	var panel=PanelContainer.new();panel.add_theme_stylebox_override("panel",box(Color("#f8e5bd"),10));add_child(panel);panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var base=VBoxContainer.new();panel.add_child(base);base.add_theme_constant_override("separation",8)
	var top=HBoxContainer.new();base.add_child(top)
	var heading=Label.new();heading.size_flags_horizontal=Control.SIZE_EXPAND_FILL;heading.text="原蛋货目 · 真实已赚灵石";heading.add_theme_font_size_override("font_size",20);heading.add_theme_color_override("font_color",INK);top.add_child(heading)
	var check_rows=button(top,"本机全目录 · 查缺项",open_audit);check_rows.name="EggOfferCheck";check_rows.size_flags_horizontal=Control.SIZE_SHRINK_END
	balance=Label.new();balance.add_theme_color_override("font_color",INK);base.add_child(balance)
	var optional=Label.new();optional.text="旗1补完非原已证限购：默认关闭；开发参数表可独立启用普通/坐骑储备。";optional.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;optional.add_theme_color_override("font_color",INK);base.add_child(optional)
	selection=ItemList.new();selection.name="DirectEggChoices";selection.size_flags_vertical=Control.SIZE_EXPAND_FILL;selection.fixed_icon_size=Vector2i(48,48);selection.max_columns=2;selection.same_column_width=true
	selection.add_theme_stylebox_override("panel",box(Color("#fff2d5")));selection.add_theme_color_override("font_color",INK);base.add_child(selection)
	for e in model.direct_ids():
		var r=model.offer_for(e);var f=model.facts.get(e,{})
		var icon=model.portrait(e) if not f.is_empty() else null
		var i=selection.add_item(str(model.source_defs[e].name)+(" · %d灵石"%r.price if not r.is_empty() else " · 缺原件")+(" · 本机补完" if model.limited_rows.has(e) else ""),icon)
		selection.set_item_metadata(i,e);var reason=model.disabled_reason(e);selection.set_item_disabled(i,r.is_empty() or reason!="");selection.set_item_tooltip(i,reason if reason!="" else "原专用购蛋名录与物品同价；缺原身体或技能证据不能冒充完整战宠。")
	selection.item_selected.connect(func(_i):quote={};sync_presets();refresh())
	var line=HBoxContainer.new();base.add_child(line)
	var cap=Packs.batch_limit();var label=Label.new();label.text="购买数量";label.add_theme_color_override("font_color",INK);line.add_child(label)
	quantity=SpinBox.new();quantity.name="DirectEggQuantity";quantity.min_value=1;quantity.max_value=maxi(1,cap);quantity.step=1;quantity.value=1;quantity.editable=cap>1;line.add_child(quantity)
	quantity.value_changed.connect(func(_v):quote={};refresh())
	for n in [2,5,10,0]:
		var b=button(line,"全部" if n==0 else str(n),quantity_preset.bind(n));b.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN;b.custom_minimum_size=Vector2(34,28);presets[n]=b
	var rule=Label.new();rule.text="本机每笔上限 %d 枚，无折扣"%cap if cap>0 else "本机批量参数有误，只能买1枚";rule.add_theme_color_override("font_color",INK);line.add_child(rule)
	feedback=Label.new();feedback.add_theme_color_override("font_color",INK);feedback.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;feedback.custom_minimum_size.y=48;base.add_child(feedback)
	var actions=HBoxContainer.new();base.add_child(actions)
	preview=button(actions,"核对购蛋",check);preview.name="DirectEggPreview"
	confirm=button(actions,"确认扣灵石",commit_choice);confirm.name="DirectEggConfirm"
	cancel=button(actions,"取消确认",cancel_choice);cancel.name="DirectEggCancel"
	close_btn=button(actions,"返回孵化所",queue_free);close_btn.name="DirectEggClose"
	sync_presets();refresh();popup_centered()
func selected_egg()->String:
	var ids=selection.get_selected_items()
	return "" if ids.is_empty() else str(selection.get_item_metadata(ids[0]))
func sync_presets()->void:
	var e=selected_egg();var cap=model.available_direct_batch(profile,e) if e!="" else 0
	if quantity!=null:
		quantity.max_value=maxi(1,cap if model.limited_rows.has(e) else Packs.batch_limit());quantity.value=mini(quantity.value,quantity.max_value);quantity.editable=quantity.max_value>1
	for n in presets:presets[n].disabled=cap<2 or (int(n)>0 and int(n)>cap)
func quantity_preset(n:int)->void:
	var cap=model.available_direct_batch(profile,selected_egg())
	if cap<2 or (n!=0 and (n<2 or n>cap)):return
	quote={};quantity.value=cap if n==0 else n;refresh()
func refresh(msg:String="")->void:
	var w=load(Packs.SPIRIT).ledger(profile)
	balance.text="持有实际已赚灵石：%d（不联网、不充值）"%int(w.get("balance",0))
	var ids=selection.get_selected_items()
	var e=selected_egg();var limited=model.limited_rows.has(e);var left=model.limited_remaining(e,profile) if limited else 1
	preview.disabled=ids.is_empty() or (limited and left<1);preview.visible=quote.is_empty()
	confirm.disabled=quote.is_empty();confirm.visible=not quote.is_empty();cancel.disabled=quote.is_empty();cancel.visible=not quote.is_empty()
	feedback.text=msg if msg!="" else (str(quote.message) if not quote.is_empty() else ("本机补完：此人物本种终身可购余%d枚（非原服限购）。"%left if limited else "按原购蛋表与物品表的同价，买到实际持蛋；回孵化位逐枚使用，不再扣银两。"))
func check()->void:
	var ids=selection.get_selected_items();if ids.is_empty():return
	quote={}
	var e=str(selection.get_item_metadata(ids[0]));var count=int(quantity.value)
	var q=model.quote_direct(profile,e) if count==1 else model.quote_direct_batch(profile,e,count)
	if not q.ok:refresh(q.message);return
	quote=q;refresh();cancel.grab_focus()
func cancel_choice()->void:
	quote={};refresh("已取消；原灵石和蛋库存未改。")
func _unhandled_key_input(event:InputEvent)->void:
	if event.is_action_pressed("ui_cancel"):
		if not quote.is_empty():cancel_choice()
		else:queue_free()
		set_input_as_handled()
func commit_choice()->void:
	if quote.is_empty() or not writer.is_valid():return
	if int(quantity.value)!=int(quote.get("count",1)):quote={};refresh("数量已变，请重新核对。");return
	var q=model.purchase_direct_batch(profile,quote) if quote.has("count") else model.purchase_direct(profile,quote)
	if not q.ok:quote={};refresh(q.message);return
	var result=writer.call(q.profile.duplicate(true))
	if not result is Dictionary or result.get("ok")!=true:refresh("保存失败；实际灵石、蛋库存与收据均未改。");return
	var e=str(quote.egg);profile.clear();profile.merge(q.profile,true);quote={};sync_presets();refresh(q.message);purchased.emit(q.message,e)

func open_audit():
	if model==null or is_instance_valid(audit_popup):return
	model=Packs.source(model.root,model.births,true)
	var child=load("res://app/egg_offer_audit_window.gd").new();audit_popup=child;add_child(child);child.open(model)
