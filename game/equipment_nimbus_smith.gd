extends RefCounted
## No imaginary spirit drops. The auxiliary is an actual owned, unmarked
## nonwhite same-class item. Quantity is a physical count, not a gear UID.
const Source=preload("res://game/equipment_nimbus_source.gd")
const State=preload("res://game/addition_state.gd")
const Role=preload("res://game/role_creation.gd")
const Gear=preload("res://game/accessory_catalog.gd")
const BASE="res://rules/equipment_nimbus_policy.json"
const OVER="user://equipment_nimbus.local.json"
const GRADES=["凡品","良品","上品","精品","仙品"]
var source=Source.new()
var book
var cfg={}
var pending={}
var bound={}
var serial=0
static func config()->Dictionary:
	var x=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not x is Dictionary:return {}
	if FileAccess.file_exists(OVER):
		var f=FileAccess.open(OVER,FileAccess.READ)
		if f==null or f.get_length()>4096:return {}
		var patch=JSON.parse_string(f.get_as_text())
		if not patch is Dictionary:return {}
		for k in patch:
			if not x.has(k):return {}
			x[k]=patch[k]
	if not x.get("enabled") is bool or not State.number(x.get("max_batch"),1,1000):return {}
	return x
static func no(s:String,code:="invalid")->Dictionary:return {"ok":false,"message":s,"code":code}
func setup(path:String,b)->bool:
	cancel();book=b;cfg=config()
	return source.load_local(path) and not cfg.is_empty() and cfg.enabled and b.socket_source.root==path and b.addition_source.root==path
func cancel():
	pending={};bound={}
# The already-verified grade member row is the evidence; ID trailing digit alone
# never opens a new item type. Weapons use original blood-stone holes separately.
func item(id:String)->Dictionary:
	if book==null or not book.socket_source.has(id) or book.socket_source.weapon_id(id) or not book.addition_source.has(id):return {}
	var r=book.addition_source.row(id)
	return r if not r.is_empty() and id.length()==6 and id.right(1) in ["1","2","3","4"] else {}
func worn(p:Dictionary,id:String)->bool:
	for slot in Gear.SLOTS:
		if Gear.worn(p,slot)==id:return true
	for slot in book.armor.LABEL:
		if book.armor.worn(p,slot)==id:return true
	return false
func preview(p:Dictionary,main:String,donor:String,qty:int)->Dictionary:
	if book==null or not source.current() or cfg.is_empty() or cfg!=config() or not cfg.enabled:return no("本机原灵气资料或配置未就绪。","source")
	if Role.get_role(p).is_empty() or not State.number(p.get("level"),1,100000) or not p.get("inventory") is Dictionary:return no("需要正式有效角色。","profile")
	var a=State.inspect(p)
	if a.is_empty() or not State.valid_material(p,a) or not State.valid_socket_material(p,a) or not State.valid_repair_material(p,a):return no("装备个体或材料账本异常，不重置、不扣除。","ledger")
	var primary=item(main);var auxiliary=item(donor)
	if primary.is_empty() or auxiliary.is_empty() or main.left(3)!=donor.left(3):return no("主、副必须原同类非凡品、非武器，且均在真实装备目录；不借另一类。","type")
	if not State.number(p.inventory.get(main),1,999999) or not State.number(p.inventory.get(donor),1,999999) or qty<1 or qty>int(cfg.max_batch):return no("实际持有数量或本机批量范围不符。","stock")
	if int(p.level)<int(primary.level) or book.addition_source.role_issue(p,main)!="" or not State.usable(p,main,primary):return no("主件须本人可使用且耐久未耗尽。","role")
	for k in ["bound_items","item_locks","locked_items","equipment_bindings"]:
		if p.has(k):
			var r=p[k]
			if not ((r is Array or r is Dictionary) and r.is_empty()):return no("绑定/锁定资料未核，不进行融合。","lock")
	if donor==main:
		# There is exactly one selected main. Remaining plain copies can be
		# consumed; no marked or equipped main is ever destroyed.
		if int(p.inventory[main])<=qty:return no("同ID须保留一件主装备，副件仅为额外普通实物。","main")
	else:
		if a.pieces.has(donor) or worn(p,donor):return no("副装备有独立强化/磨损/封印或已穿，需另选普通副件。","protected")
		if int(p.inventory[donor])<qty:return no("副件数量不足。","stock")
	var piece=a.pieces.get(main,{"uid":a.next,"rank":0,"points":0}).duplicate(true)
	if piece.has("binding"):return no("原规则：绑定装备不可进行灵气融合。","lock")
	if not a.pieces.has(main) and a.next>=1000000000:return no("独立装备UID容量不足。","uid")
	if piece.has("socket") and not book.socket_source.piece_ok(main,piece):return no("主件原孔谱不一致。","socket")
	var track=Source.get_progress(piece);var before=int(track.points);var holes=Source.stage(before)
	if holes>=2:return no("原两孔已齐，本机不做灵气排行或额外属性；不再消耗。","full")
	var rank=int(donor.right(1));var gain=Source.VALUES[rank]
	if qty>ceili(float(Source.SECOND-before)/gain):return no("超过第二孔所需的副件数量，不多吞实物。","over")
	var total=before+qty*gain;var next=mini(total,Source.SECOND);var next_holes=Source.stage(next)
	if next_holes>holes:
		if holes==0:
			piece.socket={"holes":1,"spirit":6000,"gem":""}
			track.opened_mask=int(track.opened_mask)|1
		if next_holes==2:
			piece.socket.holes=2;piece.socket.spirit=24000;piece.socket.gem2=""
			track.opened_mask=int(track.opened_mask)|2
	track.points=next;piece.nimbus=track
	var msg="灵气融合：%s #%d保留，消耗%d件%s普通副件（%s每件+%d），累计%d→%d；%d/2孔。"%[primary.name,piece.uid,qty,auxiliary.name,GRADES[rank],gain,before,next,next_holes]
	if next_holes>holes:msg+=" 已达到原门槛，开启%d个新孔；既有宝石不变。"%[next_holes-holes]
	if total>next:msg+=" 达本机两孔上限，舍弃最后%d溢出点。"%[total-next]
	if donor==main:msg+=" 同ID只消耗额外普通副本，主件实物保留。"
	return {"ok":true,"main":main,"donor":donor,"qty":qty,"uid":int(piece.uid),"piece":piece,"before":before,"after":next,"gain":gain*qty,"overflow":maxi(0,total-next),"old_holes":holes,"holes":next_holes,"message":msg}
func quote(p:Dictionary,main:String,donor:String,qty:int)->Dictionary:
	cancel();var r=preview(p,main,donor,qty)
	if not r.ok:return r
	serial+=1;pending={"token":serial,"snap":p.duplicate(true),"q":r.duplicate(true)};bound=p;r.token=serial;return r
func commit(p:Dictionary,token:int,writer:Callable)->Dictionary:
	if pending.is_empty() or not is_same(bound,p) or pending.token!=token or not writer.is_valid():return no("融合确认已过期。","stale")
	var q=pending.q;var snap=pending.snap;cancel()
	if p!=snap or not source.current(true) or not book.socket_source.item_current(q.main,true) or not book.addition_source.item_current(q.donor,true):return no("原装备资料或本机档改变，副件保留。","stale")
	var again=preview(p,q.main,q.donor,q.qty)
	if not again.ok or again!=q:return no("条件已变化，未消耗。","changed")
	var candidate=p.duplicate(true);var a=State.inspect(candidate)
	if not a.pieces.has(q.main):a.next=int(a.next)+1
	a.pieces[q.main]=q.piece
	var left=int(candidate.inventory[q.donor])-int(q.qty)
	if left<=0:candidate.inventory.erase(q.donor)
	else:candidate.inventory[q.donor]=left
	candidate[State.KEY]=a
	var valid=State.inspect(candidate)
	if valid.is_empty() or not State.valid_material(candidate,valid) or not State.valid_socket_material(candidate,valid) or not State.valid_repair_material(candidate,valid):return no("候选独立物件账本未核，副件保留。","ledger")
	var saved=writer.call(candidate.duplicate(true))
	if not saved is Dictionary or not saved.get("ok",false):return no("写档失败，原灵气与副件保留。","save")
	p.clear();p.merge(candidate,true);return {"ok":true,"message":"已保存，实际副件数量已扣除。"+q.message,"main":q.main}
