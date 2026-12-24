extends VBoxContainer
## Small local counter within equipment, with no fabricated vendor portrait or blank item art.
signal committed
const School=preload("res://game/school_weapon.gd")
var skills_note:Label
var school_mode:=false
var data
var profile:Dictionary
var save_to:Callable
var order:Button
var confirm:Button
var repair:Button
var reserve:Button
var change:Button
var status:Label
var shelf:OptionButton
var train:Button
var actions:HBoxContainer
func button(label:String,cb:Callable)->Button:
	var b=Button.new();b.text=label;b.pressed.connect(cb);actions.add_child(b);return b
func setup(p:Dictionary,service,cb:Callable):
	name="IronWeaponCounter";profile=p;data=service;save_to=cb;school_mode=School.eligible(profile) and service.has_method("check_for")
	actions=HBoxContainer.new();add_child(actions)
	shelf=OptionButton.new();shelf.name="SwordShelf";shelf.custom_minimum_size.x=150;shelf.fit_to_longest_item=false;actions.add_child(shelf)
	for id in data.entries:
		var e=data.entries[id]
		shelf.add_item(str(e.name)+(" · 品质%d／已持有"%int(e.quality_rank) if int(e.get("quality_rank",0))>0 else (" · 锻造取得" if e.get("advanced",false) else " · "+str(e.price)+"两"))+("" if e.ready else "（未就绪）"));shelf.set_item_metadata(shelf.item_count-1,id)
	shelf.visible=shelf.item_count>1;shelf.item_selected.connect(func(i):choose(str(shelf.get_item_metadata(i))))
	order=button("武器商 · 铁剑",ask);confirm=button("确认购剑",purchase);change=button("佩戴铁剑",switch)
	train=button("单机练剑",ask_train)

	repair=button("清除失效的右手记录",ask_repair)
	reserve=Button.new();reserve.name="SecondWeaponReserve";reserve.pressed.connect(_reserve_change);add_child(reserve)
	status=Label.new();status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;status.size_flags_horizontal=SIZE_EXPAND_FILL;status.add_theme_font_size_override("font_size",13);add_child(status)
	confirm.hide()
	status.size_flags_horizontal=SIZE_EXPAND_FILL
	if school_mode:
		var card=PanelContainer.new();add_child(card);var skin=StyleBoxFlat.new();skin.bg_color=Color("#d7b28b");skin.border_color=Color("#ac7548");skin.set_border_width_all(2);skin.set_corner_radius_all(5);card.add_theme_stylebox_override("panel",skin)
		skills_note=Label.new();skills_note.add_theme_color_override("font_color",Color("#57331e"));skills_note.add_theme_font_size_override("font_size",14);skills_note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;card.add_child(skills_note)
		choose(data.hand(profile) if data.members.has(data.hand(profile)) else data.item_id)
	else:choose(data.hand(profile) if data.members.has(data.hand(profile)) else data.ID)
func choose(id:String)->void:
	if not data.members.is_empty() and not data.select_item(id):return
	for i in shelf.item_count:
		if shelf.get_item_metadata(i)==id:shelf.select(i);break
	var rec=data.record
	status.text=data.why if rec.is_empty() else ("%s：%d两，需Lv.%d / %s熟练%d；攻击 +%d%%、+%d。"%[rec.name,rec.price,rec.level,str(rec.get("class_name","剑")),rec.required_skill,rec.pct,rec.flat])
	if not rec.is_empty() and (int(rec.get("quality_rank",0))>0 or rec.get("advanced",false)):status.text="%s〔品质%d〕，本人已有进阶武器，非货架售品；需Lv.%d / %s熟练%d；攻击 +%d%%、+%d。"%[rec.name,int(rec.quality_rank),rec.level,str(rec.get("class_name","剑")),rec.required_skill,rec.pct,rec.flat]
	if school_mode and not rec.is_empty():status.text+=" "+("原武器模型与本类动作已核。" if rec.visual!="" else "仅实战属性，缺原外形："+rec.visual_reason)
	confirm.hide();update_view()

func update_view():
	var v=data.equipped_state(profile,false)
	repair.visible=data._can_clear(profile) and not v.ok;repair.disabled=not save_to.is_valid()
	if repair.visible:status.text=v.message+" 可恢复资料，或确认只清槽。"
	order.disabled=not save_to.is_valid() or not data.check(profile,"buy").ok
	var name_=str(data.entries.get(data.item_id,{}).get("name",data.record.get("name","本门武器（未核）" if school_mode else "铁剑")))
	order.text="武器商 · "+name_
	change.text=("卸下" if data.hand(profile)==data.item_id else "佩戴")+name_
	change.disabled=not save_to.is_valid() or not data.check(profile,"remove" if data.hand(profile)==data.item_id else "wear").ok
	var practice=data.training_offer(profile);train.disabled=not save_to.is_valid() or not practice.ok
	train.tooltip_text=str(practice.message)
	var rank=preload("res://game/sword_training.gd").rank(profile,data.policy) if not school_mode else School.skill(profile,str(data.record.get("class","")),data.policy)
	train.text=("单机练武 · %d级"%rank if rank>=0 else "单机练武") if school_mode else ("单机练剑 · %d级"%rank if rank>=0 else "单机练剑 · 异常")
	if school_mode:
		var names={};var stats=[]
		for e in data.entries.values():
			if names.has(e.class):continue
			names[e.class]=true;stats.append(e.class_name+" Lv"+str(School.skill(profile,e.class,data.policy)))
		var state=profile.get(School.RANK,{})
		var used=int(state.get("wins_used",0)) if state is Dictionary else 0
		skills_note.text="武器熟练度　"+ "　｜　".join(stats)+"　｜　普通胜场："+str(profile.get("wins",0))+"，已用："+str(used)+"（单机传习，不是原服经验条）"
		train.text="提升已佩武器熟练度"
	train.visible=data.entries.size()>1 and data.eligible(profile)
	order.tooltip_text=data.check(profile,"buy").message
	var slot=preload("res://game/second_weapon_slot.gd")
	var unpin=slot.held(profile,str(data.item_id))
	var offer=slot.bind_option(profile,str(data.item_id),data,true) if unpin else {}
	reserve.text=("解除第二武器位 · " if unpin else "登记到第二武器位 · ")+name_
	reserve.disabled=not save_to.is_valid() or (not offer.get("ok",false) if unpin else not slot.good_id(data.item_id) or data.hand(profile)==data.item_id or slot.piece(profile,str(data.item_id)).is_empty() or slot.piece(profile,data.hand(profile)).is_empty())
	reserve.tooltip_text="选择本人已合法取得、不同实际UID的原武器。高品/高阶须原实物UID；仅简单普通追加与磨损可交换，有孔/其他效果暂锁。第二位平时不叠加属性；战中辅助→换兵器。"
func _reserve_change():
	var slot=preload("res://game/second_weapon_slot.gd");var id=str(data.item_id)
	var r=slot.store(profile,id,data,slot.held(profile,id),save_to);status.text=r.message;update_view()
	if r.ok:committed.emit()
func ask():
	var r=data.quote(profile,"buy");confirm.text="确认购武器" if school_mode else "确认购剑"
	status.text=("花%d两买%s？购买后仍须佩戴。"%[data.record.price,data.record.name]) if r.ok else r.message
	confirm.visible=r.ok
func ask_train():
	var r=data.quote(profile,"train");status.text=r.message;confirm.text="确认练武" if school_mode else "确认练剑";confirm.visible=r.ok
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
