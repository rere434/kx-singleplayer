extends RefCounted
const Facts = preload("res://game/quality_source.gd")
const Role = preload("res://game/role_creation.gd")
const Gear = preload("res://game/accessory_catalog.gd")
const Addition=preload("res://game/addition_state.gd")
const AddSource=preload("res://game/addition_source.gd")
const BASE="res://rules/quality_policy.json"
const LOCAL="user://equipment_quality.local.json"
var facts
var policy:Dictionary={}
var serial:=0
var pending:Dictionary={}
var bound:Dictionary={}
static func no(why:String,msg:String)->Dictionary:return {"ok":false,"code":why,"message":msg}
static func read_policy()->Dictionary:
	var config=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not config is Dictionary or config.get("schema")!="kx.local-accessory-quality/1":return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if f==null or f.get_length()>8192:return {}
		var o=JSON.parse_string(f.get_as_text())
		if not o is Dictionary:return {}
		for k in o:
			if k not in ["enabled","stone_silver"]:return {}
			config[k]=o[k]
	if not config.get("enabled") is bool or not Role._exact_int(config.get("stone_silver"),1,1000000):return {}
	return config
func setup(f):
	facts=f;policy=read_policy();cancel();return self
func cancel()->void:pending={};bound={}
func preview(p:Dictionary,op:String,id:String="")->Dictionary:
	if facts==null or facts.edges.is_empty() or not facts.current():return no("source","未核实原装备、白碧石与改良表，不能操作。")
	if policy.is_empty() or policy!=read_policy() or not policy.enabled:return no("policy","改良配置无效、已关闭或已变更；请重开。")
	if Role.get_role(p).is_empty() or not p.get("inventory") is Dictionary or not Role._exact_int(p.get("gold"),0,1000000000) or not Role._exact_int(p.get("level"),1,100000):return no("profile","需要正式人物、有效的背包和银两。")
	var gems=p.inventory.get(Facts.STONE,0)
	if not Role._exact_int(gems,0,999999):return no("stock","白碧石数量异常。")
	if op=="buy":
		if gems>=999999 or p.gold<policy.stone_silver:return no("funds","银两不足，或白碧石数量已满。")
		return {"ok":true,"op":op,"id":Facts.STONE,"gem_count":int(gems),"gold":int(p.gold),"fee":int(policy.stone_silver),"message":"用%d单机银两购买白碧石一枚；不是原灵石商店价格。"%int(policy.stone_silver)}
	if op!="mend" or not facts.edges.has(id):return no("route","请选择有下一品的背包装备。")
	if gems<1:return no("gem","改良需要一枚白碧石。")
	var dest=str(facts.edges[id]);var issue=AddSource.check_transfer(p,id,dest,facts.source)
	if issue!="":return no("addition",issue)
	var amount=p.inventory.get(id,0);var after=p.inventory.get(dest,0)
	if not Role._exact_int(amount,1,999999) or not Role._exact_int(after,0,999998):return no("stock","源装备未持有或目标库存异常。")
	if int(p.level)<int(facts.items[dest].usRequiredLevel):return no("level","本机仅允许改良人物等级可穿戴的饰品。")
	for k in ["bound_items","item_locks","locked_items","equipment_bindings"]:
		if not p.has(k):continue
		var rec=p[k]
		if (rec is Dictionary or rec is Array) and rec.is_empty():continue
		return no("locked","有未核实的绑定/锁定物品，不能消耗。")
	var slot=Gear.slot_for(id)
	var slots=p.get("equipment_slots",{})
	if not slots is Dictionary:return no("slot","装备栏异常。")
	var worn=p.get("equipped","") if slot=="charm" else slots.get(slot,"")
	if not worn is String or (worn!="" and (not Gear.owned(p,worn) or Gear.slot_for(worn)!=slot or (worn not in Gear.IDS and not facts.items.has(worn)))):return no("slot","佩戴记录或库存不一致。")
	return {"ok":true,"op":op,"id":id,"dest":dest,"slot":slot,"worn":worn,"qty":int(amount),"dest_qty":int(after),"gem_count":int(gems),"gold":int(p.gold),"level":int(p.level),"message":"消耗一枚白碧石、升级一件%s，不收改良费；已佩戴时同槽替换。"%facts.label(id)+Addition.display(p,id)}
func quote(p:Dictionary,op:String,id:String="")->Dictionary:
	cancel();var r=preview(p,op,id)
	if not r.ok:return r
	serial+=1;pending=r.duplicate(true);pending.token=serial;bound=p
	return pending.duplicate(true)
func commit(p:Dictionary,ticket:int,writer:Callable)->Dictionary:
	if pending.is_empty() or not is_same(bound,p) or pending.token!=ticket or not writer.is_valid():return no("stale","此确认已失效。")
	var original=pending.duplicate(true);original.erase("token");cancel()
	if not facts.current(true):return no("source","本机资料已改变，请重新导入；未支付。")
	var fresh=preview(p,original.op,original.id)
	if not fresh.ok or fresh!=original:return no("changed","库存、佩戴或配置已变，请重新核对。")
	var c=p.duplicate(true);var result=Facts.STONE
	if fresh.op=="buy":
		c.gold=int(c.gold)-fresh.fee;c.inventory[Facts.STONE]=fresh.gem_count+1
	else:
		result=fresh.dest
		if not Addition.transfer_marker(c,fresh.id,result):return no("addition","追加个体冲突，未消耗。")
		for item in [Facts.STONE,fresh.id]:
			var old=int(c.inventory[item])
			if old==1:c.inventory.erase(item)
			else:c.inventory[item]=old-1
		c.inventory[result]=fresh.dest_qty+1
		if fresh.worn==fresh.id and not Gear.change(c,fresh.slot,result):return no("slot","目标不能佩戴，未保存。")
	if c.has(Addition.KEY) and Addition.inspect(c).is_empty():return no("addition","追加个体账本无效，未保存。")
	var written=writer.call(c.duplicate(true))
	if not written is Dictionary or written.get("ok")!=true:return no("disk","存档失败；银两、装备、材料原样保留。")
	p.clear();p.merge(c,true)
	return {"ok":true,"code":fresh.op,"id":result,"message":("已购白碧石一枚。" if fresh.op=="buy" else "改良完成："+facts.label(result))+"已保存。"}
