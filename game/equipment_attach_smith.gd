extends RefCounted
const Source=preload("res://game/equipment_attach_source.gd")
const State=preload("res://game/addition_state.gd")
const Role=preload("res://game/role_creation.gd")
const Seal=preload("res://game/equipment_seal_smith.gd")
const BASE="res://rules/equipment_attach_policy.json"
const OVER="user://equipment_attach.local.json"
const ADVANCED="8003003"
const ADVANCED_STOCK="singleplayer_advanced_forge_stones_v1" # existing EquipmentForge.STONE_KEY
const WHITE="8003013"
const BASIC=State.SOUL_BASIC
const LABELS={"hp":"生命","mp":"法力","atk":"攻击","def":"防御","spd":"敏捷"}
var book
var source=Source.new()
var cfg={}
var pending={}
var onsite:=false # Original NPC 11964 provides services only. Material sales have independent provenance.
var bound={}
var serial=0
var rng=RandomNumberGenerator.new()
func _init():rng.randomize()
static func config()->Dictionary:
	var v=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not v is Dictionary:return {}
	if FileAccess.file_exists(OVER):
		var f=FileAccess.open(OVER,FileAccess.READ)
		if f==null or f.get_length()>4096:return {}
		var d=JSON.parse_string(f.get_as_text())
		if not d is Dictionary:return {}
		for k in d:
			if not v.has(k):return {}
			if k in ["double_bp","min_values","max_values"]:
				if not d[k] is Dictionary or not v[k] is Dictionary:return {}
				for key in d[k]:
					if not v[k].has(key):return {}
					v[k][key]=d[k][key]
			else:v[k]=d[k]
	if not v.get("enabled") is bool or not State.number(v.get("basic_silver"),1,1000000) or not v.get("double_bp") is Dictionary or not v.get("min_values") is Dictionary or not v.get("max_values") is Dictionary or v.double_bp.size()!=3 or v.min_values.size()!=5 or v.max_values.size()!=5:return {}
	for id in [BASIC,ADVANCED,State.BLOOD]:
		if not State.number(v.double_bp.get(id),1,9999):return {}
	if int(v.double_bp[State.BLOOD])<=maxi(int(v.double_bp[BASIC]),int(v.double_bp[ADVANCED])):return {}
	for stat in Source.STATS:
		if not State.number(v.min_values.get(stat),1,1000000) or not State.number(v.max_values.get(stat),int(v.min_values[stat]),1000000):return {}
	return v
static func no(s:String,code:="invalid")->Dictionary:return {"ok":false,"code":code,"message":s}
static func ensure_source(b,path:String,deep:=false)->bool:
	if b.attach_source.root!=path or not b.attach_source.current():
		b.attach_source=Source.new()
		if not b.attach_source.load_local(path):return false
	return b.attach_source.current(deep)
func setup(path:String,b)->bool:
	book=b;cfg=config();cancel()
	if not ensure_source(book,path):return false
	source=book.attach_source
	return book.wear_source.root==path
func cancel():pending={};bound={}
func item(id:String)->Dictionary:return book.wear_source.row(id) if book!=null and book.wear_source.has(id) else {}
func item_gate(p:Dictionary,id:String,physical_use:bool,deep:=false)->String:
	var r=item(id)
	if r.is_empty() or not State.number(p.get("inventory",{}).get(id),1,999999):return "需要本机原实际持有装备。"
	if deep and not book.wear_source.item_current(id,true):return "原装备资料变化。"
	if not physical_use:return ""
	if int(p.level)<int(r.level) or not State.usable(p,id,r):return "先满足真实人物等级及正常耐久。"
	if book.wear_source.weapon_id(id) and not book.socket_source.weapon_source.equipped(p,id,deep):return "武器须实际本人已核主手。"
	if book.armor.rows.has(id):
		var gate=book.armor.catalog(id).role_issue(p,id)
		if gate!="":return gate
	return ""
static func material_qty(p:Dictionary,a:Dictionary,id:String)->int:
	if not Source.MATERIALS.has(id) or a.is_empty():return -1
	var x=p.get("inventory",{}).get(id,0)
	if not State.number(x,0,999999):return -1
	var n=int(x)
	if id==BASIC:return n if State.valid_attach_basic(p,a) else -1
	if id==ADVANCED:return n if State.number(p.get(ADVANCED_STOCK,0),n,n) else -1
	if id==WHITE:return n # QualitySmith's actual single inventory quantity.
	if id in [State.BLOOD,State.DRILL,State.DRILL2]:
		return n if State.valid_socket_material(p,a) and State.socket_quantity(State.socket_supply(a),id)==n else -1
	return -1
static func update_material(c:Dictionary,a:Dictionary,id:String,delta:int)->bool:
	var old=material_qty(c,a,id);var n=old+delta
	if old<0 or n<0 or n>999999:return false
	if n==0:c.inventory.erase(id)
	else:c.inventory[id]=n
	if id==BASIC:a[State.SOUL_BASIC_SUPPLY]=n
	elif id==ADVANCED:c[ADVANCED_STOCK]=n
	elif id in [State.BLOOD,State.DRILL,State.DRILL2]:
		var ss=State.socket_supply(a);State.supply_set(ss,id,n);a[State.SUPPLY]=ss
	return true
func chance(id:String)->int:return 10000 if id in Source.GUARANTEED else int(cfg.get("double_bp",{}).get(id,0))
static func describe(r:Dictionary)->String:
	var lines=PackedStringArray()
	for v in r.get("attrs",[]):lines.append("%s +%d"%[LABELS.get(v.stat,"未核"),v.value])
	return " / ".join(lines) if not lines.is_empty() else "无附灵"
func preview(p:Dictionary,op:String,id:="",material:="")->Dictionary:
	if onsite and op=="buy":return no("此原柜台只加工，不出售材料。","site")
	if book==null or not source.current():return no("本机原附灵资料未就绪。","source")
	if Role.get_role(p).is_empty() or not State.number(p.get("gold"),0,1000000000) or not State.number(p.get("level"),1,100000):return no("需有效正式角色。","profile")
	var a=State.inspect(p)
	if a.is_empty() or not State.valid_attach_basic(p,a) or not State.valid_material(p,a) or not State.valid_socket_material(p,a) or not State.valid_refine_material(p,a) or not State.valid_repair_material(p,a) or not State.valid_dragon_material(p,a):return no("共享实物账本异常。","ledger")
	if op in ["buy","roll"] and (cfg.is_empty() or cfg!=config() or not cfg.enabled):return no("本机新附灵配置无效/关闭；已支付二选一仍可处理。","policy")
	if op=="buy":
		var n=material_qty(p,a,BASIC);var fee=int(cfg.basic_silver)
		if n<0 or n>=999999 or int(p.gold)<fee:return no("本机银两或普通斑斓石库存不足。","funds")
		return {"ok":true,"op":op,"id":"","material":BASIC,"cost":fee,"message":"实际本机采购原斑斓石一枚，%d银；原商城12灵石，本机非原折算。"%fee}
	if op not in ["roll","keep","apply"]:return no("未知附灵操作。")
	var issue=item_gate(p,id,op=="roll")
	if issue!="":return no(issue,"item")
	var piece=a.pieces.get(id,{"uid":a.next,"rank":0,"points":0})
	var old=piece.get("soul",{});var offer=piece.get("soul_offer",{})
	if not old.is_empty() and (not State.soul_record_valid(old) or not source.piece_ok(old)):return no("已附灵结果或原材料来源不吻合，不重算。","record")
	if not offer.is_empty() and (not State.soul_record_valid(offer) or not source.piece_ok(offer)):return no("已付费候选原记录不吻合。","offer")
	if op in ["keep","apply"]:
		if offer.is_empty():return no("当前没有已付费待选择候选。","offer")
		return {"ok":true,"op":op,"id":id,"material":"","uid":int(piece.uid),"result":old.duplicate(true) if op=="keep" else offer.duplicate(true),"message":"确认%s：%s。候选已经支付，决定不扣新材料，也不重抽。"%["保留原附灵" if op=="keep" else "选择新附灵",describe(old if op=="keep" else offer)]}
	if not offer.is_empty():return no("先选择旧或已经付费的新候选；不能重抽。","pending")
	for k in ["bound_items","item_locks","locked_items","equipment_bindings"]:
		if p.has(k):
			var u=p[k]
			if not ((u is Array or u is Dictionary) and u.is_empty()):return no("旧锁定资料未核。","lock")
	if material_qty(p,a,material)<1:return no("先通过现有真实锻造/改良/开孔入口购买原材料，或实际购普通斑斓石。","stock")
	if not a.pieces.has(id) and a.next>=1000000000:return no("装备物理UID容量不足。","uid")
	var bp=chance(material)
	return {"ok":true,"op":op,"id":id,"material":material,"uid":int(piece.uid),"first":old.is_empty(),"double_bp":bp,"message":"附灵%s #%d，实际消费一枚%s。%s；原只证材料双属性概率类别，具体本机%.2f%%双属性和属性值域可配、非原服数值。"%[item(id).name,piece.uid,source.rows[material].name,"首次直接生效" if old.is_empty() else "产生已付费并保存候选，必须选旧/新",bp/100.0]}
func quote(p:Dictionary,op:String,id:="",material:="")->Dictionary:
	cancel();var q=preview(p,op,id,material)
	if not q.ok:return q
	serial+=1;pending={"token":serial,"snap":p.duplicate(true),"q":q.duplicate(true)};bound=p;q.token=serial;return q
func random_result(material:String,bp:int)->Dictionary:
	var n=2 if bp==10000 or rng.randi_range(0,9999)<bp else 1
	var available=Source.STATS.duplicate();var a=[]
	for i in n:
		var ix=rng.randi_range(0,available.size()-1);var stat=available[ix];available.remove_at(ix)
		var lo=int(cfg.min_values[stat]);var hi=int(cfg.max_values[stat])
		a.append({"stat":stat,"value":rng.randi_range(lo,hi),"lo":lo,"hi":hi})
	var x={"schema":1,"material":material,"material_sha":source.rows[material].sha,"attrs":a,"double_bp":bp}
	x.receipt=Source.receipt(x);return x
func commit(p:Dictionary,t:int,writer:Callable)->Dictionary:
	if pending.is_empty() or not is_same(bound,p) or pending.token!=t or not writer.is_valid():return no("此附灵确认已作废。","stale")
	var q=pending.q;var snap=pending.snap;cancel()
	if p!=snap or not source.current(true) or (q.id!="" and item_gate(p,q.id,q.op=="roll",true)!=""):return no("原资料、装备或存档变化，未扣除。","stale")
	var again=preview(p,q.op,q.id,q.material)
	if not again.ok or again!=q:return no("原操作条件变化，未消费。","changed")
	var c=p.duplicate(true);var a=State.inspect(c);var msg=""
	if q.op=="buy":
		c.gold=int(c.gold)-int(q.cost)
		if not update_material(c,a,BASIC,1):return no("共享材料账本未核。","ledger")
		msg="实际购入原斑斓石一枚。"
	else:
		var piece=a.pieces.get(q.id,{"uid":a.next,"rank":0,"points":0})
		if not a.pieces.has(q.id):a.next=int(a.next)+1
		if q.op=="roll":
			if not update_material(c,a,q.material,-1):return no("原材料库存变化，未保存。","stock")
			var r=random_result(q.material,q.double_bp)
			if not State.soul_record_valid(r) or not source.piece_ok(r):return no("候选附灵记录异常。","candidate")
			if q.first:piece.soul=r;msg="首次已实际生效："+describe(r)
			else:piece.soul_offer=r;msg="候选已实际付费写盘："+describe(r)+"；选择旧/新，不再消耗。"
		else:
			piece.soul=q.result.duplicate(true);piece.erase("soul_offer")
			msg=("已保留原：" if q.op=="keep" else "已选择新：")+describe(piece.soul)
		a.pieces[q.id]=piece
	c[State.KEY]=a
	var v=State.inspect(c)
	if v.is_empty() or not State.valid_material(c,v) or not State.valid_attach_basic(c,v) or not State.valid_socket_material(c,v) or not State.valid_refine_material(c,v) or not State.valid_repair_material(c,v) or not State.valid_dragon_material(c,v):return no("候选实物账本未核。","ledger")
	var saved=writer.call(c.duplicate(true))
	if not saved is Dictionary or not saved.get("ok",false):return no("写档失败；真实材料、既有属性与付费候选都未改变。","save")
	p.clear();p.merge(c,true);return {"ok":true,"message":"已保存："+msg}
static func battle_issue(p:Dictionary,b)->String:
	var a=State.inspect(p)
	if a.is_empty():return "附灵账本异常。"
	for pair in Seal.equipped_items(p,b,false):
		var piece=a.pieces.get(pair[0],{})
		if not piece.has("soul"):continue
		if pair[1].is_empty() or not ensure_source(b,b.wear_source.root,true) or not b.attach_source.piece_ok(piece.soul) or (piece.has("soul_offer") and not b.attach_source.piece_ok(piece.soul_offer)):return "原附灵/已付费候选资料未核，不暗改战斗数据。"
	return ""
static func active_bonus(p:Dictionary,b)->Dictionary:
	var out={"hp":0,"mp":0,"atk":0,"def":0,"spd":0};var a=State.inspect(p)
	if a.is_empty():return out
	for pair in Seal.equipped_items(p,b):
		var id=pair[0];var row=pair[1];var r=a.pieces.get(id,{}).get("soul",{})
		if r.is_empty() or row.is_empty() or not b.attach_source.piece_ok(r) or not State.usable(p,id,row) or not State.number(p.inventory.get(id),1,999999) or int(p.level)<int(row.get("level",row.get("usRequiredLevel",100000))):continue
		for attr in r.attrs:out[attr.stat]+=int(attr.value)
	for pair in preload("res://game/paired_reserve.gd").pairs(p,b.catalog.items):
		var soul=pair[0].get("mark",{}).get("soul",{})
		if soul.is_empty() or not b.attach_source.piece_ok(soul):continue
		for attr in soul.attrs:out[attr.stat]+=int(attr.value)
	return out
