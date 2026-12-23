extends HBoxContainer
## Small local counter within equipment, with no fabricated vendor portrait or blank item art.
signal committed
var data
var profile:Dictionary
var save_to:Callable
var order:Button
var confirm:Button
var repair:Button
var change:Button
var status:Label
func button(label:String,cb:Callable)->Button:
	var b=Button.new();b.text=label;b.pressed.connect(cb);add_child(b);return b
func setup(p:Dictionary,service,cb:Callable):
	name="IronWeaponCounter";profile=p;data=service;save_to=cb
	order=button("武器商 · 铁剑",ask);confirm=button("确认购剑",purchase);change=button("佩戴铁剑",switch)
	repair=button("清除失效的右手记录",ask_repair)
	status=Label.new();status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;status.size_flags_horizontal=SIZE_EXPAND_FILL;status.add_theme_font_size_override("font_size",13);add_child(status)
	confirm.hide();status.text=data.why if not data.why.is_empty() else ("体形%d，已核实右手外观 %s；原铁剑31两，攻击 +2%% 和固定 +6。"%[int(data.record.get("look",0)),str(data.record.get("visual_id",""))])
	update_view()
func update_view():
	var v=data.equipped_state(profile,false)
	repair.visible=data._can_clear(profile) and not v.ok;repair.disabled=not save_to.is_valid()
	if repair.visible:status.text=v.message+" 可恢复资料，或确认只清槽。"
	order.disabled=not save_to.is_valid() or not data.check(profile,"buy").ok
	change.text="卸下铁剑" if data.hand(profile)==data.ID else "佩戴铁剑"
	change.disabled=not save_to.is_valid() or not data.check(profile,"remove" if data.hand(profile)==data.ID else "wear").ok
func ask():
	var r=data.quote(profile,"buy");confirm.text="确认购剑"
	status.text="花31两买铁剑？只扣本地银两，购买后仍须佩戴。" if r.ok else r.message
	confirm.visible=r.ok
func ask_repair():
	var r=data.quote(profile,"clear_invalid")
	status.text=r.message;confirm.text="确认只清槽";confirm.visible=r.ok
func purchase():
	var r=data.commit(profile,save_to);confirm.hide();status.text=r.message;update_view()
	if r.ok:committed.emit()
func switch():
	confirm.hide();var r=data.quote(profile,"remove" if data.hand(profile)==data.ID else "wear")
	if r.ok:r=data.commit(profile,save_to)
	status.text=r.message;update_view()
	if r.ok:committed.emit()
