extends VBoxContainer
signal back_requested
var onsite=true
var persist_profile:Callable
var p:Dictionary
var system=preload("res://game/forge_stone_exchange.gd").new()
var art=preload("res://app/npc_dialog_art.gd").new()
var col:VBoxContainer
var token=0
var ask:Button
var confirm:Button
var cancel:Button
var status:Label
var stock:Label
func button(title:String,cb:Callable)->Button:
	var b=Button.new();b.text=title;b.pressed.connect(cb);b.icon=art.tex("choice");b.flat=true;b.alignment=HORIZONTAL_ALIGNMENT_LEFT;b.add_theme_color_override("font_color",Color("#793d27"));b.add_theme_color_override("font_hover_color",Color("#b83825"));b.add_theme_color_override("font_disabled_color",Color("#846f62"));b.add_theme_constant_override("icon_max_width",20);col.add_child(b);return b
func setup(profile:Dictionary,base:String,book):
	p=profile;system.setup(base,book);art.setup(base);add_spacer(true)
	var box=PanelContainer.new();add_child(box);var bg=art.tex("bg",1)
	if bg:
		var skin=StyleBoxTexture.new();skin.texture=bg
		for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:skin.set_texture_margin(side,18);skin.set_content_margin(side,20)
		box.add_theme_stylebox_override("panel",skin)
	else:
		var skin=StyleBoxFlat.new();skin.bg_color=Color("#f3e1c2");skin.set_content_margin_all(18);box.add_theme_stylebox_override("panel",skin)
	col=VBoxContainer.new();box.add_child(col)
	var panel=Label.new();panel.text="童小灵 · 兑换强化斑斓石";panel.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;col.add_child(panel);panel.add_theme_color_override("font_color",Color("#672e21"))
	stock=Label.new();stock.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;col.add_child(stock);stock.add_theme_color_override("font_color",Color("#693723"))
	ask=button("放入5枚斑斓石",offer);confirm=button("确认兑换1枚强化斑斓石",accept);cancel=button("取消，不消耗",discard)
	status=Label.new();status.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;col.add_child(status);status.add_theme_color_override("font_color",Color("#6b3925"))
	button("返回童小灵",func():discard();back_requested.emit())
	status.text="只收随身已有的普通石，确认后才结算。";refresh()
func refresh():
	var a=system.State.inspect(p);var n=system.Attach.material_qty(p,a,system.PLAIN);var m=system.Attach.material_qty(p,a,system.STRONG)
	stock.text="普通斑斓石：%s　强化斑斓石：%s"%[str(n) if n>=0 else "未核",str(m) if m>=0 else "未核"]
	var q=system.preview(p);ask.disabled=token!=0 or not q.ok;ask.tooltip_text=q.message;confirm.visible=token!=0;cancel.visible=token!=0
func offer():
	var q=system.quote(p);token=int(q.get("token",0));status.text=q.message;refresh()
func discard():
	token=0;system.cancel();status.text="已撤销，原材料未动。";refresh()
func accept():
	var t=token;token=0;var out=system.commit(p,t,persist_profile);status.text=out.message;refresh()
