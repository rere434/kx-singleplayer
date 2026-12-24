extends Window
## Original NPC-dialog skin if available. No invented portrait of 暗修罗.
const Soul=preload("res://game/shura_souls.gd")
const Art=preload("res://app/npc_dialog_art.gd")
var p={}
var world={}
var source=""
var values={}
var writer:Callable
var info:Label
var hint:Label
var yes:Button
var preview:Button
var cancel:Button
var planned={}
func label(parent:Node,s:String,pt:int=15)->Label:
	var t=Label.new();parent.add_child(t);t.text=s;t.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;t.add_theme_font_size_override("font_size",pt);t.add_theme_color_override("font_color",Color("#6a3c2d"));return t
func button(parent:Node,s:String,cb:Callable)->Button:
	var b=Button.new();parent.add_child(b);b.text=s;b.pressed.connect(cb);b.size_flags_horizontal=Control.SIZE_EXPAND_FILL;return b
func open(profile:Dictionary,w:Dictionary,root_:String,v:Dictionary,save:Callable):
	name="ShuraSoulExchange";title="修罗 · 魂魄兑换";size=Vector2i(570,280);min_size=Vector2i(550,270);unresizable=true;transient=true;exclusive=true;close_requested.connect(queue_free)
	p=profile;world=w.duplicate(true);source=root_;values=v;writer=save
	var shell=Panel.new();add_child(shell);shell.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var skin=StyleBoxFlat.new();skin.bg_color=Color("#f6dfc1");skin.border_color=Color("#b77f71");skin.set_border_width_all(4);skin.set_corner_radius_all(9);shell.add_theme_stylebox_override("panel",skin)
	var art=Art.new();art.setup(source);var bg=art.tex("bg")
	if bg!=null:
		var t=TextureRect.new();shell.add_child(t);t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);t.texture=bg;t.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;t.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var vbox=VBoxContainer.new();shell.add_child(vbox);vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);vbox.offset_left=30;vbox.offset_top=27;vbox.offset_right=-30;vbox.offset_bottom=-23;vbox.add_theme_constant_override("separation",9)
	label(vbox,"暗修罗 · 原收魂出处",20)
	info=label(vbox,"",17);hint=label(vbox,"",15);hint.size_flags_vertical=Control.SIZE_EXPAND_FILL
	var row=HBoxContainer.new();vbox.add_child(row);preview=button(row,"预览全部兑换",offer);yes=button(row,"确认兑换",finish);cancel=button(row,"取消",discard);button(row,"返回官职",queue_free)
	refresh();popup_centered()
func refresh():
	var l=Soul.ledger(p);var a=Soul.exchange(p,world,source,values)
	info.text="当前魂魄 %s · 累计已兑换 %s"%[str(l.get("balance","未核")),str(l.get("redeemed","未核"))]
	if planned.is_empty():hint.text=str(a.message)
	preview.disabled=not a.ok or not planned.is_empty();yes.disabled=planned.is_empty();cancel.disabled=planned.is_empty()
func offer():
	planned=Soul.exchange(p,world,source,values)
	if not planned.get("ok",false):planned={}
	else:hint.text=planned.message
	refresh()
func discard():
	planned={};refresh()
func finish():
	var q=planned;planned={}
	var r=Soul.commit_exchange(p,world,source,values,q,writer);refresh();hint.text=r.message
