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
var snapshot={}
func setup(path:String,b)->bool:
	cancel();book=b;source=b.quality_source if b!=null else null;cfg=Feed.rules()
	return source!=null and source.source==path and source.current() and batch.setup(path) and cfg.get("enabled",false)
static func no(s:String)->Dictionary:return {"ok":false,"message":s}
## An explicit physical UID can only enter the separate irreversible enhanced-equipment route.
func marked_fields(p:Dictionary,id:String,uid:int,deep:bool)->Dictionary:
	if uid<=0 or not Add.number(p.inventory.get(id),1,1) or Resale.wearing_slots_issue(p,id)!="":return {}
	var a=Add.inspect(p);var j=Pair.inspect(p)
	if a.is_empty() or j.is_empty():return {}
	var top=int(source.entry(id).get("quality_rank",-1))==4
	var mark=a.pieces.get(id,{})
	if mark.is_empty() and top:mark={"uid":int(a.next),"rank":0,"points":0}
	if int(mark.get("uid",-1))!=uid or int(mark.points)!=0 or int(mark.get("wear",0))!=0:return {}
	for field in mark:
		if field not in ["uid","rank","points","wear","socket"]:return {}
	for other in j.pieces.values():
		if other.id==id or int(other.uid)==uid:return {}
	var home=p.get("singleplayer_home",{})
	if not home is Dictionary or not home.get("items",{}) is Dictionary or home.get("items",{}).has(id):return {}
	var rank=int(mark.rank);var cell=mark.get("socket",{});var holes=int(cell.get("holes",0))
	if rank>7 or holes>2 or (rank==0 and holes==0 and not top) or cell.get("gem","")!="" or cell.get("gem2","")!="":return {}
	if rank>0 and (book.addition_source==null or book.addition_source.root!=source.source or not book.addition_source.item_current(id,deep) or not book.addition_source.supports_piece(id,mark)):return {}
	if holes>0 and (book.socket_source==null or book.socket_source.root!=source.source or not book.socket_source.current(deep) or not book.socket_source.item_current(id,deep) or not book.socket_source.piece_ok(id,mark)):return {}
	# Only observed nonweapon drill provenance is supported for this added tier.
	if holes==2 and (cell.get("method","")!="" or not book.socket_source.material_current(Add.DRILL,deep) or not book.socket_source.material_current(Add.DRILL2,deep)):return {}
	if top and not terminal(id,deep):return {}
	return {"uid":uid,"rank":rank,"holes":holes}
func terminal(id:String,deep:=false)->bool:
	if not source.accessory_has(id) or source.target(id)!="" or batch.top.stamp(batch.src,id,deep)=="":return false
	var top=source.entry(id)
	for i in 5:
		var k=str(int(id)-4+i);var r=source.entry(k)
		if not source.accessory_has(k) or not source.entry_current(k) or int(r.get("quality_rank",-1))!=i or r.get("szName")!=top.get("szName") or r.get("slot")!=top.get("slot") or (i<4 and source.target(k)!=str(int(k)+1)):return false
	return true
func selection_uid(p:Dictionary,id:String)->int:
	var a=Add.inspect(p)
	if a.is_empty() or id=="":return 0
	if a.pieces.has(id):return int(a.pieces[id].uid)
	if id.length()==6 and int(source.entry(id).get("quality_rank",-1))==4 and int(a.next)<1000000000:return int(a.next)
	return 0
func preview(p:Dictionary,id:String,physical_uid:int=0)->Dictionary:
	if preload("res://game/second_weapon_guard.gd").held(p,id):return no("第二武器位仍保管此物，不会提炼。")
	if source==null or not source.current() or batch.sha=="" or cfg.is_empty() or not cfg.get("enabled",false):return no("本机提炼来源或配置不可用。")
	if Batch.Check.get_role(p).is_empty() or not p.get("inventory") is Dictionary or not Add.number(p.inventory.get(id),1,999999):return no("须选实际持有的装备。")
	var row=source.entry(id);var grade=row.get("quality_rank",-1)
	if not Add.number(grade,1,4) or not source.entry_current(id):return no("凡品或品级/原物资料不全，不提炼。")
	if int(grade)==4 and physical_uid<=0:return no("仙品需切换贵重实物列表、点选唯一一件以及二次确认。")
	var a=Add.inspect(p);var j=Pair.inspect(p)
	if a.is_empty() or j.is_empty():return no("实物账不完整，不会消耗。")
	var extra={}
	if physical_uid!=0:
		extra=marked_fields(p,id,physical_uid,false)
		if extra.is_empty():return no("这不是唯一可核的未穿、未绑定强化实物，或含不支持的属性、孔、磨损或同款副件。")
	elif a.pieces.has(id) or Resale.wearing_issue(p,id)!="":return no("此物有标记、已穿戴、绑定、锁定或记录异常，不会损失它。")
	for q in j.pieces.values():
		if q.id==id:return no("这类物品有独立双槽实物，请勿在普通件流程中消耗。")
	if preload("res://game/premium_weapon_title.gd").issued(p,id):return no("持有独立商城来源的本人主手，不当作普通回收材料。")
	for bag in ["singleplayer_school_weapon_receipts_v1","singleplayer_sword_receipts_v1"]:
		var r=p.get(bag,{})
		if not r is Dictionary or r.has(id):return no("有本人武器或未核领用记录，不作为普通材料。")
	var l=Batch.inspect(p)
	if l.is_empty() or l.pieces.size()>=4096 or int(l.next)>=1000000000 or int(p.inventory.get(Batch.ITEM,0))>=999999:return no("魔晶库存不能安全登记。")
	var energy=Batch.yield_for(int(grade),int(extra.get("rank",0)),int(extra.get("holes",0)))
	var q={"ok":true,"id":id,"grade":int(grade),"energy":energy,"uid":str(int(l.next)),"stock":int(p.inventory[id]),"crystals":int(p.inventory.get(Batch.ITEM,0)),"message":"永久消耗1件%s，提炼1颗%d能量圣兽魔晶；装备不返还，不收取银两。"%[source.label(id),energy]}
	if not extra.is_empty():
		q.enhancement=extra
		if int(grade)==4:
			q.top_grade_sha=batch.top.stamp(batch.src,id)
			q.new_uid=not a.pieces.has(id)
		q.message="永久销毁 %s 实物#%d！品级%d + 追加%d（+%d）+ 空孔%d（+%d）＝%d能量；装备和投入材料均不返还。"%[source.label(id),physical_uid,Batch.ENERGY[str(int(grade))],extra.rank,100*extra.rank,extra.holes,Batch.SOCKET_ENERGY[int(extra.holes)],energy]
		if int(grade)==4:q.message=("已核仙品；确认销毁时才为这件原独件登记并退役编号 #%d。"%physical_uid if q.new_uid else "已核仙品。")+q.message
	return q
func marked_candidates(p:Dictionary)->Array:
	var out=[];var a=Add.inspect(p)
	if a.is_empty():return out
	for id in p.get("inventory",{}):
		if not id is String or id.length()!=6:continue
		var u=selection_uid(p,id)
		if u>0 and preview(p,id,u).ok:out.append(id)
	out.sort();return out
func candidates(p:Dictionary)->Array:
	var out=[]
	for id in p.get("inventory",{}):
		if id is String and id.length()==6 and preview(p,id).ok:out.append(id)
	out.sort();return out
func cancel():pending={};bound={};snapshot={}
func quote(p:Dictionary,id:String,physical_uid:int=0)->Dictionary:
	cancel();var q=preview(p,id,physical_uid)
	if not q.ok:return q
	serial+=1;pending=q.duplicate(true);pending.token=serial;bound=p;snapshot=p.duplicate(true) if physical_uid>0 else {};return pending.duplicate(true)
func commit(p:Dictionary,ticket:int,writer:Callable)->Dictionary:
	if pending.is_empty() or pending.token!=ticket or not is_same(bound,p) or not writer.is_valid():return no("确认已失效。")
	var q=pending.duplicate(true);var unchanged=snapshot.is_empty() or snapshot==p;q.erase("token");cancel()
	if not unchanged:return no("预览后角色档已变；请重新点选并核对贵重实物。")
	if not batch.current() or not source.entry_current(q.id,true) or Feed.rules()!=cfg:return no("原源表或单机参数改变，未提炼。")
	var extra=q.get("enhancement",{});var physical_uid=int(extra.get("uid",0))
	if physical_uid>0 and marked_fields(p,q.id,physical_uid,true)!=extra:return no("已选实物或原追加/开孔依据变动；不消耗。")
	if preview(p,q.id,physical_uid)!=q:return no("所选实物、来源或库存已改变。")
	var c=p.duplicate(true)
	if q.stock==1:c.inventory.erase(q.id)
	else:c.inventory[q.id]=q.stock-1
	if physical_uid>0:
		var marks=c.get(Add.KEY,Add.initial())
		if q.get("new_uid",false):
			if marks.pieces.has(q.id) or int(marks.next)!=physical_uid or physical_uid>=1000000000:return no("待登记的单件号已变；未消耗。")
			marks.next=physical_uid+1;c[Add.KEY]=marks
		else:
			if not marks.pieces.has(q.id) or int(marks.pieces[q.id].uid)!=physical_uid:return no("原实物号失配。")
			marks.pieces.erase(q.id)
		if Add.inspect(c).is_empty() or Pair.inspect(c).is_empty():return no("装备/双槽记录失配；未提炼。")
	var m=batch.mint(c,q.id,q.grade,extra)
	if m.get("uid")!=q.uid or int(m.get("piece",{}).get("energy",0))!=q.energy or Batch.inspect(c).is_empty():return no("新晶号无法登记；未提炼。")
	var result=writer.call(c.duplicate(true))
	if not result is Dictionary or result.get("ok")!=true:return no("保存失败，装备和魔晶均不改变。")
	p.clear();p.merge(c,true);return {"ok":true,"uid":q.uid,"message":"已消耗1件装备，取得圣兽魔晶 #%s（%d能量）。"%[q.uid,q.energy]}
