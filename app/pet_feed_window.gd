extends Window
## Compact local feed window; the original guide image depicts a different NPC dialogue.
signal updated(message:String)
const Feed=preload("res://game/pet_feed.gd")
var service=Feed.new()
var profile:Dictionary={}
var writer:Callable
var key=""
var pending={}
var pet_title:Label
var pet_state:Label
var xp_bar:ProgressBar
var held:Label
var growth_note:Label
var hint:Label
var purchase:Button
var feed:Button
var confirm:Button
var cancel:Button
var face:TextureRect
var closed=false
func label(s:String,p:Node,pt:int=15,wrap:bool=false)->Label:
	var n=Label.new();n.text=s;n.add_theme_font_size_override("font_size",pt)
	n.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART if wrap else TextServer.AUTOWRAP_OFF
	p.add_child(n);return n
func button(s:String,p:Node,cb:Callable)->Button:
	var b=Button.new();b.text=s;b.custom_minimum_size.y=32;b.pressed.connect(cb);p.add_child(b);return b
func row(p:Node)->HBoxContainer:
	var h=HBoxContainer.new();h.add_theme_constant_override("separation",8);p.add_child(h);return h
func open(p:Dictionary,id:String,source:String,values:Dictionary,births,save:Callable,portrait:Texture2D)->void:
	name="PetFeedWindow";title="幻兽喂食 · 圣兽魔晶";min_size=Vector2i(520,378);size=Vector2i(558,410)
	transient=true;exclusive=true;unresizable=true;close_requested.connect(close)
	profile=p;key=id;writer=save;service.setup(source,values,births)
	var pad=MarginContainer.new();pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for e in ["left","right","top","bottom"]:pad.add_theme_constant_override("margin_"+e,12)
	add_child(pad)
	var frame=PanelContainer.new();pad.add_child(frame)
	var box=StyleBoxFlat.new();box.bg_color=Color("#453229");box.border_color=Color("#b49162");box.set_border_width_all(1);box.set_corner_radius_all(4);box.set_content_margin_all(9);frame.add_theme_stylebox_override("panel",box)
	var v=VBoxContainer.new();v.add_theme_constant_override("separation",7);frame.add_child(v)
	var top=row(v);face=TextureRect.new();face.custom_minimum_size=Vector2(64,64);face.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;face.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;face.texture=portrait;top.add_child(face)
	var pet=VBoxContainer.new();pet.size_flags_horizontal=Control.SIZE_EXPAND_FILL;top.add_child(pet)
	pet_title=label("",pet,20);pet_state=label("",pet,14);xp_bar=ProgressBar.new();xp_bar.custom_minimum_size.y=11;xp_bar.show_percentage=false;pet.add_child(xp_bar)
	var div=HSeparator.new();v.add_child(div)
	var item=row(v);var art=service.icon();var icon=TextureRect.new();icon.custom_minimum_size=Vector2(42,42);icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;icon.texture=art.texture;icon.tooltip_text=art.note;item.add_child(icon)
	if art.texture==null:icon.hide()
	var desc=VBoxContainer.new();desc.size_flags_horizontal=Control.SIZE_EXPAND_FILL;item.add_child(desc)
	var name_=label(Feed.NAME,desc,18);name_.tooltip_text=art.note;held=label("",desc,14)
	purchase=button("补给一颗",item,preview.bind("buy"));feed=button("喂食一颗",item,preview.bind("feed"))
	growth_note=label("",v,14,true);growth_note.custom_minimum_size.y=39
	label("原规则：主人Lv.20起，喂前宠≤主人+3级；每宠每日魔晶2颗，与经验食物合计5颗。",v,13,true)
	label("此处是单机银两补给与XP折算，不是原提炼师兑换或原服XP公式。",v,13,true)
	hint=label("请选择操作，确定后才消耗。",v,14,true);hint.custom_minimum_size.y=44
	var actions=row(v);confirm=button("确认操作",actions,commit);cancel=button("取消核对",actions,discard)
	var spacer=Control.new();spacer.size_flags_horizontal=Control.SIZE_EXPAND_FILL;actions.add_child(spacer);button("返回出征",actions,close)
	refresh();popup_centered()
func refresh():
	var who=service.subject(profile,key)
	pet_title.text="无有效选择" if who.is_empty() else "%s · Lv.%d"%[who.name,who.pet.level]
	var day=service.daily(who)
	var step=int(service.values.get("pet_level_xp",1));xp_bar.max_value=maxi(1,step)
	xp_bar.value=0 if who.is_empty() else int(who.pet.xp)
	pet_state.text="主人 Lv.%s　·　宠经验 %s/%d　·　今日 %s/%d"%[profile.get("level","?"),who.get("pet",{}).get("xp","—"),step,day.get("crystals","?"),Feed.LIMIT]
	held.text="背包 ×%s　·　%s 银两/颗　·　余额 %s"%[profile.get("inventory",{}).get(Feed.ITEM,0),service.cfg.get("silver","—"),profile.get("gold","—")]
	var plan=Feed.Leveling.preview(who.pet,service.xp_per(),service.values) if not who.is_empty() and not service.row.is_empty() else {}
	growth_note.text="原数据：1800能量；本机折算 %d:%d → %d XP。\n本宠预览 Lv.%d → %d，战斗生命 +%d，攻击 +%d。"%[int(service.cfg.energy_divisor),1,plan.earned,who.pet.level,plan.level,plan.hp-int(who.pet.attrs.hp),plan.atk-int(who.pet.attrs.atk)] if plan.get("ok",false) else "原魔晶或个体成长未核。"
	var b=service.check(profile,key,"buy");var f=service.check(profile,key,"feed")
	purchase.disabled=not b.ok or not pending.is_empty();purchase.tooltip_text=b.message
	feed.disabled=not f.ok or not pending.is_empty();feed.tooltip_text=f.message
	confirm.disabled=pending.is_empty();cancel.disabled=pending.is_empty()
	if service.why!="":hint.text=service.why
	elif not f.ok and hint.text=="请选择操作，确定后才消耗。":hint.text=f.message
func preview(op:String):
	pending=service.quote(profile,key,op);hint.text=pending.message
	if not pending.ok:pending={}
	refresh()
func discard():
	service.cancel();pending={};hint.text="已取消，未消费也未增加经验。";refresh()
func commit():
	if pending.is_empty():return
	var token=pending.token;pending={}
	var r=service.commit(profile,token,writer);hint.text=r.message;refresh()
	if r.ok:updated.emit(r.message)
func close():
	if closed:return
	closed=true;service.cancel();pending={};hide();queue_free()
