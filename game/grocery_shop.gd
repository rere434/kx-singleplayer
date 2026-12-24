extends "res://game/jewelry_shop.gd"
const Pact=preload("res://game/pet_soul_pact.gd")
const Catalog=preload("res://game/grocery_catalog.gd")
var catalog=Catalog.new()
var production
var tool_site:Callable
var tool_price_stamp=""
func _tool_price_stamp()->String:
	var path="user://grocery_shop.local.json";var d=DirAccess.open("user://")
	if d==null or d.is_link(path.get_file()) or d.dir_exists(path.get_file()):return ""
	if not FileAccess.file_exists(path):return "default"
	return FileAccess.get_sha256(path) if FileAccess.get_size(path)<=8192 else ""
var owner_profile:Dictionary={}
func configure(overrides:Dictionary={})->Dictionary:
	var base=JSON.parse_string(FileAccess.get_file_as_string("res://rules/grocery_shop_policy.json"))
	if not base is Dictionary or base.get("schema","")!="kx.offline-grocery-prices/1":return _bad("杂货默认规则缺失或格式错误，不按猜测价格出售。")
	var p={"local_price_percent":base.get("local_price_percent"),"local_prices":base.get("local_prices"),"production_price_divisor":base.get("production_price_divisor")}
	for k in overrides:
		if not p.has(k):return _bad("未知杂货定价字段："+str(k))
		p[k]=overrides[k]
	if not _uint(p.production_price_divisor,10000) or int(p.production_price_divisor)<1:return _bad("生产工具价格除数必须为1–10000的整数。")
	if not _uint(p.local_price_percent,200) or p.local_price_percent<1 or not p.local_prices is Dictionary:return _bad("本机价比例应为1至200的整数百分比。")
	for id in p.local_prices:
		if not (Catalog.POTIONS.has(id) or id==Catalog.Incense.ID or Catalog.BIND_SYMBOLS.has(id) or Pact.NAMES.has(id)) or not _uint(p.local_prices[id],1000000) or p.local_prices[id]<1:return _bad("自定义价格或允许杂货ID无效。")
	policy=p.duplicate(true);cancel();return ret(true,"ready","")
func load_local(root_dir:String,overrides:Dictionary={})->Dictionary:
	loaded=false;error="";ids=[];items={};production=null;tool_price_stamp=_tool_price_stamp();cancel()
	if not configure(overrides).ok:return _bad(error)
	if not catalog.read(root_dir):return _bad(catalog.why)
	ids=Catalog.STOCK.duplicate();items=catalog.rows.duplicate(true);store_name="杂货商";loaded=true
	return ret(true,"ready","已读原杂货商16项。")
func price(id:String)->int:
	if loaded and items.get(id,{}).get("kind")=="production_tool":return ceili(float(items[id].uPrice)/float(policy.production_price_divisor))
	if loaded and Pact.NAMES.has(id) and items.get(id,{}).get("kind")=="pet_pact":return int(policy.local_prices.get(id,items[id].uPrice))
	return super.price(id)
func _can_buy(p:Dictionary,id:String)->Dictionary:
	if not catalog.current(catalog.root):return ret(false,"source","商店或物品原表缺失/更改；重开后再核。")
	if id==Catalog.ReturnScroll.SHOP_ID and items.get(id,{}).get("reason","x")=="":
		if preload("res://game/role_creation.gd").get_role(p).is_empty():return ret(false,"role","回城卷只售正式人物。")
		if catalog.scroll==null or not catalog.scroll.fresh():return ret(false,"source","目的仙隐城或落点已变化；重新核验，暂不出售。")
	if id==Catalog.Incense.ID and items.get(id,{}).get("reason","x")=="":
		if preload("res://game/role_creation.gd").get_role(p).is_empty() or catalog.incense==null or not catalog.incense.fresh():return ret(false,"source","正式人物或原避魔香资料不符。")
	if Pact.NAMES.has(id) and items.get(id,{}).get("kind")=="pet_pact":
		var h=Pact.ledger(p)
		if h.is_empty() or h.last>int(Time.get_unix_time_from_system()):return ret(false,"pact_ledger","血契签收账/人物身份不明，暂停交易。")
	if items.get(id,{}).get("kind")=="production_tool":
		if not tool_site.is_valid() or tool_site.call()!=true:return ret(false,"site","请在仙隐城杂货店老板原位当面购买生产工具。")
		if preload("res://game/role_creation.gd").get_role(p).is_empty():return ret(false,"role","请先创建正式人物。")
		if production==null:
			production=Catalog.Tool.new()
			if not production.prepare(catalog.root):return ret(false,"tool_source","原110工具谱缺失或无效。")
		if not production.can_receive_shop0(p,id):return ret(false,"tool_identity","该族已有工具，或原生产谱/持有状态不能核实。不自动替换或补发。")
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
	owner_profile={}
	if not pending.is_empty() and Catalog.Tool.SHOP0.has(pending.id):
		var q=pending;cancel()
		if token!=int(q.token) or not _can_buy(p,q.id).ok or price(q.id)!=int(q.price) or p.gold!=q.gold or p.inventory.get(q.id,0)!=q.before:return ret(false,"stale","原工具交易已经变化。")
		if tool_price_stamp=="" or tool_price_stamp!=_tool_price_stamp():return ret(false,"stale","本机工具价格规则改变；请重新打开柜台。")
		var out=production.buy_shop0(p,q.id,int(policy.production_price_divisor),int(Time.get_unix_time_from_system()))
		if not out.ok or int(out.fee)!=int(q.price):return ret(false,"tool_source","原资料、钱体或唯一持有关系已变。")
		var saved=_store(out.profile,persist)
		if not saved.ok:return saved
		p.assign(out.profile);var result=ret(true,"bought","购得「%s」一件，实扣%d两。"%[items[q.id].name,q.price]);result.changed=true;result.id=q.id;return result
	if not pending.is_empty() and Pact.NAMES.has(pending.id):
		var q=pending;cancel()
		if token!=int(q.token) or not _can_buy(p,q.id).ok or price(q.id)!=int(q.price) or p.gold!=q.gold or int(p.inventory.get(q.id,0))!=int(q.before):return ret(false,"stale","单据或库存已变，未付款。")
		var b=Pact.buy_candidate(p,q.id,q.price,Pact.source_sig(catalog.root))
		if not b.ok:return ret(false,"pact",b.message)
		var saved=_store(b.after,persist)
		if not saved.ok:return saved
		p.assign(b.after);var result=ret(true,"bought","购得「%s」一份，实际扣%d两。"%[Pact.NAMES[q.id],int(q.price)]);result.changed=true;result.id=q.id;return result
	return super.commit(p,token,persist)
func wear(_p:Dictionary,_id:String,_cb:Callable)->Dictionary:return ret(false,"grocery_only","杂货药在普通战斗自用，绑定符在装备绑定界面使用，均不能穿戴。")
func display_stats(id:String)->String:
	var r:Dictionary=items.get(id,{})
	if r.is_empty():return ""
	if r.get("kind")=="production_tool":return "%s工具 · 需职业等级%d以使用，采集效果%d。可先购买持有；不会替换已有工具。"%["挖矿" if id.begins_with("811") else "伐木",r.profession_req,r.effect]
	if r.get("kind")=="pet_pact":return "原幻兽血契物品 · 不可叠加；背包右键对同一实际出生个体办理，非装备绑定。"
	if r.get("stat","")=="avoid":return "原避魔香：%d秒境外保护，等级条件另核；背包右键使用。"%r.amount
	if r.get("stat","")=="map":return "原回城卷：回仙隐城1000 · 本机安全落点，背包右键使用。"
	if r.get("kind","")=="binding_symbol" and r.reason=="":return "原"+str(r.category)+"符 · 不可叠加 · 人物背包装备绑定入口使用"
	return ("本机表：%s +%d · 每叠 %d" % ["生命" if r.stat=="hp" else "法力",r.amount,r.stack]) if r.reason=="" else r.reason
