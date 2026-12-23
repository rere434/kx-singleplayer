extends RefCounted
const Src=preload("res://game/socket_source.gd")
const State=preload("res://game/addition_state.gd")
const Role=preload("res://game/role_creation.gd")
const BASE="res://rules/socket_policy.json"
const LOCAL="user://equipment_socket.local.json"
var facts=Src.new()
var policy={}
var pending={}
var bound:Dictionary={}
var serial=0
static func settings()->Dictionary:
	var a=JSON.parse_string(FileAccess.get_file_as_string(BASE));if not a is Dictionary:return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ);if f==null or f.get_length()>4096:return {}
		var patch=JSON.parse_string(f.get_as_text());if not patch is Dictionary:return {}
		for k in patch:
			if k not in a:return {}
			a[k]=patch[k]
	if not a.get("enabled") is bool or not State.number(a.get("drill_silver"),1,1000000) or not State.number(a.get("gem_silver"),1,1000000):return {}
	return a
static func no(msg:String,code:String="invalid")->Dictionary:return {"ok":false,"message":msg,"code":code}
func setup(root:String)->bool:
	policy=settings();cancel();return facts.load_local(root)
func cancel():
	pending={};bound={}
func preview(p:Dictionary,op:String,id:String="")->Dictionary:
	if not facts.current() or policy.is_empty() or policy!=settings() or not policy.enabled:return no("原开孔/宝石或本机配置未就绪。","source")
	if Role.get_role(p).is_empty() or not State.number(p.get("gold"),0,1000000000) or not State.number(p.get("level"),1,100000):return no("须正式有效角色。","profile")
	var a=State.inspect(p)
	if not State.valid_socket_material(p,a):return no("原有孔/标记或材料来源账本无效，未自动修改库存。","stock")
	var supply=State.socket_supply(a);var piece={};var msg="";var cost=0
	if op=="buy_drill" or op=="buy_gem":
		var drill=op=="buy_drill";cost=int(policy.drill_silver if drill else policy.gem_silver)
		if int(p.gold)<cost or int(supply.drills if drill else supply.gems)>=999999:return no("采购银两不足或已满。","funds")
		msg="消耗%d本机银两，购得一件%s；不是原灵石价格。"%[cost,facts.materials[State.DRILL if drill else State.MANA_GEM].name]
	elif op=="open" or op=="inlay":
		if not facts.has(id) or not State.number(p.inventory.get(id),1,999999) or int(p.level)<int(facts.items[id].level):return no("需要实际持有、可佩戴且来源核实原零孔的非武器饰品。","item")
		if not State.usable(p,id,facts.items[id]):return no("装备耐久已耗尽，先完成特修。","durability")
		for k in ["bound_items","item_locks","locked_items","equipment_bindings"]:
			if p.has(k):
				var v=p[k]
				if not ((v is Dictionary or v is Array) and v.is_empty()):return no("未知绑定/锁定，不能消耗材料。","lock")
		piece=a.pieces.get(id,{"uid":a.next,"rank":0,"points":0}).duplicate(true)
		if op=="open":
			if piece.has("socket") or int(supply.drills)<1 or (not a.pieces.has(id) and a.next>=1000000000):return no("只能开启该个体的第一个孔，须已持有开天宝锥。","hole")
			piece.socket={"holes":1,"spirit":facts.materials[State.DRILL].spirit,"gem":""}
			msg="开天宝锥消耗一枚，给标记件#%d开启第一个孔，记原说明6000灵气；额外灵气属性未接。"%piece.uid
		else:
			if not piece.has("socket"):return no("必须先真实开启首孔。","hole")
			if piece.socket.gem!="":return no("该孔已有宝石；不重复镶嵌、拆卸或返还原宝石。","full")
			if int(supply.gems)<1:return no("需要一颗有本机采购凭据的初级法力宝石。","gem")
			piece.socket.gem=State.MANA_GEM
			msg="消耗一颗初级法力宝石，填入标记件#%d首孔，仅佩戴者法力上限+%d。"%[piece.uid,facts.materials[State.MANA_GEM].mp]
	else:return no("未开放拆孔、替换、第二孔或宝石返还。","route")
	return {"ok":true,"op":op,"id":id,"piece":piece,"cost":cost,"message":msg}
func quote(p:Dictionary,op:String,id:String="")->Dictionary:
	cancel();var r=preview(p,op,id)
	if not r.ok:return r
	serial+=1;bound=p;pending={"serial":serial,"snap":p.duplicate(true),"quote":r.duplicate(true)}
	r.token=serial;return r
func commit(p:Dictionary,token:int,writer:Callable)->Dictionary:
	if pending.is_empty() or not is_same(bound,p) or pending.serial!=token or not writer.is_valid():return no("原确认已失效。","stale")
	var q=pending.quote;var snap=pending.snap;cancel()
	if p!=snap or not facts.current(true) or (q.op in ["open","inlay"] and q.id not in preload("res://game/accessory_catalog.gd").IDS and not facts.quality.current(true)):return no("资料、角色或原确认已变化；未支付。","stale")
	var fresh=preview(p,q.op,q.id)
	if not fresh.ok or fresh!=q:return no("条件已变化；请重新核对。","changed")
	var c=p.duplicate(true);var a=State.inspect(c).duplicate(true);var supply=State.socket_supply(a).duplicate(true)
	match q.op:
		"buy_drill":c.gold=int(c.gold)-q.cost;supply.drills=int(supply.drills)+1
		"buy_gem":c.gold=int(c.gold)-q.cost;supply.gems=int(supply.gems)+1
		"open","inlay":
			if q.op=="open":supply.drills=int(supply.drills)-1
			else:supply.gems=int(supply.gems)-1
			if not a.pieces.has(q.id):a.next=int(a.next)+1
			a.pieces[q.id]=q.piece
	a[State.SUPPLY]=supply
	c[State.KEY]=a
	for pair in [[State.DRILL,supply.drills],[State.MANA_GEM,supply.gems]]:
		if int(pair[1])==0:c.inventory.erase(pair[0])
		else:c.inventory[pair[0]]=int(pair[1])
	if not State.valid_socket_material(c,State.inspect(c)):return no("候选个体账本不合法，未消耗材料。","stock")
	var saved=writer.call(c.duplicate(true))
	if not saved is Dictionary or saved.get("ok")!=true:return no("存档失败；材料、银两、孔和宝石保持原样。","disk")
	p.clear();p.merge(c,true);return {"ok":true,"code":q.op,"message":"已保存："+q.message}
