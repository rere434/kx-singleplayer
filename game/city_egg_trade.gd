extends RefCounted
## No online account/redemption. A signed-in player is never required.
## Separate local ordinary wallet; no spirit/celestial-currency fallback.
const Source=preload("res://game/city_egg_source.gd")
const Rest=preload("res://game/local_rest.gd")
const Role=preload("res://game/role_creation.gd")
const KEY="singleplayer_city_coin_eggs"
const CAP=1000000000
const RECEIPTS=10000
const CFG="res://rules/city_egg_trade.json"
const LOCAL="user://city_egg_trade.local.json"
static func no(s:String)->Dictionary:return {"ok":false,"message":s}
static func rules()->Dictionary:
	var v=JSON.parse_string(FileAccess.get_file_as_string(CFG))
	if not v is Dictionary or v.get("schema")!="kx.city-egg-coin/1":return {}
	var d=DirAccess.open("user://")
	if d==null or d.is_link(LOCAL.get_file()) or d.dir_exists(LOCAL.get_file()):return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if f==null or f.get_length()>4096:return {}
		var o=JSON.parse_string(f.get_as_text());if not o is Dictionary:return {}
		for k in o:
			if k not in ["enabled","price_divisor"]:return {}
			v[k]=o[k]
	if not v.get("enabled") is bool or not Role._exact_int(v.get("price_divisor"),1,10000):return {}
	v.price_divisor=int(v.price_divisor);return v
static func cost(divisor:int)->int:return ceili(50000.0/divisor)
static func token(owner:String,i:int,id:String,divisor:int,before:int,when:int,binding:String)->String:
	return JSON.stringify(["city1000/shop31/npc4860",owner,i,id,divisor,before,when,binding]).sha256_text()
static func ledger(p:Dictionary,source:Dictionary)->Dictionary:
	var owner=Rest.owner(p);var counts={};var ids={}
	if owner=="":return {}
	var raw=p.get(KEY,{"schema":1,"owner":owner,"spent":0,"receipts":[]})
	if not raw is Dictionary or raw.size()!=4 or raw.get("schema")!=1 or raw.get("owner")!=owner or not raw.get("receipts") is Array or raw.receipts.size()>RECEIPTS or not Role._exact_int(raw.get("spent"),0,CAP) or (p.has(KEY) and raw.receipts.is_empty()):return {}
	var total=0;var previous=0
	for i in raw.receipts.size():
		var r=raw.receipts[i]
		if not r is Dictionary or r.size()!=11 or not source.has(r.get("box")) or not Role._exact_int(r.get("n"),i+1,i+1) or r.get("shop")!="4860" or r.get("domain")!="1000" or not Role._exact_int(r.get("divisor"),1,10000) or not Role._exact_int(r.get("before"),1,CAP) or not Role._exact_int(r.get("after"),0,CAP) or not Role._exact_int(r.get("time"),maxi(1,previous),Rest.MAX_TIME):return {}
		var n_=i+1;var s=source[r.box];var price=cost(int(r.divisor))
		if not Role._exact_int(r.get("price"),price,price) or int(r.before)-int(r.after)!=price or r.get("binding")!=s.binding or r.get("uid")!=token(owner,n_,r.box,int(r.divisor),int(r.before),int(r.time),s.binding):return {}
		total+=price;counts[r.box]=int(counts.get(r.box,0))+1;previous=int(r.time)
		if not ids.has(r.box):ids[r.box]=[]
		ids[r.box].append(r.uid)
	if total!=int(raw.spent):return {}
	return {"data":raw.duplicate(true),"counts":counts,"uids":ids,"last_time":previous}
static func nonce(p:Dictionary,e:String)->String:
	var box="";for id in Source.ROUTES:
		if Source.ROUTES[id][1]==e:box=id;break
	if box=="":return ""
	var matches=[];var raw=p.get(KEY,{});var opening=p.get("local_native_egg_packages",{})
	if not raw is Dictionary or not raw.get("receipts") is Array or not opening is Dictionary or not opening.get("started",{}) is Dictionary:return ""
	for r in raw.receipts:
		if r is Dictionary and r.get("box")==box:matches.append(str(r.get("uid","")))
	var used=int(opening.get("started",{}).get(e,0));return matches[used] if used>=0 and used<matches.size() else ""
static func box_for_egg(e:String)->String:
	for id in Source.ROUTES:
		if Source.ROUTES[id][1]==e:return id
	return ""
# Match the ordinal within this egg's consumed stock, not global hatch serial:
# unrelated paid eggs can be interleaved, including separate family slots.
static func hatch_witness(p:Dictionary,e:String,serial:int)->String:
	var box=box_for_egg(e);if box=="":return ""
	var raw=p.get(KEY);var st=p.get("local_native_egg_packages")
	if not raw is Dictionary or not raw.get("receipts") is Array or not st is Dictionary or not st.get("receipts") is Dictionary:return ""
	var slots=st.receipts;var self_=slots.get(str(serial),{});if not self_ is Dictionary or self_.get("egg")!=e:return ""
	var rank=0
	for i in slots:
		if not i is String or not i.is_valid_int() or not slots[i] is Dictionary:return ""
		if int(i)<serial and slots[i].get("egg")==e:rank+=1
	var found=0
	for r in raw.receipts:
		if not r is Dictionary:return ""
		if r.get("box")!=box:continue
		if found==rank:return str(r.get("uid",""))
		found+=1
	return ""
static func quote(m,p:Dictionary,box:String,w:Callable)->Dictionary:
	if not w.is_valid() or not w.call():return no("请到仙隐城商半仙·王老五原导航点，当面购买。")
	var c=rules();if c.is_empty() or not c.enabled:return no("本机金币购蛋参数无效或已关闭。")
	if m==null or not m.city_rows.has(box):return no("未核实该包与原蛋物种的一对一关系，不能购买。")
	var dr=m.ledger(p);var records=ledger(p,m.city_rows)
	if dr.is_empty() or records.is_empty() or not Role._exact_int(p.get("gold"),0,CAP):return no("本人金币、原包或持蛋库存不一致。")
	var s=m.city_rows[box];var price=cost(c.price_divisor)
	if int(p.inventory.get(box,0))!=0:return no("该礼包不能堆叠，请先开启行囊中的原包。")
	if int(p.gold)<price:return no("原价 50000 金币；本机需 %d 银，当前只有 %d。"%[price,int(p.gold)])
	if int(records.data.spent)+price>CAP or records.data.receipts.size()>=RECEIPTS or Rest.now()<records.last_time:return no("购买收据容量或本机时间不符。")
	return {"ok":true,"box":box,"owner":records.data.owner,"seq":records.data.receipts.size(),"binding":s.binding,"price":price,"divisor":c.price_divisor,"gold":int(p.gold),"message":"确认购买%s？原价50000金币；本机扣%d银，余额%d。拆包、持蛋入孵不再收费。"%[s.name,price,int(p.gold)-price]}
static func paid(m,p:Dictionary,q:Dictionary,w:Callable)->Dictionary:
	if m==null or not m.fresh(true):return no("原蛋或资料路径变更，未扣钱。")
	var v=quote(m,p,str(q.get("box","")),w);if not v.ok:return v
	for k in ["box","owner","seq","binding","price","divisor","gold"]:
		if q.get(k)!=v[k]:return no("报价或库存已变，未扣钱。")
	var r=ledger(p,m.city_rows).data;var c=p.duplicate(true);var t=Rest.now();var seq=int(v.seq)+1
	c.gold=int(v.gold)-int(v.price);c.inventory[v.box]=1
	r.receipts.append({"n":seq,"shop":"4860","domain":"1000","box":v.box,"price":v.price,"divisor":v.divisor,"before":v.gold,"after":c.gold,"time":t,"binding":v.binding,"uid":token(v.owner,seq,v.box,int(v.divisor),int(v.gold),t,v.binding)})
	r.spent=int(r.spent)+int(v.price);c[KEY]=r
	if m.ledger(c).is_empty():return no("原礼包实物未能对账，未扣钱。")
	return {"ok":true,"profile":c,"message":"已购%s，扣%d银，余%d；双击行囊中的礼包可取得原蛋。"%[m.city_rows[v.box].name,int(v.price),int(c.gold)]}
