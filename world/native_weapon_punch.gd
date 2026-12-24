extends VBoxContainer
## Restricted on-site dialogue. No material sales, off-hand guesses, gem replacement or gear exchange.
signal back_requested
const Smith=preload("res://game/socket_smith.gd")
const Iron=preload("res://game/iron_weapon.gd")
const State=preload("res://game/addition_state.gd")
const NativeArt=preload("res://app/npc_dialog_art.gd")
var onsite:=true
var persist_profile=Callable()
var profile={}
var system=Smith.new()
var art=NativeArt.new()
var options={}
var initial:Label
var info:Label
var yes:Button
var no:Button
var token=0
var hand=""
func setup(p:Dictionary,source:String,book)->void:
	name="WeaponPunch";profile=p;system.setup(source,book.socket_source);art.setup(source)
	var stage=CenterContainer.new();add_child(stage);stage.size_flags_vertical=SIZE_EXPAND_FILL
	var panel=PanelContainer.new();stage.add_child(panel);panel.custom_minimum_size.x=490
	var frame=art.tex("bg",1);var skin:StyleBox
	if frame!=null:
		var n=StyleBoxTexture.new();n.texture=frame
		for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:n.set_texture_margin(side,18);n.set_content_margin(side,22)
		skin=n
	else:
		var n=StyleBoxFlat.new();n.bg_color=Color("#f3e1c2");n.set_corner_radius_all(7);n.set_content_margin_all(22);skin=n
	panel.add_theme_stylebox_override("panel",skin)
	var col=VBoxContainer.new();panel.add_child(col)
	initial=words(col,"");info=words(col,"")
	for op in ["open_weapon","open_weapon2"]:
		options[op]=button(col,"给主手开第一个洞 · 3颗血脂石" if op=="open_weapon" else "给主手开第二个洞 · 10颗血脂石",ask.bind(op))
	yes=button(col,"确认消耗所需血脂石",accept);no=button(col,"取消本次开洞",discard)
	button(col,"离开齐大师",func():discard();back_requested.emit());refresh()
func words(col:Control,s:String)->Label:
	var l=Label.new();col.add_child(l);l.text=s;l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;l.add_theme_color_override("font_color",Color("#773f29"));return l
func button(col:Control,t:String,fn:Callable)->Button:
	var b=Button.new();col.add_child(b);b.text=t;b.flat=true;b.alignment=HORIZONTAL_ALIGNMENT_LEFT;b.icon=art.tex("choice")
	b.add_theme_constant_override("icon_max_width",18);b.add_theme_color_override("font_color",Color("#833e32"));b.add_theme_color_override("font_hover_color",Color("#ae332b"));b.add_theme_color_override("font_disabled_color",Color("#88735f"));b.pressed.connect(fn);return b
func refresh():
	hand=Iron.hand(profile)
	var known=not hand.is_empty() and system.facts.weapon_id(hand)
	var gear=system.facts.row(hand) if known else {}
	var holes=int(State.record(profile,hand).get("socket",{}).get("holes",0)) if known else 0
	initial.text="玲珑巧手仙齐大师\n%s　｜　%d/2孔　｜　血脂石：%d颗\n原版副手独立；本机未接副手实物。"%[str(gear.get("name","没有可核验的已佩主手")),holes,int(profile.get("inventory",{}).get(State.BLOOD,0))]
	for op in options:
		var q=system.preview(profile,op,hand);options[op].disabled=not q.ok or token>0;options[op].tooltip_text=q.message
	yes.visible=token>0;no.visible=token>0
func ask(op:String)->void:
	if not options.has(op):return
	var r=system.quote(profile,op,Iron.hand(profile));token=int(r.get("token",0));info.text=r.message;refresh()
func discard()->void:
	system.cancel();token=0;info.text="已取消，血脂石没有消耗。";refresh()
func accept()->void:
	var r=system.commit(profile,token,persist_profile);token=0;info.text=r.message;refresh()
