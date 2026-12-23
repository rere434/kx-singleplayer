extends RefCounted
## Low-level deterministic equipment progression only. Source families and current wearable catalogs bound the edges.
const Db=preload("res://runtime/content_db.gd")
const Role=preload("res://game/role_creation.gd")
const Gear=preload("res://game/accessory_catalog.gd")
const Armor=preload("res://game/local_armor.gd")
const BASE="res://rules/equipment_forge_policy.json"
const LOCAL="user://equipment_forge.local.json"
const RELS=[["version.dat"],["ini","EquipmentName.ini"],["ini","sdb_tsv","ItemType.tsv"],["ini","shop.dat"],["ini","EquipImprove.dat"]]
var root=""
var armor=Armor.new()
var goods={}
var routes={}
var source_files=[]
var policy={}
var pending={}
var bound:Dictionary={}
var serial=0
var error=""
static func bad(message:String,code:String="invalid")->Dictionary:return {"ok":false,"code":code,"message":message}
static func uint(v,max_value:int=999999)->bool:return Role._exact_int(v,0,max_value)
static func id_ok(id)->bool:return id is String and id.length()==6 and id.is_valid_int() and str(int(id))==id and id.ends_with("0")
static func read_policy()->Dictionary:
	var c=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not c is Dictionary or c.get("schema")!="kx.local-level-forge/1":return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if f==null or f.get_length()>16384:return {}
		var o=JSON.parse_string(f.get_as_text())
		if not o is Dictionary:return {}
		for k in o:
			if k not in ["enabled","fee_percent","fee_overrides"]:return {}
			c[k]=o[k]
	if not c.get("enabled") is bool or not Role._exact_int(c.get("fee_percent"),1,100) or not c.get("fee_overrides") is Dictionary:return {}
	for k in c.fee_overrides:
		if not id_ok(k) or not Role._exact_int(c.fee_overrides[k],1,1000000):return {}
	return c
func refuse(s:String)->Dictionary:
	error=s;routes={};goods={};source_files=[];return bad(s,"source")
func load_local(path:String)->Dictionary:
	root=path;goods={};routes={};source_files=[];cancel();error="";policy=read_policy()
	if policy.is_empty() or not policy.enabled:return refuse("本机锻造策略关闭或无效；没有改动装备。")
	if path.is_empty() or not path.is_absolute_path():return refuse("缺少本机展开资料。")
	var db=Db.new();db.root_path=root;var limits=[128,2097152,33554432,2097152,2097152]
	for i in RELS.size():
		var fpath=db._safe_file(RELS[i]);var f=FileAccess.open(fpath,FileAccess.READ) if fpath!="" else null
		if f==null or f.get_length()<1 or f.get_length()>limits[i]:return refuse("原表不可读取："+"/".join(RELS[i]))
		source_files.append({"path":fpath,"size":f.get_length(),"mtime":FileAccess.get_modified_time(fpath),"sha":FileAccess.get_sha256(fpath)})
	if FileAccess.get_file_as_string(source_files[0].path).strip_edges()!="5670":return refuse("尚未核该客户端版本的普通装备谱。")
	var r=Gear.read_external(path)
	if r.ok:
		for id in Gear.IDS:
			var row=r.items[id]
			var stat=0 if id.left(3) in ["111","120","150"] else (1 if id.left(3)=="110" else 2)
			goods[id]={"id":id,"name":row.szName,"level":int(row.usRequiredLevel),"price":int(row.uPrice),"slot":Gear.slot_for(id),"kind":"accessory","stat":["hp","mp","atk"][stat],"pct":int(row["unAttrPercentAdd_"+str(stat)]),"fixed":int(row["unAttrValueAdd_"+str(stat)])}
	if armor.load_local(path):
		for id in armor.ids:
			var row=armor.rows[id]
			if row.reason=="":
				goods[id]={"id":id,"name":row.name,"level":row.usRequiredLevel,"price":row.uPrice,"slot":row.slot,"kind":"armor","stat":row.stat,"pct":row.pct,"fixed":row.fixed}
	# EquipImprove is a table of numeric rows keyed by equip ID with unlabeled columns.
	# This gate proves membership only; no unsupported meanings (including price) assigned to columns.
	var registered={};var duplicated={}
	for line in FileAccess.get_file_as_bytes(source_files[4].path).get_string_from_ascii().split("\n",false):
		var f=line.strip_edges().replace("\t"," ").split(" ",false)
		if f.is_empty() or not goods.has(f[0]):continue
		var id=f[0]
		if registered.has(id) or duplicated.has(id):registered.erase(id);duplicated[id]=true;continue
		if f.size()!=18:
			duplicated[id]=true;continue
		var valid=true
		for c in f:
			if not c.is_valid_int() or str(int(c))!=c or not uint(int(c),2100000000):valid=false;break
		if valid:registered[id]=true
		else:duplicated[id]=true
	for id in goods:
		if not id_ok(id) or not registered.has(id):continue
		var next=str(int(id)+10)
		if not goods.has(next) or not registered.has(next) or id.left(3)!=next.left(3):continue
		var a=goods[id];var b=goods[next]
		if a.kind!=b.kind or a.slot!=b.slot or a.stat!=b.stat or a.level<1 or b.level<=a.level or b.level>=70 or a.price<1 or b.price<=a.price or a.pct<0 or a.fixed<0 or b.pct<a.pct or b.fixed<a.fixed or (b.pct==a.pct and b.fixed==a.fixed):continue
		routes[id]=next
	for id in policy.fee_overrides:
		if not routes.has(id):return refuse("费用覆盖包含没有核实的装备边 "+id)
	if routes.is_empty() or not current(true):return refuse("未找到两个都在原表及既有可穿目录的连续低级阶段。")
	return {"ok":true,"count":routes.size(),"message":"已核实 %d 段普通低级等级谱。"%routes.size()}
func current(deep:bool=false)->bool:
	if source_files.size()!=RELS.size() or read_policy()!=policy:return false
	var db=Db.new();db.root_path=root
	for i in RELS.size():
		var s=source_files[i];var p=db._safe_file(RELS[i]);var f=FileAccess.open(p,FileAccess.READ) if p!="" else null
		if p!=s.path or f==null or f.get_length()!=s.size or FileAccess.get_modified_time(p)!=s.mtime or (deep and FileAccess.get_sha256(p)!=s.sha):return false
	return true
func worn(p:Dictionary,id:String)->String:
	if not goods.has(id):return ""
	var r=goods[id]
	return Gear.worn(p,r.slot) if r.kind=="accessory" else armor.worn(p,r.slot)
func fee(id:String)->int:
	if not routes.has(id):return 0
	return int(policy.fee_overrides.get(id,maxi(1,ceili(float(goods[routes[id]].price-goods[id].price)*float(policy.fee_percent)/100.0))))
func label(id:String)->String:
	if not goods.has(id):return id
	var r=goods[id]
	return "%s · Lv.%d"%[r.name,r.level]
func stats(id:String)->String:
	if not goods.has(id):return ""
	var r=goods[id]
	return "%s +%d%% / +%d"%[{"hp":"生命","mp":"法力","atk":"攻击","def":"防御","spd":"敏捷"}[r.stat],r.pct,r.fixed]
func preview(p:Dictionary,id:String)->Dictionary:
	if not routes.has(id):
		return bad("该物品不是已核实的白品低级可升级装备。","route")
	if not current():return bad("原表或本机费用已改变，请退出重新打开。","source")
	if Role.get_role(p).is_empty() or not p.get("inventory") is Dictionary or not uint(p.get("gold"),1000000000) or not Role._exact_int(p.get("level"),1,100000):return bad("须正式人物及有效余额、背包。","profile")
	var dest=routes[id];var a=goods[id];var b=goods[dest];var have=p.inventory.get(id,0);var owns_dest=p.inventory.get(dest,0)
	if not Role._exact_int(have,1,999999) or not uint(owns_dest,999998):return bad("需要实际持有源装备，或目标库存异常。","stock")
	var raw_slot=p.get("equipment_slots",{}) if a.kind=="accessory" else p.get(Armor.KEY,{})
	if not raw_slot is Dictionary:return bad("当前部位记录异常，未改档。","slot")
	var old=p.get("equipped","") if a.kind=="accessory" and a.slot=="charm" else raw_slot.get(a.slot,"")
	# Do not silently replace or remove an inconsistent existing worn reference.
	if not old is String or (old!="" and worn(p,id)!=old):return bad("当前佩戴记录未核实，需修复后再锻造。","slot")
	if int(p.level)<int(b.level):return bad("需人物 Lv.%d（当前%d）。本机不提前锻造成无法穿的装备。"%[b.level,int(p.level)],"level")
	var cost=fee(id)
	if int(p.gold)<cost:return bad("银两不足：需%d，当前%d。"%[cost,int(p.gold)],"funds")
	return {"ok":true,"id":id,"dest":dest,"fee":cost,"old_count":int(have),"dest_count":int(owns_dest),"gold":int(p.gold),"level":int(p.level),"worn":old,"wear_replaced":old==id,"message":"必成等级锻造 · 扣 %d 单机银两，消耗1件原装备，变为1件目标。"%cost}
func quote(p:Dictionary,id:String)->Dictionary:
	cancel();var q=preview(p,id)
	if not q.ok:return q
	serial+=1;pending=q.duplicate(true);pending.token=serial;bound=p
	return pending.duplicate(true)
func cancel()->void:pending={};bound={}
func commit(p:Dictionary,token:int,writer:Callable)->Dictionary:
	if pending.is_empty() or not is_same(bound,p) or token!=int(pending.token) or not writer.is_valid():return bad("升级确认已过期或不可写。","stale")
	var q=pending.duplicate(true);cancel()
	if not current(true):return bad("来源、政策或价格已改变，未支付。","source")
	var fresh=preview(p,q.id);var original=q.duplicate(true);original.erase("token")
	if not fresh.ok or fresh!=original:return bad("等级、钱包、库存或穿戴改变，请重新核对。","changed")
	var candidate=p.duplicate(true);candidate.gold=int(candidate.gold)-q.fee
	if q.old_count==1:candidate.inventory.erase(q.id)
	else:candidate.inventory[q.id]=q.old_count-1
	candidate.inventory[q.dest]=q.dest_count+1
	if q.wear_replaced:
		var row=goods[q.id]
		if row.kind=="accessory":
			if not Gear.change(candidate,row.slot,q.dest):return bad("部位不符，原物品不变。")
		else:
			var slots=candidate.get(Armor.KEY,{}).duplicate();slots[row.slot]=q.dest;candidate[Armor.KEY]=slots
	if q.wear_replaced and worn(candidate,q.dest)!=q.dest:return bad("目标未通过已有装备有效性校验，未保存。")
	var saved=writer.call(candidate.duplicate(true))
	if not saved is Dictionary or saved.get("ok")!=true:return bad("本机存档失败：银两、源装备、穿戴全部保留。","disk")
	p.clear();p.merge(candidate,true)
	return {"ok":true,"code":"upgraded","dest":q.dest,"fee":q.fee,"message":label(q.id)+" → "+label(q.dest)+"；已保存，"+("原佩戴槽同步升级。" if q.wear_replaced else "新件在背包，尚未穿戴。")}
