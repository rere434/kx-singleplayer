extends RefCounted
const Source=preload("res://game/equipment_dragon_source.gd")
const State=preload("res://game/addition_state.gd")
const Role=preload("res://game/role_creation.gd")
const Seal=preload("res://game/equipment_seal_smith.gd")
const BASE="res://rules/equipment_dragon_policy.json"
const OVER="user://equipment_dragon.local.json"
const ACTIVE_MAX=18
const Bond=preload("res://game/equipment_binding_smith.gd")
var source=Source.new()
var book
var cfg={}
var pending={}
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
		var x=JSON.parse_string(f.get_as_text())
		if not x is Dictionary:return {}
		for k in x:
			if not v.has(k):return {}
			v[k]=x[k]
	if not v.get("enabled") is bool or not State.number(v.get("max_purchase_rank"),1,ACTIVE_MAX) or not State.number(v.get("local_silver_multiplier"),1,100) or not State.number(v.get("failure_one_lost_bp"),0,10000) or not v.get("success_weights") is Array or v.success_weights.size()!=4:return {}
	for n in v.success_weights:
		if not State.number(n,1,1000000):return {}
	for k in ["protection_12_13_seconds","protection_14_15_seconds","protection_16_18_seconds"]:
		if not State.number(v.get(k),1,2592000):return {}
	return v
static func no(s:String,code:="invalid")->Dictionary:return {"ok":false,"message":s,"code":code}
static func ensure_source(b,path:String,deep:=false)->bool:
	if b.dragon_source.root!=path or not b.dragon_source.current():
		b.dragon_source=Source.new()
		if not b.dragon_source.load_local(path):return false
	return b.dragon_source.current(deep)
func setup(path:String,b)->bool:
	book=b;cfg=config();cancel()
	if not ensure_source(book,path):return false
	source=book.dragon_source
	return not cfg.is_empty() and book.wear_source.root==path
func cancel():pending={};bound={}
func item(id:String)->Dictionary:
	return book.wear_source.row(id) if book!=null and book.wear_source.has(id) else {}
func gate(p:Dictionary,id:String,deep:=false)->String:
	var row=item(id)
	if row.is_empty() or not State.number(p.get("inventory",{}).get(id),1,999999) or int(p.get("level",0))<int(row.level):return "需要本人持有且符合要求的实际装备。"
	if deep and not book.wear_source.item_current(id,true):return "原装备身份已变化。"
	if book.wear_source.weapon_id(id) and not book.socket_source.weapon_source.equipped(p,id,deep):return "武器须本人实际已核主手。"
	if book.armor.rows.has(id):
		var issue=book.armor.catalog(id).role_issue(p,id)
		if issue!="":return issue
	return ""
static func count(a:Dictionary,n:int)->int:return int(a.get(State.DRAGON_SUPPLY,{}).get(Source.id(n),0))
static func now()->int:return Bond.now()
static func protected_entries(a:Dictionary,n:int,at:int)->Array:
	var out=[]
	for r in a.get(State.DRAGON_PROTECTION,{}).get(Source.id(n),[]):
		if at<int(r.until):out.append(r.duplicate())
	out.sort_custom(func(x,y):return int(x.until)<int(y.until))
	return out
static func protected_count(a:Dictionary,n:int,at:int)->int:return protected_entries(a,n,at).size()
static func free_count(a:Dictionary,n:int,at:int)->int:return count(a,n)-protected_count(a,n,at)
static func protection_text(a:Dictionary,n:int,at:int)->String:
	var p=protected_entries(a,n,at)
	if p.is_empty():return "无摘除保护"
	return "%d件保护中，最早至%s UTC；可再镶嵌，不可融合/丢弃/交易"%[p.size(),Time.get_datetime_string_from_unix_time(int(p[0].until),true)]
func delay(n:int)->int:
	if n<12:return 0
	return int(cfg.protection_12_13_seconds) if n<=13 else (int(cfg.protection_14_15_seconds) if n<=15 else int(cfg.protection_16_18_seconds))
static func prune(a:Dictionary,at:int):
	var fresh={}
	for n in range(12,19):
		var p=protected_entries(a,n,at)
		if not p.is_empty():fresh[Source.id(n)]=p
	if fresh.is_empty():a.erase(State.DRAGON_PROTECTION)
	else:a[State.DRAGON_PROTECTION]=fresh
static func take_one(a:Dictionary,n:int):
	# Re-inlay of a protected soul is allowed by the original rule. Pick
	# the one with earliest expiry first, preserving free copies for fusion.
	var k=Source.id(n);var locks=a.get(State.DRAGON_PROTECTION,{})
	if locks.get(k,[]).is_empty():return
	var q=locks[k];q.pop_front()
	if q.is_empty():locks.erase(k)
	if locks.is_empty():a.erase(State.DRAGON_PROTECTION)
	else:a[State.DRAGON_PROTECTION]=locks
static func protect_return(a:Dictionary,n:int,at:int,seconds:int):
	var k=Source.id(n);var locks=a.get(State.DRAGON_PROTECTION,{});var q=locks.get(k,[])
	q.append({"issued":at,"until":at+seconds,"duration":seconds})
	locks[k]=q;a[State.DRAGON_PROTECTION]=locks
static func stat_text(record:Dictionary)->String:
	var v=record.get("stats",[])
	return "生命+%d 法力+%d 攻击+%d 防御+%d 敏捷+%d · 原战力登记+%d"%[v[0],v[1],v[2],v[3],v[4],record.battle_power] if v.size()==5 else ""
func preview(p:Dictionary,op:String,n:int=0,id:String="")->Dictionary:
	if book==null or not source.current() or cfg.is_empty() or cfg!=config() or not cfg.enabled:return no("本机原龙魂资料或配置未就绪。","source")
	if Role.get_role(p).is_empty() or not State.number(p.get("gold"),0,1000000000) or not State.number(p.get("level"),1,100000):return no("需正式有效角色。","profile")
	var a=State.inspect(p)
	if a.is_empty() or not State.valid_material(p,a) or not State.valid_socket_material(p,a) or not State.valid_refine_material(p,a) or not State.valid_repair_material(p,a) or not State.valid_dragon_material(p,a):return no("实物/材料账本异常。","ledger")
	var at=now()
	if not State.number(at,1,4102444800):return no("本机有效时间缺失。","time")
	if op=="buy":
		if n<1 or n>int(cfg.max_purchase_rank) or n>ACTIVE_MAX or not source.rows.has(n):return no("仅开放本机低阶原龙魂采购。","rank")
		var fee=int(source.rows[n].price)*int(cfg.local_silver_multiplier)
		if count(a,n)>=9999 or int(p.gold)<fee:return no("原物件存量上限或本机银两不够。","funds")
		return {"ok":true,"op":op,"rank":n,"id":"","fee":fee,"message":"本机购买原%d阶龙魂一件，扣%d银（原商城%d灵石，不是原币种折算）。%s"%[n,fee,source.rows[n].price,stat_text(source.record(n))]}
	if op=="fuse":
		if n<1 or n>=ACTIVE_MAX:return no("18阶原最高，不可再升级。","max")
		if count(a,n)<2:return no("需两件实际同阶散龙魂，不计已镶嵌。","stock")
		if free_count(a,n,at)<2:return no("摘除保护中的高阶不能融合；"+protection_text(a,n,at),"protected")
		var pool=Source.POOLS[n];var labels=PackedStringArray()
		for end in pool:labels.append(str(end)+"阶")
		var msg=("原100%%必成%d阶。"%pool[0]) if n>=13 else ("原成功率50%%，候选%s；原失败损失1–2件，详细权重本机配置。"%("、".join(labels)))
		return {"ok":true,"op":op,"rank":n,"id":"","pool":pool.duplicate(),"chance_bp":Source.success_bp(n),"protected_count":protected_count(a,n,at),"message":"实际消耗两件可融合%d阶。"%n+msg}
	if op not in ["inlay","extract"]:return no("未知龙魂操作。")
	var issue=gate(p,id)
	if issue!="":return no(issue,"item")
	for k in ["bound_items","item_locks","locked_items","equipment_bindings"]:
		if p.has(k):
			var old=p[k]
			if not ((old is Array or old is Dictionary) and old.is_empty()):return no("旧锁定资料未核。","lock")
	var piece=a.pieces.get(id,{"uid":a.next,"rank":0,"points":0});var old=piece.get("dragon",{})
	if op=="inlay":
		if n<1 or n>ACTIVE_MAX:return no("原18阶外不允许。","rank")
		if not old.is_empty():return no("原一件装备仅一个龙魂位；先摘除。","occupied")
		if count(a,n)<1:return no("需真实散龙魂。","stock")
		if not a.pieces.has(id) and a.next>=1000000000:return no("装备UID容量不足。","uid")
		var binding=piece.get("binding",{});var autobind=n>=12 and binding.is_empty()
		if n>=12 and not binding.is_empty() and (int(binding.release_at)>0 or int(binding.bound_at)>at):return no("高阶自动绑定保护：先完成或取消待解绑审核。","pending_bind")
		var locks=protected_count(a,n,at)
		var msg="原独立龙魂位：%s #%d 镶嵌%d阶。%s。既有宝石孔、精炼等完全不变。"%[item(id).name,piece.uid,n,stat_text(source.record(n))]
		if n>=12:msg+=" 原规则：本件自动绑定。" if autobind else " 已有绑定原样保留。"
		if locks>0:msg+=" 可再镶嵌，优先使用最早截止的保护件。"
		return {"ok":true,"op":op,"rank":n,"id":id,"uid":int(piece.uid),"record":source.record(n),"autobind":autobind,"protected_count":locks,"message":msg}
	if old.is_empty() or not source.piece_ok(old):return no("当前没有可核原镶嵌龙魂。","empty")
	n=int(old.rank);var seconds=delay(n)
	if seconds>0 and at+seconds>4102444800:return no("保护截止超出本机时间范围。","time")
	if count(a,n)>=9999:return no("本机散龙魂库存达上限，不吞物。","stock")
	var msg="摘除%s #%d 的%d阶龙魂，真实退回同阶原物；装备原绑定与其他强化不变，不收未核费用。"%[item(id).name,piece.uid,n]
	if seconds>0:msg+=" 原保护期本机设为%d秒，其间仍可镶嵌，不可融合/交易/丢弃。"%seconds
	return {"ok":true,"op":op,"rank":n,"id":id,"uid":int(piece.uid),"record":old.duplicate(true),"delay":seconds,"message":msg}
func quote(p:Dictionary,op:String,n:int=0,id:String="")->Dictionary:
	cancel();var q=preview(p,op,n,id)
	if not q.ok:return q
	serial+=1;pending={"token":serial,"snap":p.duplicate(true),"q":q.duplicate(true)};bound=p;q.token=serial;return q
static func stock_change(c:Dictionary,a:Dictionary,rank:int,delta:int)->bool:
	var k=Source.id(rank);var stock=a.get(State.DRAGON_SUPPLY,{});var total=int(stock.get(k,0))+delta
	if k=="" or total<0 or total>9999:return false
	if total==0:stock.erase(k);c.inventory.erase(k)
	else:stock[k]=total;c.inventory[k]=total
	a[State.DRAGON_SUPPLY]=stock;return true
func outcome(n:int)->Dictionary:
	if rng.randi_range(0,9999)>=Source.success_bp(n):
		return {"success":false,"rank":0,"lost":1 if rng.randi_range(0,9999)<int(cfg.failure_one_lost_bp) else 2}
	var pool=Source.POOLS[n];var total=0
	if pool.size()==1:return {"success":true,"rank":pool[0],"lost":2}
	for i in pool.size():total+=int(cfg.success_weights[i])
	var roll=rng.randi_range(1,total)
	for i in pool.size():
		roll-=int(cfg.success_weights[i])
		if roll<=0:return {"success":true,"rank":pool[i],"lost":2}
	return {}
func commit(p:Dictionary,t:int,writer:Callable)->Dictionary:
	if pending.is_empty() or not is_same(bound,p) or pending.token!=t or not writer.is_valid():return no("确认已过期。","stale")
	var q=pending.q;var snap=pending.snap;cancel()
	if p!=snap or not source.current(true) or (q.id!="" and gate(p,q.id,true)!=""):return no("原源/角色/装备已变化，未扣。","stale")
	var again=preview(p,q.op,q.rank,q.id)
	if not again.ok or again!=q:return no("当前实际条件已变。","changed")
	var c=p.duplicate(true);var a=State.inspect(c);var msg="";var res={};var at=now();prune(a,at)
	if q.op=="buy":
		c.gold=int(c.gold)-int(q.fee)
		if not stock_change(c,a,q.rank,1):return no("候选库存超限。","stock")
		msg="购入一件%d阶龙魂。"%q.rank
	elif q.op=="fuse":
		# Avoid a random roll if any valid result is unable to fit. No
		# destructive partial transaction or undisclosed result reroll.
		for n in q.pool:
			if count(a,n)>=9999:return no("某一原候选结果库存已满，未融合。","stock")
		res=outcome(q.rank)
		if res.is_empty() or not stock_change(c,a,q.rank,-int(res.lost)):return no("候选融合账本异常。","ledger")
		if res.success and not stock_change(c,a,res.rank,1):return no("候选融合结果存量异常。","ledger")
		msg=("融合成功，实际获得%d阶龙魂。"%res.rank) if res.success else "融合未成功，实际损失%d件原龙魂。"%res.lost
	else:
		var piece=a.pieces.get(q.id,{"uid":a.next,"rank":0,"points":0})
		if q.op=="inlay":
			if not a.pieces.has(q.id):a.next=int(a.next)+1
			piece.dragon=q.record.duplicate(true)
			if q.autobind:piece.binding={"schema":1,"bound_at":at,"request_at":0,"release_at":0}
			take_one(a,q.rank)
			if not stock_change(c,a,q.rank,-1):return no("原龙魂库存不足。","stock")
			msg="实际镶嵌%d阶龙魂。"%q.rank
		else:
			piece.erase("dragon")
			if piece.size()==3 and int(piece.rank)==0 and int(piece.points)==0:piece.wear=0
			if not stock_change(c,a,q.rank,1):return no("摘除候选库存异常。","stock")
			if q.delay>0:protect_return(a,q.rank,at,int(q.delay))
			msg="实际摘除并退回一件%d阶龙魂。"%q.rank
			if q.delay>0:msg+=" "+protection_text(a,q.rank,at)
		a.pieces[q.id]=piece
	c[State.KEY]=a
	var v=State.inspect(c)
	if v.is_empty() or not State.valid_dragon_material(c,v) or not State.valid_material(c,v) or not State.valid_socket_material(c,v) or not State.valid_refine_material(c,v) or not State.valid_repair_material(c,v):return no("候选独立龙魂账本未核。","ledger")
	var saved=writer.call(c.duplicate(true))
	if not saved is Dictionary or not saved.get("ok",false):return no("写档失败，装备、龙魂、银两原样。","save")
	p.clear();p.merge(c,true);return {"ok":true,"message":"已保存："+msg,"outcome":res}
static func battle_issue(p:Dictionary,b)->String:
	var a=State.inspect(p)
	if a.is_empty():return "龙魂账本异常。"
	for pair in Seal.equipped_items(p,b,false):
		var r=a.pieces.get(pair[0],{}).get("dragon",{})
		if r.is_empty():continue
		if pair[1].is_empty() or not ensure_source(b,b.wear_source.root,true) or not b.dragon_source.piece_ok(r):return "已镶嵌原龙魂资料或装备未核，未入战。"
	return ""
static func active_bonus(p:Dictionary,b)->Dictionary:
	var out={"hp":0,"mp":0,"atk":0,"def":0,"spd":0,"battle_power":0};var a=State.inspect(p)
	if a.is_empty():return out
	for pair in Seal.equipped_items(p,b):
		var id=pair[0];var row=pair[1];var r=a.pieces.get(id,{}).get("dragon",{})
		if r.is_empty() or row.is_empty() or not b.dragon_source.piece_ok(r) or not State.usable(p,id,row) or not State.number(p.inventory.get(id),1,999999) or int(p.level)<int(row.get("level",row.get("usRequiredLevel",100000))):continue
		for i in 5:out[Source.NAMES[i]]+=int(r.stats[i])
		out.battle_power+=int(r.battle_power)
	for pair in preload("res://game/paired_reserve.gd").pairs(p,b.catalog.items):
		var v=pair[0].get("mark",{}).get("dragon",{})
		if v.is_empty() or not b.dragon_source.piece_ok(v):continue
		for i in 5:out[Source.NAMES[i]]+=int(v.stats[i])
		out.battle_power+=int(v.battle_power)
	return out
