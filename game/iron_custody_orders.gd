extends RefCounted
## New cash purchase receipts for *physical* stamp/provenance, not a retroactive validation of old iron swords.
const A=preload("res://game/addition_state.gd")
const Role=preload("res://game/role_creation.gd")
const Cap=preload("res://game/personal_depot_expansion.gd")
const KEY="singleplayer_paid_iron_history_v1"
const BANK="local_personal_item_depot_v1"
const LICENSE="singleplayer_sword_receipts_v1"
const ID="420000"
static func person(p:Dictionary)->Array:
	var r=Role.get_role(p)
	return [str(r.name),str(int(r.school_id)),str(int(r.leader)),str(r.starter_type)] if not r.is_empty() and int(r.school_id)==1 else []
static func reserved(p:Dictionary,id:String)->bool:
	if not p.has(BANK):return false
	var s=p[BANK]
	if not s is Dictionary or s.get("schema")!=1 or s.get("owner")!=person(p) or not s.get("slots") is Dictionary or s.slots.size()>Cap.cap(p):return true
	for item in s.slots.values():
		if not item is Dictionary or not item.get("id") is String or not item.get("mark") is Dictionary:return true
		if item.id==id:return true
	return false
static func orders(p:Dictionary)->Dictionary:
	var owner=person(p);if owner.is_empty():return {}
	var h=p.get(KEY,{"schema":1,"owner":owner,"paid_count":0,"last_uid":0,"last_silver":0,"paid":{}})
	if not h is Dictionary or h.size()!=6 or h.get("schema")!=1 or h.get("owner")!=owner or not A.number(h.get("paid_count"),0,999999999) or not A.number(h.get("last_uid"),0,999999999) or not A.number(h.get("last_silver"),0,1000000):return {}
	if not h.get("paid") is Dictionary or h.paid.size()!=int(h.paid_count):return {}
	if h.paid_count>0 and not A.number(h.paid.get(str(int(h.last_uid))),int(h.last_silver),int(h.last_silver)):return {}
	if (int(h.paid_count)==0)!=(int(h.last_uid)==0) or (int(h.paid_count)==0)!=(int(h.last_silver)==0):return {}
	return h
static func verify(p:Dictionary,uid:int)->bool:
	var h=orders(p);var l=p.get(LICENSE)
	return not h.is_empty() and int(h.paid_count)>0 and uid>0 and A.number(h.paid.get(str(uid)),1,1000000) and l is Dictionary and A.number(l.get(ID),1,1)
static func can_issue(p:Dictionary)->bool:
	var h=orders(p);var tracker=A.inspect(p);var l=p.get(LICENSE,{})
	return not h.is_empty() and h.paid_count<999999999 and not tracker.is_empty() and not tracker.pieces.has(ID) and tracker.next<1000000000 and l is Dictionary and not l.has(ID) and not reserved(p,ID) and A.number(p.get("inventory",{}).get(ID,0),0,0)
static func stamp_paid(before:Dictionary,after:Dictionary,fee:int)->bool:
	if not can_issue(before) or fee<=0 or not A.number(before.get("gold"),fee,1000000000) or not A.number(after.get("gold"),int(before.gold)-fee,int(before.gold)-fee) or not A.number(after.get("inventory",{}).get(ID),1,1):return false
	var h=orders(before).duplicate(true);var tracker=A.inspect(before).duplicate(true);var uid=int(tracker.next)
	tracker.next=uid+1;tracker.pieces[ID]={"uid":uid,"rank":0,"points":0,"wear":0}
	if int(h.last_uid)>=uid or h.paid.has(str(uid)):return false
	h.paid_count=int(h.paid_count)+1;h.last_uid=uid;h.last_silver=fee;h.paid[str(uid)]=fee
	var l=before.get(LICENSE,{}).duplicate(true);l[ID]=1;after[LICENSE]=l;after[KEY]=h;after[A.KEY]=tracker
	return verify(after,uid) and not A.inspect(after).is_empty()
