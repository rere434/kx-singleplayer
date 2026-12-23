extends "res://game/jewelry_shop.gd"
var armor=preload("res://game/local_armor.gd").new()
var quoted_for:Dictionary={}
func load_local(base:String,overrides:Dictionary={})->Dictionary:
	loaded=false;items={};ids=[];cancel()
	if not overrides.is_empty():return _bad("防具商使用原表银两基价，不接受未核的交易策略。")
	if not armor.load_local(base):return _bad(armor.error)
	ids=armor.ids.duplicate();items=armor.rows.duplicate(true);store_name=armor.merchant()[2];loaded=true
	var grades=preload("res://game/armor_grade_source.gd").new()
	if grades.load_local(base):armor.attach_grades(grades)
	return ret(true,"ready","已读取本机"+store_name+"货架。")
func price(id:String)->int:return int(items[id].uPrice) if loaded and items.has(id) else 0
func display_stats(id:String)->String:return armor.display(id)
func _can_buy(p:Dictionary,id:String)->Dictionary:
	if not armor.current():return ret(false,"source","没有可用本机防具表；不会扣银。")
	return super._can_buy(p,id)
func quote(p:Dictionary,id:String)->Dictionary:
	quoted_for={};var r=super.quote(p,id)
	if r.ok:quoted_for=p
	return r
func commit(p:Dictionary,token:int,persist:Callable)->Dictionary:
	if not is_same(p,quoted_for) or not armor.current(true):
		cancel();return ret(false,"stale","原料或存档已变，未成交。")
	quoted_for={};return super.commit(p,token,persist)
func cancel():super.cancel();quoted_for={}
func wear(p:Dictionary,id:String,cb:Callable)->Dictionary:return armor.change(p,id,false,cb)
