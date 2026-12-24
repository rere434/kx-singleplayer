extends RefCounted
const Source=preload("res://game/equipment_inherit_source.gd")
const Refine=preload("res://game/equipment_refine_smith.gd")
const State=preload("res://game/addition_state.gd")
const Iron=preload("res://game/iron_weapon.gd")
const Role=preload("res://game/role_creation.gd")
const Attach=preload("res://game/equipment_attach_smith.gd")
const Gear=preload("res://game/accessory_catalog.gd")
const BASE="res://rules/equipment_inherit_policy.json"
const OVER="user://equipment_inherit.local.json"
var source=Source.new()
var refine=Refine.new()
var attach=Attach.new()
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
	if not v.get("enabled") is bool or not State.number(v.get("local_silver_per_unit"),0,1000000) or not State.number(v.get("local_soul_silver"),0,1000000) or v.get("fee_basis") not in ["rank_difference","donor_rank","once"]:return {}
	return v
static func no(s:String,code:="invalid")->Dictionary:return {"ok":false,"message":s,"code":code}
func setup(path:String,b)->bool:
	book=b;cfg=config();cancel();attach=Attach.new()
	return source.load_local(path) and refine.setup(path,b) and not cfg.is_empty()
func cancel():pending={};bound={}
func item(id:String)->Dictionary:return refine.item(id)
func physical_slot(id:String)->String:
	if item(id).is_empty():return ""
	if book.wear_source.weapon_id(id):return "right_hand"
	var slot=Gear.slot_for(id)
	if slot!="":return slot
	if book.armor.rows.has(id):
		var r=book.armor.rows[id]
		slot=str(r.get("slot",""))
		if slot in book.armor.LABEL:return slot
		if id.left(3) in ["131","132","133","134","135"]:return "robe"
	return ""
func attach_ready(deep:=false)->bool:
	if attach.book!=book or attach.source.root!=source.root or not attach.source.current():
		if not attach.setup(source.root,book):return false
	return attach.source.current(deep)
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
func preview(p:Dictionary,main:String,donor:String,do_star:=true,do_soul:=false)->Dictionary:
	if book==null or not source.current() or not refine.source.current() or cfg.is_empty() or cfg!=config() or not cfg.enabled:return no("本机原传承资料或配置未就绪。","source")
	if Role.get_role(p).is_empty() or not State.number(p.get("gold"),0,1000000000) or not p.get("inventory") is Dictionary:return no("正式角色账本无效。","profile")
	var a=State.inspect(p)
	if a.is_empty() or not State.valid_material(p,a) or not State.valid_socket_material(p,a) or not State.valid_repair_material(p,a) or not State.valid_refine_material(p,a):return no("物件账本异常，不迁移。","ledger")
	if not do_star and not do_soul:return no("请至少选择一种传承属性。","selection")
	if main==donor:return no("需两个不同ID的实际物理件；本机同ID只能选一件标记件，禁止复制。","same")
	if physical_slot(main)=="" or physical_slot(main)!=physical_slot(donor):return no("原规则：需要同一部位的两个实际装备。","type")
	if do_star and main.left(3)!=donor.left(3):return no("星级跨类型自适应值未证，本机精炼传承须同一类别；独立附灵传承只需原同部位。","type")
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
	var sd=d.get("soul",{});var sm=m.get("soul",{})
	var before=int(rm.get("rank",0));var after=int(rd.get("rank",0));var units=0;var star_fee=0;var local_soul_fee=0
	var details=PackedStringArray()
	if do_star:
		if rd.is_empty() or not refine.source.piece_ok(donor,rd) or not refine.source.piece_ok(main,rd):return no("副装备无合格原精炼属性。","donor_refine")
		if not rm.is_empty() and not refine.source.piece_ok(main,rm):return no("主装备原阶资料有变化。","main_refine")
		if before>=after:return no("主装备精炼必须低于副装备。","rank")
		units=after-before if cfg.fee_basis=="rank_difference" else (after if cfg.fee_basis=="donor_rank" else 1)
		star_fee=units*int(cfg.local_silver_per_unit)
		details.append("精炼：主%d→%d，副%d→0星，本机银%d（原每阶登记%d）"%[before,after,after,star_fee,source.fee_rows[after]])
	if do_soul:
		if not attach_ready():return no("原附灵材料源暂不可核。","soul_source")
		if sd.is_empty() or not attach.source.piece_ok(sd):return no("副装备无已保存且合格的附灵。","donor_soul")
		if not sm.is_empty() and not attach.source.piece_ok(sm):return no("主装备已附灵记录异常。","main_soul")
		local_soul_fee=int(cfg.local_soul_silver)
		details.append("附灵：主[%s]→[%s]，副附灵清空；本机银%d（原登记%d）"%[Attach.describe(sm),Attach.describe(sd),local_soul_fee,source.soul_fee])
	if not a.pieces.has(main) and a.next>=1000000000:return no("主装备UID容量不足。","uid")
	for field in ["soul_pending","attach_soul_pending"]:
		if p.has(field):return no("原未选择附灵属性须先解决；本机不移除未知记录。","pending_soul")
	var fee=star_fee+local_soul_fee
	if int(p.gold)<fee:return no("本机银两不足（需%d）。"%fee,"funds")
	var uid=int(m.get("uid",a.next))
	var message="传承：%s #%d，副件%s #%d；%s。两个实物和未选属性保留。本机扣%d银（双选则合计），原币种与实际收费算法未完全核实。"%[item(main).name,uid,item(donor).name,d.uid,"；".join(details),fee]
	return {"ok":true,"main":main,"donor":donor,"do_star":do_star,"do_soul":do_soul,"main_uid":uid,"donor_uid":int(d.uid),"before":before,"after":after,"new_refine":rd.duplicate(true) if do_star else {},"new_soul":sd.duplicate(true) if do_soul else {},"old_soul":sm.duplicate(true) if do_soul else {},"fee":fee,"star_fee":star_fee,"soul_fee":local_soul_fee,"fee_units":units,"message":message}
func quote(p:Dictionary,main:String,donor:String,do_star:=true,do_soul:=false)->Dictionary:
	cancel();var r=preview(p,main,donor,do_star,do_soul)
	if not r.ok:return r
	serial+=1;pending={"token":serial,"snap":p.duplicate(true),"q":r.duplicate(true)};bound=p;r.token=serial;return r
func commit(p:Dictionary,token:int,writer:Callable)->Dictionary:
	if pending.is_empty() or not is_same(bound,p) or pending.token!=token or not writer.is_valid():return no("传承确认已过期。","stale")
	var q=pending.q;var snap=pending.snap;cancel()
	if p!=snap or not source.current(true) or (q.do_star and not refine.source.current(true)) or (q.do_soul and not attach_ready(true)) or piece_identity(p,q.main,true)!="" or piece_identity(p,q.donor,true)!="":return no("原装备、角色或原传承源变化，无扣费。","stale")
	var again=preview(p,q.main,q.donor,q.do_star,q.do_soul)
	if not again.ok or again!=q:return no("传承条件变化，无扣费。","changed")
	var c=p.duplicate(true);var a=State.inspect(c)
	var m=a.pieces.get(q.main,{"uid":a.next,"rank":0,"points":0});var d=a.pieces[q.donor]
	if not a.pieces.has(q.main):a.next=int(a.next)+1
	if q.do_star:
		m.refine=q.new_refine.duplicate(true);d.erase("refine")
	if q.do_soul:
		m.soul=q.new_soul.duplicate(true);d.erase("soul")
	# The donor is not consumed. Its physical UID survives even if refine
	# was its only property, represented by zero lost durability.
	if d.size()==3 and int(d.rank)==0 and int(d.points)==0:d.wear=0
	a.pieces[q.main]=m;a.pieces[q.donor]=d;c[State.KEY]=a;c.gold=int(c.gold)-q.fee
	var v=State.inspect(c)
	if v.is_empty() or not State.valid_refine_material(c,v) or not State.valid_material(c,v) or not State.valid_socket_material(c,v) or not State.valid_repair_material(c,v) or not State.valid_dragon_material(c,v) or not State.valid_attach_basic(c,v) or c.inventory!=p.inventory:return no("候选实物账本异常，不改变。","ledger")
	var saved=writer.call(c.duplicate(true))
	if not saved is Dictionary or not saved.get("ok",false):return no("写档失败，主副与银两均原样。","save")
	p.clear();p.merge(c,true);return {"ok":true,"message":"已保存："+q.message}
