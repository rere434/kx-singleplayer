extends VBoxContainer
## Shop_BG from Control.Ani is the ordinary NPC shelf; never treat the premium sale button as NPC resale.
signal changed
signal back_requested
signal repair_requested
# Only set after a committed, persisted purchase. Browsing, wearing and cancellations do not touch it.
var last_bought:=""
var persist_profile:=Callable()
var site_note:=""
const Gear=preload("res://game/accessory_catalog.gd")
const Shop=preload("res://game/jewelry_shop.gd")
const Resolver=preload("res://runtime/content_db.gd")
var system=Shop.new()
const Resale=preload("res://game/ordinary_resale.gd")
var resale=Resale.new()
var sale_row:HBoxContainer
var sell:Button
var sale_qty:SpinBox
var sale_confirm:Button
var sale_cancel:Button
var sale_hint:Label
var sale_token=0

var resolver=Resolver.new()
var profile:Dictionary={}
var source:=""
var art_text:=""
var item_text:=""
var thumbs={}
var controls={}
var diagnostics={}
var chosen:=""
var token:int=0
var shelf_buttons=[]
var bag_buttons=[]
var badges=[]
var bag_ids=[]
var page_index:=0
var bag_selected:=false
var gold:Label
var panel_info:Label
var status:Label
var summary:Label
var pager:Label
var buy:Button
var equip:Button
var confirm:Button
var cancel:Button
var prev:Button
var next:Button
var back:Button
const Slot=preload("res://app/source_slot_button.gd")
const Interaction=preload("res://app/interaction_policy.gd")
const Guard=preload("res://app/shop_click_guard.gd")
var shelf_revision=0
var purchase_snap:Dictionary={}
var original_stamps:Dictionary={}
var native_policy_path=""
var native_policy_default=""
func fact(label_:String,value,tone:="normal")->Dictionary:return {"label":label_,"value":str(value),"tone":tone}
func price_policy_base()->String:
	var policy_name=str(vendor_text().policy).get_file().trim_suffix(".local.json")
	return "res://rules/"+policy_name+"_policy.json" if policy_name in ["jewelry_shop","grocery_shop"] else ""
func bind_shelf_card(b,id:String,i:int,row:Dictionary,grocery:=false)->void:
	if id=="":b.clear_slot();return
	var fee=system.price(id)
	var own=int(profile.get("inventory",{}).get(id,0))
	var reason=str(row.get("reason",""))
	if reason=="" and fee>0 and int(profile.get("gold",0))<fee:reason="银两不足。"
	var stack=str(row.get("stack",row.get("ucPackNumLimit","")))
	if reason=="" and stack.is_valid_int() and int(stack)>0 and own>=int(stack):reason="该物品本机库存已满。"
	var lines=[fact("当前持有",own),fact("货号",id,"muted")]
	if stack.is_valid_int():lines.append(fact("叠加", "不可叠加" if int(stack)<=1 else stack))
	if str(row.get("usRequiredLevel","")).is_valid_int() and int(row.usRequiredLevel)>0 and not grocery:lines.append(fact("等级","Lv."+str(row.usRequiredLevel)))
	if row.get("reason","")=="" and fee>0:lines.append(fact("购买价",str(fee)+" 银", "good"))
	if row.has("uPrice"):lines.append(fact("原表基价",row.uPrice,"muted"))
	b.bind_slot({"title":str(row.get("name",id)),"icon":b.icon,"subtitle":str(row.get("category","")) if grocery else slot_title(id),"rows":lines,"description":system.display_stats(id),"reason":reason,"right_hint":"左键查看 · 右键买此件（危险或高价需确认）" if row.get("reason","")=="" else "仅查看原物品"}, {"id":id,"index":i,"revision":shelf_revision},quick_shelf)
func bind_bag_card(b,id:String)->void:
	if id=="":b.clear_slot();return
	var row:Dictionary=system.items.get(id,{})
	b.bind_slot({"title":str(row.get("name","物品 "+id)),"icon":b.icon,"rows":[fact("当前持有",int(profile.inventory[id])),fact("货号",id,"muted")],"description":system.display_stats(id) if not row.is_empty() else "本店未核该物用途。","right_hint":"左键选中；不会把这里的右键当成采购。"})
func shop_active()->bool:return is_inside_tree() and is_visible_in_tree() and not is_queued_for_deletion() and not is_instance_valid(repair_view) and persist_profile.is_valid() and system.loaded
func source_unchanged()->bool:return not original_stamps.is_empty() and original_stamps==Guard.stamps(source,native_policy_path,native_policy_default)
func purchase_risks(id:String)->Array:
	return ["rare_item"] if system.items.get(id,{}).get("kind") in ["pet_pact","production_tool"] else ["ordinary_buy"]
func clear_purchase():
	system.cancel();token=0;purchase_snap={}
func quick_shelf(binding:Dictionary)->void:
	if not shop_active() or binding.get("revision")!=shelf_revision:return
	var i=int(binding.get("index",-1));var id=str(binding.get("id",""));var stock=shelf_ids()
	if i<0 or i>=20 or i>=stock.size() or stock[i]!=id or shelf_buttons[i].binding_snapshot()!=binding:return
	if token!=0 or sale_token!=0:
		status.text="请先完成或取消当前确认；本次右键未付款。";return
	begin_buy(id)
func txt(p:Node,s:String,sz:int=15,col:=Color("#fae7c4"))->Label:
	var l=Label.new();p.add_child(l);l.text=s;l.add_theme_font_size_override("font_size",sz);l.add_theme_color_override("font_color",col);l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return l
func action(p:Node,s:String,f:Callable)->Button:
	var b=Button.new();p.add_child(b);b.text=s;b.pressed.connect(f);return b
func pos(c:Control,x,y,w,h):
	c.position=Vector2(x,y);c.size=Vector2(w,h)
func _file(parts:Array,limit:int,ascii:bool)->Variant:
	var path=resolver._safe_file(parts)
	if path.is_empty():return "" if ascii else null
	var f=FileAccess.open(path,FileAccess.READ)
	if f==null or f.get_length()<1 or f.get_length()>limit:return "" if ascii else null
	var raw=f.get_buffer(f.get_length());return raw.get_string_from_ascii() if ascii else raw
func _frame0(t:String,k:String,prefix:String)->String:
	var start=t.find("["+k+"]");if start<0:return ""
	for ln in t.substr(start+k.length()+2,360).split("\n"):
		var q=ln.strip_edges()
		if q.begins_with("["):break
		if q.begins_with("Frame0="):
			var r=q.trim_prefix("Frame0=").strip_edges().replace("\\","/").to_lower()
			if r.begins_with(prefix) and not r.contains("..") and not r.contains(":") and r.ends_with(".dds"):return r
			return ""
	return ""
func _tex(path:String,crop:bool)->Texture2D:
	if path.is_empty():return null
	var raw=_file(Array(path.split("/")),8388608,false)
	if not raw is PackedByteArray or raw.size()<128 or raw.slice(0,4).get_string_from_ascii()!="DDS " or raw.decode_u32(12)>2048 or raw.decode_u32(16)>2048:return null
	var img=Image.new();if img.load_dds_from_buffer(raw)!=OK or (img.is_compressed() and img.decompress()!=OK):return null
	if crop:
		var bounds=img.get_used_rect();if bounds.size.x<1 or bounds.size.y<1:return null
		img=img.get_region(bounds)
	return ImageTexture.create_from_image(img)
func icon(id:String)->Texture2D:
	if not thumbs.has(id):
		var rel=_frame0(item_text,"Item"+id,"data/itemminicon/")
		thumbs[id]=_tex(rel,false)
	return thumbs[id]
func picture(n:Control,k:String,sz:Vector2,fallback:String):
	var rel="";var t:Texture2D
	if k=="Shop_BG":
		var rack=preload("res://app/art/ordinary_shop_skin.gd").read(source);rel=rack.path;t=rack.texture
	else:rel=_frame0(art_text,k,"data/interface/");t=_tex(rel,true)
	diagnostics[k]={"path":rel,"loaded":t!=null}
	if t!=null:
		var v=TextureRect.new();n.add_child(v);v.texture=t;v.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;v.mouse_filter=MOUSE_FILTER_IGNORE;v.size=sz
	else:
		var bg=ColorRect.new();n.add_child(bg);bg.color=Color("#a98055");bg.size=sz;bg.mouse_filter=MOUSE_FILTER_IGNORE
		pos(txt(n,fallback,16,Color("#382b24")),12,2,190,27)
func slotstyle(b:Button,select:bool,view_only:bool=false):
	var normal=StyleBoxFlat.new();normal.bg_color=Color(0,0,0,0);normal.set_corner_radius_all(4);normal.set_content_margin_all(2)
	normal.border_color=Color("#ffeb8b");normal.set_border_width_all(2 if select else 0)
	b.add_theme_stylebox_override("normal",normal);b.add_theme_stylebox_override("disabled",normal)
	var hot=normal.duplicate();hot.set_border_width_all(2);hot.border_color=Color("#fff3c2");hot.bg_color=Color(1,.8,.45,.16);b.add_theme_stylebox_override("hover",hot);b.add_theme_stylebox_override("pressed",hot)
	b.expand_icon=true;b.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER;b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.self_modulate=Color(.74,.74,.74,1) if view_only and not select else Color.WHITE
func add_grid(frame:Control,shelf:bool):
	var count=20 if shelf else 40
	for i in count:
		var b=Slot.new();frame.add_child(b);b.name=("Shelf" if shelf else "Bag")+str(i);b.focus_mode=FOCUS_ALL
		if shelf:pos(b,25+(i%5)*42,62+floori(i/5.)*42,38,38);shelf_buttons.append(b);b.pressed.connect(select_shelf.bind(i))
		else:
			pos(b,32+(i%8)*35,43+floori(i/8.)*35,33,33);bag_buttons.append(b);b.pressed.connect(select_bag.bind(i))
			var q=txt(b,"",10,Color.WHITE);q.add_theme_constant_override("outline_size",3);q.add_theme_color_override("font_outline_color",Color("#382e28"));q.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT;pos(q,1,12,29,20);badges.append(q)
var repair_view
var kept_visible:Array[Control]=[]
func repair_counter_name()->String:return "饰品铺"
# Both the portable shop and the same-cell original merchant use THIS page.
# Keep its parent/position/original writer alive; never invent a generic shop receipt.
func _enter_ordinary_repair():
	if is_instance_valid(repair_view) or not system.loaded or not persist_profile.is_valid() or not is_visible_in_tree() or is_queued_for_deletion():return
	clear_purchase();discard_sale()
	kept_visible.clear()
	for child in get_children():
		if child is Control and child.visible:
			kept_visible.append(child);child.hide()
	repair_view=load("res://app/repair_page.gd").new()
	repair_view.ordinary_shop=true;repair_view.counter_name=repair_counter_name()
	add_child(repair_view)
	repair_view.persist_profile=_repair_write.bind(repair_view,source)
	repair_view.back_requested.connect(_resume_counter)
	repair_view.setup(profile,source)
func _repair_write(candidate:Dictionary,v,original_source:String)->Dictionary:
	if not is_instance_valid(v) or not is_same(v,repair_view) or not v.is_visible_in_tree() or is_queued_for_deletion() or source!=original_source or not persist_profile.is_valid():
		return {"ok":false,"message":repair_counter_name()+"修理已关闭或原位置无效；未写档。"}
	return persist_profile.call(candidate)
func _resume_counter():
	if not is_instance_valid(repair_view):return
	var v=repair_view;repair_view=null;v.system.cancel();v.persist_profile=Callable();v.hide();v.queue_free()
	for node in kept_visible:
		if is_instance_valid(node):node.show()
	kept_visible.clear();refresh()
	status.text="已返回"+repair_counter_name()+"。修理不会变更货架或购买物品。"
func vendor_text()->Dictionary:return {"policy": "user://jewelry_shop.local.json", "title": "饰品试营业", "note": "原档：仙隐城饰品商 · 本机远程试营业，不是在原NPC面前。", "help": "本机饰品试营业：左货架、右行囊。可提前购入；未到原表等级不可穿。柜台左下只能普通修理，关闭后回到这一家店。", "status": "选左侧饰品看同部位与原数值。可预购高等级装备，须达到等级才能穿。", "caption": "依普通商店实图重排；并非饰品NPC原拍。", "shop_tip": "查看本机饰品店说明"}
func setup(p:Dictionary,root_dir:String)->Dictionary:
	var labels=vendor_text()
	profile=p;source=root_dir;resolver.root_path=source;size_flags_horizontal=SIZE_EXPAND_FILL;size_flags_vertical=SIZE_EXPAND_FILL
	var policy_override={}
	var c=labels.policy
	native_policy_path=c;native_policy_default=price_policy_base()
	var r:Dictionary
	if FileAccess.file_exists(c):
		var f=FileAccess.open(c,FileAccess.READ)
		var val:Variant=JSON.parse_string(f.get_as_text()) if f and f.get_length()<8192 else null
		if val is Dictionary:policy_override=val;r=system.load_local(source,policy_override)
		else:r=system._bad("本机覆盖政策无效，不开放购买。")
	else:r=system.load_local(source)
	original_stamps=Guard.stamps(source,native_policy_path,native_policy_default) if r.ok else {}
	art_text=_file(["ani","Control.Ani"],4194304,true);item_text=_file(["ani","ItemMinIcon.Ani"],8388608,true)
	var heading=HBoxContainer.new();add_child(heading);heading.add_theme_constant_override("separation",14)
	txt(heading,labels.title,23).size_flags_horizontal=SIZE_EXPAND_FILL
	var exit_label="返回人物背包" if site_note.is_empty() else "返回原地"
	back=action(heading,exit_label,close)
	var note=txt(self,labels.note if site_note.is_empty() else site_note,14,Color("#a4dfcd"));note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var scroll=ScrollContainer.new();add_child(scroll);scroll.size_flags_horizontal=SIZE_EXPAND_FILL;scroll.size_flags_vertical=SIZE_EXPAND_FILL
	var center=CenterContainer.new();scroll.add_child(center);center.size_flags_horizontal=SIZE_EXPAND_FILL;center.size_flags_vertical=SIZE_EXPAND_FILL
	var column=VBoxContainer.new();center.add_child(column);column.add_theme_constant_override("separation",4)
	var row=HBoxContainer.new();column.add_child(row);row.add_theme_constant_override("separation",22)
	var left=Control.new();row.add_child(left);left.custom_minimum_size=Vector2(261,324);picture(left,"Shop_BG",Vector2(261,322),"商店  /  本机重排");add_grid(left,true)
	var help=action(left,"?",func():status.text=labels.help)
	pos(help,14,11,29,26);help.tooltip_text=labels.shop_tip
	var xbtn=action(left,"×",close);pos(xbtn,219,11,29,26);xbtn.tooltip_text=exit_label
	var leftbadge=txt(left,("%d 件陈列"%system.ids.size()) if system.loaded else "货架未连接",13,Color("#ffedbd"));leftbadge.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;pos(leftbadge,78,239,105,22)
	if system.loaded and persist_profile.is_valid():
		if not repair_requested.is_connected(_enter_ordinary_repair):repair_requested.connect(_enter_ordinary_repair)
		var repair=action(left,"修理",func():clear_purchase();discard_sale();repair_requested.emit());pos(repair,16,282,72,28)
	var right=Control.new();row.add_child(right);right.custom_minimum_size=Vector2(344,324);picture(right,"Pack_BG",Vector2(344,312),"背包");add_grid(right,false)
	gold=txt(right,"",13,Color("#3e2419"));pos(gold,51,224,80,19)
	for i in 3:pos(txt(right,"—",12,Color("#634835")),53,242+i*17,58,17)
	var nav=HBoxContainer.new();column.add_child(nav);nav.alignment=BoxContainer.ALIGNMENT_END
	prev=action(nav,"‹",change_page.bind(-1));pager=txt(nav,"",13);next=action(nav,"›",change_page.bind(1))
	panel_info=txt(self,"",15);panel_info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var actions=HBoxContainer.new();add_child(actions);actions.add_theme_constant_override("separation",8)
	buy=action(actions,"购买此件 ×1",preview);confirm=action(actions,"确认购买",pay);cancel=action(actions,"取消",drop_quote)
	equip=action(actions,"佩戴",wear)
	resale.setup(source,system)
	sale_row=HBoxContainer.new();sale_row.add_theme_constant_override("separation",7);add_child(sale_row)
	txt(sale_row,"本机回收",14,Color("#f3dca9"))
	sale_qty=SpinBox.new();sale_qty.min_value=1;sale_qty.max_value=1;sale_qty.step=1;sale_qty.custom_minimum_size.x=78;sale_qty.allow_greater=false;sale_qty.allow_lesser=false;sale_row.add_child(sale_qty)
	sale_qty.value_changed.connect(func(_v):refresh_sale())
	sell=action(sale_row,"预览卖出",begin_sale)
	sale_confirm=action(sale_row,"确认卖出",commit_sale)
	sale_cancel=action(sale_row,"取消卖出",cancel_sale)
	sale_hint=txt(self,"",13,Color("#abddcc"));sale_hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART

	status=txt(self,"",14,Color("#ade9d9"));status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	summary=txt(self,str(labels.caption)+" 基价不是官服成交价。",12,Color("#b1c2be"));summary.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	if system.loaded:chosen=system.ids[0]
	status.text=labels.status if r.ok else r.message
	refresh()
	if system.loaded:
		var art_ids=[];var missing_ids=[]
		for id in system.ids:
			if icon(id)==null:missing_ids.append(id)
			else:art_ids.append(id)
		diagnostics["stock_icons"]={"loaded_ids":art_ids,"missing_ids":missing_ids}
		summary.text="%s 原图标 %d/%d，缺图格显示品名字首。"%[labels.caption,art_ids.size(),system.ids.size()]
	return r
func msg(r:Dictionary):
	status.text=str(r.get("message",""));refresh()
func shelf_ids()->Array:return system.ids
func select_shelf(i:int):
	var stock=shelf_ids()
	if i<0 or i>=stock.size() or not system.loaded:return
	clear_purchase();discard_sale();chosen=stock[i];bag_selected=false;status.text="选中货架物品，尚未扣款。";refresh()
func select_bag(i:int):
	i+=page_index*40
	if i<0 or i>=bag_ids.size():return
	clear_purchase();discard_sale();chosen=bag_ids[i];bag_selected=true;status.text="选中已持有物品。";refresh()
func change_page(delta:int):clear_purchase();discard_sale();page_index=clampi(page_index+delta,0,maxi(0,ceili(bag_ids.size()/40.)-1));refresh()
func close():clear_purchase();discard_sale();back_requested.emit()
func preview():
	if bag_selected:return
	begin_buy(chosen)
func begin_buy(id:String):
	if token!=0 or sale_token!=0:return
	if not shop_active() or not id in shelf_ids():return
	if not source_unchanged():
		status.text="原货架或本机价格已改变；请重新进入商店。";return
	var r=system.quote(profile,id)
	if not r.ok:msg(r);return
	if r.quote.id!=id:
		clear_purchase();status.text="原报价货号不一致；未付款。";return
	token=int(r.quote.token)
	purchase_snap={"profile":profile.duplicate(true),"id":id,"source":source,"quote":r.quote.duplicate(true)}
	var risk=Interaction.review("silver",r.quote.price,purchase_risks(id))
	if not risk.get("valid",false):clear_purchase();status.text=risk.reason;return
	if not risk.confirm:
		pay();return
	# Keep selection separate from payment: a high-price review can point at
	# the exact charged item, but hover and an ordinary quick buy never select.
	chosen=id;bag_selected=false
	status.text=r.message+"　"+risk.reason;refresh()
func drop_quote():
	clear_purchase();status.text="已取消；没有扣款。";refresh()
func pay():
	if token==0:return
	var t=token;var s=purchase_snap;token=0;purchase_snap={}
	if not shop_active() or s.is_empty() or s.get("profile")!=profile or source!=s.get("source") or system.pending!=s.get("quote") or not s.get("id") in shelf_ids() or not source_unchanged():
		system.cancel();status.text="该货位、原价、人物或窗口已变化；未付款。";if is_inside_tree() and not is_queued_for_deletion():refresh()
		return
	var r=system.commit(profile,t,persist_profile)
	if r.get("ok",false) and r.get("changed",false) and str(r.get("code",""))=="bought":
		last_bought=str(r.get("id",""));changed.emit()
	msg(r)
func wear():
	if sale_token!=0 or token!=0:return
	var r=system.wear(profile,chosen,persist_profile)
	if r.get("changed",false):changed.emit()
	msg(r)
func slot_title(id:String)->String:return Gear.SLOTS[Gear.slot_for(id)]
func worn_id(id:String)->String:return Gear.worn(profile,Gear.slot_for(id))
func comparison(id:String)->String:return Gear.compare(profile,system.book.catalog.items,id)
func delta(id:String)->String:return Gear.preview_delta(profile,system.book,id)
func refresh():
	shelf_revision+=1;bag_ids=[]
	if profile.get("inventory") is Dictionary:
		for k in profile.inventory:
			if k is String and system._uint(profile.inventory[k]) and profile.inventory[k]>0:bag_ids.append(k)
	bag_ids.sort();page_index=clampi(page_index,0,maxi(0,ceili(bag_ids.size()/40.)-1));var pages=maxi(1,ceili(bag_ids.size()/40.))
	prev.disabled=page_index==0;next.disabled=page_index+1>=pages;pager.text="行囊 %d/%d"%[page_index+1,pages]
	gold.text=str(int(profile.get("gold",0)));gold.tooltip_text="本机银两余额，其他原币种不换算"
	var stock=shelf_ids()
	for i in 20:
		var b=shelf_buttons[i];var id=str(stock[i]) if system.loaded and i<stock.size() else ""
		b.disabled=id.is_empty();b.icon=null if id.is_empty() else icon(id);b.text=system.items[id].name.left(1) if b.icon==null and not id.is_empty() else "";b.tooltip_text="" if id.is_empty() else "%s · %s · 需Lv.%d\n%s\n单机价 %d 两（原表基价 %d）"%[system.items[id].name,slot_title(id),int(system.items[id].usRequiredLevel),system.display_stats(id),system.price(id),int(system.items[id].uPrice)];slotstyle(b,not bag_selected and chosen==id and id!="",id!="" and system.items[id].reason!="");bind_shelf_card(b,id,i,system.items.get(id,{}))
	for i in 40:
		var b=bag_buttons[i];var ix=i+page_index*40;var id=str(bag_ids[ix]) if ix<bag_ids.size() else "";b.disabled=id.is_empty();b.icon=null if id=="" else icon(id);b.text="?" if id!="" and b.icon==null else ""
		b.tooltip_text=system.items.get(id,{}).get("name",("物品 "+id) if id!="" else "");badges[i].text=(("佩 " if worn_id(id)==id else "")+str(int(profile.inventory[id]))) if id!="" else ""
		slotstyle(b,bag_selected and chosen==id and id!="");bind_bag_card(b,id)
	var r:Dictionary=system.items.get(chosen,{})
	var live=system.loaded and not r.is_empty() and r.reason==""
	var count=int(profile.get("inventory",{}).get(chosen,0)) if profile.get("inventory") is Dictionary else 0
	if r.is_empty():panel_info.text="尚未读取物品。" if chosen=="" else "物品 "+chosen+" · 不在本店支持的货架";buy.disabled=true;equip.disabled=true
	else:
		panel_info.text="%s　Lv.%s　｜　%s　｜　%s"%[r.name,r.usRequiredLevel,system.display_stats(chosen),("单机价 %d 两（源表基价 %d）"%[system.price(chosen),r.uPrice]) if live else r.reason]
		buy.disabled=bag_selected or not live or not persist_profile.is_valid() or token!=0 or not system._can_buy(profile,chosen).ok
		var why=system._can_buy(profile,chosen);buy.tooltip_text=why.message if not why.ok else "购买此件；普通低价直接交易，高价或危险项确认一次。"
		equip.disabled=not live or count<1 or worn_id(chosen)==chosen or not persist_profile.is_valid() or token!=0 or int(profile.get("level",0))<int(r.usRequiredLevel)
		if live:
			var wear_state=preload("res://game/addition_state.gd");var original=system.book.catalog.get("items",{}).get(chosen,{})
			if count>0 and (Gear.IDS.has(chosen) or r.get("slot","")=="belt"):
				var wear_row=r if r.get("slot","")=="belt" else original
				panel_info.text+="　｜　"+wear_state.durability_text(profile,chosen,wear_row)
				if not wear_state.usable(profile,chosen,wear_row):equip.disabled=true
			panel_info.text+="　｜　"+comparison(chosen)
			var projected:=delta(chosen)
			if projected!="":panel_info.text+="　"+projected
			if int(profile.get("level",0))<int(r.usRequiredLevel):panel_info.text+="　仅入包，需Lv.%d可穿（当前Lv.%d）。"%[int(r.usRequiredLevel),int(profile.get("level",0))]
		if live and not why.ok and token==0:panel_info.text+="　"+str(why.message)
	confirm.visible=token!=0;cancel.visible=token!=0;refresh_sale()

func discard_sale()->void:
	resale.cancel();sale_token=0
	if is_instance_valid(sale_qty):sale_qty.set_value_no_signal(1)
func refresh_sale()->void:
	if not is_instance_valid(sale_row):return
	sale_row.visible=bag_selected or sale_token!=0
	sale_hint.visible=sale_row.visible
	if not sale_row.visible:return
	var count=profile.get("inventory",{}).get(chosen,0)
	var maxq=mini(Resale.LIMIT,int(count)) if Resale.valid_int(count,1,999999) else 1
	sale_qty.max_value=maxq;sale_qty.set_value_no_signal(clampi(int(sale_qty.value),1,maxq))
	if sale_token!=0:sale_qty.set_value_no_signal(clampi(int(resale.pending.get("qty",1)),1,maxq))
	sale_qty.editable=sale_token==0;sale_confirm.visible=sale_token!=0;sale_cancel.visible=sale_token!=0
	var preview_=resale.preview(profile,chosen,sale_qty.value)
	sell.disabled=token!=0 or sale_token!=0 or not persist_profile.is_valid() or not bag_selected or not preview_.ok
	sell.tooltip_text=str(preview_.message)
	sale_hint.text=(str(preview_.message)+"（本机折价；原表基价不是回收价）") if preview_.ok else str(preview_.message)
	if sale_token!=0:sale_hint.text="待确认："+str(resale.pending.get("message",""))+"　卖出不可自动取回。";equip.disabled=true;buy.disabled=true
func begin_sale()->void:
	if not bag_selected or token!=0 or sale_token!=0:return
	var r=resale.quote(profile,chosen,sale_qty.value)
	if r.ok:sale_token=r.token
	status.text=r.message;refresh()
func cancel_sale()->void:
	discard_sale();status.text="已取消回收；背包和银两不变。";refresh()
func commit_sale()->void:
	if sale_token==0:return
	var stamp=sale_token;sale_token=0
	var r=resale.commit(profile,stamp,persist_profile)
	if r.ok:
		if last_bought==r.id:last_bought=""
		changed.emit()
		if not profile.inventory.has(chosen):chosen=""
	status.text=r.message;sale_qty.set_value_no_signal(1);refresh()
