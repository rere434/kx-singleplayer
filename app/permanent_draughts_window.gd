extends Window
## New local one-time consumable confirmation, reusing the existing warm form;
## actual point assignment remains on the existing source-backed player/yuan panes.
signal updated(message:String)
const Role=preload("res://game/role_creation.gd")
var model
var profile:Dictionary={}
var writer:Callable
var target_picker:OptionButton
var item_picker:OptionButton
var request:Button
var approve:Button
var cancel_btn:Button
var current_info:Label
var status:Label
var info:Label
var token=0
var shown_quote={}
var shown_before={}
var shown_key=""
var shown_item=""
var busy=false
func lab(p:Node,val:String,sz:int=15)->Label:
	var l=Label.new();l.text=val;l.add_theme_font_size_override("font_size",sz);l.add_theme_color_override("font_color",Color("#573728"));l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;p.add_child(l);return l
func btn(p:Node,s:String,cb:Callable)->Button:
	var b=Button.new();b.text=s;b.custom_minimum_size.y=31;p.add_child(b);b.pressed.connect(cb);return b
func open(p:Dictionary,service,sink:Callable,selected:String=""):
	name="PermanentDraughtsWindow";title="永久属性丹 · 战外服用";size=Vector2i(510,365);min_size=Vector2i(450,335);transient=true;exclusive=true;close_requested.connect(close)
	profile=p;model=service;writer=sink
	var fill=PanelContainer.new();fill.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var skin=StyleBoxFlat.new();skin.bg_color=Color("#ddb88a");skin.border_color=Color("#a4744d");skin.set_border_width_all(1);skin.set_content_margin_all(12);fill.add_theme_stylebox_override("panel",skin);add_child(fill)
	var body=VBoxContainer.new();body.add_theme_constant_override("separation",7);fill.add_child(body)
	lab(body,"永久自由属性点",22);lab(body,"选择自己的真实身体；低阶四种仅人物。",14)
	target_picker=OptionButton.new();target_picker.name="PermanentTarget";body.add_child(target_picker)
	for k in ["hero","yuan"]:
		var who=model.target(profile,k)
		if who.ok:target_picker.add_item(who.name);target_picker.set_item_metadata(target_picker.item_count-1,k)
	target_picker.item_selected.connect(func(_i):discard())
	current_info=lab(body,"",14)
	item_picker=OptionButton.new();item_picker.name="PermanentHeld";body.add_child(item_picker);item_picker.item_selected.connect(func(_i):discard())
	info=lab(body,"",15);info.custom_minimum_size.y=55
	var row=HBoxContainer.new();body.add_child(row);request=btn(row,"服用永久丹",preview);request.name="UsePermanentDose";approve=btn(row,"确认永久服用",finish);approve.name="ConfirmIrreversiblePermanentDose";cancel_btn=btn(row,"取消",discard);btn(row,"关闭",close)
	status=lab(body,"原每种限使用一次，身体收据独立；幻兽永久丹原暂停，未开放。",13)
	rebuild(selected);refresh();popup_centered()
func rebuild(selected:String=""):
	item_picker.clear();var chosen=-1
	for id in model.items:
		var n=profile.get("inventory",{}).get(id,0)
		if not Role._exact_int(n,1,999999):continue
		item_picker.add_item("%s ×%d"%[model.items[id].name,int(n)]);item_picker.set_item_metadata(item_picker.item_count-1,id)
		if selected==id:chosen=item_picker.item_count-1
	if item_picker.item_count:item_picker.select(maxi(0,chosen))
func key()->String:return str(target_picker.get_item_metadata(target_picker.selected)) if target_picker.selected>=0 else ""
func item()->String:return str(item_picker.get_item_metadata(item_picker.selected)) if item_picker.selected>=0 else ""
func refresh():
	var person=model.target(profile,key())
	current_info.text="尚未分配 %d 点 · 本身体已用 %d 种永久丹"%[person.free,person.total] if person.ok else person.message
	var r=model.check(profile,key(),item())
	info.text=r.message if not r.ok else "%s · 原丹药%d级\n%s\n永久消耗一枚，不能撤销已服用记录。"%[r.name,model.items[item()].level,r.message]
	request.disabled=not r.ok or token!=0 or busy;approve.visible=token!=0;cancel_btn.visible=token!=0
	approve.disabled=token==0;cancel_btn.disabled=token==0
	if token==0:
		shown_quote=r.duplicate(true);shown_before=profile.duplicate(true);shown_key=key();shown_item=item()
func discard():
	model.cancel();token=0;status.text="已取消，丹药及自由点不变。";refresh()
func _expired():
	model.cancel();token=0;refresh();status.text="实际物品、身体或自由点已变化；未服用，请重新核对。"
func preview()->void:
	if busy or token!=0 or request.disabled:return
	if not shown_quote.get("ok",false) or profile!=shown_before or key()!=shown_key or item()!=shown_item:
		_expired();return
	var q=model.quote(profile,key(),item())
	if not q.get("ok",false):model.cancel();refresh();status.text=q.message;return
	token=int(q.get("token",0));var proof=q.duplicate(true);proof.erase("token")
	if token<=0 or proof!=shown_quote:_expired();return
	# Always one actual irreversible review, even for an ordinary-price item.
	status.text=q.message+" 永久消耗，明确确认一次。";refresh()
func finish()->void:
	if busy or token<=0:return
	var id=item();var tk=token;token=0
	busy=true
	var q=model.commit(profile,tk,writer)
	busy=false;status.text=q.message
	if q.ok:rebuild(id);updated.emit(q.message)
	refresh()
func close():
	model.cancel();token=0;queue_free();hide()
