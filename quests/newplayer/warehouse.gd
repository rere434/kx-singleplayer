extends RefCounted
## No script strings from the source file are run. Only the exact local tutorial is interpreted.
const Role=preload("res://game/role_creation.gd")
const ID="3807"
const KEY="beginner_depot_3807"
const CAP=2147483647
static func verify(c,r:Dictionary,q:Dictionary)->String:
	if q.has("_bad"):return str(q._bad)
	var shape={"type":"20","name":"仓库在哪里","lv_min":"1","lv_max":"50","canaccept":"0","rank":"1","auto":"8","first":"1","map":"0","sex":"0","intentamount":"1"}
	for k in shape:
		if q.get(k)!=shape[k]:return "原仓库教程或等级/条件已变，不能执行。"
	if q.has("prequest") or q.has("profession") or q.has("intention1"):return "有先决或附加目标，暂只读。"
	var a:Dictionary=r.start;var b:Dictionary=r.end
	if a.get("id")!="10801" or a.name!="圣衣娘娘" or a.map!="1000" or b.get("id")!="914" or b.name!="仓库老板" or b.map!=a.map or a.cell==b.cell:return "两个原NPC编号、地图域或格位不符。"
	var objective="找[npc %s %s %s %d %d]了解仓库的使用方法[chk_quest 4979 0 1 1]"%[b.name,b.id,b.map,b.cell[0],b.cell[1]]
	if q.get("intention0")!=objective:return "目标不是当面咨询仓库，或有新条件。"
	if not r.start_check.addr or not r.end_check.addr or r.start_check.figure!="圣衣娘娘织女" or r.end_check.figure!="可存取物品和金钱":return "原NPC图标、身份或地址不一致。"
	var m:Dictionary=c._map(a.map)
	if m.id!="centercity03":return "原图域1000没有对应已核实的仙隐城。"
	if not m.complete:return m.issue
	if not r.start_check.cellok or not r.end_check.cellok or not c.source._linked(m.id,a.cell,b.cell):return "两个NPC不在出生地可达的原地面区域。"
	return ""
static func _int(v,a:int,b:int)->bool:return (v is int or v is float) and is_finite(float(v)) and v>=a and v<=b and float(v)==floor(float(v))
static func phase(p:Dictionary,r:Dictionary)->int:
	if not p.has(KEY):return 0
	var v=p[KEY]
	if not v is Dictionary or v.get("v")!=1 or v.get("id")!=ID or v.get("stamp")!=r.get("stamp") or not _int(v.get("step"),1,2) or not _int(v.get("silver"),0,CAP) or not _int(v.get("rev"),0,CAP):return -1
	if v.step==1 and (v.silver!=0 or v.rev!=0):return -1
	return int(v.step)
static func target(p:Dictionary,r:Dictionary)->Dictionary:return r.start if phase(p,r)==0 else r.end
static func allowed(p:Dictionary,r:Dictionary)->bool:
	var s=phase(p,r)
	return s>=0 and not Role.get_role(p).is_empty() and (s==2 or _int(p.get("level"),int(r.min),int(r.max)))
static func onsite(p:Dictionary,c,r:Dictionary,w:Dictionary)->bool:
	if not allowed(p,r) or r.id!=ID or r.read_only or w.get("source")!=c.root or w.get("map")!=r.physical or w.get("external")!=true or w.get("engaged")!=false or w.get("tour",true) or w.get("steps_left")!=0:return false
	var n=target(p,r);var feet=w.get("cell")
	return str(w.get("known_travel_domain","")) in ["",n.map] and w.get("poi_domain")==n.map and w.get("poi_npc_id")==n.id and w.get("poi_cell")==n.cell and feet is Array and feet.size()==2 and absf(feet[0]-n.cell[0])<=1 and absf(feet[1]-n.cell[1])<=1
static func fail(reason:String)->Dictionary:return {"ok":false,"message":reason}
static func commit(p:Dictionary,c,r:Dictionary,w:Dictionary,activated:bool,writer:Callable,op:String,amount:int=0,rev:int=-1,expect_wallet:int=-1)->Dictionary:
	if not activated or not onsite(p,c,r,w) or not writer.is_valid():return fail("请用正式角色到正确的原NPC处按 F 并确认。")
	var s=phase(p,r);var q=p.duplicate(true);var msg:String
	if op=="receive" and s==0:
		q[KEY]={"v":1,"id":ID,"stamp":r.stamp,"step":1,"rev":0,"silver":0};msg="已向圣衣娘娘接取走访。下一步去找仓库老板。"
	elif op=="visit" and s==1:
		q[KEY].step=2;msg="已在仓库老板处完成本机走访。存取不是任务条件；本机不发原服奖励。"
	elif op in ["deposit","withdraw"] and s==2:
		var v=q[KEY];var gold=p.get("gold")
		if not _int(gold,0,CAP) or gold!=expect_wallet or v.rev!=rev or rev>=CAP or amount<=0 or amount>CAP:return fail("数额无效或余额已发生变化，请重新确认。")
		var delta=amount if op=="deposit" else -amount
		if gold-delta<0 or gold-delta>CAP or v.silver+delta<0 or v.silver+delta>CAP:return fail("余额不足或转入后超出本机支持范围，未变更。")
		q.gold=int(gold)-delta;v.silver=int(v.silver)+delta;v.rev=int(v.rev)+1;msg="已%s %d 银两；随身 %d，银库 %d。"%[("存入" if delta>0 else "取出"),amount,q.gold,v.silver]
	else:return fail("该步骤不适用，未重复记录。")
	if not c.fresh(r):return fail("地形、图块或参与任务的原资料已变，请重读；旧存档保留。")
	var saved=writer.call(q)
	if not saved is Dictionary or saved.get("ok")!=true:return fail("保存失败，没有推进任务或移动银两。")
	p[KEY]=q[KEY]
	if op in ["deposit","withdraw"]:p.gold=q.gold
	return {"ok":true,"message":msg}
