extends RefCounted
## One explicitly marked physical accessory per current item-ID. Other stack members stay ordinary.
## This deliberately does not pretend the older quantity-only inventory can select two distinct enhanced twins.
const KEY="singleplayer_item_additions_v1"
const PACK="2010030"
const STONE="8003020"
const DRILL="2001101"
const MANA_GEM="8001019"
const SUPPLY="socket_supply"
const GOLD_ORE="1040039"
const REPAIR_SUPPLY="repair_supply"
const Role=preload("res://game/role_creation.gd")
static func initial()->Dictionary:return {"schema":1,"next":1,"pieces":{},"packs":0,"stones":0}
static func number(v,lo:int,hi:int)->bool:return Role._exact_int(v,lo,hi)
static func inspect(p:Dictionary)->Dictionary:
	if not p.has(KEY):return initial()
	var a=p[KEY]
	if not a is Dictionary or a.size() not in [5,6,7] or not number(a.get("schema"),1,1) or not number(a.get("next"),1,1000000000) or not a.get("pieces") is Dictionary or not number(a.get("packs"),0,999999) or not number(a.get("stones"),0,999999) or not p.get("inventory") is Dictionary:return {}
	for k in a:
		if k not in ["schema","next","pieces","packs","stones",SUPPLY,REPAIR_SUPPLY]:return {}
	if a.has(SUPPLY):
		var supply=a[SUPPLY]
		if not supply is Dictionary or supply.size()!=2 or not number(supply.get("drills"),0,999999) or not number(supply.get("gems"),0,999999):return {}
	if a.has(REPAIR_SUPPLY) and not number(a[REPAIR_SUPPLY],0,999999):return {}
	var used={}
	for id in a.pieces:
		var v=a.pieces[id]
		if not id is String or id.length()!=6 or not id.is_valid_int() or str(int(id))!=id or not v is Dictionary or v.size() not in [3,4,5] or not number(v.get("uid"),1,int(a.next)-1) or used.has(int(v.uid)) or not number(v.get("rank"),0,3) or not number(v.get("points"),0,119) or (v.rank==0 and v.points==0 and not v.has("socket") and not v.has("wear")) or not number(p.inventory.get(id),1,999999):return {}
		if int(v.points)>[19,39,119,0][int(v.rank)]:return {}
		for k in v:
			if k not in ["uid","rank","points","socket","wear"]:return {}
		if v.has("wear") and not number(v.wear,0,100000):return {}
		if v.has("socket"):
			var hole=v.socket
			if not hole is Dictionary or hole.size()!=3 or not number(hole.get("holes"),1,1) or not number(hole.get("spirit"),6000,6000) or hole.get("gem") not in ["",MANA_GEM]:return {}
		used[int(v.uid)]=true
	return a
static func record(p:Dictionary,id:String)->Dictionary:
	return inspect(p).get("pieces",{}).get(id,{})
static func protected_id(p:Dictionary,id:String)->bool:
	if not p.has(KEY):return false
	var a=inspect(p)
	return a.is_empty() or a.pieces.has(id) or id in [PACK,STONE,DRILL,MANA_GEM,GOLD_ORE]
static func valid_material(p:Dictionary,a:Dictionary)->bool:
	return not a.is_empty() and p.get("inventory") is Dictionary and number(p.inventory.get(PACK,0),int(a.packs),int(a.packs)) and number(p.inventory.get(STONE,0),int(a.stones),int(a.stones))
static func socket_supply(a:Dictionary)->Dictionary:
	return a.get(SUPPLY,{"drills":0,"gems":0})
static func valid_socket_material(p:Dictionary,a:Dictionary)->bool:
	if a.is_empty() or not p.get("inventory") is Dictionary:return false
	var supply=socket_supply(a)
	return number(p.inventory.get(DRILL,0),int(supply.drills),int(supply.drills)) and number(p.inventory.get(MANA_GEM,0),int(supply.gems),int(supply.gems))
static func valid_repair_material(p:Dictionary,a:Dictionary)->bool:
	if a.is_empty() or not p.get("inventory") is Dictionary:return false
	var ore=int(a.get(REPAIR_SUPPLY,0))
	return number(p.inventory.get(GOLD_ORE,0),ore,ore)
static func wear_cap(row:Dictionary)->int:
	var raw=str(row.get("uAmountLimit",""))
	if not raw.is_valid_int() or raw!=str(int(raw)) or int(raw)<10 or int(raw)>100000 or int(raw)%10!=0:return 0
	return int(raw)
static func wear_lost(p:Dictionary,id:String)->int:return int(record(p,id).get("wear",0))
static func usable(p:Dictionary,id:String,row:Dictionary)->bool:
	var x=record(p,id)
	return not x.has("wear") or (wear_cap(row)>0 and int(x.wear)<wear_cap(row))
static func pure_wear(p:Dictionary,id:String)->bool:
	var x=record(p,id)
	return x.has("wear") and int(x.get("rank",-1))==0 and int(x.get("points",-1))==0 and not x.has("socket")
static func durability_text(p:Dictionary,id:String,row:Dictionary)->String:
	var cap=wear_cap(row);if cap==0:return ""
	var remaining=maxi(0,cap-wear_lost(p,id))
	return "耐久 %.1f/%.1f%s"%[remaining/10.0,cap/10.0," · 失效，需特修" if remaining==0 else (" · 低耐久，请修理" if remaining*5<=cap else "")]
static func move_issue(p:Dictionary,src:String,dest:String)->String:
	if not p.has(KEY):return ""
	var a=inspect(p)
	if a.is_empty():return "追加个体账本异常；不消耗装备。"
	if a.pieces.has(dest):return "目标ID已有另一件已标记装备个体；请保留两件，暂不合并。"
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
	var extra=""
	if info.has("wear"):extra+="，磨损%.1f"%(int(info.wear)/10.0)
	if info.has("socket"):extra+="，一孔："+("初级法力宝石" if info.socket.gem==MANA_GEM else "空孔")
	return "　追加+%d（标记件 #%d%s%s）"%[int(info.rank),int(info.uid),"，未满进度%d"%int(info.points) if info.points>0 else "",extra]
static func bonus(p:Dictionary,id:String,row:Dictionary)->Array:
	var x=record(p,id)
	var extra=[0,0,0,0,0,0]
	if x.is_empty():return extra
	if int(x.rank)>0:
		var g=row.get("addition_rows",{}).get(str(int(x.rank)),[])
		if g is Array and g.size()==6:extra=g.duplicate()
	if x.get("socket",{}).get("gem","")==MANA_GEM and row.get("socket_mana",0)==250:extra[4]+=250
	return extra
