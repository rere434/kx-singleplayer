extends RefCounted
const Source=preload("res://game/addition_source.gd")
const State=preload("res://game/addition_state.gd")
const Role=preload("res://game/role_creation.gd")
const BASE="res://rules/addition_policy.json"
const LOCAL="user://equipment_addition.local.json"
var facts=Source.new()
var policy={}
var pending={}
var bound:Dictionary={}
var serial=0
static func config()->Dictionary:
	var a=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not a is Dictionary:return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if f==null or f.get_length()>4096:return {}
		var patch=JSON.parse_string(f.get_as_text())
		if not patch is Dictionary:return {}
		for k in patch:
			if not a.has(k):return {}
			a[k]=patch[k]
	if not a.get("enabled") is bool or not State.number(a.get("pack_silver"),1,1000000) or not State.number(a.get("points_per_stone"),1,20) or not State.number(a.get("max_rank"),1,3):return {}
	return a
static func no(msg:String,code:String="invalid")->Dictionary:return {"ok":false,"message":msg,"code":code}
func setup(path:String,proof=null)->bool:
	cancel();policy=config()
	if proof!=null and proof.root==path and proof.current():facts=proof;return true
	facts=Source.new();return facts.load_local(path)
func cancel():
	pending={};bound={}
func preview(p:Dictionary,op:String,id:String="")->Dictionary:
	if not facts.current() or policy.is_empty() or policy!=config() or not policy.enabled:return no("原追加表或本机策略未就绪。","source")
	if Role.get_role(p).is_empty() or not State.number(p.get("gold"),0,1000000000) or not State.number(p.get("level"),1,100000):return no("需要正式有效人物。","profile")
	var a=State.inspect(p)
	if not State.valid_material(p,a):return no("追加材料或个体凭据异常；不自动重设旧库存。","stock")
	var msg="";var fee=0;var result={}
	if op=="buy":
		fee=int(policy.pack_silver)
		if int(p.gold)<fee or a.packs>=999999:return no("银两不足或礼包已满。","money")
		msg="本机采购 +1补天石礼包一份，扣%d银；不是灵石原价。"%fee
	elif op=="open":
		if a.packs<1 or a.stones>=999999:return no("需真实采购的礼包，或石头库存已满。","pack")
		msg="消耗一份礼包，取得有+1凭据的补天石一枚，不多发。"
	elif op=="add":
		if not facts.has(id) or not State.number(p.inventory.get(id),1,999999) or int(p.level)<int(facts.row(id).level):return no("请选择持有且可穿戴的已核装备。","item")
		var gate=facts.role_issue(p,id)
		if gate!="":return no(gate,"role")
		if not State.usable(p,id,facts.row(id)):return no("装备耐久已耗尽；先特殊修理。","durability")
		if int(a.stones)<1:return no("先购礼包并开出一枚已核+1补天石。","gem")
		for k in ["bound_items","item_locks","locked_items","equipment_bindings"]:
			if p.has(k):
				var rec=p[k]
				if not ((rec is Dictionary or rec is Array) and rec.is_empty()):return no("存在未核绑定或锁定状态；不消耗材料。","lock")
		var old=a.pieces.get(id,{"uid":a.next,"rank":0,"points":0})
		var rank=int(old.rank);var pts=int(old.points)
		if rank>=int(policy.max_rank):return no("已达本机低阶追加范围；不继续收费。","rank")
		var need=int(facts.thresholds.get(str(rank),0))
		if need<1 or pts>=need or (not a.pieces.has(id) and a.next>=1000000000):return no("现有追加进度无法核对。","rank")
		pts+=int(policy.points_per_stone)
		if pts>=need:
			rank+=1;pts-=need
		if rank==int(policy.max_rank):pts=0
		result=old.duplicate(true);result.uid=int(old.uid);result.rank=rank;result.points=pts
		msg="只追加此ID的标记个体 #%d：+%d（%d点）→ +%d（%d点）。消耗1枚+1石，不改变品级/等级；普通同ID其余件不受影响。"%[old.uid,old.rank,old.points,rank,pts]
	else:return no("未知操作。")
	return {"ok":true,"message":msg,"op":op,"id":id,"fee":fee,"piece":result}
func quote(p:Dictionary,op:String,id:String="")->Dictionary:
	cancel();var r=preview(p,op,id)
	if not r.ok:return r
	serial+=1;bound=p;pending={"quote":r.duplicate(true),"snap":p.duplicate(true),"serial":serial}
	r.token=serial;return r
func commit(p:Dictionary,token:int,writer:Callable)->Dictionary:
	if pending.is_empty() or not is_same(bound,p) or pending.serial!=token or not writer.is_valid():return no("此追加确认已作废。","stale")
	var q=pending.quote;var snap=pending.snap;cancel()
	if p!=snap or not facts.current(true) or (q.op=="add" and (not facts.item_current(q.id,true) or facts.role_issue(p,q.id,true)!="")):return no("本机档或原表已变化；未支付。","stale")
	var again=preview(p,q.op,q.id)
	if not again.ok or again!=q:return no("条件已变化；请重新核对。","changed")
	var x=p.duplicate(true);var a=State.inspect(x).duplicate(true)
	if q.op=="buy":
		x.gold=int(x.gold)-q.fee;a.packs=int(a.packs)+1
	elif q.op=="open":
		a.packs=int(a.packs)-1;a.stones=int(a.stones)+1
	else:
		a.stones=int(a.stones)-1
		if not a.pieces.has(q.id):a.next=int(a.next)+1
		a.pieces[q.id]=q.piece
	for pair in [[State.PACK,a.packs],[State.STONE,a.stones]]:
		if int(pair[1])==0:x.inventory.erase(pair[0])
		else:x.inventory[pair[0]]=int(pair[1])
	x[State.KEY]=a
	if not State.valid_material(x,State.inspect(x)):return no("生成追加账本不合法。","stock")
	var saved=writer.call(x.duplicate(true))
	if not saved is Dictionary or saved.get("ok")!=true:return no("存档失败；材料、银两和原个体保留。","disk")
	p.clear();p.merge(x,true);return {"ok":true,"code":q.op,"message":"已保存："+q.message}
