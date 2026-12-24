extends "res://app/grocery_shop_page.gd"
func _init():system=preload("res://game/forge_district_shop.gd").new()
func repair_counter_name()->String:return "鲁师傅"
func vendor_text()->Dictionary:
	return {"policy":"user://grocery_shop.local.json","title":"鲁师傅 · 锻造区修理","note":"仅限仙隐城本人的原导航落脚点。","help":"本店卖六种生命／法力药和回城卷。点左下修理可修有剩余耐久的装备；零耐久需找补天仙。","status":"点货架看价格，确认后才扣银两。右侧是本人的行囊。","caption":"沿用普通商店原皮；未取得鲁师傅柜台的独立截图。","shop_tip":"原锻造区修理柜台"}
