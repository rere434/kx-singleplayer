extends RefCounted
## Actual local payment belongs to the named role. No XP, task rewards, unlimited free goods or remote delivery.
const Index=preload("res://game/cooking_market_guide.gd")
const Pan=preload("res://game/personal_depot_tabs.gd")
const ROLE=preload("res://game/role_creation.gd")
const KEY="singleplayer_food_market_v1"
const LOCAL="user://food_market.local.json"
const CAP=1000000000
var guide=Index.new()
var pending={}
var seq=0
var who={}
static func config()->Dictionary:
	var b=JSON.parse_string(FileAccess.get_file_as_string("res://rules/food_market.json"))
	var dir=DirAccess.open("user://")
	if not b is Dictionary or b.get("schema")!="kx.food-market/1" or dir==null or dir.is_link(LOCAL.get_file()) or dir.dir_exists(LOCAL.get_file()):return {}
	if FileAccess.file_exists(LOCAL):
		if FileAccess.get_size(LOCAL)>4096:return {}
		var a=JSON.parse_string(FileAccess.get_file_as_string(LOCAL))
		if not a is Dictionary:return {}
		for k in a:
			if k not in ["enabled","price_divisor","allow_procurement_trip","max_batch"]:return {}
			b[k]=a[k]
	if not b.get("enabled") is bool or not b.get("allow_procurement_trip") is bool or not ROLE._exact_int(b.get("max_batch"),1,99) or not ROLE._exact_int(b.get("price_divisor"),1,10000):return {}
	return {"enabled":b.enabled,"price_divisor":int(b.price_divisor),"allow_procurement_trip":b.allow_procurement_trip,"max_batch":int(b.max_batch)}
static func candidate_map(s:Dictionary)->bool:
	# Cheap negative for unrelated hub/quest F presses. All fifteen 5670 towns have these physical families;
	# a matching prefix alone never grants a shop or authorizes an arrival.
	var m=str(s.get("map",""));return s.get("known_travel_domain","")!="" and (m=="cb-fuzhou" or m.begins_with("city-fj") or m.begins_with("n-citybuild"))
func merchant_at(w,source:String)->Dictionary:
	if not is_instance_valid(w) or w.is_queued_for_deletion() or not w.is_visible_in_tree():return {}
	var s:Dictionary=w.state();var visit=w.has_method("market_visitor_domain");var allowed=""
	if visit:
		if s.get("known_travel_domain","")!="" or not w.has_method("market_visitor_shop"):return {}
		allowed=w.market_visitor_shop()
		if allowed=="" or w.market_visitor_domain()=="":return {}
	elif not candidate_map(s):return {}
	if not s.external or s.tour or s.engaged or int(s.steps_left)!=0 or s.source!=source or not s.cell is Array or s.cell.size()!=2:return {}
	var d=str(w.market_visitor_domain()) if visit else str(s.known_travel_domain)
	if guide.root!=source or not guide.current(false):
		guide=Index.new();if not guide.open(source):return {}
	var town=guide.towns.get(d,{})
	if town.is_empty() or town.physical!=s.map or s.get("poi_domain","") not in ["",d]:return {}
	var foot=Vector2i(int(s.cell[0]),int(s.cell[1]));var found=[]
	for id in guide.sellers:
		var r=guide.sellers[id]
		if r.domain!=d or (visit and id!=allowed):continue
		var c=Vector2i(int(r.cell[0]),int(r.cell[1]));var g=(foot-c).abs()
		if foot!=c and (s.get("poi_npc_id","")!=id or s.get("poi_domain","")!=d or s.get("poi_cell",[])!=r.cell or g.x>1 or g.y>1 or not w._can_step(foot,c)):continue
		if s.get("poi_npc_id","") not in ["",id] or not w.is_reachable_cell(c):continue
		found.append(r)
	return found[0] if found.size()==1 else {}
# Shared on-site checkout hooks. A source shop can choose its own ledger and stack rules
# without joining the cooking catalogue or using its preflight/teleport privileges.
func sale_policy()->Dictionary:return config()
func account_key()->String:return KEY
func stock_cap(_item:String)->int:return 99
func batch_cap(item:String)->int:return 99 if guide.items[item].stack==99 else 1
func ledger(p:Dictionary)->Dictionary:
	var owner_id=Pan.owner(p)
	if owner_id.is_empty() or not p.get("inventory") is Dictionary or not ROLE._exact_int(p.get("gold"),0,CAP):return {}
	var s=p.get(account_key(),{"v":1,"owner":owner_id,"n":0,"paid":0,"by_stock":{},"last":{}})
	if not s is Dictionary or s.size()!=6 or not ROLE._exact_int(s.get("v"),1,1) or s.get("owner")!=owner_id or not ROLE._exact_int(s.get("n"),0,CAP) or not ROLE._exact_int(s.get("paid"),0,CAP) or not s.get("by_stock") is Dictionary or s.by_stock.size()>65536 or not s.get("last") is Dictionary:return {}
	var n=0;var pay=0
	for key in s.by_stock:
		if not key is String:return {}
		var pair=key.split("/");var a=s.by_stock[key]
		if pair.size()!=2 or not guide.sellers.has(pair[0]) or pair[1] not in guide.sellers[pair[0]].stock or not a is Array or a.size()!=2 or not ROLE._exact_int(a[0],1,CAP) or not ROLE._exact_int(a[1],int(a[0]),CAP):return {}
		n+=int(a[0]);pay+=int(a[1])
	if n!=int(s.n) or pay!=int(s.paid) or (n==0)!=s.last.is_empty():return {}
	if n:
		var q=s.last
		for k in ["shop","item","domain","physical","raw","divisor","price","before","after","seq"]:
			if not q.has(k):return {}
		var quantity=q.get("qty",1)
		if q.size()!=(11 if q.has("qty") else 10) or (q.has("qty") and not ROLE._exact_int(quantity,2,99)) or not q.shop is String or not q.item is String or not s.by_stock.has(q.shop+"/"+q.item) or not guide.sellers.has(q.shop) or guide.sellers[q.shop].domain!=q.domain or not guide.towns.has(q.domain) or guide.towns[q.domain].physical!=q.physical or not ROLE._exact_int(q.seq,n,n) or not ROLE._exact_int(q.raw,int(guide.items[q.item].price),int(guide.items[q.item].price)) or not ROLE._exact_int(q.divisor,1,10000) or not ROLE._exact_int(q.price,1,CAP) or not ROLE._exact_int(q.before,1,CAP) or not ROLE._exact_int(q.after,0,CAP):return {}
		var total=int(q.price)*int(quantity);var line=s.by_stock[q.shop+"/"+q.item]
		if int(quantity)>batch_cap(q.item) or int(line[0])<int(quantity) or int(line[1])<total or int(q.price)!=ceili(float(q.raw)/float(q.divisor)) or int(q.before)-int(q.after)!=total:return {}
	return s
func no(msg):return {"ok":false,"message":msg}
func estimate(p:Dictionary,npc:String,item:String,quantity:Variant=1)->Dictionary:
	var cfg=sale_policy();var r=guide.sellers.get(npc,{});var l=ledger(p)
	if cfg.is_empty() or not cfg.enabled or r.is_empty() or item not in r.stock or not guide.items.has(item) or l.is_empty():return no("柜台未开放，物品不在本货架，或收据不能核验。")
	var amount=p.inventory.get(item,0);var price=ceili(float(guide.items[item].price)/float(cfg.price_divisor))
	if not ROLE._exact_int(amount,0,stock_cap(item)-1):return no("随身同种物品已满或持有数异常。")
	# This is one offline order, not evidence for an original bulk-price discount. A zero stack field is never 99.
	var max_units=mini(mini(cfg.max_batch,batch_cap(item)),stock_cap(item)-int(amount))
	max_units=mini(max_units,mini(int(p.gold)/price,mini((CAP-int(l.paid))/price,CAP-int(l.n))))
	if max_units<1:return no("本机银不足或交易记账已达上限。")
	if not ROLE._exact_int(quantity,1,max_units):return no("本次最多购%d份（原可堆数、随身余量、银两及本机单笔上限）；未拆单。"%max_units)
	return {"ok":true,"price":price,"raw":int(guide.items[item].price),"divisor":int(cfg.price_divisor),"quantity":int(quantity),"total":price*int(quantity),"max_units":max_units}
func cancel():pending={};who={}
func quote(p:Dictionary,shop:String,item:String,site:Callable,quantity:Variant=1)->Dictionary:
	cancel()
	if not site.is_valid() or not site.call() or not guide.current(false):return no("须站在对应的原商人柜台。")
	var v=estimate(p,shop,item,quantity);if not v.ok:return v
	seq+=1;who=p;pending={"seq":seq,"snapshot":p.duplicate(true),"shop":shop,"item":item,"cfg":sale_policy(),"v":v}
	return {"ok":true,"ticket":seq,"message":"%s ×%d：原单价 %d，按本机 ÷%d 向上取整，每份 %d 银，合计 %d 银。"%[guide.items[item].name,v.quantity,v.raw,v.divisor,v.price,v.total]}
func commit(p:Dictionary,ticket:int,site:Callable,writer:Callable)->Dictionary:
	if not is_same(who,p) or pending.get("seq")!=ticket:return no("这笔报价失效。")
	var q=pending;cancel()
	if not writer.is_valid() or not site.is_valid() or not site.call() or p!=q.snapshot or sale_policy()!=q.cfg or not guide.current(true):return no("柜台、人物、费用或本地资料已变，无扣款。")
	var v=estimate(p,q.shop,q.item,q.v.quantity);if not v.ok or v!=q.v:return no("物品或价格变化，没有付款。")
	var c=p.duplicate(true);var l=ledger(c).duplicate(true);var s=guide.sellers[q.shop];var key=q.shop+"/"+q.item;var prev=l.by_stock.get(key,[0,0])
	c.gold=int(p.gold)-int(v.total);c.inventory[q.item]=int(c.inventory.get(q.item,0))+int(v.quantity)
	l.n=int(l.n)+int(v.quantity);l.paid=int(l.paid)+int(v.total);l.by_stock[key]=[int(prev[0])+int(v.quantity),int(prev[1])+int(v.total)]
	l.last={"seq":l.n,"domain":s.domain,"physical":guide.towns[s.domain].physical,"shop":q.shop,"item":q.item,"raw":v.raw,"divisor":v.divisor,"price":v.price,"before":int(p.gold),"after":c.gold}
	if int(v.quantity)>1:l.last.qty=v.quantity
	c[account_key()]=l
	if ledger(c).is_empty():return no("收据核对失败，没有扣钱。")
	var out=writer.call(c.duplicate(true));if not out is Dictionary or not out.get("ok",false):return no("写档失败，银和货物保留。")
	p.clear();p.merge(c,true);return {"ok":true,"message":"已付 %d 银，%s ×%d 放入人物背包。"%[v.total,guide.items[q.item].name,v.quantity]}
