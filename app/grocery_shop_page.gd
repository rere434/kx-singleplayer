extends "res://app/jewelry_shop_page.gd"
## Uses the actual ordinary Shop_BG, Pack_BG, 5×4 rack, icon registry and the same quote controls.
const GroceryShop=preload("res://game/grocery_shop.gd")
func _init():system=GroceryShop.new()
func repair_counter_name()->String:return "杂货商"
func vendor_text()->Dictionary:return {"policy":"user://grocery_shop.local.json","title":"杂货商","note":"原普通商店货架 · 本机从人物背包进入，不是站在原商人身旁。","help":"左边是原16件货物；悬停看原物与价格，右键或点购买此件；普通低价直接成交，高价或危险项需确认一次。右边是实际行囊。左下“修理”可为尚有剩余耐久的已磨损装备付费维修。","status":"战斗补给：选货架里的药品、回城卷、绑定符或幻兽血契用品看用途和价格；原四件镐/斧在仙隐城原柜台当面购买；缺真实仙隐城图时不出售卷；绑定符右键使用。","caption":"依据官网普通杂货商实图重排；未核原用途的货格只陈列。","shop_tip":"本机杂货商说明"}
func refresh():
	shelf_revision+=1;bag_ids=[]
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
		bind_shelf_card(b,id,i,row,true)
	for i in 40:
		var b=bag_buttons[i];var ix=page_index*40+i;var id=str(bag_ids[ix]) if ix<bag_ids.size() else ""
		b.disabled=id=="";b.icon=icon(id) if id!="" else null;b.text="?" if b.icon==null and id!="" else "";b.tooltip_text=system.items.get(id,{}).get("name","物品 "+id) if id!="" else "";badges[i].text=str(int(profile.inventory[id])) if id!="" else "";slotstyle(b,chosen==id and id!="" and bag_selected);bind_bag_card(b,id)
	var row:Dictionary=system.items.get(chosen,{});var check=system._can_buy(profile,chosen);buy.disabled=bag_selected or token!=0 or not persist_profile.is_valid() or not check.ok;buy.tooltip_text=check.message
	panel_info.text="选中["+chosen+"]：不属于这家店可购买的物品。" if row.is_empty() else (str(row.name)+"　"+system.display_stats(chosen))
	if row.get("reason","x")=="":
		panel_info.text+="　单机 %d 两（原表 %d）　持有 %d/%d"%[system.price(chosen),row.uPrice,int(profile.inventory.get(chosen,0)),row.stack]
		if not check.ok:panel_info.text+="　"+str(check.message)
	confirm.visible=token!=0;cancel.visible=token!=0;refresh_sale()
