extends VBoxContainer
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
var shelf:OptionButton
var train:Button
var actions:HBoxContainer
func button(label:String,cb:Callable)->Button:
	var b=Button.new();b.text=label;b.pressed.connect(cb);actions.add_child(b);return b
func setup(p:Dictionary,service,cb:Callable):
	name="IronWeaponCounter";profile=p;data=service;save_to=cb
	actions=HBoxContainer.new();add_child(actions)
	shelf=OptionButton.new();shelf.name="SwordShelf";shelf.custom_minimum_size.x=150;shelf.fit_to_longest_item=false;actions.add_child(shelf)
	for id in data.entries:
		var e=data.entries[id]
		shelf.add_item(str(e.name)+" · "+str(e.price)+"两"+("" if e.ready else "（未就绪）"));shelf.set_item_metadata(shelf.item_count-1,id)
	shelf.visible=shelf.item_count>1;shelf.item_selected.connect(func(i):choose(str(shelf.get_item_metadata(i))))
	order=button("武器商 · 铁剑",ask);confirm=button("确认购剑",purchase);change=button("佩戴铁剑",switch)
	train=button("单机练剑",ask_train)

	repair=button("清除失效的右手记录",ask_repair)
	status=Label.new();status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;status.size_flags_horizontal=SIZE_EXPAND_FILL;status.add_theme_font_size_override("font_size",13);add_child(status)
	confirm.hide()
	status.size_flags_horizontal=SIZE_EXPAND_FILL
	choose(data.hand(profile) if data.members.has(data.hand(profile)) else data.ID)
func choose(id:String)->void:
	if not data.members.is_empty() and not data.select_item(id):return
	for i in shelf.item_count:
		if shelf.get_item_metadata(i)==id:shelf.select(i);break
	var rec=data.record
	status.text=data.why if rec.is_empty() else ("%s：%d两，需Lv.%d / 剑熟练%d；攻击 +%d%%、+%d。"%[rec.name,rec.price,rec.level,rec.required_skill,rec.pct,rec.flat])
	confirm.hide();update_view()

func update_view():
	var v=data.equipped_state(profile,false)
	repair.visible=data._can_clear(profile) and not v.ok;repair.disabled=not save_to.is_valid()
	if repair.visible:status.text=v.message+" 可恢复资料，或确认只清槽。"
	order.disabled=not save_to.is_valid() or not data.check(profile,"buy").ok
	var name_=str(data.entries.get(data.item_id,{}).get("name",data.record.get("name","铁剑")))
	order.text="武器商 · "+name_
	change.text=("卸下" if data.hand(profile)==data.item_id else "佩戴")+name_
	change.disabled=not save_to.is_valid() or not data.check(profile,"remove" if data.hand(profile)==data.item_id else "wear").ok
	var practice=data.training_offer(profile);train.disabled=not save_to.is_valid() or not practice.ok
	train.tooltip_text=str(practice.message)
	var rank=preload("res://game/sword_training.gd").rank(profile,data.policy)
	train.text="单机练剑 · %d级"%rank if rank>=0 else "单机练剑 · 异常"
	train.visible=data.entries.size()>1 and data.eligible(profile)
	order.tooltip_text=data.check(profile,"buy").message
func ask():
	var r=data.quote(profile,"buy");confirm.text="确认购剑"
	status.text=("花%d两买%s？购买后仍须佩戴。"%[data.record.price,data.record.name]) if r.ok else r.message
	confirm.visible=r.ok
func ask_train():
	var r=data.quote(profile,"train");status.text=r.message;confirm.text="确认练剑";confirm.visible=r.ok
func ask_repair():
	var r=data.quote(profile,"clear_invalid")
	status.text=r.message;confirm.text="确认只清槽";confirm.visible=r.ok
func purchase():
	var r=data.commit(profile,save_to);confirm.hide();status.text=r.message;update_view()
	if r.ok:committed.emit()
func switch():
	confirm.hide();var r=data.quote(profile,"remove" if data.hand(profile)==data.item_id else "wear")
	if r.ok:r=data.commit(profile,save_to)
	status.text=r.message;update_view()
	if r.ok:committed.emit()
