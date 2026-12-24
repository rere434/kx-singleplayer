extends "res://app/jewelry_shop_page.gd"
## Uses the actual ordinary Shop_BG, Pack_BG, 5×4 rack, icon registry and the same quote controls.
const GroceryShop=preload("res://game/grocery_shop.gd")
var repair_view
var kept_visible:Array[Control]=[]
func _init():
	system=GroceryShop.new()
	repair_requested.connect(_enter_ordinary_repair)
# Both the portable shop and the same-cell original merchant use THIS page.
# Keep its parent/position/original writer alive; never invent a generic shop receipt.
func _enter_ordinary_repair():
	if is_instance_valid(repair_view) or not persist_profile.is_valid() or not is_visible_in_tree() or is_queued_for_deletion():return
	system.cancel();discard_sale();token=0
	kept_visible.clear()
	for child in get_children():
		if child is Control and child.visible:
			kept_visible.append(child);child.hide()
	repair_view=load("res://app/repair_page.gd").new()
	repair_view.ordinary_shop=true
	add_child(repair_view)
	repair_view.persist_profile=_repair_write.bind(repair_view,source)
	repair_view.back_requested.connect(_resume_grocery)
	repair_view.setup(profile,source)
func _repair_write(candidate:Dictionary,v,original_source:String)->Dictionary:
	if not is_instance_valid(v) or not is_same(v,repair_view) or not v.is_visible_in_tree() or is_queued_for_deletion() or source!=original_source or not persist_profile.is_valid():
		return {"ok":false,"message":"杂货商修理已关闭或原位置无效；未写档。"}
	return persist_profile.call(candidate)
func _resume_grocery():
	if not is_instance_valid(repair_view):return
	var v=repair_view;repair_view=null;v.system.cancel();v.persist_profile=Callable();v.hide();v.queue_free()
	for node in kept_visible:
		if is_instance_valid(node):node.show()
	kept_visible.clear();refresh()
	status.text="已返回杂货商。修理不会变更货架或购买物品。"
func vendor_text()->Dictionary:return {"policy":"user://grocery_shop.local.json","title":"杂货商","note":"原普通商店货架 · 本机从人物背包进入，不是站在原商人身旁。","help":"左边是原16件货物；选已核药品、回城卷或原绑定符并二次确认，银两才会换成一件原物。右边是实际行囊。左下“修理”可为尚有剩余耐久的已磨损装备付费维修。","status":"战斗补给：选货架里的药品、回城卷或原绑定符看用途和价格；缺真实仙隐城图时不出售卷；绑定符右键使用。","caption":"依据官网普通杂货商实图重排；未核原用途的货格只陈列。","shop_tip":"本机杂货商说明"}
func refresh():
	bag_ids=[]
	if profile.get("inventory") is Dictionary:
		for id in profile.inventory:
			if id is String and system._uint(profile.inventory[id]) and profile.inventory[id]>0:bag_ids.append(id)
	bag_ids.sort();var pages=maxi(1,ceili(bag_ids.size()/40.));page_index=clampi(page_index,0,pages-1);prev.disabled=page_index==0;next.disabled=page_index+1>=pages;pager.text="行囊 %d/%d"%[page_index+1,pages]
	gold.text=str(int(profile.get("gold",0)));gold.tooltip_text="只使用本机银两。";equip.hide()
	for i in 20:
		var b=shelf_buttons[i];var id=str(system.ids[i]) if system.loaded and i<system.ids.size() else ""
		var row:Dictionary=system.items.get(id,{})
		b.disabled=id=="";b.icon=icon(id) if id!="" else null;b.text=row.get("name","").left(1) if b.icon==null else "";slotstyle(b,chosen==id and id!="" and not bag_selected,row.get("reason","")!="")
		b.tooltip_text="" if id=="" else ("%s · %s\n%s"%[row.name,row.category,system.display_stats(id)])
		if row.get("reason","x")=="":b.tooltip_text+="\n单机价 %d 两 · 原表基价 %d"%[system.price(id),row.uPrice]
	for i in 40:
		var b=bag_buttons[i];var ix=page_index*40+i;var id=str(bag_ids[ix]) if ix<bag_ids.size() else ""
		b.disabled=id=="";b.icon=icon(id) if id!="" else null;b.text="?" if b.icon==null and id!="" else "";b.tooltip_text=system.items.get(id,{}).get("name","物品 "+id) if id!="" else "";badges[i].text=str(int(profile.inventory[id])) if id!="" else "";slotstyle(b,chosen==id and id!="" and bag_selected)
	var row:Dictionary=system.items.get(chosen,{});var check=system._can_buy(profile,chosen);buy.disabled=bag_selected or token!=0 or not persist_profile.is_valid() or not check.ok;buy.tooltip_text=check.message
	panel_info.text="选中["+chosen+"]：不属于这家店可购买的物品。" if row.is_empty() else (str(row.name)+"　"+system.display_stats(chosen))
	if row.get("reason","x")=="":
		panel_info.text+="　单机 %d 两（原表 %d）　持有 %d/%d"%[system.price(chosen),row.uPrice,int(profile.inventory.get(chosen,0)),row.stack]
		if not check.ok:panel_info.text+="　"+str(check.message)
	confirm.visible=token!=0;cancel.visible=token!=0;refresh_sale()
