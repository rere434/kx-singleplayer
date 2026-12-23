extends Window
## Warm native-style use dialog, supported old item names and original stats;
## dedicated 106/107 use-window screenshot has not been recovered.
signal updated(message:String)
const V=preload("res://game/vital_draughts.gd")
var model=V.new()
var profile={}
var writer:Callable
var target_picker:OptionButton
var item_picker:OptionButton
var request:Button
var approve:Button
var cancel_btn:Button
var title_label:Label
var info:Label
var active_info:Label
var status:Label
var token=0
var last=-1
func panel(bg:Color,edge:Color,pad:int=5)->StyleBoxFlat:
	var b=StyleBoxFlat.new();b.bg_color=bg;b.border_color=edge;b.set_border_width_all(1);b.set_corner_radius_all(4);b.set_content_margin_all(pad);return b
func label(p:Node,s:String,size_:int=15,wrap:bool=false)->Label:
	var l=Label.new();l.text=s;l.add_theme_font_size_override("font_size",size_);l.add_theme_color_override("font_color",Color("#573728"));l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART if wrap else TextServer.AUTOWRAP_OFF;p.add_child(l);return l
func button(p:Node,s:String,cb:Callable)->Button:
	var b=Button.new();b.text=s;b.custom_minimum_size.y=32
	b.add_theme_stylebox_override("normal",panel(Color("#f6dfb0"),Color("#b68251")))
	b.add_theme_stylebox_override("hover",panel(Color("#fff1c9"),Color("#cf9d6c")))
	b.add_theme_stylebox_override("disabled",panel(Color("#c6b59c"),Color("#ab957a")))
	for k in ["font_color","font_hover_color","font_focus_color"]:b.add_theme_color_override(k,Color("#573728"))
	p.add_child(b);b.pressed.connect(cb);return b
func open(p:Dictionary,src:String,births,sink:Callable,selected:String="")->void:
	name="VitalDraughtsWindow";title="临时丹药 · 战外服用";size=Vector2i(500,405);min_size=Vector2i(480,390);transient=true;exclusive=true;close_requested.connect(close)
	profile=p;writer=sink;model.load_source(src,births)
	var fill=PanelContainer.new();fill.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);fill.add_theme_stylebox_override("panel",panel(Color("#ddb88a"),Color("#a4744d"),12));add_child(fill)
	var body=VBoxContainer.new();body.add_theme_constant_override("separation",7);fill.add_child(body)
	title_label=label(body,"丹药 · 上限 / 敏捷 / 直伤",22)
	label(body,"给以下本人／自有个体服用（战斗外）",14)
	target_picker=OptionButton.new();target_picker.name="VitalTarget";body.add_child(target_picker)
	for k in ["hero","yuan"]+p.get("pets",{}).keys().map(func(k):return "pet/"+str(k)):
		var person=model.target(p,k)
		if person.is_empty():continue
		target_picker.add_item(person.name);target_picker.set_item_metadata(target_picker.item_count-1,k)
	target_picker.item_selected.connect(func(_i):discard())
	var active_scroll=ScrollContainer.new();active_scroll.custom_minimum_size.y=72;active_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;body.add_child(active_scroll)
	var records_box=VBoxContainer.new();records_box.size_flags_horizontal=Control.SIZE_EXPAND_FILL;active_scroll.add_child(records_box)
	active_info=label(records_box,"",14,true);active_info.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	label(body,"实际背包内临时丹",14)
	item_picker=OptionButton.new();item_picker.name="VitalHeld";body.add_child(item_picker);item_picker.item_selected.connect(func(_i):discard())
	info=label(body,"",15,true);info.custom_minimum_size.y=52
	var row=HBoxContainer.new();body.add_child(row)
	request=button(row,"预览服用",preview);approve=button(row,"确认服用",finish);cancel_btn=button(row,"取消",discard);button(row,"关闭",close)
	status=label(body,"原官网/丹方30分钟；本机物品说明至次晨7点。本机采用30分钟口径。",13,true)
	rebuild(selected);refresh();popup_centered()
func rebuild(preferred:String="")->void:
	item_picker.clear();var idx=-1
	for id in model.items:
		if int(profile.get("inventory",{}).get(id,0))<1:continue
		item_picker.add_item("%s ×%d"%[model.items[id].name,int(profile.inventory[id])]);item_picker.set_item_metadata(item_picker.item_count-1,id)
		if id==preferred:idx=item_picker.item_count-1
	if item_picker.item_count:item_picker.select(idx if idx>=0 else 0)
func key()->String:return str(target_picker.get_item_metadata(target_picker.selected)) if target_picker.selected>=0 else ""
func item()->String:return str(item_picker.get_item_metadata(item_picker.selected)) if item_picker.selected>=0 else ""
func refresh()->void:
	var t=model.now();var records=model.active_records(profile,key(),t);var lines=[]
	for stat in records:
		var r=records[stat];lines.append("%s +%s，剩余%d秒"%[V.stat_title(stat),V.amount_text(stat,r.amount),maxi(0,r.until-t)])
	active_info.text="当前药效："+("无" if lines.is_empty() else "\n"+"\n".join(lines))
	var it=model.items.get(item(),{})
	var res=model.check(profile,key(),item(),t)
	if not it.is_empty():info.text="%s：%s +%s（本机新服用%d秒）\n%s"%[it.name,V.stat_title(it.stat),V.amount_text(it.stat,it.amount),model.duration(it.stat),"同类不叠加，强药可替换。" if res.ok else res.message]
	else:info.text="背包没有已核可服用的临时丹；到药鼎炼制。" if model.why=="" else model.why
	request.disabled=not res.ok or token!=0;approve.visible=token!=0;cancel_btn.visible=token!=0
	last=t
func _process(_dt:float)->void:
	if not is_instance_valid(target_picker) or not visible:return
	if model.now()!=last:refresh()
func discard()->void:model.cancel();token=0;status.text="已取消，药品和临时状态不变。";refresh()
func preview()->void:
	var r=model.quote(profile,key(),item());token=int(r.get("token",0));status.text=r.message;refresh()
func finish()->void:
	var it=item();var r=model.commit(profile,token,writer);token=0;status.text=r.message
	if r.ok:rebuild(it);updated.emit(r.message)
	refresh()
func close()->void:model.cancel();queue_free();hide()
