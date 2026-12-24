extends "res://app/jewelry_shop_page.gd"
func _init():system=preload("res://game/armor_shop.gd").new()
func repair_counter_name()->String:return "防具商"
func vendor_text()->Dictionary:return {"policy":"user://armor_shop.local.json","title":"防具商 · 鞋与腰带","note":"仙隐城原普通防具商货架；人物背包内是单机便捷入口。","help":"鞋、腰带各穿一件；同部位替换。买入扣本机银两，背包中的防具不消失。","status":"选一件查看防御或敏捷；未满等级可以先买，不能提前穿；可在背包锻造和镶嵌。","caption":"原商品字段和普通商店双窗；未声称还原防具商专属界面或穿戴外观。","shop_tip":"查看防具商说明"}
func slot_title(id:String)->String:return system.armor.LABEL.get(system.items.get(id,{}).get("slot",""),"防具")
func worn_id(id:String)->String:return system.armor.worn(profile,system.items.get(id,{}).get("slot",""))
func comparison(id:String)->String:
	var old=worn_id(id)
	if old=="":return "当前"+slot_title(id)+"槽空"
	if old==id:return "已经佩戴"
	return "替换："+system.armor.rows[old].name+"（"+system.display_stats(old)+"）"
func delta(_id:String)->String:return ""
