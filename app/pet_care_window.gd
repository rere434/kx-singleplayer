extends Window
## Independent local medicine supply and original-item administration. No alleged restored bath UI.
signal updated(message:String)
const Care=preload("res://game/pet_care.gd")
const Policy=preload("res://app/interaction_policy.gd")
var bound_uid="";var legacy_snapshot={};var busy=false
var service=Care.new()
var profile:Dictionary={}
var writer:Callable
var picked=""
var quote={}
var badge:Label
var meter:ProgressBar
var hint:Label
var selected_summary:Label
var approve:Button
var cancel:Button
var purchase={}
var use={}
var counts={}
var portrait:TextureRect
var closed=false
var hygiene_popup:Window
var hygiene_base=""
var hygiene_birth
var hygiene_face:Texture2D
func label(s:String,p:Node,pt:int=16,wrap:bool=false)->Label:
	var n=Label.new();n.text=s;n.add_theme_font_size_override("font_size",pt)
	n.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART if wrap else TextServer.AUTOWRAP_OFF
	p.add_child(n);return n
func button(s:String,p:Node,cb:Callable)->Button:
	var b=Button.new();b.text=s;b.custom_minimum_size.y=31;b.pressed.connect(cb);p.add_child(b);return b
func hbox(p:Node)->HBoxContainer:
	var n=HBoxContainer.new();n.add_theme_constant_override("separation",8);p.add_child(n);return n
func open(p:Dictionary,key:String,base:String,sink:Callable,face:Texture2D,birth=null)->void:
	name="PetCareWindow";title="幻兽照料 · 本机补给";min_size=Vector2i(510,376);size=Vector2i(556,414)
	transient=true;exclusive=true;unresizable=true;close_requested.connect(close)
	profile=p;picked=key;writer=sink;hygiene_base=base;hygiene_birth=birth;hygiene_face=face;service.load_source(base);bind_subject()
	var pad=MarginContainer.new();pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge in ["left","right","top","bottom"]:pad.add_theme_constant_override("margin_"+edge,12)
	add_child(pad)
	var frame=PanelContainer.new();pad.add_child(frame)
	var skin=StyleBoxFlat.new();skin.bg_color=Color("#453229");skin.border_color=Color("#b49162");skin.set_border_width_all(1);skin.set_corner_radius_all(4)
	for edge in ["left","right","top","bottom"]:skin.set_content_margin(SIDE_LEFT if edge=="left" else SIDE_RIGHT if edge=="right" else SIDE_TOP if edge=="top" else SIDE_BOTTOM,8)
	frame.add_theme_stylebox_override("panel",skin)
	var v=VBoxContainer.new();v.add_theme_constant_override("separation",6);frame.add_child(v)
	var top=hbox(v);portrait=TextureRect.new();portrait.custom_minimum_size=Vector2(64,64);portrait.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;portrait.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;portrait.texture=face;top.add_child(portrait)
	var stat=VBoxContainer.new();stat.size_flags_horizontal=Control.SIZE_EXPAND_FILL;top.add_child(stat)
	badge=label("",stat,20);selected_summary=label("",stat,14)
	meter=ProgressBar.new();meter.max_value=100;meter.show_percentage=false;meter.custom_minimum_size.y=9;stat.add_child(meter)
	label("原丹药忠诚效果；采购渠道及银费为离线单机补足。",v,13,true)
	for id in Care.IDS:
		var row=hbox(v);var graphic=TextureRect.new();graphic.custom_minimum_size=Vector2(34,34);graphic.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;graphic.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;row.add_child(graphic)
		var art=service.icon(id);graphic.texture=art.texture;graphic.tooltip_text=art.note
		if art.texture==null:
			graphic.hide()
		var line=VBoxContainer.new();line.size_flags_horizontal=Control.SIZE_EXPAND_FILL;row.add_child(line)
		label("%s　忠诚 +%d"%[Care.FACTS[id][0],Care.FACTS[id][1]],line)
		counts[id]=label("",line,13)
		counts[id].tooltip_text=art.note
		purchase[id]=button("购入",row,preview.bind(id,"buy"))
		use[id]=button("服用",row,preview.bind(id,"use"))
	var sep=HSeparator.new();v.add_child(sep)
	hint=label("选定本人幻兽后，普通购入/服用直接一枚；高价再确认一次。",v,14,true);hint.custom_minimum_size.y=47
	var actions=hbox(v);approve=button("确认操作",actions,commit);cancel=button("取消核对",actions,discard)
	var spacer=Control.new();spacer.size_flags_horizontal=Control.SIZE_EXPAND_FILL;actions.add_child(spacer)
	if hygiene_birth!=null:button("清洁丹",actions,open_hygiene)
	button("返回出征",actions,close)
	focus_exited.connect(func():
		if not closed and not quote.is_empty():discard())
	refresh()
	popup_centered()
func refresh()->void:
	var who=service.subject(profile,picked)
	badge.text="未选择有效幻兽" if who.is_empty() else "%s · %s"%[who.name,bound_uid.right(10)]
	selected_summary.text="" if who.is_empty() else "忠诚 %d / 100　·　出征需 %d　·　%d 银两"%[who.loyalty,who.deploy_min,int(profile.gold)]
	meter.value=who.get("loyalty",0)
	for id in Care.IDS:
		var item=service.items.get(id,{})
		var price=service.cfg.get("prices",{}).get(id)
		counts[id].text="未核原丹药" if item.is_empty() else "背包 ×%s　·　%s 银两"%[str(profile.get("inventory",{}).get(id,0)),price]
		var buy=service.check(profile,picked,id,"buy")
		var consume=service.check(profile,picked,id,"use")
		purchase[id].text="购一枚（%s银）"%str(price) if not item.is_empty() else "购入"
		purchase[id].disabled=not buy.ok or not quote.is_empty() or not same_subject()
		purchase[id].tooltip_text=buy.message
		use[id].text="服用（%d→%d）"%[consume.who.loyalty,consume.after] if consume.ok else "服用一枚"
		use[id].disabled=not consume.ok or not quote.is_empty() or not same_subject()
		use[id].tooltip_text=consume.message
	approve.visible=not quote.is_empty();cancel.visible=not quote.is_empty()
	approve.disabled=quote.is_empty();cancel.disabled=quote.is_empty()
	if service.why!="":hint.text=service.why
func bind_subject()->void:
	var who=service.subject(profile,picked)
	bound_uid=str(who.get("uid","")) if not who.is_empty() else ""
	legacy_snapshot={}
	if not who.is_empty() and bound_uid=="":
		bound_uid="legacy:"+picked;legacy_snapshot=who.pet.duplicate(true)
func same_subject()->bool:
	var who=service.subject(profile,picked)
	if who.is_empty() or bound_uid=="":return false
	return who.uid==bound_uid if not bound_uid.begins_with("legacy:") else (who.uid=="" and who.pet==legacy_snapshot)
func preview(id:String,op:String)->void:
	if closed or busy or not quote.is_empty() or not same_subject():return
	quote=service.quote(profile,picked,id,op);hint.text=quote.message
	if not quote.ok:quote={};refresh();return
	var review=Policy.review("silver" if op=="buy" else "none",quote.price if op=="buy" else 0,["ordinary_buy" if op=="buy" else "stack_use"])
	if not review.get("valid",false):service.cancel();quote={};hint.text=review.reason;refresh();return
	if review.confirm:hint.text+="\n"+review.reason;refresh()
	else:commit()
func discard()->void:
	service.cancel();quote={};hint.text="已取消，银两、丹药与忠诚不变。";refresh()
func commit()->void:
	if closed or busy or quote.is_empty():return
	if not same_subject():discard();hint.text="当前个体已变，未消费；请重新选择。";return
	var q=quote.duplicate(true);quote={};busy=true
	var r=service.commit(profile,q.token,writer);busy=false;hint.text=r.message
	if r.ok:bind_subject()
	refresh()
	if r.ok:updated.emit(r.message)
func open_hygiene()->void:
	if closed or busy or is_instance_valid(hygiene_popup) or not quote.is_empty() or not same_subject():return
	var popup=preload("res://app/pet_hygiene_window.gd").new();hygiene_popup=popup;add_child(popup)
	popup.updated.connect(func(msg):refresh();updated.emit(msg))
	popup.open(profile,picked,hygiene_base,hygiene_birth,writer,hygiene_face)
func close()->void:
	if closed:return
	closed=true;service.cancel();quote={};hide();queue_free()
