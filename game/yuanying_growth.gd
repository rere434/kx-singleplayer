extends RefCounted
## Independent immutable point allocation and one-body ownership of ordinary gear.
const Role=preload("res://game/role_creation.gd")
const Gear=preload("res://game/accessory_catalog.gd")
const KEY="development"
const Draught=preload("res://game/attribute_draught_facts.gd")
const V="kx.yuanying-development/1"
const CFG="res://rules/yuanying_growth.json"
const OVER="user://yuanying_growth.local.json"
const FIELDS=["hp","mp","atk","def","spd"]
const LABEL={"hp":"生命","mp":"法力","atk":"攻击","def":"防御","spd":"敏捷"}
const AdditionState=preload("res://game/addition_state.gd")
const MARKS=AdditionState.KEY
static func bad(s:String)->Dictionary:return {"ok":false,"message":s}

static func settings()->Dictionary:
	var v=JSON.parse_string(FileAccess.get_file_as_string(CFG))
	if not v is Dictionary or v.size()!=4 or v.get("schema")!=V:return {}
	if FileAccess.file_exists(OVER):
		var f=FileAccess.open(OVER,FileAccess.READ)
		if f==null or f.get_length()>16384:return {}
		var q=JSON.parse_string(f.get_as_text())
		if not q is Dictionary:return {}
		for k in q:
			if k not in ["equip_enabled","per_level","per_point"]:return {}
		if q.has("per_point"):
			if not q.per_point is Dictionary:return {}
			var c=v.per_point.duplicate()
			c.merge(q.per_point,true);q.per_point=c
		v.merge(q,true)
	if not v.get("equip_enabled") is bool or not Role._exact_int(v.get("per_level"),0,20) or not valid_vector(v.get("per_point"),1,1000):return {}
	return v

static func valid_vector(a,lo:int=0,hi:int=100000)->bool:
	if not a is Dictionary or a.size()!=FIELDS.size():return false
	for k in FIELDS:
		if not Role._exact_int(a.get(k),lo,hi):return false
	return true

static func vector(a:Dictionary)->Dictionary:
	var out={}
	for k in FIELDS:out[k]=int(a[k])
	return out

static func sum(a:Dictionary)->int:
	var n=0
	for k in FIELDS:n+=int(a[k])
	return n

static func fresh(lv:int,cfg:Dictionary)->Dictionary:
	if cfg.is_empty():return {}
	var zero={}
	for k in FIELDS:zero[k]=0
	return {"v":V,"start":lv,"rate":int(cfg.per_level),"coeff":vector(cfg.per_point),"points":zero,"slots":{}}

static func validate(r:Dictionary)->Dictionary:
	if not r.has(KEY):return {"ok":true,"present":false}
	var d=r[KEY]
	if not d is Dictionary or d.size()!=(7 if d.has(Draught.KEY) else 6) or d.get("v")!=V or not Role._exact_int(d.get("start"),1,int(r.level)) or not Role._exact_int(d.get("rate"),0,20) or not valid_vector(d.get("coeff"),1,1000) or not valid_vector(d.get("points"),0,2585) or not d.get("slots") is Dictionary or d.slots.size()>Gear.SLOTS.size():return bad("元婴独立养成记录损坏，不覆盖。")
	for k in d.slots:
		if not d.slots[k] is String or not Gear.SLOTS.has(k) or Gear.slot_for(d.slots[k])!=k:return bad("元婴物品记录部位无效，保留原档。")
	var norm=d.duplicate(true);norm.start=int(d.start);norm.rate=int(d.rate);norm.points=vector(d.points);norm.coeff=vector(d.coeff)
	var taken=Draught.read(d,r.get("owner",{}),"yuan")
	if not taken.ok:return taken
	if sum(norm.points)>budget(r,norm):return bad("元婴已分配点数超过等级/永久丹累计所得，保留原档。")
	return {"ok":true,"present":true,"data":norm}

static func budget(r:Dictionary,d:Dictionary)->int:return (int(r.level)-int(d.start))*int(d.rate)+d.get(Draught.KEY,{}).get("used",[]).size()

static func view(r:Dictionary)->Dictionary:
	var d=validate(r)
	if not d.ok:return d
	var c=settings()
	var data=d.data if d.present else fresh(int(r.level),c)
	if data.is_empty():return bad("本机元婴成长参数无效。")
	return {"ok":true,"data":data,"remaining":budget(r,data)-sum(data.points),"present":d.present}

static func permanent_draught(r:Dictionary,id:String)->Dictionary:
	var v=view(r)
	if not v.ok:return v
	var q=Draught.grant(v.data,r.get("owner",{}),"yuan",id)
	if not q.ok:return q
	var next=r.duplicate(true);next[KEY]=q.record
	return {"ok":true,"record":next,"reserve":int(v.remaining)+1}
static func stats(base:Dictionary,r:Dictionary,facts:Dictionary)->Dictionary:
	var next=base.duplicate();var verified=validate(r)
	if not verified.ok or not verified.present:return next
	var d=verified.data
	for k in FIELDS:next[k]+=int(d.points[k])*int(d.coeff[k])
	# Same existing summed ordinary accessory percentage+fixed formula; no owner gear.
	var pct=[0,0,0];var fixed=[0,0,0]
	for id in d.slots.values():
		if not facts.has(id) or not eligible_row(facts[id],int(r.level)):continue
		for i in 3:
			pct[i]+=int(facts[id].get("unAttrPercentAdd_"+str(i),0));fixed[i]+=int(facts[id].get("unAttrValueAdd_"+str(i),0))
	for i in 3:
		var key=FIELDS[i];next[key]+=roundi(int(next[key])*pct[i]*.01)+fixed[i]
	return next

static func eligible_row(r:Dictionary,lv:int)->bool:
	if not r.get("uID") in Gear.IDS or not str(r.get("usRequiredLevel","")).is_valid_int() or lv<int(r.usRequiredLevel):return false
	for k in ["ucRequiredProfession","ucRequiredSex","ucUseRule","ucTypeMask","unMonopoly","unReqStatus","uReqWeaponSkillLev"]:
		if r.get(k)!="0":return false
	return true

static func source_facts(source:String)->Dictionary:
	var g=Gear.read_external(source)
	return g.items if g.ok else {}

static func marks_ok(p:Dictionary,id:String)->bool:
	# Shared inventory has one marked main-body instance per ID; new socket fields are
	# interpreted only by its owner service. Do not reject unrelated ordinary gear.
	if not p.has(MARKS):return true
	var ledger=AdditionState.inspect(p)
	return not ledger.is_empty() and AdditionState.valid_material(p,ledger) and AdditionState.valid_socket_material(p,ledger) and AdditionState.valid_repair_material(p,ledger) and not ledger.pieces.has(id)
static func count(p:Dictionary,id:String)->int:
	if not p.get("inventory") is Dictionary:return -1
	var n=p.inventory.get(id,0)
	return int(n) if Role._exact_int(n,0,999999) else -1
static func worn(p:Dictionary,id:String)->int:
	return 1 if Gear.worn(p,Gear.slot_for(id))==id else 0

static func allocate_preview(r:Dictionary,pending:Dictionary)->Dictionary:
	var v=view(r)
	if not v.ok:return v
	if settings().is_empty() or not valid_vector(pending,0,2585) or sum(pending)<=0 or sum(pending)>v.remaining:return bad("待分配点数超界或为零。")
	var d=v.data.duplicate(true)
	for k in FIELDS:d.points[k]+=int(pending[k])
	return {"ok":true,"record":r.duplicate(true),"after":d,"request":vector(pending),"kind":"points","message":"确认分配%d点。已投入点不可退回；剩余%d点。"%[sum(pending),v.remaining-sum(pending)]}

static func transfer_preview(p:Dictionary,r:Dictionary,slot:String,id:String,facts:Dictionary)->Dictionary:
	var v=view(r);var cfg=settings()
	if not v.ok:return v
	if cfg.is_empty() or (not cfg.equip_enabled and id!=""):return bad("本机元婴普通饰品功能未启用。")
	if not Gear.SLOTS.has(slot):return bad("该槽位尚未验证。")
	var d=v.data.duplicate(true);var old=str(d.slots.get(slot,""))
	if id==old:return bad("该槽位未变。")
	if id!="" and (Gear.slot_for(id)!=slot or not facts.has(id) or not eligible_row(facts[id],int(r.level))):return bad("未达元婴自身等级或物品原字段未验证。")
	if (id!="" and not marks_ok(p,id)) or (old!="" and not marks_ok(p,old)):return bad("涉及强化实例或不明实例记录，暂不能转移。")
	var stock=count(p,id) if id!="" else 0;var old_stock=count(p,old) if old!="" else 0
	if (id!="" and stock<=worn(p,id)) or (old!="" and (old_stock<0 or old_stock>=999999)):return bad("可用实物不足（已预留人物身上那一件），或返还数量无效。")
	if not p.get("equipment_slots",{}) is Dictionary:return bad("人物部位记录无效，不转移。")
	if id=="":d.slots.erase(slot)
	else:d.slots[slot]=id
	var name=str(facts.get(id,{}).get("szName",id))
	var msg="转移背包一件「%s」到元婴独立槽"%name if id!="" else "卸下元婴饰品，返还背包一件"
	return {"ok":true,"record":r.duplicate(true),"after":d,"kind":"gear","slot":slot,"id":id,"old":old,"new_stock":stock,"old_stock":old_stock,"hero_worn":worn(p,id) if id!="" else 0,"message":msg+"。不会复制物品。"}
static func transact(p:Dictionary,r:Dictionary,q:Dictionary,source:String,writer:Callable)->Dictionary:
	var now={}
	match q.get("kind"):
		"points":now=allocate_preview(r,q.get("request",{}))
		"gear":now=transfer_preview(p,r,str(q.get("slot","")),str(q.get("id","")),source_facts(source))
		_:return bad("无效操作。")
	if not writer.is_valid() or not now.ok or now!=q:return bad("成长、余额、物品或分配预览已变，原档不改。")
	var c=p.duplicate(true);c.local_yuanying[KEY]=now.after.duplicate(true)
	if now.kind=="gear":
		if now.id!="":
			if int(c.inventory[now.id])==1:c.inventory.erase(now.id)
			else:c.inventory[now.id]=int(c.inventory[now.id])-1
		if now.old!="":c.inventory[now.old]=int(c.inventory.get(now.old,0))+1
	var saved=writer.call(c.duplicate(true))
	if not saved is Dictionary or not saved.get("ok",false):return bad("保存失败，经验、点数及实物均未改变。")
	p.clear();p.merge(c,true)
	return {"ok":true,"message":"元婴独立养成已保存。"}
