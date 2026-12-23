extends RefCounted
## One explicitly marked physical accessory per current item-ID. Other stack members stay ordinary.
## This deliberately does not pretend the older quantity-only inventory can select two distinct enhanced twins.
const KEY="singleplayer_item_additions_v1"
const PACK="2010030"
const STONE="8003020"
const Role=preload("res://game/role_creation.gd")
static func initial()->Dictionary:return {"schema":1,"next":1,"pieces":{},"packs":0,"stones":0}
static func number(v,lo:int,hi:int)->bool:return Role._exact_int(v,lo,hi)
static func inspect(p:Dictionary)->Dictionary:
	if not p.has(KEY):return initial()
	var a=p[KEY]
	if not a is Dictionary or a.size()!=5 or not number(a.get("schema"),1,1) or not number(a.get("next"),1,1000000000) or not a.get("pieces") is Dictionary or not number(a.get("packs"),0,999999) or not number(a.get("stones"),0,999999) or not p.get("inventory") is Dictionary:return {}
	var used={}
	for id in a.pieces:
		var v=a.pieces[id]
		if not id is String or id.length()!=6 or not id.is_valid_int() or str(int(id))!=id or not v is Dictionary or v.size()!=3 or not number(v.get("uid"),1,int(a.next)-1) or used.has(int(v.uid)) or not number(v.get("rank"),0,3) or not number(v.get("points"),0,119) or (v.rank==0 and v.points==0) or not number(p.inventory.get(id),1,999999):return {}
		if int(v.points)>[19,39,119,0][int(v.rank)]:return {}
		used[int(v.uid)]=true
	return a
static func record(p:Dictionary,id:String)->Dictionary:
	return inspect(p).get("pieces",{}).get(id,{})
static func protected_id(p:Dictionary,id:String)->bool:
	if not p.has(KEY):return false
	var a=inspect(p)
	return a.is_empty() or a.pieces.has(id) or id in [PACK,STONE]
static func valid_material(p:Dictionary,a:Dictionary)->bool:
	return not a.is_empty() and p.get("inventory") is Dictionary and number(p.inventory.get(PACK,0),int(a.packs),int(a.packs)) and number(p.inventory.get(STONE,0),int(a.stones),int(a.stones))
static func move_issue(p:Dictionary,src:String,dest:String)->String:
	if not p.has(KEY):return ""
	var a=inspect(p)
	if a.is_empty():return "追加个体账本异常；不消耗装备。"
	if a.pieces.has(dest):return "目标ID已有另一件已标记追加个体；请保留两件，暂不合并。"
	return ""
static func transfer_marker(p:Dictionary,src:String,dest:String)->bool:
	if not p.has(KEY):return true
	var a=inspect(p)
	if a.is_empty() or a.pieces.has(dest):return false
	if a.pieces.has(src):
		var piece=a.pieces[src];a.pieces.erase(src);a.pieces[dest]=piece
	return true
static func display(p:Dictionary,id:String)->String:
	var info=record(p,id)
	if info.is_empty():return ""
	return "　追加+%d（标记件 #%d%s）"%[int(info.rank),int(info.uid),"，未满进度%d"%int(info.points) if info.points>0 else ""]
static func bonus(p:Dictionary,id:String,row:Dictionary)->Array:
	var x=record(p,id)
	if x.is_empty() or int(x.rank)==0:return [0,0,0,0,0,0]
	var g=row.get("addition_rows",{}).get(str(int(x.rank)),[])
	return g if g is Array and g.size()==6 else [0,0,0,0,0,0]
