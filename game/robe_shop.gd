extends "res://game/armor_shop.gd"
func _init():armor=preload("res://game/local_robe.gd").new()
func _can_buy(p:Dictionary,id:String)->Dictionary:
	if not items.has(id) or items[id].reason!="":return super._can_buy(p,id)
	var why=armor.role_issue(p,id)
	if why!="":return ret(false,"class",why)
	return super._can_buy(p,id)
