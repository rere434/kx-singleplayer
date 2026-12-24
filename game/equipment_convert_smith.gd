extends RefCounted
const Source=preload("res://game/equipment_convert_source.gd")
const State=preload("res://game/addition_state.gd")
const Role=preload("res://game/role_creation.gd")
const Gear=preload("res://game/accessory_catalog.gd")
const Donor=preload("res://game/addition_donor.gd")
const Refine=preload("res://game/equipment_refine_smith.gd")
const Dragon=preload("res://game/equipment_dragon_smith.gd")
const Attach=preload("res://game/equipment_attach_smith.gd")
const BASE="res://rules/equipment_convert_policy.json"
const OVER="user://equipment_convert.local.json"
var book
var source=Source.new()
var cfg={}
var pending={}
var bound={}
var serial=0
static func config()->Dictionary:
	var a=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not a is Dictionary:return {}
	if FileAccess.file_exists(OVER):
		var f=FileAccess.open(OVER,FileAccess.READ)
		if f==null or f.get_length()>4096:return {}
		var patch=JSON.parse_string(f.get_as_text())
		if not patch is Dictionary:return {}
		for k in patch:
			if not a.has(k):return {}
			a[k]=patch[k]
	if not a.get("enabled") is bool or not State.number(a.get("stone_silver"),1,1000000) or not State.number(a.get("convert_silver"),0,1000000) or not State.number(a.get("maximum_rank_after"),9,12) or not a.get("reset_partial") is bool or not a.get("retarget_refine") is bool or not a.get("allow_native_ring_variant") is bool:return {}
	return a
static func no(s:String,code:="invalid")->Dictionary:return {"ok":false,"message":s,"code":code}
func setup(path:String,b)->bool:
	book=b;cfg=config();cancel();source=Source.new()
	return source.load_local(path) and not cfg.is_empty() and book.addition_source.root==path and book.addition_source.current()
func cancel():pending={};bound={}
func item(id:String)->Dictionary:
	if book==null or not book.addition_source.has(id) or not book.wear_source.has(id) or not book.socket_source.has(id) or not book.quality_source.supports(id):return {}
	return book.addition_source.row(id)
## Read-only label for a bag icon. Rendering a previously indexed name never
## enables a conversion. Preview/commit still verify both underlying items.
func display_name(id:String,fallback:String)->String:
	if book==null or book.addition_source==null or id=="":return fallback
	return str(book.addition_source.row(id).get("name",fallback))
func live_pair(id:String)->String:
	var dest=str(source.rows.get(id,""))
	if dest=="" or (dest.left(3)=="141" and not cfg.get("allow_native_ring_variant",false)):return ""
	var a=item(id);var b=item(dest)
	if a.is_empty() or b.is_empty():return ""
	if book.armor.rows.has(id):
		if not book.armor.rows.has(dest) or book.armor.rows[id].slot!=book.armor.rows[dest].slot:return ""
	elif not book.catalog.items.has(id) or not book.catalog.items.has(dest) or Gear.slot_for(id)=="" or Gear.slot_for(id)!=Gear.slot_for(dest):return ""
	if int(a.level)!=int(b.level):return ""
	return dest
func deep_items(id:String,dest:String)->bool:
	return dest!="" and live_pair(id)==dest and book.socket_source.current(true) and book.wear_source.current(true) and book.addition_source.item_current(id,true) and book.addition_source.item_current(dest,true) and book.wear_source.item_current(id,true) and book.wear_source.item_current(dest,true) and book.socket_source.item_current(id,true) and book.socket_source.item_current(dest,true) and book.quality_source.entry_current(id,true) and book.quality_source.entry_current(dest,true)
func candidate_record(p:Dictionary,id:String,dest:String,m:Dictionary,deep:=false)->Dictionary:
	if m.has("seal"):return no("原规则：已封印幻兽/首领须先释魂才能兑换。","seal")
	if m.has("advanced_add") or int(m.rank)>State.NORMAL_MAX:return no("本机保护不可重建跨属性的高级晋升/祈祷证据；当前仅开放可验证普通+9至+12兑换。","advanced")
	if m.has("soul_offer"):return no("先选择已付费附灵候选；绝不丢弃。","pending")
	if not book.addition_source.supports_piece(id,m) or not book.socket_source.piece_ok(id,m) or not book.socket_source.piece_ok(dest,m):return no("现有追加、孔或实际宝石不能原样用于目标属性；不拆、不吞。","gem")
	if m.has("wear") and int(m.wear)>=mini(State.wear_cap(book.wear_source.row(id)),State.wear_cap(book.wear_source.row(dest))):return no("先修理实物；不利用兑换恢复耐久。","wear")
	if m.has("dragon") and (not Dragon.ensure_source(book,source.root,deep) or not book.dragon_source.piece_ok(m.dragon)):return no("原龙魂身份缺证；不消费。","dragon")
	if m.has("soul") and (not Attach.ensure_source(book,source.root,deep) or not book.attach_source.piece_ok(m.soul)):return no("原附灵身份缺证；不消费。","soul")
	var out=m.duplicate(true)
	var rk=mini(int(m.rank),int(cfg.maximum_rank_after))
	var pt=0 if rk<int(m.rank) or cfg.reset_partial else int(m.points)
	out.rank=rk;out.points=pt
	if not book.addition_source.supports_piece(dest,out):return no("目标原追加阶或进度缺证；不消耗。","new_rank")
	var lost=int(book.addition_source.contributions.get(str(int(m.rank)),0))+int(m.points)-int(book.addition_source.contributions.get(str(rk),0))-pt
	if lost<0:return no("原累计值异常。","rank")
	var refine_change=""
	if m.has("refine"):
		if not Refine.ensure_source(book,source.root,deep) or not book.refine_source.piece_ok(id,m.refine):return no("原精炼星/数据来源缺证。","refine")
		if not book.refine_source.piece_ok(dest,m.refine):
			if not cfg.retarget_refine:return no("目标属性不同，当前本机未授权精炼换属性，原件不变。","refine")
			var stat=book.refine_source.stat_for(dest);var policy=Refine.config()
			if policy.is_empty() or not policy.columns.has(stat):return no("目标精炼实际属性映射未核。","refine")
			var fresh=book.refine_source.effect(int(m.refine.rank),stat,int(policy.columns[stat]))
			if fresh.is_empty() or not book.refine_source.piece_ok(dest,fresh):return no("目标精炼原阶缺证；不转。","refine")
			out.refine=fresh
			refine_change="；保留%d原精炼星，按本机已核列重新解释为%s%d（原换属性后精炼处理未证），旧%s%d"%[m.refine.rank,Refine.NAMES[stat],fresh.value,Refine.NAMES[m.refine.stat],m.refine.value]
	return {"ok":true,"piece":out,"lost":lost,"refine_change":refine_change}
func preview(p:Dictionary,op:String,id:String="",deep:=false)->Dictionary:
	if book==null or not source.current(deep) or cfg.is_empty() or cfg!=config() or not cfg.enabled:return no("本机原兑换表或配置失效。","source")
	if Role.get_role(p).is_empty() or not State.number(p.get("gold"),0,1000000000) or not State.number(p.get("level"),1,100000) or not p.get("inventory") is Dictionary:return no("需要正式有效人物与背包。","profile")
	var a=State.inspect(p);var n=p.inventory.get(Source.MATERIAL,0)
	if not Donor.ledger_ok(p,a) or not State.number(n,0,999999):return no("实物/材料账本异常。","ledger")
	if op=="buy":
		if n>=999999 or p.gold<int(cfg.stone_silver):return no("本机银两不足或易元石库存满。","funds")
		return {"ok":true,"message":"购买原易元石一枚，本机%d银（原单价未核）。"%cfg.stone_silver,"op":op,"id":Source.MATERIAL,"fee":int(cfg.stone_silver)}
	if op!="convert":return no("未知操作。")
	if str(source.rows.get(id,"")).left(3)=="141" and not cfg.allow_native_ring_variant:return no("已关闭这类戒指的5670属性解释；已有的仍可穿戴和反换。","disabled_ring")
	var dest=live_pair(id)
	if dest=="" or (deep and not deep_items(id,dest)):return no("该真实原兑换边两端还没有完整已核可穿、原追加/孔和耐久来源，不兑换。","route")
	if not State.number(p.inventory.get(id),1,999999) or not State.number(p.inventory.get(dest,0),0,999998) or int(p.level)<int(item(id).level) or not id.ends_with("4"):return no("需要持有、等级可穿、原要求极品装备及可用目标库存。","item")
	if State.move_issue(p,id,dest)!="":return no(State.move_issue(p,id,dest),"collision")
	var m=a.pieces.get(id,{})
	if m.is_empty() or int(m.rank)<int(source.requirement.Addition) or int(m.get("socket",{}).get("holes",0))<int(source.requirement.HoleAmount):return no("原要求极品、+9以上、至少一孔。","requirement")
	if not State.usable(p,id,item(id)) or book.addition_source.role_issue(p,id,deep)!="" or book.addition_source.role_issue(p,dest,deep)!="":return no("原体形/职业、当前耐久或目标身份不合法。","role")
	for k in ["bound_items","item_locks","locked_items","equipment_bindings"]:
		if p.has(k):
			var old=p[k]
			if not ((old is Dictionary or old is Array) and old.is_empty()):return no("存在未核旧锁定，不消费。","lock")
	var marked=candidate_record(p,id,dest,m,deep)
	if not marked.ok:return marked
	var armor=book.armor.rows.has(id);var slot=str(book.armor.rows[id].slot) if armor else Gear.slot_for(id)
	var slots=p.get("armor_worn_v1",{}) if armor else p.get("equipment_slots",{})
	if not slots is Dictionary:return no("实际装备槽异常。","slot")
	var worn=p.get("equipped","") if not armor and slot=="charm" else slots.get(slot,"")
	if not worn is String or worn==dest or (worn!="" and (not Gear.owned(p,worn) or (book.armor.worn(p,slot)!=worn if armor else Gear.worn(p,slot)!=worn))):return no("目标同ID普通件正在穿戴，或装备槽不一致；先卸下。","slot")
	var fee=int(cfg.convert_silver)
	if n<1:return no("请先取得一枚原易元石2002472（本机补给入口）。","material")
	if int(p.gold)<fee:return no("本机银两不足。","funds")
	var next=marked.piece
	var msg="原许可%s→%s，同一个物理UID #%d，消耗一枚易元石与本机%d银；原实际槽、品级、耐久、孔及可核增强保留。"%[item(id).name,item(dest).name,m.uid,fee]+(" +%d/%d点保持。"%[next.rank,next.points] if int(marked.lost)==0 else "本机配置降为+%d/%d点，将明确损失%d追加点（原有降阶提示、具体原公式未证）。"%[next.rank,next.points,marked.lost])+str(marked.refine_change)
	if id.left(3)=="141" or dest.left(3)=="141":msg+="；此类戒指旧分类名为法力，本机按5670两张原数值表解读为敏捷，不给法力。"
	return {"ok":true,"op":op,"id":id,"dest":dest,"slot":slot,"worn":worn,"armor":armor,"piece":next,"fee":fee,"lost":marked.lost,"message":msg}
func quote(p:Dictionary,op:String,id:="")->Dictionary:
	cancel();var q=preview(p,op,id)
	if not q.ok:return q
	serial+=1;pending={"q":q.duplicate(true),"snapshot":p.duplicate(true),"token":serial};bound=p;q.token=serial;return q
func commit(p:Dictionary,token:int,writer:Callable)->Dictionary:
	if pending.is_empty() or token!=pending.token or not is_same(bound,p) or not writer.is_valid():return no("确认已失效。","stale")
	var q=pending.q;var before=pending.snapshot;cancel()
	if p!=before:return no("本机档变化，未消费。","stale")
	var again=preview(p,q.op,q.id,true)
	if not again.ok or again!=q:return no("原资料、参数或实物条件变化，未消费。","changed")
	var x=p.duplicate(true);x.gold=int(x.gold)-int(q.fee)
	if q.op=="buy":x.inventory[Source.MATERIAL]=int(x.inventory.get(Source.MATERIAL,0))+1
	else:
		var a=State.inspect(x);a.pieces.erase(q.id);a.pieces[q.dest]=q.piece
		for id in [q.id,Source.MATERIAL]:
			var n=int(x.inventory[id])-1
			if n==0:x.inventory.erase(id)
			else:x.inventory[id]=n
		x.inventory[q.dest]=int(x.inventory.get(q.dest,0))+1;x[State.KEY]=a
		if q.worn==q.id:
			if q.armor:
				x.armor_worn_v1[q.slot]=q.dest
				if book.armor.worn(x,q.slot)!=q.dest:return no("目标现有原防具不可佩戴，未改。","slot")
			elif not Gear.change(x,q.slot,q.dest):return no("目标饰品不能佩戴。","slot")
	if not Donor.ledger_ok(x,State.inspect(x)):return no("候选实物账本异常，未支付。","ledger")
	var out=writer.call(x.duplicate(true))
	if not out is Dictionary or not out.get("ok",false):return no("写档失败；原装备、材料与费用保持。","save")
	p.clear();p.merge(x,true);return {"ok":true,"message":"已保存："+q.message,"dest":q.get("dest","")}
