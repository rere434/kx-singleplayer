extends RefCounted
## Ordinary equipment binding, not soul binding/online account security.
## Review deadline is immutable once a real release symbol is consumed.
const Source=preload("res://game/equipment_binding_source.gd")
const State=preload("res://game/addition_state.gd")
const Role=preload("res://game/role_creation.gd")
const BIND="8003040"
const UNBIND="8003041"
const BASE="res://rules/equipment_binding_policy.json"
const OVER="user://equipment_binding.local.json"
var source=Source.new()
var book
var cfg={}
var serial=0
var pending={}
var bound={}
static func config()->Dictionary:
	var x=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not x is Dictionary:return {}
	if FileAccess.file_exists(OVER):
		var f=FileAccess.open(OVER,FileAccess.READ)
		if f==null or f.get_length()>4096:return {}
		var p=JSON.parse_string(f.get_as_text())
		if not p is Dictionary:return {}
		for k in p:
			if not x.has(k):return {}
			x[k]=p[k]
	if not x.get("enabled") is bool or not State.number(x.get("review_seconds"),1,2592000):return {}
	return x
static func now()->int:return int(Time.get_unix_time_from_system())
static func no(s:String,code:="invalid")->Dictionary:return {"ok":false,"message":s,"code":code}
func setup(path:String,b)->bool:
	cancel();book=b;cfg=config();return source.load_local(path) and not cfg.is_empty() and book.wear_source.root==path
func cancel():
	pending={};bound={}
func item(id:String)->Dictionary:return book.wear_source.row(id) if book!=null and book.wear_source.has(id) else {}
static func state_text(piece:Dictionary,t:int)->String:
	var b=piece.get("binding",{})
	if b.is_empty():return "未绑定"
	if int(b.release_at)==0:return "装备绑定：已签订"
	var date=Time.get_datetime_string_from_unix_time(int(b.release_at),true)+" UTC"
	return "仍受绑定保护 · 将于 "+date+" 解除" if t<int(b.release_at) else "审核到期 · 等待安全完成解除（遇已封印需先释魂）"
func preview(p:Dictionary,op:String,id:String,t:int)->Dictionary:
	if not source.current() or cfg.is_empty() or cfg!=config():return no("本机原绑定资料或规则未就绪。","source")
	if Role.get_role(p).is_empty() or not State.number(t,1,4102444800):return no("需要正式角色及有效本机时间。","profile")
	var row=item(id);var a=State.inspect(p)
	if row.is_empty() or not State.number(p.get("inventory",{}).get(id),1,999999):return no("请选择实际持有的已核装备实物。","item")
	if a.is_empty() or not State.valid_material(p,a) or not State.valid_socket_material(p,a) or not State.valid_repair_material(p,a):return no("独立装备账本异常；未绑定或解除。","ledger")
	for key in ["bound_items","item_locks","locked_items","equipment_bindings"]:
		if p.has(key):
			var unknown=p[key]
			if not ((unknown is Dictionary or unknown is Array) and unknown.is_empty()):return no("已有未核旧绑定或锁定记录，保守不修改。","old")
	var piece=a.pieces.get(id,{"uid":a.next,"rank":0,"points":0});var binding=piece.get("binding",{})
	var token="";var msg="";var delay=0
	if op=="bind":
		if not cfg.enabled:return no("本机新绑定已停用。","disabled")
		if not binding.is_empty() and int(binding.release_at)==0:return no("该物件已绑定。","already")
		if not a.pieces.has(id) and a.next>=1000000000:return no("独立装备UID容量不足。","uid")
		if not binding.is_empty() and t<int(binding.bound_at):return no("本机时间回退，未修改。","time")
		token=BIND
		msg="确认消耗一枚永恒之符，为%s 标记件 #%d 签订绑定？绑定期间不可普通出售、丢弃或作为融合副件。"%[row.name,piece.uid]
		if not binding.is_empty():msg+=" 将取消旧待解除审核，继续保护。"
	elif op=="unbind":
		if binding.is_empty():return no("当前物件未绑定。","absent")
		if int(binding.release_at)>0:return no("已进入解除审核，不能重复消耗解除符。","pending")
		if piece.has("seal"):return no("原规则：装备有封印效果，须先在天工仙子处释魂，不能直接解绑。","seal")
		if int(piece.get("dragon",{}).get("rank",0))>=12:return no("本机保守保护：已装12阶及以上自动绑定的龙魂，须先摘除，再开始普通解绑审核。","dragon")
		if t<int(binding.bound_at) or t+int(cfg.review_seconds)>4102444800:return no("本机时间回退或超范围，原档保留。","time")
		token=UNBIND;delay=int(cfg.review_seconds)
		msg="确认消耗一枚解封之符，为%s #%d 开始解除审核（本机%d秒）。审核未到期仍完全受绑定保护；到期且无封印后才能解除。"%[row.name,piece.uid,delay]
	elif op=="complete":
		if binding.is_empty() or int(binding.release_at)==0 or t<int(binding.release_at):return no("未到解除审核日期，绑定保护继续。","time")
		if piece.has("seal"):return no("到期装备仍有封印；先释魂后解除，不消费新符。","seal")
		if int(piece.get("dragon",{}).get("rank",0))>=12:return no("已装高阶龙魂，保护继续。","dragon")
		msg="审核已经到期，确认解除本机绑定；原UID、品质、孔、追加、灵气和耐久不变。"
	else:return no("未知绑定操作。")
	if token!="" and not State.number(p.inventory.get(token),1,999999):return no("请先在真实杂货商购买"+("永恒之符" if token==BIND else "解封之符")+"（原物品号"+token+"）。","symbol")
	return {"ok":true,"op":op,"id":id,"uid":int(piece.uid),"token_item":token,"delay":delay,"message":msg}
func quote(p:Dictionary,op:String,id:String)->Dictionary:
	cancel();var r=preview(p,op,id,now())
	if not r.ok:return r
	serial+=1;pending={"q":r.duplicate(true),"token":serial,"snap":p.duplicate(true)};bound=p;r.token=serial;return r
static func remove_binding(piece:Dictionary)->void:
	piece.erase("binding")
	# Keep the same physical UID even when binding was its first property.
	if int(piece.rank)==0 and int(piece.points)==0 and not piece.has("socket") and not piece.has("wear") and not piece.has("seal") and not piece.has("nimbus") and not piece.has("refine") and not piece.has("dragon") and not piece.has("soul") and not piece.has("soul_offer"):piece.wear=0
func commit(p:Dictionary,token:int,writer:Callable)->Dictionary:
	if pending.is_empty() or not is_same(bound,p) or pending.token!=token or not writer.is_valid():return no("原绑定确认已作废。","stale")
	var q=pending.q;var snap=pending.snap;cancel();var t=now()
	if p!=snap or not source.current(true) or not book.wear_source.item_current(q.id,true):return no("原装备资料或本机存档改变，不消费。","stale")
	var again=preview(p,q.op,q.id,t)
	if not again.ok or again!=q:return no("条件已改变，未消费。","changed")
	var c=p.duplicate(true);var a=State.inspect(c);var piece=a.pieces.get(q.id,{"uid":a.next,"rank":0,"points":0})
	if not a.pieces.has(q.id):a.next=int(a.next)+1
	if q.op=="bind":piece.binding={"schema":1,"bound_at":t,"request_at":0,"release_at":0}
	elif q.op=="unbind":
		piece.binding.request_at=t;piece.binding.release_at=t+int(q.delay)
	else:remove_binding(piece)
	if q.token_item!="":
		var n=int(c.inventory[q.token_item])-1
		if n==0:c.inventory.erase(q.token_item)
		else:c.inventory[q.token_item]=n
	a.pieces[q.id]=piece;c[State.KEY]=a
	var v=State.inspect(c)
	if v.is_empty() or not State.valid_material(c,v) or not State.valid_socket_material(c,v) or not State.valid_repair_material(c,v):return no("候选装备账本未核，原符与装备保留。","ledger")
	var saved=writer.call(c.duplicate(true))
	if not saved is Dictionary or not saved.get("ok",false):return no("写档失败，原符、审核日期与绑定不变。","save")
	p.clear();p.merge(c,true);return {"ok":true,"message":"已保存："+state_text(piece,t),"uid":q.uid}
static func settle_due(p:Dictionary,path:String,book,writer:Callable)->Dictionary:
	# No expensive source reads or writes when no actual deadline has elapsed.
	if not p.has(State.KEY) or not writer.is_valid():return {"ok":true,"changed":false}
	var t=now();var a=State.inspect(p)
	if a.is_empty():return no("已有绑定账本异常；不自动清除。","ledger")
	var due=[]
	for id in a.pieces:
		var piece=a.pieces[id];var b=piece.get("binding",{})
		if not b.is_empty() and int(b.release_at)>0 and t>=int(b.release_at) and not piece.has("seal"):due.append(id)
	if due.is_empty():return {"ok":true,"changed":false}
	var sys=load("res://game/equipment_binding_smith.gd").new()
	if not sys.setup(path,book) or not sys.source.current(true):return no("到期物件原资料暂未核，继续保护。","source")
	var c=p.duplicate(true);var marks=State.inspect(c)
	for id in due:
		var q=sys.preview(p,"complete",id,t)
		if not q.ok or not book.wear_source.item_current(id,true):return no("到期装备身份/原资料未核，继续保护。","source")
		remove_binding(marks.pieces[id])
	c[State.KEY]=marks
	if State.inspect(c).is_empty():return no("到期候选状态无效，原绑定保留。","ledger")
	var saved=writer.call(c.duplicate(true))
	if not saved is Dictionary or not saved.get("ok",false):return no("到期解绑写档失败，绑定继续保护。","save")
	p.clear();p.merge(c,true);return {"ok":true,"changed":true,"count":due.size(),"message":"已完成%d件到期装备的本机解绑；所有强化/原UID保留。"%due.size()}
