extends RefCounted
## Adaptor for original physical marks. No second store may silently discard a legacy field to make an item fit.
## Up to original +14 with exact promotion receipt, binding, original eligible stones, refine and soul.
## A valid-looking ID alone is not the per-slot original material proof.
const Add=preload("res://game/addition_state.gd")
const KEYS=["uid","rank","points","wear","binding","socket","soul","soul_offer","nimbus","refine","dragon","advanced_add"]
static func shape(mark)->bool:
	if not mark is Dictionary or not Add.number(mark.get("uid"),1,999999999) or not Add.number(mark.get("rank"),0,Add.HIGH_MAX) or not Add.number(mark.get("points"),0,71999):return false
	for key in mark:
		if key not in KEYS:return false
	if mark.has("socket"):
		var hole=mark.socket
		if not hole is Dictionary or hole.has("method"):return false
		for key in ["gem","gem2"]:
			var stone=hole.get(key,"")
			if stone!="" and (not Add.gem_id(stone) or (int(stone) not in range(8001001,8001004) and int(stone) not in range(8001007,8001013) and int(stone) not in range(8001016,8001022))):return false
	return true
static func project(p:Dictionary,id:String,mark:Dictionary)->Dictionary:
	# Strict copy for validating / evaluating one target only. This is not a new player's save or a tradable extra item.
	var a=Add.inspect(p)
	if a.is_empty() or not shape(mark):return {}
	# Normal ear/charm-only reduction must never silently become active on a ring.
	for gem in Add.socket_gems(mark):
		if int(gem) in range(8001007,8001010) and kind(id)!="ear":return {}
	var c=p.duplicate(true);var copy=a.duplicate(true);copy.pieces[id]=mark.duplicate(true);c[Add.KEY]=copy
	c.inventory[id]=maxi(1,int(c.inventory.get(id,0)))
	return c if not Add.inspect(c).is_empty() else {}
static func native_issue(p:Dictionary,b,id:String,mark:Dictionary,deep:bool)->String:
	var c=project(p,id,mark)
	if c.is_empty():return "原标记字段、来源或UID不一致，不能当作普通件转移。"
	if not b.catalog.items.has(id) or not b.wear_source.current(deep) or not b.wear_source.item_current(id,deep):return "缺对应当前原装备与耐久表。"
	var r=b.catalog.items[id];var cap=Add.wear_cap(r)
	if cap<=0 or int(mark.get("wear",0))>cap:return "原耐久值与本件不符。"
	if int(mark.rank)>0 or int(mark.points)>0:
		if not b.addition_source.current(deep) or not b.addition_source.item_current(id,deep) or not r.get("addition_rows",{}).has(str(int(mark.rank))) and int(mark.rank)>0:return "原追加系列不全。"
	if mark.has("socket") or mark.has("nimbus"):
		if not b.socket_source.current(deep) or not b.socket_source.item_current(id,deep) or not b.socket_source.piece_ok(id,mark):return "未核本件原孔以及本件宝石。"
		for gem in Add.socket_gems(mark):
			var m=b.socket_source.row(id).gems.get(gem,{})
			if not b.socket_source.material_current(gem,deep) or not m.get("live",false) or m.get("kind","") not in ["mana","speed","reduction","experience","power"]:return "缺少该实物部位对应的可用原宝石或原效果。"
	if mark.has("nimbus") and not b.socket_source.nimbus_current(deep):return "原累计灵气资料未核。"
	if mark.has("soul"):
		var service=load("res://game/equipment_attach_smith.gd")
		if not service.ensure_source(b,b.wear_source.root,deep) or not b.attach_source.piece_ok(mark.soul) or (mark.has("soul_offer") and not b.attach_source.piece_ok(mark.soul_offer)):return "未能验证本件原附灵记录或未确认候选。"
	if mark.has("advanced_add"):
		var service=load("res://game/equipment_high_add_smith.gd")
		if not service.ensure_source(b,b.addition_source.root,deep) or not b.high_add_source.piece_ok(id,mark) or not b.addition_source.supports_piece(id,mark):return "副槽高追加/祈祷的原物品、原套装或消耗记录未经核实。"
	if mark.has("refine"):
		var service=load("res://game/equipment_refine_smith.gd")
		if not service.ensure_source(b,b.wear_source.root,deep) or not b.refine_source.piece_ok(id,mark.refine):return "未核实该实物的原精炼阶、星数或属性列。"
	if mark.has("dragon"):
		var service=load("res://game/equipment_dragon_smith.gd")
		if not service.ensure_source(b,b.wear_source.root,deep) or not b.dragon_source.piece_ok(mark.dragon):return "该实物的原龙魂类型或数值不符。"
	return ""
static func kind(id:String)->String:
	if id.length()!=6 or not id.is_valid_int() or id!=str(int(id)):return ""
	if id.begins_with("140") or id.begins_with("141"):return "ring"
	if id.begins_with("150") or id.begins_with("151"):return "ear"
	return ""
