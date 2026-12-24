extends RefCounted
const Source=preload("res://game/equipment_high_add_source.gd")
const State=preload("res://game/addition_state.gd")
const Role=preload("res://game/role_creation.gd")
const Iron=preload("res://game/iron_weapon.gd")
const Seal=preload("res://game/equipment_seal_smith.gd")
const Gear=preload("res://game/accessory_catalog.gd")
const BASE="res://rules/equipment_high_add_policy.json"
const OVER="user://equipment_high_add.local.json"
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
		var d=JSON.parse_string(f.get_as_text())
		if not d is Dictionary:return {}
		for k in d:
			if not v.has(k):return {}
			if k=="local_base_bp":
				if not d[k] is Dictionary:return {}
				for key in d[k]:
					if not v[k].has(key):return {}
					v[k][key]=d[k][key]
			else:v[k]=d[k]
	if not v.get("enabled") is bool or not State.number(v.get("purification_seconds"),1,2592000) or not State.number(v.get("attempt_silver_multiplier"),0,100) or not State.number(v.get("clear_silver"),0,1000000) or not v.get("local_base_bp") is Dictionary or v.local_base_bp.size()!=2:return {}
	for rank in ["12","13"]:
		if not State.number(v.local_base_bp.get(rank),0,10000):return {}
	return v
static func now()->int:return int(Time.get_unix_time_from_system())
static func no(s:String,code:="invalid")->Dictionary:return {"ok":false,"message":s,"code":code}
static func ensure_source(b,path:String,deep:=false)->bool:
	if b.high_add_source.root!=path or not b.high_add_source.current():
		b.high_add_source=Source.new()
		if not b.high_add_source.load_local(path):return false
	return b.high_add_source.current(deep)
func setup(path:String,b)->bool:
	book=b;cfg=config();cancel()
	if not ensure_source(b,path):return false
	source=book.high_add_source
	return not cfg.is_empty() and b.addition_source.root==path and b.addition_source.current()
func cancel():pending={};bound={}
func item(id:String)->Dictionary:return book.addition_source.row(id) if book!=null and book.addition_source.has(id) else {}
func gate(p:Dictionary,id:String,deep:=false)->String:
	var r=item(id)
	if r.is_empty() or not State.number(p.get("inventory",{}).get(id),1,999999) or int(p.get("level",0))<int(r.level):return "须实际持有本人等级可穿且原谱已核装备。"
	if deep and not book.addition_source.item_current(id,true):return "原装备证据变化。"
	if not State.usable(p,id,r):return "原规则：完全损坏装备不可合成。"
	var q=p
	if book.addition_source.weapon_rows.has(id) and Iron.hand(p)!=id:
		q=p.duplicate(true);q[Iron.KEY]=id
	return book.addition_source.role_issue(q,id,deep)
func worn(p:Dictionary,id:String)->bool:
	for pair in Seal.equipped_items(p,book,false):
		if pair[0]==id:return true
	return false
static func protected_donor(piece:Dictionary)->String:
	for key in ["binding","dragon","seal","socket","nimbus","refine","soul","soul_offer"]:
		if piece.has(key):return "原副装备将永久消耗，禁止吞已绑定/龙魂或其他重要独立增强。"
	var x=piece.get("advanced_add",{})
	if int(x.get("failures",0))>0:return "副件有积累祈祷/净化记录，本机保守不吞。"
	return ""
static func track(piece:Dictionary)->Dictionary:
	return piece.get("advanced_add",{"schema":1,"stage":int(piece.rank),"failures":0,"issued":0,"until":0,"promotion":{}})
## "stored:UID" is an explicitly selected unworn object; a bag type is the old, separate namespace.
## No extra inventory row, item-ID alias, or fabricated copy is ever introduced into the candidate save.
func donor_info(p:Dictionary,ref:String)->Dictionary:
	if ref.begins_with("stored:"):
		var k=ref.trim_prefix("stored:");var side=preload("res://game/paired_reserve.gd").inspect(p)
		if not k.is_valid_int() or str(int(k))!=k or side.is_empty() or not side.pieces.has(k):return {}
		var v=side.pieces[k]
		if not v.has("mark"):return {}
		return {"id":v.id,"uid":int(v.uid),"mark":v.mark,"stored":k,"worn":k in side.slots.values()}
	var r=State.record(p,ref)
	return {"id":ref,"uid":int(r.uid),"mark":r,"stored":"","worn":worn(p,ref)} if not r.is_empty() else {}
func donor_gate(p:Dictionary,data:Dictionary,deep:bool)->String:
	if data.is_empty():return "未选到确实存在的副装备UID。"
	if data.stored=="":return gate(p,data.id,deep)
	if not preload("res://game/paired_reserve.gd").cfg().get("enabled",false):return "独立副件参与高级合成未启用，可卸回后使用原背包流程。"
	var r=preload("res://game/paired_reserve.gd").facts(book,data.id,deep)
	if r.is_empty() or int(p.level)<int(r.row.usRequiredLevel) or int(data.mark.get("wear",0))>=int(r.max):return "该独立副件的原行、本人等级或耐久未核。"
	return preload("res://game/paired_mark_adapter.gd").native_issue(p,book,data.id,data.mark,deep)
func preview(p:Dictionary,op:String,main:String,donor_ref:="")->Dictionary:
	if book==null or not source.current() or not book.addition_source.current() or cfg.is_empty() or cfg!=config() or not cfg.enabled:return no("本机原高级追加资料或配置未就绪。","source")
	if Role.get_role(p).is_empty() or not State.number(p.get("gold"),0,1000000000):return no("需要有效正式角色。","profile")
	var a=State.inspect(p);var at=now()
	if p.has(preload("res://game/paired_reserve.gd").KEY) and preload("res://game/paired_reserve.gd").inspect(p).is_empty():return no("独立实物账本异常，未消耗。","ledger")
	if a.is_empty() or not State.number(at,1,4102444800) or not State.valid_material(p,a) or not State.valid_socket_material(p,a) or not State.valid_repair_material(p,a) or not State.valid_dragon_material(p,a) or not State.valid_attach_basic(p,a):return no("原实物或本机时间账本异常。","ledger")
	var err=gate(p,main)
	if err!="":return no(err,"main")
	var m=a.pieces.get(main,{})
	if m.is_empty() or not book.addition_source.supports_piece(main,m) or int(m.rank)<12 or int(m.points)!=0:return no("主件须实际已到普通+12且无未完成进度。","rank")
	var rank=int(m.rank);var x=track(m);var maximum=source.limit(main)
	if maximum<rank or (m.has("advanced_add") and not source.piece_ok(main,m)):return no("现有高级原限制或祈祷来源不吻合。","rank")
	if op=="clear":
		if int(x.until)<=at:return no("当前无未到期净化时间。","time")
		var cost=int(cfg.clear_silver)
		if int(p.gold)<cost:return no("本机银两不足，仍可自然等待。","funds")
		return {"ok":true,"op":op,"main":main,"donor":"","uid":int(m.uid),"stage":rank,"fee":cost,"deadline":int(x.until),"message":"本机消耗%d银清除该物件净化等待，已有祈祷%d次保留；原仅证可以使用灵石清除，实际清除定价未完整核。"%[cost,x.failures]}
	if op!="fuse":return no("未知高级追加操作。")
	if rank>=maximum or rank>=State.HIGH_MAX or not item(main).bonus.has(str(rank+1)):return no("当前5670原实物限制+%d，无下一实际可核阶，不继续合成。"%maximum,"max")
	if int(x.until)>at:return no("主件在净化，至%s UTC；可等或明确本机付费清除。"%Time.get_datetime_string_from_unix_time(int(x.until),true),"purify")
	var info=donor_info(p,donor_ref)
	if info.is_empty():return no("请选择另一件确实存在的同类型实物。","type")
	var donor=str(info.id)
	if int(m.uid)==int(info.uid) or main.left(3)!=donor.left(3):return no("原要求同类型，不能拿同一个实物号当主件和副件。","type")
	err=donor_gate(p,info,false)
	if err!="":return no(err,"donor")
	if info.worn:return no("本机防误吞：先卸下副件，保留实际背包物件。","worn")
	var d=info.mark
	if d.is_empty() or int(d.rank)!=rank or int(d.points)!=0 or not book.addition_source.supports_piece(donor,d) or source.limit(donor)<rank or (d.has("advanced_add") and not source.piece_ok(donor,d)):return no("副装备原追加等级须相同。","donor_rank")
	if m.has("binding") or d.has("binding"):return no("原规则：绑定装备不能高级合成。","bound")
	if m.has("soul_offer"):return no("本机先选完主件现有付费附灵，保护待选记录。","pending")
	var lock=protected_donor(d)
	if lock!="":return no(lock,"protected")
	for k in ["bound_items","item_locks","locked_items","equipment_bindings"]:
		if p.has(k):
			var unknown=p[k]
			if not ((unknown is Array or unknown is Dictionary) and unknown.is_empty()):return no("未核旧锁定状态，不消耗。","lock")
	var row=source.bond(rank,int(x.failures))
	if row.is_empty():return no("原祈祷表未核。","bond")
	var chance=mini(10000,int(cfg.local_base_bp[str(rank)])+int(row.bonus_percent)*100);var fee=int(row.original_spirit_fee)*int(cfg.attempt_silver_multiplier)
	var seconds=int(cfg.purification_seconds)
	if at+seconds>4102444800 or int(p.gold)<fee:return no("本机银两不足或时间超限。","funds")
	var msg="主%s #%d +%d；副%s #%d +%d。成功升+%d并消耗一个副件，失败两件原样、主进入%d秒本机净化、祈祷增加。原祈祷%s：额外%d%%，本机基础%.2f%%，合计%.2f%%。原费登记%d灵石，本机尝试扣%d银（具体原收费逻辑未全部核）。"%[item(main).name,m.uid,rank,item(donor).name,d.uid,rank,rank+1,seconds,row.name,row.bonus_percent,float(cfg.local_base_bp[str(rank)])/100.,chance/100.,row.original_spirit_fee,fee]
	return {"ok":true,"op":op,"main":main,"donor":donor,"donor_ref":donor_ref,"stored":info.stored,"uid":int(m.uid),"donor_uid":int(d.uid),"stage":rank,"chance_bp":chance,"fee":fee,"wait_seconds":seconds,"failures":int(x.failures),"raw_bond":row.duplicate(),"message":msg}
func quote(p:Dictionary,op:String,main:String,donor:="")->Dictionary:
	cancel();var q=preview(p,op,main,donor)
	if not q.ok:return q
	serial+=1;pending={"token":serial,"snap":p.duplicate(true),"q":q.duplicate(true)};bound=p;q.token=serial;return q
func commit(p:Dictionary,t:int,writer:Callable)->Dictionary:
	if pending.is_empty() or not is_same(bound,p) or pending.token!=t or not writer.is_valid():return no("确认已过期。","stale")
	var q=pending.q;var snap=pending.snap;cancel()
	if p!=snap or not source.current(true) or not book.addition_source.current(true) or gate(p,q.main,true)!="" or (q.donor!="" and donor_gate(p,donor_info(p,q.donor_ref),true)!=""):return no("原装备或角色发生变化，未扣。","stale")
	var again=preview(p,q.op,q.main,q.get("donor_ref",q.donor))
	if not again.ok or again!=q:return no("条件变化，未消耗。","changed")
	var c=p.duplicate(true);var a=State.inspect(c);var m=a.pieces[q.main];var x=track(m).duplicate(true);var at=now()
	c.gold=int(c.gold)-int(q.fee);var success=true;var msg=""
	if q.op=="clear":
		x.issued=0;x.until=0;m.advanced_add=x
		msg="实际净化已清除，保留%d次祈祷。"%x.failures
	else:
		success=rng.randi_range(0,9999)<int(q.chance_bp)
		if success:
			m.rank=int(q.stage)+1;m.points=0
			m.advanced_add={"schema":1,"stage":int(m.rank),"failures":0,"issued":0,"until":0,"promotion":{"from_rank":int(q.stage),"prior_failures":int(q.failures),"donor_id":q.donor,"donor_uid":int(q.donor_uid),"bond_sha":q.raw_bond.sha}}
			if q.stored!="":
				var key=preload("res://game/paired_reserve.gd").KEY
				var left=c[key].pieces
				if not left.has(q.stored) or int(left[q.stored].uid)!=int(q.donor_uid):return no("所选独立副件已不在，未消耗。","ledger")
				left.erase(q.stored)
			else:
				var n=int(c.inventory[q.donor])-1
				if n==0:c.inventory.erase(q.donor)
				else:c.inventory[q.donor]=n
				a.pieces.erase(q.donor)
			msg="真实合成成功：主件+%d，消耗原副件 #%d。"%[m.rank,q.donor_uid]
		else:
			x.failures=mini(1000000,int(x.failures)+1);x.issued=at;x.until=at+int(q.wait_seconds);m.advanced_add=x
			var next=source.bond(int(m.rank),int(x.failures))
			msg="合成未成功，副件完整保留；%s祈祷，第%d次，原下次加成%d%%，净化至%s UTC。"%[next.name,x.failures,next.bonus_percent,Time.get_datetime_string_from_unix_time(int(x.until),true)]
	a.pieces[q.main]=m;c[State.KEY]=a
	var v=State.inspect(c)
	if c.has(preload("res://game/paired_reserve.gd").KEY) and preload("res://game/paired_reserve.gd").inspect(c).is_empty():return no("独立物件检查不通过，未重置任何装备。","ledger")
	if v.is_empty() or not State.valid_material(c,v) or not State.valid_socket_material(c,v) or not State.valid_repair_material(c,v) or not State.valid_dragon_material(c,v) or not State.valid_attach_basic(c,v) or not source.piece_ok(q.main,m) or not book.addition_source.supports_piece(q.main,m):return no("候选独立装备账本未核，未改变。","ledger")
	var saved=writer.call(c.duplicate(true))
	if not saved is Dictionary or not saved.get("ok",false):return no("真实写档失败，银两/装备/祈祷均不变。","save")
	p.clear();p.merge(c,true);return {"ok":true,"success":success,"message":"已保存："+msg}
static func battle_issue(p:Dictionary,b)->String:
	var a=State.inspect(p)
	if a.is_empty():return "高级追加账本异常。"
	for pair in Seal.equipped_items(p,b,false):
		var piece=a.pieces.get(pair[0],{})
		if not piece.has("advanced_add"):continue
		if pair[1].is_empty() or not ensure_source(b,b.addition_source.root,true) or not b.high_add_source.piece_ok(pair[0],piece) or not b.addition_source.supports_piece(pair[0],piece):return "实际已穿高追加或祈祷来源未核，不静默降阶。"
	return ""
static func active_set(p:Dictionary,b)->Dictionary:
	var out={"hp":0,"mp":0,"atk":0,"def":0,"spd":0,"battle_power":0,"sets":{}};var a=State.inspect(p)
	if a.is_empty():return out
	var counts={13:0,14:0};var used={}
	for pair in Seal.equipped_items(p,b):
		var id=pair[0];var item_=pair[1];var piece=a.pieces.get(id,{})
		var rank=int(piece.get("rank",0))
		if rank<13 or item_.is_empty() or used.has(int(piece.uid)) or not State.usable(p,id,item_) or not State.number(p.inventory.get(id),1,999999) or int(p.level)<int(item_.get("level",item_.get("usRequiredLevel",100000))) or not b.high_add_source.piece_ok(id,piece) or not b.addition_source.supports_piece(id,piece):continue
		used[int(piece.uid)]=true
		for n in counts:
			if rank>=n:counts[n]+=1
	for pair in preload("res://game/paired_reserve.gd").pairs(p,b.catalog.items):
		var v=pair[0];var id=v.id;var piece=v.get("mark",{});var rank=int(piece.get("rank",0))
		if rank<13 or used.has(int(v.uid)) or not b.high_add_source.piece_ok(id,piece) or not b.addition_source.supports_piece(id,piece):continue
		used[int(v.uid)]=true
		for n in counts:
			if rank>=n:counts[n]+=1
	for n in counts:
		var k=str(n)+"/"+str(counts[n]);var row=b.high_add_source.sets.get(k,{})
		if row.is_empty():continue
		for i in 5:out[Source.STAT_NAMES[i]]+=int(row.stats[i])
		out.battle_power+=int(row.battle_power);out.sets[n]={"name":Source.SET_NAMES[n],"count":counts[n],"stats":row.stats.duplicate(),"battle_power":row.battle_power}
	return out
