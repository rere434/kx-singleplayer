extends RefCounted
const Source=preload("res://game/equipment_downgrade_source.gd")
const Forge=preload("res://game/equipment_forge.gd")
const Wallet=preload("res://game/local_spirit_shop.gd")
const State=preload("res://game/addition_state.gd")
const Add=preload("res://game/addition_source.gd")
const Gear=preload("res://game/accessory_catalog.gd")
const Role=preload("res://game/role_creation.gd")
const Rest=preload("res://game/local_rest.gd")
const RECEIPT="singleplayer_pavonine_stock_v1"
const BASE="res://rules/equipment_downgrade_policy.json"
const LOCAL="user://equipment_downgrade.local.json"
var src=Source.new();var forge=Forge.new();var routes={};var cfg={};var pending={};var bound={};var serial=0
static func no(s:String,k:String)->Dictionary:return {"ok":false,"message":s,"code":k}
static func config()->Dictionary:
	var c=JSON.parse_string(FileAccess.get_file_as_string(BASE));var d=DirAccess.open("user://")
	if not c is Dictionary or d==null or d.is_link(LOCAL.get_file()) or d.dir_exists(LOCAL.get_file()):return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if f==null or f.get_length()>4096:return {}
		var patch=JSON.parse_string(f.get_as_text())
		if not patch is Dictionary:return {}
		for k in patch:
			if k not in ["enabled","local_counter"]:return {}
			c[k]=patch[k]
	if c.size()!=3 or c.get("schema")!="kx.equipment-downgrade/1" or not c.get("enabled") is bool or not c.get("local_counter") is bool:return {}
	return c
var reused_lower=false
func setup(path:String,book=null)->bool:
	pending={};bound={};routes={};cfg=config()
	if cfg.is_empty() or not cfg.enabled or not cfg.local_counter:return false
	src=Source.new();reused_lower=book!=null and src.try_copy(book.lower_window_source,path)
	if not reused_lower:
		if not src.load_local(path):return false
		if book!=null:
			# Keep independent primitive tables; never share a live window or purchase.
			var isolated=Source.new();isolated.copy_known(src);book.lower_window_source=isolated
	if not forge.load_local(path,book).ok:return false
	for key in forge.goods:
		var id=str(key);var next=forge.target(id)
		if next=="" or not forge.goods.has(next):continue
		var a=forge.goods[id];var b=forge.goods[next]
		if a.slot!=b.slot or a.kind!=b.kind or a.stat!=b.stat or a.level>=b.level or id.left(3)!=next.left(3) or int(a.get("quality_rank",0))!=int(b.get("quality_rank",0)):continue
		routes[next]=id if not routes.has(next) else "" # ambiguous routes disabled
	return not routes.is_empty()
func stock(p:Dictionary)->int:
	var bag=p.get("inventory");var n=p.get(RECEIPT,0)
	if not bag is Dictionary or not State.number(n,0,999) or not State.number(bag.get(Source.ID,0),0,999) or bag.get(Source.ID,0)!=n:return -1
	return int(n)
func quote_data(p:Dictionary,op:String,id:String,deep:=false)->Dictionary:
	if preload("res://game/second_weapon_guard.gd").held(p,id):return no("需先解除该件第二武器位才可降级。","worn")
	if cfg.is_empty() or cfg!=config() or not cfg.enabled or not cfg.local_counter or not src.fresh(deep) or not forge.current(deep):return no("本机代办未启用、源变动或配置无效。","source")
	if Role.get_role(p).is_empty() or not State.number(p.get("level"),1,100000) or stock(p)<0:return no("请使用有效人物；材料与既得凭据须相符。","ledger")
	if op=="buy":
		var w=Wallet.ledger(p)
		if w.is_empty() or w.balance<src.price or stock(p)>=999:return no("原裸石标价%d灵石；已赚余额不足或库存已满（非银两、竞技分）。"%src.price,"funds")
		return {"ok":true,"op":op,"id":Source.ID,"fee":src.price,"message":"本机柜台按原裸石价%d已赚灵石采购一枚五彩石，不是原VIP/竞技商城，无充值。"%src.price}
	if op!="lower":return no("未知操作。","op")
	var dest=str(routes.get(id,""))
	if dest=="" or forge.target(dest)!=id:return no("已是最低可核等级，或缺独立原反向边。","route")
	if not State.number(p.inventory.get(id),1,999999) or not State.number(p.inventory.get(dest,0),0,999998):return no("实际源装备缺失或目标库存异常。","stock")
	var marker=State.record(p,id)
	if int(State.wear_lost(p,id))!=0:return no("原要求耐久必须修满；先去修理同一件装备。","wear")
	if p.has(State.KEY) and State.inspect(p).is_empty():return no("当前装备个体账本异常。","ledger")
	if not forge.grades.current(deep) or (forge.needs_stone(dest) and not forge.advanced_proof(dest,id,deep)) or (forge.armor_graded_routes.has(dest) and not forge.grades.armor_grade.current(deep)) or (forge.weapon_graded_routes.has(dest) and not forge.weapon_source.grade_source.current(deep)):return no("同品两端原等级/品质登记变动。","source")
	Forge.Cached.transfer_facts(forge.source_book,src.root,p,id,dest,forge.transfer_cache,State)
	var issue=Add.check_transfer(p,id,dest,src.root,forge.transfer_cache)
	if issue!="":return no(issue,"piece")
	var row=forge.goods[id];var low=forge.goods[dest]
	if row.kind=="weapon":
		issue=forge.weapon_source.transition_issue(p,id,dest,false,true)
	elif row.kind=="robe":
		issue=forge.robe.role_issue(p,id)
		if issue=="":issue=forge.robe.role_issue(p,dest)
	if issue!="":return no(issue,"role")
	for k in ["bound_items","item_locks","locked_items","equipment_bindings"]:
		if p.has(k) and not ((p[k] is Dictionary or p[k] is Array) and p[k].is_empty()):return no("未核旧锁定字段，不能转移。","lock")
	var rawslots=p.get("equipment_slots",{}) if row.kind=="accessory" else p.get(Forge.Armor.KEY,{})
	if row.kind!="weapon" and not rawslots is Dictionary:return no("穿戴槽无效。","slot")
	var worn=Forge.Iron.hand(p) if row.kind=="weapon" else (p.get("equipped","") if row.kind=="accessory" and row.slot=="charm" else rawslots.get(row.slot,""))
	if not worn is String or (worn!="" and (not Gear.owned(p,worn) or forge.worn(p,id)!=worn)) or (worn==dest and not marker.is_empty()):return no("同槽已有其他实物或穿戴凭据不符。","slot")
	if worn==id and p.level<low.level:return no("该角色连目标装备等级也未达到；先卸下。","level")
	if stock(p)<1:return no("缺已购五彩石。","stone")
	return {"ok":true,"op":op,"id":id,"dest":dest,"old_count":int(p.inventory[id]),"dest_count":int(p.inventory.get(dest,0)),"wear_replaced":worn==id,"message":"100%%降一级装备档：%s → %s，品质和同一实物上的追加、镶嵌、绑定等不重置。原表要求耐久已满。消耗1枚五彩石，不改变人物等级。"%[forge.label(id),forge.label(dest)]}
func cancel():pending={};bound={}
func quote(p:Dictionary,op:String,id:="")->Dictionary:
	cancel();var q=quote_data(p,op,id)
	if not q.ok:return q
	serial+=1;pending={"token":serial,"q":q.duplicate(true),"snap":p.duplicate(true)};bound=p;q.token=serial;return q
func commit(p:Dictionary,t:int,writer:Callable)->Dictionary:
	if pending.is_empty() or pending.token!=t or not is_same(bound,p) or not writer.is_valid():return no("确认已过期。","stale")
	var prev=pending;cancel()
	if prev.snap!=p:return no("人物档已改变，重新选择。","changed")
	var q=prev.q;var again=quote_data(p,q.op,q.id,true)
	if not again.ok or again!=q:return no("原物料、价格或转移条件已变。","changed")
	var candidate=p.duplicate(true);var remains=stock(p)
	if q.op=="buy":
		var paid=Wallet.debit_verified(candidate,Source.ID,src.price,Rest.now())
		if not paid.ok:return no("本机已赚灵石钱包无效。","wallet")
		candidate[Wallet.KEY]=paid.record;candidate[RECEIPT]=remains+1;candidate.inventory[Source.ID]=remains+1
	else:
		candidate[RECEIPT]=remains-1
		if remains==1:candidate.inventory.erase(Source.ID)
		else:candidate.inventory[Source.ID]=remains-1
		var moved=forge.stage_equipment_transition(candidate,q)
		if not moved.ok:return moved
	if stock(candidate)<0:return no("材料账本不平。","ledger")
	var out=writer.call(candidate.duplicate(true))
	if not out is Dictionary or out.get("ok")!=true:return no("写入失败，未消费、未换装。","disk")
	p.clear();p.merge(candidate,true)
	return {"ok":true,"id":q.id,"dest":q.get("dest",q.id),"message":"已按原裸石价购入五彩石。" if q.op=="buy" else "已降一档并保存："+forge.label(q.dest)}
