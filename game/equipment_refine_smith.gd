extends RefCounted
const Source=preload("res://game/equipment_refine_source.gd")
const State=preload("res://game/addition_state.gd")
const Role=preload("res://game/role_creation.gd")
const Seal=preload("res://game/equipment_seal_smith.gd")
const BASE="res://rules/equipment_refine_policy.json"
const OVER="user://equipment_refine.local.json"
const NAMES={"hp":"生命","mp":"法力","atk":"攻击","def":"防御","spd":"敏捷"}
var book
var source=Source.new()
var cfg={}
var serial=0
var pending={}
var onsite:=false # Original NPC 11964 provides services only. Material sales have independent provenance.
var bound={}
var rng=RandomNumberGenerator.new()
func _init():rng.randomize()
static func config()->Dictionary:
	var x=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not x is Dictionary:return {}
	if FileAccess.file_exists(OVER):
		var f=FileAccess.open(OVER,FileAccess.READ)
		if f==null or f.get_length()>4096:return {}
		var override=JSON.parse_string(f.get_as_text())
		if not override is Dictionary:return {}
		for k in override:
			if not x.has(k):return {}
			if k=="columns":
				if not override[k] is Dictionary or not x[k] is Dictionary:return {}
				for stat in override[k]:
					if not x[k].has(stat):return {}
					x[k][stat]=override[k][stat]
			else:x[k]=override[k]
	if not x.get("enabled") is bool or not x.get("consume_on_failure") is bool or not State.number(x.get("local_stone_silver"),1,1000000) or not State.number(x.get("max_rank"),1,Source.MAX_RANK) or not x.get("columns") is Dictionary or x.columns.size()!=5:return {}
	var used={}
	for stat in NAMES:
		if not State.number(x.columns.get(stat),1,5) or used.has(int(x.columns[stat])):return {}
		used[int(x.columns[stat])]=true
	if int(x.columns.atk)!=3:return {}
	return x
static func ensure_source(b,path:String,deep:=false)->bool:
	if b.refine_source.root!=path or not b.refine_source.current():
		b.refine_source=Source.new()
		if not b.refine_source.load_local(path):return false
	return b.refine_source.current(deep)
func setup(path:String,b)->bool:
	book=b;cfg=config();cancel()
	if not ensure_source(book,path):return false
	source=book.refine_source
	return not cfg.is_empty() and book.wear_source.root==path
func cancel():pending={};bound={}
static func no(s:String,code:="invalid")->Dictionary:return {"ok":false,"message":s,"code":code}
func item(id:String)->Dictionary:
	if book!=null and id.begins_with("136"):
		var r=book.armor.rows.get(id,{})
		if r.get("slot","")!="robe" or r.get("stat","")!="def" or int(r.get("school",0))!=6 or r.get("reason","unverified")!="" or not book.armor.robe.row_current(id):return {}
	return book.wear_source.row(id) if book!=null and book.wear_source.has(id) and source.stat_for(id)!="" else {}
func eligible_item(p:Dictionary,id:String,deep:=false)->String:
	var row=item(id)
	if row.is_empty() or not State.number(p.get("inventory",{}).get(id),1,999999) or int(p.get("level",0))<int(row.level):return "需要本人持有且符合等级要求的已核实装备。"
	if deep and not book.wear_source.item_current(id,true):return "原装备资料变动。"
	if not State.usable(p,id,row):return "装备耐久耗尽，请先特修。"
	if id.left(3) in ["410","420","431","440","500","510","511","512","560","561","564","570"]:
		if not book.socket_source.weapon_id(id) or not book.socket_source.weapon_source.equipped(p,id,deep):return "原武器精炼须匹配穿戴者；只开放本人已核主手。"
	elif book.armor.rows.has(id):
		var gate=book.armor.catalog(id).role_issue(p,id)
		if gate!="":return gate
	return ""
func preview(p:Dictionary,op:String,id:="")->Dictionary:
	if onsite and op=="buy":return no("此原柜台只加工，不出售材料。","site")
	if not source.current() or cfg.is_empty() or cfg!=config() or not cfg.enabled:return no("本机精炼源或配置未就绪。","source")
	if Role.get_role(p).is_empty() or not State.number(p.get("gold"),0,1000000000) or not State.number(p.get("level"),1,100000):return no("需正式有效角色。","profile")
	var a=State.inspect(p)
	if a.is_empty() or not State.valid_material(p,a) or not State.valid_socket_material(p,a) or not State.valid_repair_material(p,a) or not State.valid_refine_material(p,a):return no("原装备/精炼石账本异常；不重置。","stock")
	var qty=int(a.get(State.REFINE_SUPPLY,0))
	if op=="buy":
		var fee=int(cfg.local_stone_silver)
		if qty>=99 or int(p.gold)<fee:return no("精炼石单叠已满或本机银不足。","funds")
		return {"ok":true,"op":op,"id":"","fee":fee,"qty":qty,"message":"本机锻造补给采购原精炼石一枚，扣%d银；原商城54灵石不是本机银价。"%fee}
	if op!="refine":return no("未知精炼操作。")
	var gate=eligible_item(p,id)
	if gate!="":return no(gate,"item")
	if qty<1:return no("先实购一枚原精炼石。","material")
	for k in ["bound_items","item_locks","locked_items","equipment_bindings"]:
		if p.has(k):
			var unknown=p[k]
			if not ((unknown is Dictionary or unknown is Array) and unknown.is_empty()):return no("存在未核旧绑定/锁定资料，不花费。","lock")
	var piece=a.pieces.get(id,{"uid":a.next,"rank":0,"points":0})
	var r=piece.get("refine",{});var rank=int(r.get("rank",0));var stat=source.stat_for(id)
	if rank>=int(cfg.max_rank):return no("已达本机原谱允许上限，不再消费。","max")
	if not r.is_empty() and not source.piece_ok(id,r):return no("原已得精炼记录不匹配，不重算。","record")
	if not a.pieces.has(id) and a.next>=1000000000:return no("独立装备UID容量不足。","uid")
	var col=int(r.get("column",cfg.columns[stat]));var next=source.effect(rank+1,stat,col)
	if next.is_empty():return no("下一原阶/属性列未核。","range")
	var msg="%s 标记件#%d：精炼%d→%d星，成功时%s +%d→+%d。每次原65%%，失败保持原等级，%s。本机未命名列映射%s。"%[item(id).name,piece.uid,rank,rank+1,NAMES[stat],int(r.get("value",0)),next.value,"消耗一枚石" if cfg.consume_on_failure else "失败不扣石","攻击第三列已由原图核证" if stat=="atk" else "其他列暂用可配类型对应"]
	return {"ok":true,"op":op,"id":id,"uid":int(piece.uid),"qty":qty,"rank":rank,"next":next,"chance_bp":Source.CHANCE_BP,"fee":0,"consume_on_failure":cfg.consume_on_failure,"message":msg}
func quote(p:Dictionary,op:String,id:="")->Dictionary:
	cancel();var q=preview(p,op,id)
	if not q.ok:return q
	serial+=1;pending={"token":serial,"snap":p.duplicate(true),"q":q.duplicate(true)};bound=p;q.token=serial;return q
func commit(p:Dictionary,token:int,writer:Callable)->Dictionary:
	if pending.is_empty() or not is_same(bound,p) or pending.token!=token or not writer.is_valid():return no("原确认已过期。","stale")
	var q=pending.q;var snap=pending.snap;cancel()
	if p!=snap or not source.current(true) or (q.op=="refine" and eligible_item(p,q.id,true)!=""):return no("原资料、角色或装备发生变化，未扣除。","stale")
	var again=preview(p,q.op,q.id)
	if not again.ok or again!=q:return no("条件已改变，未消费。","changed")
	var c=p.duplicate(true);var a=State.inspect(c);var n=int(a.get(State.REFINE_SUPPLY,0));var success=true;var roll=-1;var consumed=0
	if q.op=="buy":
		c.gold=int(c.gold)-int(q.fee);n+=1
	else:
		# One random draw ONLY after source/transaction confirmation. Reveal
		# outcome only if the candidate save successfully commits.
		roll=rng.randi_range(0,9999);success=roll<Source.CHANCE_BP
		if success:
			var piece=a.pieces.get(q.id,{"uid":a.next,"rank":0,"points":0})
			if not a.pieces.has(q.id):a.next=int(a.next)+1
			piece.refine=q.next.duplicate();a.pieces[q.id]=piece
		consumed=1 if success or q.consume_on_failure else 0;n-=consumed
	a[State.REFINE_SUPPLY]=n
	if n==0:c.inventory.erase(State.REFINE_STONE)
	else:c.inventory[State.REFINE_STONE]=n
	c[State.KEY]=a
	var v=State.inspect(c)
	if v.is_empty() or not State.valid_refine_material(c,v) or not State.valid_material(c,v) or not State.valid_socket_material(c,v) or not State.valid_repair_material(c,v):return no("候选精炼账本未核，未扣费。","ledger")
	var saved=writer.call(c.duplicate(true))
	if not saved is Dictionary or not saved.get("ok",false):return no("写档失败，装备、石头、银两保持原样。","save")
	p.clear();p.merge(c,true)
	return {"ok":true,"success":success,"roll":roll,"consumed":consumed,"message":"已保存："+("购入一枚精炼石" if q.op=="buy" else ("精炼成功，%d星，%s+%d"%[q.next.rank,NAMES[q.next.stat],q.next.value] if success else "精炼未成功，等级保留"+("，石头已消耗。" if consumed else "，该本机规则返还石头。")))}
static func battle_issue(p:Dictionary,b)->String:
	var a=State.inspect(p)
	if a.is_empty():return "精炼账本异常。"
	for pair in Seal.equipped_items(p,b,false):
		var r=a.pieces.get(pair[0],{}).get("refine",{})
		if r.is_empty():continue
		if pair[1].is_empty() or not ensure_source(b,b.wear_source.root,true) or not b.refine_source.piece_ok(pair[0],r):return "已穿精炼件原类型或原阶缺证，不静默降低属性。"
	return ""
static func active_bonus(p:Dictionary,b)->Dictionary:
	var out={"hp":0,"mp":0,"atk":0,"def":0,"spd":0};var a=State.inspect(p)
	if a.is_empty():return out
	for pair in Seal.equipped_items(p,b):
		var id=pair[0];var row=pair[1];var r=a.pieces.get(id,{}).get("refine",{})
		if r.is_empty() or row.is_empty() or not b.refine_source.piece_ok(id,r) or not State.usable(p,id,row) or not State.number(p.inventory.get(id),1,999999) or int(p.level)<int(row.get("level",row.get("usRequiredLevel",100000))):continue
		out[r.stat]+=int(r.value)
	for pair in preload("res://game/paired_reserve.gd").pairs(p,b.catalog.items):
		var v=pair[0].get("mark",{}).get("refine",{})
		if not v.is_empty() and b.refine_source.piece_ok(pair[0].id,v):out[v.stat]+=int(v.value)
	return out
