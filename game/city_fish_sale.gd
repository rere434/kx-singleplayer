extends "res://game/cooking_market_sale.gd"
const Fish=preload("res://game/city_fish_source.gd")
const ACCOUNT="singleplayer_city_fish_sales_v1"
const OVERRIDE="user://city_fish_shop.local.json"
func _init():guide=Fish.new()
func account_key()->String:return ACCOUNT
func stock_cap(item:String)->int:return int(guide.items[item].stack)
func batch_cap(item:String)->int:return stock_cap(item)
func sale_policy()->Dictionary:
	var b=JSON.parse_string(FileAccess.get_file_as_string("res://rules/city_fish_shop.json"))
	var d=DirAccess.open("user://")
	if not b is Dictionary or b.get("schema")!="kx.city-fish/1" or d==null or d.is_link(OVERRIDE.get_file()) or d.dir_exists(OVERRIDE.get_file()):return {}
	if FileAccess.file_exists(OVERRIDE):
		if FileAccess.get_size(OVERRIDE)>4096:return {}
		var o=JSON.parse_string(FileAccess.get_file_as_string(OVERRIDE));if not o is Dictionary:return {}
		for k in o:
			if k not in ["price_divisor","enabled"]:return {}
			b[k]=o[k]
	if not b.get("enabled") is bool or not ROLE._exact_int(b.get("price_divisor"),1,10000):return {}
	return {"enabled":b.enabled,"price_divisor":int(b.price_divisor),"max_batch":10}
