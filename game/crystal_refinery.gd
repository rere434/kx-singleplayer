extends RefCounted
const Batch=preload("res://game/distilled_crystal.gd")
const Add=preload("res://game/addition_state.gd")
const Pair=preload("res://game/paired_reserve.gd")
const Resale=preload("res://game/ordinary_resale.gd")
const Feed=preload("res://game/pet_feed.gd")
var batch=Batch.new()
var book
var source
var cfg={}
var bound:Dictionary={}
var serial=0
var pending={}
func setup(path:String,b)->bool:
	cancel();book=b;source=b.quality_source if b!=null else null;cfg=Feed.rules()
	return source!=null and source.source==path and source.current() and batch.setup(path) and cfg.get("enabled",false)
static func no(s:String)->Dictionary:return {"ok":false,"message":s}
## An explicit physical UID can only enter the separate irreversible enhanced-equipment route.
func marked_fields(p:Dictionary,id:String,uid:int,deep:bool)->Dictionary:
	if uid<=0 or not Add.number(p.inventory.get(id),1,1) or Resale.wearing_slots_issue(p,id)!="":return {}
	var a=Add.inspect(p);var j=Pair.inspect(p)
	if a.is_empty() or j.is_empty():return {}
	var mark=a.pieces.get(id,{})
	if int(mark.get("uid",-1))!=uid or int(mark.points)!=0 or int(mark.get("wear",0))!=0:return {}
	for field in mark:
		if field not in ["uid","rank","points","wear","socket"]:return {}
	for other in j.pieces.values():
		if other.id==id or int(other.uid)==uid:return {}
	var home=p.get("singleplayer_home",{})
	if not home is Dictionary or not home.get("items",{}) is Dictionary or home.get("items",{}).has(id):return {}
	var rank=int(mark.rank);var cell=mark.get("socket",{});var holes=int(cell.get("holes",0))
	if rank>7 or holes>2 or (rank==0 and holes==0) or cell.get("gem","")!="" or cell.get("gem2","")!="":return {}
	if rank>0 and (book.addition_source==null or book.addition_source.root!=source.source or not book.addition_source.item_current(id,deep) or not book.addition_source.supports_piece(id,mark)):return {}
	if holes>0 and (book.socket_source==null or book.socket_source.root!=source.source or not book.socket_source.current(deep) or not book.socket_source.item_current(id,deep) or not book.socket_source.piece_ok(id,mark)):return {}
	# Only observed nonweapon drill provenance is supported for this added tier.
	if holes==2 and (cell.get("method","")!="" or not book.socket_source.material_current(Add.DRILL,deep) or not book.socket_source.material_current(Add.DRILL2,deep)):return {}
	return {"uid":uid,"rank":rank,"holes":holes}
func preview(p:Dictionary,id:String,physical_uid:int=0)->Dictionary:
	if source==null or not source.current() or batch.sha=="" or cfg.is_empty() or not cfg.get("enabled",false):return no("本机提炼来源或配置不可用。")
	if Batch.Check.get_role(p).is_empty() or not p.get("inventory") is Dictionary or not Add.number(p.inventory.get(id),1,999999):return no("须选实际持有的装备。")
	var row=source.entry(id);var grade=row.get("quality_rank",-1)
	if not Add.number(grade,1,3) or not source.entry_current(id):return no("只接已核品级的良品、上品、精品；凡品、仙品和未知物不收。")
	var a=Add.inspect(p);var j=Pair.inspect(p)
	if a.is_empty() or j.is_empty():return no("实物账不完整，不会消耗。")
	var extra={}
	if physical_uid!=0:
		extra=marked_fields(p,id,physical_uid,false)
		if extra.is_empty():return no("这不是唯一可核的未穿、未绑定强化实物，或含不支持的属性、孔、磨损或同款副件。")
	elif a.pieces.has(id) or Resale.wearing_issue(p,id)!="":return no("此物有标记、已穿戴、绑定、锁定或记录异常，不会损失它。")
	for q in j.pieces.values():
		if q.id==id:return no("这类物品有独立双槽实物，请勿在普通件流程中消耗。")
	for bag in ["singleplayer_school_weapon_receipts_v1","singleplayer_sword_receipts_v1"]:
		var r=p.get(bag,{})
		if not r is Dictionary or r.has(id):return no("有本人武器或未核领用记录，不作为普通材料。")
	var l=Batch.inspect(p)
	if l.is_empty() or l.pieces.size()>=4096 or int(l.next)>=1000000000 or int(p.inventory.get(Batch.ITEM,0))>=999999:return no("魔晶库存不能安全登记。")
	var energy=Batch.yield_for(int(grade),int(extra.get("rank",0)),int(extra.get("holes",0)))
	var q={"ok":true,"id":id,"grade":int(grade),"energy":energy,"uid":str(int(l.next)),"stock":int(p.inventory[id]),"crystals":int(p.inventory.get(Batch.ITEM,0)),"message":"永久消耗1件%s，提炼1颗%d能量圣兽魔晶；装备不返还，不收取银两。"%[source.label(id),energy]}
	if not extra.is_empty():
		q.enhancement=extra
		q.message="永久销毁 %s 实物#%d！品级%d + 追加%d（+%d）+ 空孔%d（+%d）＝%d能量；装备和投入材料均不返还。"%[source.label(id),physical_uid,Batch.ENERGY[str(int(grade))],extra.rank,100*extra.rank,extra.holes,Batch.SOCKET_ENERGY[int(extra.holes)],energy]
	return q
func marked_candidates(p:Dictionary)->Array:
	var out=[];var a=Add.inspect(p)
	if a.is_empty():return out
	for id in a.pieces:
		if preview(p,id,int(a.pieces[id].uid)).ok:out.append(id)
	out.sort();return out
func candidates(p:Dictionary)->Array:
	var out=[]
	for id in p.get("inventory",{}):
		if id is String and id.length()==6 and preview(p,id).ok:out.append(id)
	out.sort();return out
func cancel():pending={};bound={}
func quote(p:Dictionary,id:String,physical_uid:int=0)->Dictionary:
	cancel();var q=preview(p,id,physical_uid)
	if not q.ok:return q
	serial+=1;pending=q.duplicate(true);pending.token=serial;bound=p;return pending.duplicate(true)
func commit(p:Dictionary,ticket:int,writer:Callable)->Dictionary:
	if pending.is_empty() or pending.token!=ticket or not is_same(bound,p) or not writer.is_valid():return no("确认已失效。")
	var q=pending.duplicate(true);q.erase("token");cancel()
	if not batch.current() or not source.entry_current(q.id,true) or Feed.rules()!=cfg:return no("原源表或单机参数改变，未提炼。")
	var extra=q.get("enhancement",{});var physical_uid=int(extra.get("uid",0))
	if physical_uid>0 and marked_fields(p,q.id,physical_uid,true)!=extra:return no("已选实物或原追加/开孔依据变动；不消耗。")
	if preview(p,q.id,physical_uid)!=q:return no("所选实物、来源或库存已改变。")
	var c=p.duplicate(true)
	if q.stock==1:c.inventory.erase(q.id)
	else:c.inventory[q.id]=q.stock-1
	if physical_uid>0:
		var marks=c[Add.KEY]
		if int(marks.pieces[q.id].uid)!=physical_uid:return no("原实物号失配。")
		marks.pieces.erase(q.id)
		if Add.inspect(c).is_empty() or Pair.inspect(c).is_empty():return no("装备/双槽记录失配；未提炼。")
	var m=batch.mint(c,q.id,q.grade,extra)
	if m.get("uid")!=q.uid or int(m.get("piece",{}).get("energy",0))!=q.energy or Batch.inspect(c).is_empty():return no("新晶号无法登记；未提炼。")
	var result=writer.call(c.duplicate(true))
	if not result is Dictionary or result.get("ok")!=true:return no("保存失败，装备和魔晶均不改变。")
	p.clear();p.merge(c,true);return {"ok":true,"uid":q.uid,"message":"已消耗1件装备，取得圣兽魔晶 #%s（%d能量）。"%[q.uid,q.energy]}
