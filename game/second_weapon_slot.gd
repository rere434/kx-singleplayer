extends RefCounted
## The reserve hand is custody, not an extra inventory piece or a second stat contribution.
## Keep this leaf independent of Iron/School services; their wear/sale/depot paths query held().
const A=preload("res://game/addition_state.gd")
const Role=preload("res://game/role_creation.gd")
const Paid=preload("res://game/iron_custody_orders.gd")
const G=preload("res://game/second_weapon_guard.gd")
const KEY=G.KEY
const HAND=G.HAND
const CATS=G.CATS
static func good_id(id)->bool:return G.good_id(id)
static func held(p:Dictionary,id:String)->bool:return G.held(p,id)
static func owner(p:Dictionary)->Array:
	var r=Role.get_role(p)
	return [r.name,str(int(r.school_id)),str(int(r.leader)),str(r.starter_type)] if not r.is_empty() and r.get("opening_mode")=="adventure" else []
static func piece(p:Dictionary,id:String)->Dictionary:
	var role=Role.get_role(p);var own=owner(p)
	if own.is_empty() or not good_id(id) or int(role.school_id)!=CATS[id.left(3)] or not p.get("inventory") is Dictionary or not A.number(p.inventory.get(id),1,1):return {}
	var issued=p.get("singleplayer_sword_receipts_v1" if int(role.school_id)==1 else "singleplayer_school_weapon_receipts_v1")
	if not issued is Dictionary or not A.number(issued.get(id),1,1):return {}
	var a=A.inspect(p)
	if a.is_empty():return {}
	var m=a.pieces.get(id,{})
	# This first implementation exchanges white direct-attack pieces. No hidden sockets/marks, set powers,
	# unverified borrowed item or second copy can turn one piece into two or silently alter a derived stat.
	if not m is Dictionary or (not m.is_empty() and (not A.number(m.get("uid"),1,999999999) or not A.number(m.get("rank"),0,0) or not A.number(m.get("points"),0,0))):return {}
	for k in m:
		if k not in ["uid","rank","points","wear"]:return {}
	var uid=int(m.get("uid",0))
	if id=="420000" and not Paid.verify(p,uid):return {}
	var bank=p.get("local_personal_item_depot_v1",{})
	if not bank is Dictionary:return {}
	if not bank.is_empty():
		if bank.get("owner")!=own or not bank.get("slots") is Dictionary:return {}
		for v in bank.slots.values():
			if not v is Dictionary or not v.get("id") is String or v.id==id:return {}
	return {"schema":1,"owner":own,"item":id,"uid":uid,"proof":"paid_iron" if id=="420000" else ("school_receipt" if int(role.school_id)!=1 else "sword_receipt")}
static func same(a,b)->bool:
	return a is Dictionary and b is Dictionary and a.size()==5 and b.size()==5 and a.get("schema")==1 and b.get("schema")==1 and a.get("owner")==b.get("owner") and a.get("item")==b.get("item") and a.get("proof")==b.get("proof") and A.number(a.get("uid"),0,999999999) and A.number(b.get("uid"),int(a.uid),int(a.uid))
static func valid(p:Dictionary)->bool:
	if not p.has(KEY):return true
	var s=p[KEY]
	if not s is Dictionary or not good_id(s.get("item")) or p.get(HAND)==s.item:return false
	return same(s,piece(p,s.item))
static func no(s:String)->Dictionary:return {"ok":false,"message":s}
static func bind_option(p:Dictionary,id:String,service,clear:bool)->Dictionary:
	if clear:
		if not p.has(KEY) or not p[KEY] is Dictionary or p[KEY].get("owner")!=owner(p) or not good_id(p[KEY].get("item")) or p[KEY].item!=id:return no("没有本人可解除的第二位。")
		return {"ok":true,"message":"解除第二武器位，只取消登记，不消耗装备。"}
	if service==null or not valid(p) or not good_id(id) or p.get(HAND)==id or held(p,id):return no("第二位须是另一把可辨认的本人武器；不能把主手或同一实物登记两次。")
	if not good_id(p.get(HAND)) or piece(p,str(p[HAND])).is_empty() or not service.equipped_state(p,false).ok:return no("请先佩戴一把本人实购、可用的普通主手武器。")
	var n=piece(p,id)
	if n.is_empty():return no("需同门本人实购、随身唯一且有来源的原白品武器。不认借用、已入仓或不可区分的同款。")
	var q=p.duplicate(true);q[HAND]=id
	var f=service.facts_for(id)
	if f.is_empty() or not service.equipped_state(q,true).ok or not A.usable(p,id,f):return no("等级、熟练、原物资料或耐久尚不满足。")
	return {"ok":true,"message":"登记「%s」到第二武器位；平时不叠加其攻击。"%str(f.get("name",id)),"ref":n}
static func store(p:Dictionary,id:String,service,clear:bool,writer:Callable)->Dictionary:
	var op=bind_option(p,id,service,clear)
	if not op.ok:return op
	var c=p.duplicate(true)
	if clear:c.erase(KEY)
	else:c[KEY]=op.ref
	if not writer.is_valid():return no("当前没有持久化入口。")
	var wrote=writer.call(c.duplicate(true))
	if not wrote is Dictionary or wrote.get("ok")!=true:return no("存档未写入，没有更改武器或购买记录。")
	p.clear();p.merge(c,true);return op
