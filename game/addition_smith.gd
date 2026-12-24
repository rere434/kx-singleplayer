extends RefCounted
const Source=preload("res://game/addition_source.gd")
const State=preload("res://game/addition_state.gd")
const Role=preload("res://game/role_creation.gd")
const Donor=preload("res://game/addition_donor.gd")
const BASE="res://rules/addition_policy.json"
const LOCAL="user://equipment_addition.local.json"
var facts=Source.new()
var donor_source=Donor.new()
var policy={}
var pending={}
var bound:Dictionary={}
var serial=0
static func config()->Dictionary:
	var a=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not a is Dictionary:return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if f==null or f.get_length()>4096:return {}
		var patch=JSON.parse_string(f.get_as_text())
		if not patch is Dictionary:return {}
		for k in patch:
			if not a.has(k):return {}
			if k=="tier_prices":
				if not a[k] is Dictionary or not patch[k] is Dictionary:return {}
				for rank in patch[k]:
					if not a[k].has(rank):return {}
					a[k][rank]=patch[k][rank]
			else:a[k]=patch[k]
	if not a.get("enabled") is bool or not a.get("donor_enabled") is bool or not a.get("donor_allow_top_quality") is bool or not a.get("donor_historical_rank_limit") is bool or not State.number(a.get("donor_silver"),0,1000000) or not State.number(a.get("pack_silver"),1,1000000) or not State.number(a.get("points_per_stone"),1,20) or not State.number(a.get("grade8_points_override"),0,144000) or not State.number(a.get("max_rank"),1,State.NORMAL_MAX) or not a.get("tier_prices") is Dictionary or a.tier_prices.size()!=10:return {}
	for rank in range(2,12):
		if not State.number(a.tier_prices.get(str(rank)),1,1000000):return {}
	return a
static func no(msg:String,code:String="invalid")->Dictionary:return {"ok":false,"message":msg,"code":code}
func setup(path:String,proof=null)->bool:
	cancel();policy=config();donor_source=Donor.new()
	if proof!=null and proof.root==path and proof.current() and proof.review_current():facts=proof;return true
	facts=Source.new();return facts.load_local(path)
func cancel():
	pending={};bound={}
func price(rank:int)->int:
	return int(policy.get("pack_silver",0)) if rank==1 else int(policy.get("tier_prices",{}).get(str(rank),0))
func stone_points(rank:int)->int:
	return points_for(policy,facts,rank)
static func points_for(cfg:Dictionary,source,rank:int)->int:
	if rank==8 and source!=null and source.material_tiers.has("8") and int(cfg.get("grade8_points_override",0))>0:return int(cfg.grade8_points_override)
	return int(cfg.get("points_per_stone",0)) if rank==1 else int(source.material_tiers.get(str(rank),{}).get("points",0))
func preview(p:Dictionary,op:String,id:String="",material_rank:int=1,donor_id:String="")->Dictionary:
	if not facts.current() or policy.is_empty() or policy!=config() or not policy.enabled:return no("原追加表或本机策略未就绪。","source")
	if Role.get_role(p).is_empty() or not State.number(p.get("gold"),0,1000000000) or not State.number(p.get("level"),1,100000):return no("需要正式有效人物。","profile")
	var a=State.inspect(p)
	if not State.valid_material(p,a):return no("追加材料或个体凭据异常；不自动重设旧库存。","stock")
	if op=="donor":
		if not donor_source.current(facts.root) and not donor_source.load_local(facts.root):return no("普通副件原提示证据缺失。","source")
		return Donor.preview(p,id,donor_id,policy,facts)
	if not facts.tier_current(material_rank):return no("该级补天石礼包、累计值或原物品来源未核。","tier")
	var pack_qty=State.material_quantity(a,"packs",material_rank);var stone_qty=State.material_quantity(a,"stones",material_rank)
	var pts_added=stone_points(material_rank);var pack_id=State.pack_id(material_rank)
	var msg="";var fee=0;var result={};var overflow=0
	if op=="buy":
		fee=price(material_rank)
		if fee<1 or int(p.gold)<fee or pack_qty>=999999:return no("银两不足或此级礼包已满。","money")
		msg="本机采购 +%d补天石礼包一份，扣%d银；不是灵石原价。"%[material_rank,fee]
	elif op=="open":
		if pack_qty<1 or State.total_stones(a)>=999999:return no("需真实采购的该级礼包，或石头库存已满。","pack")
		msg="消耗一份+%d礼包，取得有独立+%d凭据的补天石一枚，不多发。"%[material_rank,material_rank]
	elif op=="add":
		if id.begins_with("570") and (not facts.dagger_review_enabled or not facts.review_current()):return no("罗刹匕首普通追加的本机审阅开关已关闭或改变；重新载入原资料。原UID与已得追加记录不移除。","review")
		if not facts.has(id) or not State.number(p.inventory.get(id),1,999999) or int(p.level)<int(facts.row(id).level):return no("请选择持有且可穿戴的已核装备。","item")
		var gate=facts.role_issue(p,id)
		if gate!="":return no(gate,"role")
		if not State.usable(p,id,facts.row(id)):return no("装备耐久已耗尽；先特殊修理。","durability")
		if stone_qty<1:return no("先购礼包并开出一枚有独立+%d凭据的补天石。"%material_rank,"gem")
		for k in ["bound_items","item_locks","locked_items","equipment_bindings"]:
			if p.has(k):
				var rec=p[k]
				if not ((rec is Dictionary or rec is Array) and rec.is_empty()):return no("存在未核绑定或锁定状态；不消耗材料。","lock")
		var old=a.pieces.get(id,{"uid":a.next,"rank":0,"points":0})
		var rank=int(old.rank);var pts=int(old.points)
		if rank>=int(policy.max_rank):return no("已达本机普通追加上限；不继续收费。","rank")
		var need=int(facts.thresholds.get(str(rank),0))
		if need<1 or pts>=need or pts_added<1 or not facts.supports_piece(id,old) or (not a.pieces.has(id) and a.next>=1000000000):return no("现有追加进度或实际原阶无法核对。","rank")
		var bonus=facts.row(id).bonus
		pts+=pts_added
		while rank<int(policy.max_rank):
			need=int(facts.thresholds.get(str(rank),0))
			if need<1 or not bonus.has(str(rank+1)):return no("下一实际追加阶原谱缺证；不消耗任何材料。","rank")
			if pts<need:break
			pts-=need;rank+=1
			# Leaving exactly zero points at the verified rank is legal even if
			# the next source row has not been supplied.
			if pts==0:break
		if rank==int(policy.max_rank):overflow=pts;pts=0
		result=old.duplicate(true);result.uid=int(old.uid);result.rank=rank;result.points=pts
		msg="只追加此ID的标记个体 #%d：+%d（%d点）→ +%d（%d点）。消耗1枚+%d石（本机进度%d点），不改变品级/等级；普通同ID其余件不受影响。"%[old.uid,old.rank,old.points,rank,pts,material_rank,pts_added]+("已达当前普通上限，明确舍弃%d剩余点。请核对后确认。"%overflow if overflow>0 else "")
	else:return no("未知操作。")
	return {"ok":true,"message":msg,"op":op,"id":id,"fee":fee,"piece":result,"material_rank":material_rank,"pack_id":pack_id,"points_added":pts_added,"overflow":overflow}
func quote(p:Dictionary,op:String,id:String="",material_rank:int=1,donor_id:String="")->Dictionary:
	cancel();var r=preview(p,op,id,material_rank,donor_id)
	if not r.ok:return r
	serial+=1;bound=p;pending={"quote":r.duplicate(true),"snap":p.duplicate(true),"serial":serial}
	r.token=serial;return r
func commit(p:Dictionary,token:int,writer:Callable)->Dictionary:
	if pending.is_empty() or not is_same(bound,p) or pending.serial!=token or not writer.is_valid():return no("此追加确认已作废。","stale")
	var q=pending.quote;var snap=pending.snap;cancel()
	if p!=snap:return no("本机档或原表已变化；未支付。","stale")
	if q.op=="donor":
		if not donor_source.current(facts.root,true) or not facts.current(true) or Donor.owned_issue(p,q.id,facts,false,true)!="" or Donor.owned_issue(p,q.donor,facts,true,true)!="":return no("本机原追加表、提示或物件变化，未消耗。","stale")
	elif not facts.tier_current(q.material_rank,true) or (q.op=="add" and (not facts.item_current(q.id,true) or facts.role_issue(p,q.id,true)!="")):return no("本机档或原表已变化；未支付。","stale")
	var again=preview(p,q.op,q.id,int(q.get("material_rank",1)),str(q.get("donor","")))
	if not again.ok or again!=q:return no("条件已变化；请重新核对。","changed")
	var x=p.duplicate(true);var a=State.inspect(x).duplicate(true)
	var grade=int(q.get("material_rank",1));var pack_qty=State.material_quantity(a,"packs",grade);var stone_qty=State.material_quantity(a,"stones",grade)
	if q.op=="donor":
		x.gold=int(x.gold)-int(q.fee)
		var remaining=int(x.inventory[q.donor])-1
		if remaining==0:x.inventory.erase(q.donor);Donor.retire_weapon_receipt(x,q.donor,facts)
		else:x.inventory[q.donor]=remaining
		a.pieces.erase(q.donor)
		if not a.pieces.has(q.id):a.next=int(a.next)+1
		a.pieces[q.id]=q.piece
	elif q.op=="buy":
		x.gold=int(x.gold)-q.fee;State.material_set(a,"packs",grade,pack_qty+1)
	elif q.op=="open":
		State.material_set(a,"packs",grade,pack_qty-1);State.material_set(a,"stones",grade,stone_qty+1)
	else:
		State.material_set(a,"stones",grade,stone_qty-1)
		if not a.pieces.has(q.id):a.next=int(a.next)+1
		a.pieces[q.id]=q.piece
	for rank in range(1,12):
		var qty=State.material_quantity(a,"packs",rank);var pack=State.pack_id(rank)
		if qty==0:x.inventory.erase(pack)
		else:x.inventory[pack]=qty
	var total=State.total_stones(a)
	if total==0:x.inventory.erase(State.STONE)
	else:x.inventory[State.STONE]=total
	x[State.KEY]=a
	if not State.valid_material(x,State.inspect(x)) or (q.op=="donor" and not Donor.ledger_ok(x,State.inspect(x))):return no("生成追加账本不合法。","stock")
	var saved=writer.call(x.duplicate(true))
	if not saved is Dictionary or saved.get("ok")!=true:return no("存档失败；材料、银两和原个体保留。","disk")
	p.clear();p.merge(x,true);return {"ok":true,"code":q.op,"message":"已保存："+q.message}
