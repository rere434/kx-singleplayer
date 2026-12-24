extends RefCounted
## A paid spirit-store weapon has its own provenance, not a silver-shop receipt.
## The active title identifies an exact physical UID + current ItemType; original
## purchase history persists after deliberate destruction. No field is backfilled.
const A=preload("res://game/addition_state.gd")
const Scope=preload("res://game/native_equipment_growth_bounds.gd")
const Rest=preload("res://game/local_rest.gd")
const ORIGIN="local_premium_equipment_v1"
const KEY="local_premium_weapon_titles_v1"
const SCHOOLS={"420":1,"561":4,"431":3,"560":2,"500":5,"440":3,"570":6}
static func plausible(id)->bool:return id is String and id.length()==6 and SCHOOLS.has(id.left(3)) and id.is_valid_int() and str(int(id))==id and int(id.right(3)) in range(0,Scope.MAX_WEAPON_SUFFIX+1) and id.right(1) in ["0","1","2","3","4"]
static func state(p:Dictionary)->Dictionary:
	var owner=Rest.owner(p);var a=p.get(KEY,{"owner":owner,"titles":{}})
	if owner=="" or not a is Dictionary or a.size()!=2 or a.get("owner")!=owner or not a.get("titles") is Dictionary or a.titles.size()>4096:return {}
	if a.titles.is_empty():return a
	var orders=p.get(ORIGIN,{});var wallet=p.get("local_spirit_shop",{})
	if not orders is Dictionary or orders.get("owner")!=owner or not orders.get("orders") is Array or orders.orders.size()>4096 or not wallet is Dictionary or wallet.get("owner")!=owner or not A.number(wallet.get("count"),1,1000000000) or not A.number(wallet.get("earned"),0,1000000000) or not A.number(wallet.get("spent"),0,1000000000) or wallet.get("balance")!=wallet.earned-wallet.spent or not wallet.get("purchase") is Dictionary:return {}
	var index={};var ids={};var price_sum=0;var serial=0
	for v in orders.orders:
		if not v is Dictionary or v.size()!=5 or not A.number(v.get("serial"),serial+1,int(wallet.count)) or not A.number(v.get("uid"),1,999999999) or not v.get("id") is String or not v.get("ticket") is String or v.ticket.length()!=64 or not v.ticket.is_valid_hex_number() or ids.has(v.ticket) or index.has(int(v.uid)) or v.get("price")!=98:return {}
		index[int(v.uid)]=v;ids[v.ticket]=true;serial=int(v.serial);price_sum+=98
		if serial==int(wallet.count) and (wallet.purchase.get("uid")!=v.ticket or wallet.purchase.get("price")!=98 or wallet.purchase.get("id")!=v.id):return {}
	if price_sum>int(wallet.spent):return {}
	for uid in a.titles:
		if not uid is String or not uid.is_valid_int() or str(int(uid))!=uid:return {}
		var e=a.titles[uid];var v=index.get(int(uid),{})
		if not e is Dictionary or e.size()!=3 or not plausible(e.get("issued")) or e.issued.right(3)!="003" or not plausible(e.get("item")) or e.item.left(3)!=e.issued.left(3) or v.get("id")!=e.issued or v.get("ticket")!=e.get("ticket"):return {}
	return a
static func start(p:Dictionary,id:String,uid:int,ticket:String)->bool:
	var q=state(p)
	if q.is_empty() or not plausible(id) or id.right(3)!="003" or q.titles.has(str(uid)):return false
	q=q.duplicate(true);q.titles[str(uid)]={"issued":id,"item":id,"ticket":ticket};p[KEY]=q
	return issued(p,id)
static func issued(p:Dictionary,id:String)->bool:
	if not p.has(KEY) or not plausible(id) or not p.get("inventory") is Dictionary or not A.number(p.inventory.get(id),1,1):return false
	var r=A.Role.get_role(p);if r.is_empty() or int(r.school_id)!=SCHOOLS[id.left(3)]:return false
	var q=state(p);var mark=A.record(p,id)
	return not q.is_empty() and not mark.is_empty() and q.titles.get(str(int(mark.uid)),{}).get("item")==id
## Called AFTER the already validated native improve/forge moves its marker.
## 0 = ordinary-source UID (existing path), 1 = moved this title, -1 = broken.
static func transition(p:Dictionary,src:String,dst:String)->int:
	if not p.has(KEY):return 0
	var q=state(p)
	if q.is_empty():return -1
	var m=A.record(p,dst);if m.is_empty():return 0
	var k=str(int(m.uid));if not q.titles.has(k):return 0
	var t=q.titles[k]
	if not plausible(dst) or t.item!=src or not plausible(src) or dst.left(3)!=src.left(3) or not A.number(p.inventory.get(dst),1,1) or p.inventory.has(src):return -1
	var delta=int(dst)-int(src)
	if delta!=1 and not (absi(delta)==10 and dst.right(1)==src.right(1)):return -1
	q=q.duplicate(true);q.titles[k].item=dst;p[KEY]=q
	return 1 if issued(p,dst) else -1
