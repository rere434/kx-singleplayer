extends "res://game/jewelry_shop.gd"
const Catalog=preload("res://game/grocery_catalog.gd")
var catalog=Catalog.new()
var owner_profile:Dictionary={}
func configure(overrides:Dictionary={})->Dictionary:
	var base=JSON.parse_string(FileAccess.get_file_as_string("res://rules/grocery_shop_policy.json"))
	if not base is Dictionary or base.get("schema","")!="kx.offline-grocery-prices/1":return _bad("杂货默认规则缺失或格式错误，不按猜测价格出售。")
	var p={"local_price_percent":base.get("local_price_percent"),"local_prices":base.get("local_prices")}
	for k in overrides:
		if not p.has(k):return _bad("未知杂货定价字段："+str(k))
		p[k]=overrides[k]
	if not _uint(p.local_price_percent,200) or p.local_price_percent<1 or not p.local_prices is Dictionary:return _bad("本机价比例应为1至200的整数百分比。")
	for id in p.local_prices:
		if not (Catalog.POTIONS.has(id) or id==Catalog.Incense.ID or Catalog.BIND_SYMBOLS.has(id)) or not _uint(p.local_prices[id],1000000) or p.local_prices[id]<1:return _bad("自定义价格或允许杂货ID无效。")
	policy=p.duplicate(true);cancel();return ret(true,"ready","")
func load_local(root_dir:String,overrides:Dictionary={})->Dictionary:
	loaded=false;error="";ids=[];items={};cancel()
	if not configure(overrides).ok:return _bad(error)
	if not catalog.read(root_dir):return _bad(catalog.why)
	ids=Catalog.STOCK.duplicate();items=catalog.rows.duplicate(true);store_name="杂货商";loaded=true
	return ret(true,"ready","已读原杂货商16项。")
func _can_buy(p:Dictionary,id:String)->Dictionary:
	if not catalog.current(catalog.root):return ret(false,"source","商店或物品原表缺失/更改；重开后再核。")
	if id==Catalog.ReturnScroll.SHOP_ID and items.get(id,{}).get("reason","x")=="":
		if preload("res://game/role_creation.gd").get_role(p).is_empty():return ret(false,"role","回城卷只售正式人物。")
		if catalog.scroll==null or not catalog.scroll.fresh():return ret(false,"source","目的仙隐城或落点已变化；重新核验，暂不出售。")
	if id==Catalog.Incense.ID and items.get(id,{}).get("reason","x")=="":
		if preload("res://game/role_creation.gd").get_role(p).is_empty() or catalog.incense==null or not catalog.incense.fresh():return ret(false,"source","正式人物或原避魔香资料不符。")
	var r=super._can_buy(p,id)
	if r.ok and p.inventory.get(id,0)>=items[id].stack:return ret(false,"stack","本机只保留每种一叠，已经装满。")
	return r
func quote(p:Dictionary,id:String)->Dictionary:
	owner_profile={};var r=super.quote(p,id)
	if r.ok:owner_profile=p
	return r
func cancel():super.cancel();owner_profile={}
func commit(p:Dictionary,token:int,persist:Callable)->Dictionary:
	if not is_same(p,owner_profile) or not catalog.current(catalog.root,true):
		cancel();return ret(false,"stale","资料或角色已经改变；没有扣款。")
	owner_profile={};return super.commit(p,token,persist)
func wear(_p:Dictionary,_id:String,_cb:Callable)->Dictionary:return ret(false,"grocery_only","杂货药在普通战斗自用，绑定符在装备绑定界面使用，均不能穿戴。")
func display_stats(id:String)->String:
	var r:Dictionary=items.get(id,{})
	if r.is_empty():return ""
	if r.get("stat","")=="avoid":return "原避魔香：%d秒境外保护，等级条件另核；背包右键使用。"%r.amount
	if r.get("stat","")=="map":return "原回城卷：回仙隐城1000 · 本机安全落点，背包右键使用。"
	if r.get("kind","")=="binding_symbol" and r.reason=="":return "原"+str(r.category)+"符 · 不可叠加 · 人物背包装备绑定入口使用"
	return ("本机表：%s +%d · 每叠 %d" % ["生命" if r.stat=="hp" else "法力",r.amount,r.stack]) if r.reason=="" else r.reason
