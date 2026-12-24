extends "res://game/grocery_shop.gd"
## No counter or 16-item grocery fallback. The host supplies a current, exact on-site native proof.
var witness:Callable
const Stock=preload("res://world/shop_proof.gd")
func live()->bool:return witness.is_valid() and witness.call()
func load_local(path:String,overrides:Dictionary={})->Dictionary:
	if not live():return _bad("锻造区修理柜台或人物原位置未核实。")
	var result=super.load_local(path,overrides)
	if not result.ok:return result
	for key in items.keys():
		if key not in Stock.RACK_2910:items.erase(key)
	ids=Stock.RACK_2910.duplicate()
	for key in ids:
		if not items.has(key):return _bad("鲁师傅货架与已核物品定义不一致，不开放。")
	store_name="锻造区修理";return ret(true,"ready","已核鲁师傅原七种货物。")
func _can_buy(p:Dictionary,id:String)->Dictionary:
	if id not in Stock.RACK_2910 or not live():return ret(false,"absent","不能在此柜台购买该物。")
	return super._can_buy(p,id)
