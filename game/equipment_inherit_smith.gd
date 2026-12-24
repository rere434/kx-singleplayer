extends RefCounted
const Source=preload("res://game/equipment_inherit_source.gd")
const Refine=preload("res://game/equipment_refine_smith.gd")
const State=preload("res://game/addition_state.gd")
const Iron=preload("res://game/iron_weapon.gd")
const Role=preload("res://game/role_creation.gd")
const BASE="res://rules/equipment_inherit_policy.json"
const OVER="user://equipment_inherit.local.json"
var source=Source.new()
var refine=Refine.new()
var cfg={}
var book
var pending={}
var bound={}
var serial=0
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
	if not v.get("enabled") is bool or not State.number(v.get("local_silver_per_unit"),0,1000000) or v.get("fee_basis") not in ["rank_difference","donor_rank","once"]:return {}
	return v
static func no(s:String,code:="invalid")->Dictionary:return {"ok":false,"message":s,"code":code}
func setup(path:String,b)->bool:
	book=b;cfg=config();cancel()
	return source.load_local(path) and refine.setup(path,b) and not cfg.is_empty()
func cancel():pending={};bound={}
func item(id:String)->Dictionary:return refine.item(id)
func piece_identity(p:Dictionary,id:String,deep:=false)->String:
	# A previously legitimate weapon may now be in the bag. Validate the
	# actual owner's right to equip it using the existing service on a copy,
	# not by changing the real hand or inventing an ownership receipt.
	var q=p
	if book.wear_source.weapon_id(id) and Iron.hand(p)!=id:
		q=p.duplicate(true);q[Iron.KEY]=id
	return refine.eligible_item(q,id,deep)
static func other_fields(p:Dictionary)->Dictionary:
	var q=p.duplicate(true);q.erase("refine");return q
func preview(p:Dictionary,main:String,donor:String)->Dictionary:
	if book==null or not source.current() or not refine.source.current() or cfg.is_empty() or cfg!=config() or not cfg.enabled:return no("本机原传承资料或配置未就绪。","source")
	if Role.get_role(p).is_empty() or not State.number(p.get("gold"),0,1000000000) or not p.get("inventory") is Dictionary:return no("正式角色账本无效。","profile")
	var a=State.inspect(p)
	if a.is_empty() or not State.valid_material(p,a) or not State.valid_socket_material(p,a) or not State.valid_repair_material(p,a) or not State.valid_refine_material(p,a):return no("物件账本异常，不迁移。","ledger")
	if main==donor:return no("需两个不同ID的实际物理件；本机同ID只能选一件标记件，禁止复制。","same")
	if item(main).is_empty() or item(donor).is_empty() or main.left(3)!=donor.left(3):return no("必须同一部位；本机还需同一已核类别（防止未知属性跨类型转换）。","type")
	var valid=piece_identity(p,main)
	if valid!="":return no(valid,"main")
	valid=piece_identity(p,donor)
	if valid!="":return no(valid,"donor")
	for k in ["bound_items","item_locks","locked_items","equipment_bindings"]:
		if p.has(k):
			var v=p[k]
			if not ((v is Dictionary or v is Array) and v.is_empty()):return no("旧绑定或锁定资料未核，不迁移。","lock")
	var d=a.pieces.get(donor,{});var m=a.pieces.get(main,{})
	if m.has("soul_offer") or d.has("soul_offer"):return no("原规则：先选完已付费附灵，再做传承。","pending_soul")
	if d.has("binding"):return no("原规则：绑定（包括待解绑）装备不能做副装备。","bound")
	var rd=d.get("refine",{});var rm=m.get("refine",{})
	if rd.is_empty() or not refine.source.piece_ok(donor,rd) or not refine.source.piece_ok(main,rd):return no("副装备无合格原精炼属性。","donor_refine")
	if not rm.is_empty() and not refine.source.piece_ok(main,rm):return no("主装备原阶资料有变化。","main_refine")
	var before=int(rm.get("rank",0));var after=int(rd.rank)
	if before>=after:return no("主装备精炼必须低于副装备。","rank")
	if not a.pieces.has(main) and a.next>=1000000000:return no("主装备UID容量不足。","uid")
	for field in ["soul_pending","attach_soul_pending"]:
		if p.has(field):return no("原未选择附灵属性须先解决；本机不移除未知记录。","pending_soul")
	var count=after-before if cfg.fee_basis=="rank_difference" else (after if cfg.fee_basis=="donor_rank" else 1)
	var fee=count*int(cfg.local_silver_per_unit)
	if int(p.gold)<fee:return no("本机银两不足（需%d）。"%fee,"funds")
	var uid=int(m.get("uid",a.next))
	var message="传承精炼：%s #%d %d→%d星；%s #%d %d→0星。仅精炼记录覆盖，两个装备与其他增强全保留。扣本机银两%d（以%s计）；原每阶登记%d，币种/公式未完全核实。"%[item(main).name,uid,before,after,item(donor).name,d.uid,after,fee,"阶差" if cfg.fee_basis=="rank_difference" else ("副件阶数" if cfg.fee_basis=="donor_rank" else "一次"),source.fee_rows[after]]
	return {"ok":true,"main":main,"donor":donor,"main_uid":uid,"donor_uid":int(d.uid),"before":before,"after":after,"new_refine":rd.duplicate(true),"fee":fee,"fee_units":count,"message":message}
func quote(p:Dictionary,main:String,donor:String)->Dictionary:
	cancel();var r=preview(p,main,donor)
	if not r.ok:return r
	serial+=1;pending={"token":serial,"snap":p.duplicate(true),"q":r.duplicate(true)};bound=p;r.token=serial;return r
func commit(p:Dictionary,token:int,writer:Callable)->Dictionary:
	if pending.is_empty() or not is_same(bound,p) or pending.token!=token or not writer.is_valid():return no("传承确认已过期。","stale")
	var q=pending.q;var snap=pending.snap;cancel()
	if p!=snap or not source.current(true) or not refine.source.current(true) or piece_identity(p,q.main,true)!="" or piece_identity(p,q.donor,true)!="":return no("原装备、角色或原传承源变化，无扣费。","stale")
	var again=preview(p,q.main,q.donor)
	if not again.ok or again!=q:return no("传承条件变化，无扣费。","changed")
	var c=p.duplicate(true);var a=State.inspect(c)
	var m=a.pieces.get(q.main,{"uid":a.next,"rank":0,"points":0});var d=a.pieces[q.donor]
	if not a.pieces.has(q.main):a.next=int(a.next)+1
	m.refine=q.new_refine.duplicate(true);d.erase("refine")
	# The donor is not consumed. Its physical UID survives even if refine
	# was its only property, represented by zero lost durability.
	if d.size()==3 and int(d.rank)==0 and int(d.points)==0:d.wear=0
	a.pieces[q.main]=m;a.pieces[q.donor]=d;c[State.KEY]=a;c.gold=int(c.gold)-q.fee
	var v=State.inspect(c)
	if v.is_empty() or not State.valid_refine_material(c,v) or not State.valid_material(c,v) or not State.valid_socket_material(c,v) or not State.valid_repair_material(c,v) or c.inventory!=p.inventory:return no("候选实物账本异常，不改变。","ledger")
	var saved=writer.call(c.duplicate(true))
	if not saved is Dictionary or not saved.get("ok",false):return no("写档失败，主副与银两均原样。","save")
	p.clear();p.merge(c,true);return {"ok":true,"message":"已保存："+q.message}
