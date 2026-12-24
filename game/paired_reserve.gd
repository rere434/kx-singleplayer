extends RefCounted
## Saved physical plain accessories segregated from the old item-ID bag. No copy is spendable in both stores.
const Add=preload("res://game/addition_state.gd")
const Marks=preload("res://game/paired_mark_adapter.gd")
const Role=preload("res://game/role_creation.gd")
const KEY="local_paired_jewelry_v1"
const POLICY="res://rules/paired_jewelry.json"
const LOCAL="user://paired_jewelry.local.json"
# Narrow first rollout: these three are original Shop3 stock; enhanced twins are deliberately not assumed here.
const TYPE={"140030":"ring","150020":"ear","150030":"ear"}
const EMPTY={"schema":1,"pieces":{},"slots":{}}
static func bad(msg:String)->Dictionary:return {"ok":false,"message":msg}
static func cfg()->Dictionary:
	var c=JSON.parse_string(FileAccess.get_file_as_string(POLICY))
	if not c is Dictionary or c.size()!=3 or c.get("schema")!="kx.paired-jewelry/1":return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if f==null or f.get_length()>4096:return {}
		var q=JSON.parse_string(f.get_as_text())
		if not q is Dictionary:return {}
		for k in q:
			if k not in ["enabled","capacity"]:return {}
			c[k]=q[k]
	if not c.enabled is bool or not Add.number(c.capacity,2,128):return {}
	return c
static func inspect(p:Dictionary)->Dictionary:
	if not p.has(KEY):return EMPTY.duplicate(true)
	var x=p[KEY];var a=Add.inspect(p)
	if a.is_empty() or not x is Dictionary or x.size()!=3 or not Add.number(x.get("schema"),1,1) or not x.get("pieces") is Dictionary or x.pieces.size()>128 or not x.get("slots") is Dictionary or x.slots.size()>2:return {}
	var used={}
	for mark in a.pieces.values():used[str(int(mark.uid))]=true
	for key in x.pieces:
		var v=x.pieces[key]
		if not key is String or not key.is_valid_int() or key!=str(int(key)) or not Add.number(int(key),1,int(a.next)-1) or used.has(key) or not v is Dictionary or v.size()!=(4 if v.has("mark") else 3) or (Marks.kind(str(v.get("id","")))=="" if v.has("mark") else not TYPE.has(v.get("id"))) or not Add.number(v.get("uid"),int(key),int(key)) or not Add.number(v.get("wear"),0,100000):return {}
		if v.has("mark") and (not Marks.shape(v.mark) or int(v.mark.uid)!=int(v.uid) or int(v.mark.get("wear",0))!=int(v.wear) or Marks.project(p,v.id,v.mark).is_empty()):return {}
		used[key]=true
	# A consumed donor is history and cannot also be an extant physical UID, even in a stored, unequipped slot.
	# Distinct active promotion receipts must not claim the same consumed donor.
	var donor_claims={};var all=a.pieces.values()
	for saved in x.pieces.values():
		if saved.has("mark"):all.append(saved.mark)
	for record in all:
		var promotion=record.get("advanced_add",{}).get("promotion",{})
		if promotion.is_empty():continue
		var donor=str(int(promotion.donor_uid))
		if used.has(donor) or donor_claims.has(donor):return {}
		donor_claims[donor]=true
	for where in x.slots:
		var key=x.slots[where]
		if where not in ["ring","ear"] or not key is String or not x.pieces.has(key) or Marks.kind(x.pieces[key].id)!=where:return {}
	return x
static func active(p:Dictionary)->Array:
	var s=inspect(p);var out=[]
	for t in s.get("slots",{}):out.append(s.pieces[s.slots[t]].duplicate(true))
	return out
static func facts(b,id:String,deep:bool)->Dictionary:
	if Marks.kind(id)=="" or b==null or not b.catalog.items.has(id) or not b.wear_source.current(deep) or not b.wear_source.item_current(id,deep):return {}
	var r=b.catalog.items[id];var w=b.wear_source.row(id)
	if r.get("slot")!=Marks.kind(id) or not Add.number(w.get("max"),1,100000) or int(r.get("usRequiredLevel",0))<1:return {}
	return {"row":r,"max":int(w.max)}
static func prepare(p:Dictionary,b,op:String,id:String="",uid:String="")->Dictionary:
	var policy=cfg();var x=inspect(p);var a=Add.inspect(p)
	if x.is_empty() or a.is_empty() or not p.get("inventory") is Dictionary or not p.get("equipment_slots",{}) is Dictionary or Role.get_role(p).is_empty():return bad("人物/原实物账本异常，不动背包。")
	if policy.is_empty() or (not policy.enabled and op in ["take","take_mark","wear","swap"]):return bad("第二件饰品未启用或参数无效。")
	var c=p.duplicate(true);var y=x.duplicate(true);var source={};var payment={}
	if op=="take":
		if not TYPE.has(id):return bad("普通件还未从原货架核实此品种，不代用。")
		source=facts(b,id,true)
		if source.is_empty() or int(p.level)<int(source.row.usRequiredLevel) or not Add.number(p.inventory.get(id),1,999999):return bad("需实际持有并达到佩戴等级的已核普通指环或耳环。")
		var kind=str(TYPE[id]);var worn=p.equipment_slots.get(kind,"") if p.has("equipment_slots") else ""
		if not worn is String:return bad("原主槽损坏。")
		# Marker always designates ONE copy; if that is also worn, it is still one protected copy, not two.
		var left=int(p.inventory[id])-(1 if (worn==id or a.pieces.has(id)) else 0)
		if left<1:return bad("没有额外普通实物。已戴件或有标记件不能当第二只复制。")
		if y.pieces.size()>=int(policy.capacity) or int(a.next)>=1000000000:return bad("登记容量或实物号达到本机上限。")
		if y.slots.has(kind):return bad("副槽已有实物，先存回独立物品格。")
		var after=a.duplicate(true)
		if worn==id and not after.pieces.has(id):
			if int(after.next)>=999999999:return bad("不能为两份相同的实物分别分配唯一号。")
			after.pieces[id]={"uid":int(after.next),"rank":0,"points":0,"wear":0};after.next=int(after.next)+1
		var key=str(int(after.next));after.next=int(after.next)+1
		y.pieces[key]={"uid":int(key),"id":id,"wear":0};y.slots[kind]=key;c[Add.KEY]=after
		c.inventory[id]=int(c.inventory[id])-1
		if int(c.inventory[id])==0:c.inventory.erase(id)
		uid=key
	elif op=="take_mark":
		var mark=a.pieces.get(id,{})
		if not Marks.shape(mark):return bad("此件没有可转移的明确UID，或带有本阶段尚未支持的特殊属性。")
		var kind=Marks.kind(id);source=facts(b,id,true)
		if source.is_empty() or y.slots.has(kind) or y.pieces.size()>=int(policy.capacity) or int(p.level)<int(source.row.usRequiredLevel) or int(mark.get("wear",0))>=int(source.max):return bad("副槽已占、登记已满、等级或原数据不满足。")
		if p.get("equipment_slots",{}).get(kind,"")==id:return bad("这件正在第一格使用，请先卸下，不会把同一UID戴两次。")
		if not Add.number(p.inventory.get(id),1,999999):return bad("普通背包并未持有这件实物。")
		var issue=Marks.native_issue(p,b,id,mark,true)
		if issue!="":return bad(issue)
		uid=str(int(mark.uid));var after=a.duplicate(true)
		after.pieces.erase(id);c[Add.KEY]=after
		c.inventory[id]=int(c.inventory[id])-1
		if int(c.inventory[id])==0:c.inventory.erase(id)
		y.pieces[uid]={"uid":int(uid),"id":id,"wear":int(mark.get("wear",0)),"mark":mark.duplicate(true)}
		y.slots[kind]=uid
	elif op in ["rest","wear","return","repair","swap"]:
		if not y.pieces.has(uid):return bad("未找到这个独立实物号。")
		var v=y.pieces[uid];id=v.id;source=facts(b,id,true)
		if source.is_empty():return bad("原物品或耐久表不可用，不改实物。")
		var kind=Marks.kind(id)
		if v.has("mark"):
			var issue=Marks.native_issue(p,b,id,v.mark,true)
			if issue!="":return bad(issue)
		if op=="rest":
			if y.slots.get(kind,"")!=uid:return bad("这件没有穿在副槽。")
			y.slots.erase(kind)
		elif op=="wear":
			if y.slots.has(kind) or int(v.wear)>=int(source.max) or int(p.level)<int(source.row.usRequiredLevel):return bad("副槽已满、条件不足或实物已损坏。")
			y.slots[kind]=uid
		elif op=="swap":
			if y.slots.get(kind,"")==uid or p.get("equipment_slots",{}).get(kind,"")==id:return bad("两只同款都先卸下再互换，不替换正在佩戴的实物。")
			var other=a.pieces.get(id,{})
			if not Marks.shape(other) or int(other.uid)==int(uid) or not Add.number(p.inventory.get(id),1,999999):return bad("普通背包没有另一个可明确区分的同款实物。")
			var issue=Marks.native_issue(p,b,id,other,true)
			if issue!="":return bad(issue)
			var after=a.duplicate(true);after.pieces[id]=mark_of(v);c[Add.KEY]=after
			y.pieces.erase(uid);y.pieces[str(int(other.uid))]={"uid":int(other.uid),"id":id,"wear":int(other.get("wear",0)),"mark":other.duplicate(true)}
		elif op=="repair":
			# Project the selected UID alone into the original repair provider, not its same-type sibling.
			if int(v.wear)<=0 or int(v.wear)>int(source.max):return bad("这件没有可核实的磨损。")
			var local=p.duplicate(true);local.erase(KEY);var local_a=a.duplicate(true)
			local_a.pieces[id]=mark_of(v)
			local[Add.KEY]=local_a;local.inventory[id]=maxi(1,int(local.inventory.get(id,0)))
			var service=load("res://game/durability_smith.gd").new();service.facts=b.wear_source;service.policy=service.settings()
			var mode="special" if int(v.wear)==int(source.max) else "normal"
			payment=service.preview(local,mode,id,true)
			if not payment.ok:return payment
			c.gold=int(c.gold)-int(payment.cost);v.wear=0
			if v.has("mark"):v.mark.wear=0
			if int(payment.ore_count)>0:
				var after=a.duplicate(true);var ore=int(after.get(Add.REPAIR_SUPPLY,0))-int(payment.ore_count);after[Add.REPAIR_SUPPLY]=ore
				if ore==0:c.inventory.erase(Add.GOLD_ORE)
				else:c.inventory[Add.GOLD_ORE]=ore
				c[Add.KEY]=after
				if not Add.valid_repair_material(c,after):return bad("修理原料无法核对。")
		else:
			if y.slots.get(kind,"")==uid:return bad("先卸回独立格再转回普通背包。")
			if a.pieces.has(id):return bad("普通背包已有同ID标记件，不能合并两个实物；可留此格。")
			if not Add.number(p.inventory.get(id,0),0,999998):return bad("普通库存已满或无效。")
			var was=p.get("equipment_slots",{}).get(kind,"")
			if was==id:return bad("普通槽已穿相同品种；先卸下，防止转回的耐久冒用。")
			var after=a.duplicate(true);after.pieces[id]=mark_of(v)
			c[Add.KEY]=after;c.inventory[id]=int(c.inventory.get(id,0))+1;y.pieces.erase(uid)
	else:return bad("未知副槽操作。")
	c[KEY]=y
	if inspect(c).is_empty() or Add.inspect(c).is_empty():return bad("操作将使两份账本不一致，未写档。")
	return {"ok":true,"op":op,"id":id,"uid":uid,"policy":policy,"candidate":c,"payment":payment,"message":source.row.szName+" #"+uid+" · "+{"take_mark":"原实物连同其追加、孔、绑定及附灵移到副槽","swap":"与普通背包另一同款实物互换；UID、已有属性分别随各自物品。","take":"从普通库存取一件戴到副槽","rest":"从副槽卸回独立物品格","wear":"将原UID重新戴到副槽","return":"同一UID及耐久转回普通背包","repair":"修理："+str(payment.get("message",""))}[op]}
var serial=0
var armed={}
var holder:Dictionary={}
func cancel()->void:armed={};holder={}
func quote(p:Dictionary,b,op:String,id:String="",uid:String="")->Dictionary:
	cancel();var result=prepare(p,b,op,id,uid)
	if not result.ok:return result
	serial+=1;holder=p;armed={"token":serial,"profile":p.duplicate(true),"book":b,"facts":result.duplicate(true)}
	return {"ok":true,"token":serial,"message":result.message}
func confirm(p:Dictionary,b,token:int,writer:Callable)->Dictionary:
	if armed.is_empty() or not is_same(holder,p) or armed.book!=b or armed.token!=token:return bad("已经换角色、换目录，或报价已失效。")
	var state=armed;cancel()
	if p!=state.profile:return bad("角色状态已改变，未动存档。")
	return _finalize(p,b,state.facts,writer)
static func _finalize(p:Dictionary,b,q:Dictionary,writer:Callable)->Dictionary:
	if not q.get("ok",false) or not writer.is_valid():return bad("未生成可提交的副槽预览。")
	var fresh=prepare(p,b,q.op,q.id,q.uid)
	if fresh!=q:return bad("来源、配置、实物或存档已变，取消此次操作。")
	var saved=writer.call(q.candidate.duplicate(true))
	if not saved is Dictionary or not saved.get("ok",false):return bad("存档失败；未移动任何实物。")
	p.clear();p.merge(q.candidate.duplicate(true),true)
	return {"ok":true,"uid":q.uid,"message":q.message}

static func mark_of(v:Dictionary)->Dictionary:
	return v.mark.duplicate(true) if v.has("mark") else {"uid":int(v.uid),"rank":0,"points":0,"wear":int(v.wear)}
static func details(v:Dictionary)->String:
	if v.is_empty():return ""
	var m=mark_of(v);var text=Add.display_record(m)
	if m.has("soul"):
		var labels={"hp":"生命","mp":"法力","atk":"攻击","def":"防御","spd":"敏捷"}
		var parts=[]
		for a in m.soul.get("attrs",[]):parts.append(str(labels.get(a.stat,a.stat))+"+"+str(int(a.value)))
		if not parts.is_empty():text+="\n这件已生效："+"/".join(parts)
	return text
static func battle_issue(p:Dictionary,b)->String:
	if not p.has(KEY):return ""
	var x=inspect(p)
	if x.is_empty():return "双饰品记录或实物号异常，不修改存档或进战。"
	for key in x.slots.values():
		var v=x.pieces[key]
		if facts(b,v.id,true).is_empty():return "缺当前所戴副饰品的准确原表，不静默少算战斗属性。"
		if v.has("mark"):
			var issue=Marks.native_issue(p,b,v.id,v.mark,true)
			if issue!="":return issue
	return ""
## Per-physical-item effects. They must come from an admitted ordinary row. No first-slot marks can leak in.
static func pairs(p:Dictionary,db:Dictionary)->Array:
	var rows=[]
	for v in active(p):
		var r=db.get(v.id,{})
		if r.get("slot")!=Marks.kind(v.id) or Add.wear_cap(r)<=int(v.wear) or int(p.get("level",0))<int(r.get("usRequiredLevel",100000)):continue
		rows.append([v,r])
	return rows
## Called only by genuine hero1 receipt settlement, after original wear source is admitted.
static func settle(p:Dictionary,b,step:int)->Array:
	if not p.has(KEY):return []
	var x=inspect(p).duplicate(true);var out=[]
	if x.is_empty() or step<=0:return []
	for kind in x.slots:
		var v=x.pieces[x.slots[kind]];var src=facts(b,v.id,true)
		if src.is_empty() or int(v.wear)>=int(src.max):continue
		v.wear=mini(int(src.max),int(v.wear)+step)
		if v.has("mark"):v.mark.wear=v.wear
		out.append(str(src.row.szName)+" #"+str(int(v.uid))+" "+str((int(src.max)-int(v.wear))/10.0)+"/"+str(int(src.max)/10.0))
	if not out.is_empty():p[KEY]=x
	return out
