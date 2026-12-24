extends Control
## A real local management window. No pretend interior, house teleport or remotely emulated NPC.
const H=preload("res://game/local_home.gd")
const Role=preload("res://game/role_creation.gd")
var h;var w;var app;var model
var own_slot=""
var own_role={}
var panel:PanelContainer
var tabs:TabContainer
var title:Label
var info:Label
var status:Label
var house_pic:TextureRect
var register_btn:Button
var house_upgrade:Button
var build_rows={}
var job_note:Label
var finish_btn:Button
var refine_btn:Button
var xp_btn:Button
var ware_note:Label
var item_select:OptionButton
var item_qty:SpinBox
var deposit_btn:Button
var withdraw_btn:Button
var gold_qty:SpinBox
var gold_deposit:Button
var gold_withdraw:Button
var pet_note:Label
var pet_in_select:OptionButton
var pet_out_select:OptionButton
var pet_in:Button
var pet_out:Button
var opened=false
var last_tick=-1
var message=""
var entry_art:Texture2D
func context()->bool:
	return is_instance_valid(app) and is_instance_valid(w) and app.screen=="world" and app.world_view==w and not w.is_queued_for_deletion() and not app.training and not app.block_save and app.scan_result.get("ok",false) and w.state().external and not w.state().tour and not w.state().engaged and app.SLOT==own_slot and Role.get_role(app.profile)==own_role
func stationary()->bool:return context() and w.state().steps_left==0
func style(bg:String,border:String)->StyleBoxFlat:
	var s=StyleBoxFlat.new();s.bg_color=Color(bg);s.border_color=Color(border);s.set_border_width_all(2);s.set_corner_radius_all(5)
	for z in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:s.set_content_margin(z,5)
	return s
func txt(t:String,px:int=14,warm:bool=false)->Label:
	var l=Label.new();l.text=t;l.add_theme_font_size_override("font_size",px);l.add_theme_color_override("font_color",Color("#ffe9b7") if warm else Color("#6b281d"));return l
func btn(n:String,t:String,call:Callable)->Button:
	var b=Button.new();b.name=n;b.text=t;b.focus_mode=Control.FOCUS_NONE;b.add_theme_color_override("font_color",Color("#722d20"));b.add_theme_color_override("font_hover_color",Color("#722d20"));b.add_theme_stylebox_override("normal",style("#ebbe89","#a9633d"));b.add_theme_stylebox_override("hover",style("#ffdfa0","#a9633d"));b.pressed.connect(call);return b
func skin_icon(section:String)->Texture2D:
	var a=w._s._ani("ani/control.ani");var rel=str(a.get(section.to_lower(),""))
	return w._s.texture(w._s.locate(rel)) if rel.begins_with("data/interface/") else null
func setup(hud,world,host):
	name="LocalHomeHost";h=hud;w=world;app=host;own_slot=host.SLOT;own_role=Role.get_role(host.profile).duplicate(true)
	mouse_filter=MOUSE_FILTER_IGNORE;set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	panel=PanelContainer.new();panel.name="HomeWindow";panel.z_index=34;panel.mouse_filter=MOUSE_FILTER_STOP;panel.add_theme_stylebox_override("panel",style("#d89f76","#984d36"));add_child(panel);panel.hide()
	var root=VBoxContainer.new();panel.add_child(root)
	var header=HBoxContainer.new();root.add_child(header)
	var art=TextureRect.new();art.custom_minimum_size=Vector2(34,30);art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;art.texture=skin_icon("Main_HouseInfoBtn");art.visible=art.texture!=null;header.add_child(art)
	title=txt("我的房屋   /   本机管理",21);title.size_flags_horizontal=SIZE_EXPAND_FILL;header.add_child(title);header.add_child(btn("HomeClose","×",close))
	info=txt("原住宅未核；本机管理，不进入伪住宅。",13);info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;info.custom_minimum_size=Vector2(540,44);root.add_child(info)
	var slot=HBoxContainer.new();root.add_child(slot)
	# Source picture, only if the exact original ANI entry resolves. Text fallback doesn't impersonate an asset.
	house_pic=TextureRect.new();house_pic.custom_minimum_size=Vector2(45,42);house_pic.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;house_pic.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;slot.add_child(house_pic)
	register_btn=btn("HomeRegister","登记首宅 · 消耗闲庭小居建造令",_confirm_register);slot.add_child(register_btn)
	var other=txt("2/3号住宅暂未开放",12);other.size_flags_horizontal=SIZE_EXPAND_FILL;slot.add_child(other)
	house_upgrade=btn("HomeUpgrade","升级房屋",_operate.bind("upgrade",""));slot.add_child(house_upgrade)
	tabs=TabContainer.new();tabs.name="HomeTabs";tabs.size_flags_vertical=SIZE_EXPAND_FILL;root.add_child(tabs)
	# Match the original warm paper panel, not the inherited dark global TabContainer.
	tabs.add_theme_stylebox_override("panel",style("#edc69e","#ac6b4d"));tabs.add_theme_stylebox_override("tab_selected",style("#f3c88a","#a96342"));tabs.add_theme_stylebox_override("tab_unselected",style("#b87754","#9a573e"));tabs.add_theme_stylebox_override("tab_hovered",style("#e7b17f","#9a573e"));tabs.add_theme_color_override("font_selected_color",Color("#632a21"));tabs.add_theme_color_override("font_unselected_color",Color("#fff2cf"));tabs.add_theme_color_override("font_hovered_color",Color("#64291d"))
	var col=VBoxContainer.new();col.name="房屋建筑";tabs.add_child(col)
	job_note=txt("",13);job_note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;job_note.custom_minimum_size=Vector2(530,46);col.add_child(job_note)
	finish_btn=btn("HomeFinish","确认竣工",_operate.bind("finish",""));col.add_child(finish_btn)
	for id in H.FAC:
		var row=HBoxContainer.new();col.add_child(row)
		var desc=txt(H.FAC[id],13);desc.custom_minimum_size=Vector2(412,43);desc.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;desc.size_flags_horizontal=SIZE_EXPAND_FILL;row.add_child(desc)
		var b=btn("Build"+id,"建造",_operate.bind("build",id));row.add_child(b);build_rows[id]=[desc,b]
	var grant=HBoxContainer.new();col.add_child(grant)
	refine_btn=btn("HomeRefine","领取主将修为",_operate.bind("refine",""));grant.add_child(refine_btn)
	xp_btn=btn("HomeXP","领取经验小金库",_operate.bind("xp",""));grant.add_child(xp_btn)
	var store=VBoxContainer.new();store.name="物品仓库";tabs.add_child(store)
	ware_note=txt("须先完成物品仓库。",14);ware_note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;ware_note.custom_minimum_size=Vector2(520,54);store.add_child(ware_note)
	var amount=HBoxContainer.new();store.add_child(amount)
	item_select=OptionButton.new();item_select.name="HomeItem";item_select.size_flags_horizontal=SIZE_EXPAND_FILL;amount.add_child(item_select);item_select.item_selected.connect(func(_i):_refresh_disabled())
	item_qty=SpinBox.new();item_qty.name="HomeItemQty";item_qty.min_value=1;item_qty.max_value=H.CAP;item_qty.value=1;item_qty.value_changed.connect(func(_x):_refresh_disabled());amount.add_child(item_qty)
	var bt=HBoxContainer.new();store.add_child(bt)
	deposit_btn=btn("HomeDepositItem","存入物品",_operate.bind("item_in",""));bt.add_child(deposit_btn)
	withdraw_btn=btn("HomeWithdrawItem","取出物品",_operate.bind("item_out",""));bt.add_child(withdraw_btn)
	var cash=HBoxContainer.new();store.add_child(cash)
	cash.add_child(txt("银两："));gold_qty=SpinBox.new();gold_qty.name="HomeGoldQty";gold_qty.min_value=1;gold_qty.max_value=H.MONEY_CAP;gold_qty.value=1;gold_qty.value_changed.connect(func(_x):_refresh_disabled());cash.add_child(gold_qty)
	gold_deposit=btn("HomeDepositGold","存入银两",_operate.bind("gold_in",""));cash.add_child(gold_deposit)
	gold_withdraw=btn("HomeWithdrawGold","取出银两",_operate.bind("gold_out",""));cash.add_child(gold_withdraw)
	var caution=txt("目前只收来源核实的七种普通建材与六种基础药品。保留装备、追加件、蛋、车、工具、令牌的专属账本，不允许跨仓复制。",13);caution.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;store.add_child(caution)
	var pets=VBoxContainer.new();pets.name="幻兽仓库";tabs.add_child(pets)
	pet_note=txt("须先完成幻兽仓库。",14);pet_note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;pet_note.custom_minimum_size=Vector2(520,60);pets.add_child(pet_note)
	var p1=HBoxContainer.new();pets.add_child(p1);pet_in_select=OptionButton.new();pet_in_select.name="HomePetIn";pet_in_select.size_flags_horizontal=SIZE_EXPAND_FILL;p1.add_child(pet_in_select);pet_in_select.item_selected.connect(func(_i):_refresh_disabled())
	pet_in=btn("HomeDepositPet","存入储备幻兽",_operate.bind("pet_in",""));p1.add_child(pet_in)
	var p2=HBoxContainer.new();pets.add_child(p2);pet_out_select=OptionButton.new();pet_out_select.name="HomePetOut";pet_out_select.size_flags_horizontal=SIZE_EXPAND_FILL;p2.add_child(pet_out_select);pet_out_select.item_selected.connect(func(_i):_refresh_disabled())
	pet_out=btn("HomeWithdrawPet","取出幻兽",_operate.bind("pet_out",""));p2.add_child(pet_out)
	var caut=txt("只存入原出生个体可核的独立储备宠，禁止主将、出征、候补及开局原生。全部字段原样转移，取回仍不自动出征。",13);caut.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;pets.add_child(caut)
	status=txt("",13);status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;status.custom_minimum_size=Vector2(540,42);root.add_child(status)
	panel.resized.connect(_center);h.resized.connect(_layout);w.map_changed.connect(func(_id):close());_layout()
func _center():
	if is_instance_valid(panel):panel.position=(size-panel.size)*.5
func _layout():
	if is_instance_valid(panel):panel.size=Vector2(minf(660,maxf(590,size.x-35)),minf(535,maxf(500,size.y-45)));_center()
func toggle():
	if opened:close();return
	if not context():return
	model=H.new();opened=true;panel.show();message=""
	if not model.prepare(app.source):message=model.why
	tabs.current_tab=0;_refresh(true);_layout()
func close():
	opened=false;panel.hide()
func _id(select_:OptionButton)->String:
	return str(select_.get_item_metadata(select_.selected)) if select_.selected>=0 else ""
func _choices(select_:OptionButton,rows:Dictionary):
	var prev=_id(select_);select_.clear()
	for id in rows:
		select_.add_item(str(rows[id]));select_.set_item_metadata(select_.item_count-1,id)
		if id==prev:select_.select(select_.item_count-1)
	if select_.item_count>0 and select_.selected<0:select_.select(0)
func _state()->Dictionary:return model.ledger(app.profile) if model!=null and model.signature!="" and context() else {}
func _confirm_register():
	if not stationary() or register_btn.disabled or panel.get_node_or_null("HomeRegistrationConfirm")!=null:return
	var d=ConfirmationDialog.new();d.name="HomeRegistrationConfirm";d.title="登记本机首宅";d.dialog_text="这将扣除一枚真实闲庭小居建造令，只登记本机房屋及功能，不进入或冒充原住宅场景。";d.ok_button_text="确认登记";panel.add_child(d)
	d.confirmed.connect(func():_operate("register","");d.queue_free())
	d.canceled.connect(d.queue_free);d.close_requested.connect(d.queue_free);d.popup_centered(Vector2i(430,170))
func _operate(op:String,id:String):
	if not stationary() or model==null or model.signature=="" or not app._wild_slot_current():message="档位或场景已经改变；没有写入。";_refresh(true);return
	var p=app.profile;var now=int(Time.get_unix_time_from_system());var r={}
	match op:
		"register":r=model.register(p,now)
		"build":r=model.start_build(p,id,now)
		"finish":r=model.finish_build(p,now)
		"upgrade":r=model.upgrade_home(p,now)
		"xp":r=model.claim_xp(p,now,int(app.book.values.level_xp))
		"refine":r=model.claim_refine(p,now,app.growth.initials)
		"item_in","item_out":r=model.transfer_item(p,_id(item_select),int(item_qty.value),op=="item_in",now)
		"gold_in","gold_out":r=model.transfer_gold(p,int(gold_qty.value),op=="gold_in",now)
		"pet_in","pet_out":r=model.pet_transfer(p,_id(pet_in_select if op=="pet_in" else pet_out_select),op=="pet_in",now,app.growth.initials)
	if not r.get("ok",false):message=r.get("message","未完成。");_refresh(true);return
	var saved=app._commit_world_shop(r.profile,w,app.profile,app.source,own_slot)
	if not saved.get("ok",false):message="未写入，令牌/材料/银/个体保持。"+str(saved.get("message",""));_refresh(true);return
	app.profile.clear();app.profile.merge(r.profile,true);message=r.message;app.tell(message);_refresh(true)
func _refresh_disabled():
	if not is_instance_valid(deposit_btn):return
	var d=_state();var enabled=not d.is_empty() and stationary() and int(d.level)>0 and int(Time.get_unix_time_from_system())>=int(d.last)
	var p=app.profile if context() else {};var warehouse=enabled and int(d.buildings.get("300",0))>0
	var id=_id(item_select);var qty=int(item_qty.value)
	deposit_btn.disabled=not warehouse or id=="" or int(p.get("inventory",{}).get(id,0))<qty
	withdraw_btn.disabled=not warehouse or id=="" or int(d.get("items",{}).get(id,0))<qty
	# Deposit quote accounts for actual per-stack slot consumption, not count of distinct IDs.
	if not deposit_btn.disabled:
		var copy=d.duplicate(true);copy.items[id]=int(copy.items.get(id,0))+qty
		deposit_btn.disabled=model.warehouse_slots(copy)>H.STORAGE_SLOTS[int(d.buildings["300"])] or int(copy.items[id])>H.CAP
	gold_deposit.disabled=not warehouse or p.get("gold",0)<gold_qty.value or (warehouse and int(d.bank)+int(gold_qty.value)>model.gold_capacity(d))
	gold_withdraw.disabled=not warehouse or d.get("bank",0)<gold_qty.value or int(p.get("gold",0))+int(gold_qty.value)>H.MONEY_CAP
	var has_pets=enabled and int(d.buildings.get("400",0))>0
	pet_in.disabled=not has_pets or _id(pet_in_select)=="" or d.get("pets",{}).size()>=H.PET_SLOTS[int(d.buildings["400"])]
	pet_out.disabled=not has_pets or _id(pet_out_select)==""
	var in_reason=H.office_move_reason(p,_id(pet_in_select),true) if has_pets and _id(pet_in_select)!="" else ""
	var out_reason=H.office_move_reason(p,_id(pet_out_select),false) if has_pets and _id(pet_out_select)!="" else ""
	pet_in.disabled=pet_in.disabled or in_reason!="";pet_out.disabled=pet_out.disabled or out_reason!=""
	pet_in.tooltip_text=in_reason;pet_out.tooltip_text=out_reason
	if has_pets:
		pet_note.text="已存 %d/%d 个体；在任幻兽须先卸任，不能直接寄存。"%[d.pets.size(),H.PET_SLOTS[int(d.buildings["400"])]]
		if in_reason!="" or out_reason!="":pet_note.text+="\n"+(in_reason if in_reason!="" else out_reason)

func _refresh(full:bool=false):
	var d=_state();var now=int(Time.get_unix_time_from_system())
	var ok=not d.is_empty() and stationary() and now>=int(d.last)
	var registered=ok and d.level>0
	status.text=message
	register_btn.disabled=not ok or registered or int(app.profile.level)<int(model.settings.get("registration_level",30)) or app.profile.inventory.get(H.PERMIT,0)!=1
	register_btn.text=(str(d.name)+" · "+str(d.level)+"级（本机登记）") if registered else "登记首宅 · 消耗建造令"
	house_pic.texture=skin_icon("MyHouse_House"+str(int(d.get("level",1)))+"Pic") if registered else null;house_pic.visible=house_pic.texture!=null
	info.text="仅本机房屋管理：原住宅户型/地图/入口缺凭据，不能进入；不冒充原住宅。" if d.is_empty() else "原风格："+str(model.style)+"；实际%s；银%d。\n首宅%d级开放；不模拟房屋服务器/NPC/装修场景。"%["本机已登记" if d.level>0 else "尚未登记",app.profile.gold,model.settings.registration_level]
	var quote=model.house_quote(app.profile) if ok else {}
	house_upgrade.disabled=not registered or not quote.get("ok",false)
	job_note.text=quote.get("message","原资料未就绪。")
	var j=d.get("pending",{});finish_btn.disabled=not registered or j.is_empty() or now<int(j.get("end",4102444800))
	if not j.is_empty():job_note.text+="\n"+H.FAC[j.id]+" Lv."+str(int(j.target))+"："+("已完成，可确认竣工" if now>=int(j.end) else "剩余%d秒"%maxi(0,int(j.end)-now))
	for id in build_rows:
		var q=model.building_quote(app.profile,id,now) if registered else {"ok":false,"message":"先登记本机房屋。"}
		var current=int(d.get("buildings",{}).get(id,0))
		var row=build_rows[id];row[0].text=H.FAC[id]+" · "+("Lv."+str(current) if current>0 else "未建")+ "   "+str(q.message)
		row[1].text="建造" if current==0 else "升级"
		row[1].disabled=not registered or not q.ok
		row[1].tooltip_text="原需求无表头数值：%s/%s；施工银与时间为明确本机折算。"%[q.get("raw_cost","—"),q.get("raw_time","—")]
	refine_btn.disabled=not registered or int(d.get("buildings",{}).get("100",0))<1 or int(d.get("claims",{}).get("100",-1))>=model.day(now)
	xp_btn.disabled=not registered or int(d.get("buildings",{}).get("200",0))<1 or int(d.get("claims",{}).get("200",-1))>=model.day(now)
	if registered and int(d.buildings.get("100",0))>0:
		var total=0
		for points in d.refine.values():total+=int(points)
		refine_btn.text="领主将原修为 +%d · 待领取%d"%[H.REFINE_POINTS[int(d.buildings["100"])],total]
	if registered and int(d.buildings.get("200",0))>0:xp_btn.text="领取 %s 经验球"%str(float(H.XP_BALL_TENTHS[int(d.buildings["200"])])/10.)
	if registered and int(d.buildings.get("300",0))>0:ware_note.text="已用 %d/%d 仓格　仓储银 %d/%d　人物银 %d。"%[model.warehouse_slots(d),H.STORAGE_SLOTS[int(d.buildings["300"])],d.bank,model.gold_capacity(d),app.profile.gold]
	else:ware_note.text="先完成物品仓库；未造不提供存取功能。"
	if registered and int(d.buildings.get("400",0))>0:pet_note.text="已存 %d/%d 个体；仅可转移已核来源的独立储备宠。"%[d.pets.size(),H.PET_SLOTS[int(d.buildings["400"])]]
	else:pet_note.text="先完成幻兽仓库；未建时不移动个体。"
	if full:
		var p=app.profile;var options={};var listkeys=model.storage.keys() if not d.is_empty() else [];listkeys.sort()
		for id in listkeys:
			var a=int(p.inventory.get(id,0));var b=int(d.items.get(id,0))
			if a>0 or b>0:options[id]="%s  背包%d / 仓%d"%[model.storage[id].name,a,b]
		_choices(item_select,options)
		var offered={};var held={}
		if registered:
			for k in p.get("pets",{}):
				var pet=p.pets[k]
				if pet is Dictionary and not pet.get("deployed",false) and not pet.has("field_slot") and not pet.has("relief_deputy") and not pet.has("relief_first_echelon") and pet.get("origin","")!="local_native_starter" and k not in ["feed1","pet1","pet2","starter"] and app.growth.initials.inspect(pet).get("ok",false):offered[k]=str(pet.name)+" Lv."+str(pet.level)+" "+str(k)
			for k in d.pets:held[k]=str(d.pets[k].name)+" Lv."+str(d.pets[k].level)+" "+str(k)
		_choices(pet_in_select,offered);_choices(pet_out_select,held)
	_refresh_disabled()
func _process(_dt):
	if not opened:return
	if not context():close();return
	var now=int(Time.get_unix_time_from_system())
	if now!=last_tick:last_tick=now;_refresh(false)
