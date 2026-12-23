extends RefCounted
## Four native XP prescriptions, independently versioned interpretation and clock.
const FACTS={"1100077":["乌参丹方",1,5,"此丹方服后则可飞花摘叶、气吞山河，作用于人、元婴、幻兽、婴儿和神玩家，使用经验加成100%，持续30分钟。","此丹方服后则可飞花摘叶、气吞山河，作用于作用于人、元婴和幻兽，使用经验加成100%，持续30分钟。"],"1100078":["五灵丹方",3,10,"此丹方服后则为举世无双，炉火纯青，作用于人、元婴、幻兽、婴儿和神玩家，使用经验加成100%，持续30分钟。","此丹方服后则为举世无双，炉火纯青，作用于作用于人、元婴和幻兽，使用经验加成100%，持续30分钟。"],"1100079":["八石丹方",5,15,"此丹方常服则可出类拔萃、所向披靡，作用于人、元婴、幻兽、婴儿和神玩家，使用经验加成100%，持续30分钟。","此丹方常服则可出类拔萃、所向披靡，作用于作用于人、元婴和幻兽，使用经验加成100%，持续30分钟。"],"1100080":["八神丹方",7,20,"此丹方常服则可出神入化、独霸一方，作用于人、元婴、幻兽、婴儿和神玩家，使用经验加成100%，持续30分钟。","此丹方常服则可出神入化、独霸一方，作用于作用于人、元婴和幻兽，使用经验加成100%，持续30分钟。"]}
const Db=preload("res://runtime/content_db.gd")
const Role=preload("res://game/role_creation.gd")
const Care=preload("res://game/pet_care.gd")
const Yuan=preload("res://game/yuan_ying.gd")
const Breeder=preload("res://game/breeder_policy.gd")
const Vital=preload("res://game/vital_draughts.gd")
const KEY="singleplayer_experience_draughts"
const RECEIPT="experience_draught_participants"
const SCHEMA="kx.experience-draughts/1"
const CFG="res://rules/experience_draughts.json"
const LOCAL="user://experience_draughts.local.json"
const MAX_TIME=4102444800
const MODES=["guide","client_table"]
static var cached
var items={};var cfg={};var root="";var path="";var version_path="";var source_sha="";var stamp=[];var why="";var pending={};var serial=0;var births;var clock:Callable
static func no(s:String)->Dictionary:return {"ok":false,"message":s}
static func settings()->Dictionary:
	var q=JSON.parse_string(FileAccess.get_file_as_string(CFG))
	if not q is Dictionary or q.size()!=5 or q.get("schema")!=SCHEMA:return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if not f or f.get_length()>4096:return {}
		var v=JSON.parse_string(f.get_as_text())
		if not v is Dictionary or v.keys().any(func(k):return k not in ["enabled","mode","duration_seconds","apply_breeder"]):return {}
		q.merge(v,true)
	if not q.get("enabled") is bool or not q.get("apply_breeder") is bool or q.get("mode") not in MODES or not Role._exact_int(q.get("duration_seconds"),1,1800):return {}
	q.duration_seconds=int(q.duration_seconds);return q
static func percentage(id:String,mode:String)->int:
	return int(FACTS[id][2]) if mode=="guide" and FACTS.has(id) else (100 if mode=="client_table" and FACTS.has(id) else 0)
static func extra(base:int,pct:int)->int:return floori(float(maxi(0,base))*clampi(pct,0,100)/100.)
func now()->int:return int(clock.call()) if clock.is_valid() else int(Time.get_unix_time_from_system())
func failed(s:String)->bool:why=s;items.clear();pending.clear();return false
func load_source(base:String,ledger_=null,paid:bool=false)->bool:
	root=base;births=ledger_;cfg=settings();items={};path="";version_path="";stamp=[];source_sha="";pending={};why=""
	# A paid valid receipt retains its frozen mode and deadline even when
	# future brewing/use is disabled or invalidated. Source rows still must match.
	if not paid and (cfg.is_empty() or not cfg.enabled):return failed("本机经验丹规则关闭或无效。")
	var db=Db.new();db.root_path=base;path=db._safe_file(["ini","sdb_tsv","ItemType.tsv"]);version_path=db._safe_file(["version.dat"])
	if version_path.is_empty() or FileAccess.get_size(version_path)>256 or FileAccess.get_file_as_string(version_path).strip_edges()!="5670":return failed("经验丹仅核实当前5670原物品。")
	var f=FileAccess.open(path,FileAccess.READ) if path!="" else null
	if not f or f.get_length()<1 or f.get_length()>64*1024*1024:return failed("缺原经验丹物品明文。")
	var n=f.get_length();var data=f.get_buffer(n)
	if data.size()!=n or data.has(0):return failed("原物品表不完整或非明文。")
	var raw=data.get_string_from_utf8()
	if raw.to_utf8_buffer()!=data and not (data.slice(0,3)==PackedByteArray([239,187,191]) and raw.to_utf8_buffer()==data.slice(3)):return failed("物品表编码有损。")
	var hc=HashingContext.new();hc.start(HashingContext.HASH_SHA256);hc.update(data);source_sha=hc.finish().hex_encode();stamp=[FileAccess.get_modified_time(path),n]
	var lines=raw.trim_prefix("\uFEFF").split("\n");var h=lines[0].trim_suffix("\r").split("\t");var col={}
	var zeros=["ucUseRule","uIDAction","usRequiredLevel","ucRequiredSex","ucRequiredProfession","unReqStatus","unAttrValueAdd_0","unAttrValueAdd_1"]
	for k in ["uID","szName","strTypeDesc","strDesc","uAmountLimit"]+zeros:
		if h.count(k)!=1:return failed("原经验丹物品列不匹配。")
		col[k]=h.find(k)
	var seen={};var reject={}
	for i in range(1,lines.size()):
		var ln=lines[i].trim_suffix("\r")
		if col.uID==0 and not FACTS.has(ln.get_slice("\t",0)):continue
		if ln.length()>32000:return failed("原物品行超限。")
		var a=ln.split("\t")
		if a.size()<=col.uID or not FACTS.has(a[col.uID]):continue
		var id=a[col.uID];var d=FACTS[id];var ok=a.size()==h.size() and not seen.has(id) and a[col.szName]==d[0] and a[col.strTypeDesc]=="丹药" and a[col.uAmountLimit]=="1" and a[col.strDesc]==d[3]
		for k in zeros:ok=ok and a[col[k]]=="0"
		if not ok:reject[id]=true;continue
		seen[id]={"name":d[0],"level":d[1],"amount":percentage(id,str(cfg.get("mode","guide"))),"stat":"experience_pct"}
	for id in seen:
		if not reject.has(id):items[id]=seen[id]
	return not items.is_empty() or failed("未核实任何原经验丹。")
func source_current(full:bool=false)->bool:
	return not stamp.is_empty() and FileAccess.file_exists(version_path) and FileAccess.get_size(version_path)<=256 and FileAccess.get_file_as_string(version_path).strip_edges()=="5670" and FileAccess.file_exists(path) and FileAccess.get_modified_time(path)==stamp[0] and FileAccess.get_size(path)==stamp[1] and (not full or FileAccess.get_sha256(path)==source_sha)
func available_item(id:String)->bool:return items.has(id) and cfg==settings() and cfg.get("enabled",false) and source_current()
static func expected_avatar(pet:Dictionary)->String:
	# Old formally named demonstration roster used these two exact original
	# appearances before per-pet avatar was persisted; do not infer other IDs.
	var raw=pet.get("avatar",{"200110":"monster_101","311700":"monster_146"}.get(pet.get("type_id"),""))
	return raw if raw is String and raw.begins_with("monster_") else ""
func target(p:Dictionary,key:String)->Dictionary:
	var owner=Yuan.owner(p)
	if owner.is_empty():return {}
	if key=="hero":return {"key":"hero","name":owner.name,"type":"","fp":""}
	if key=="yuan":
		var st=Yuan.status(p);var y=Yuan.policy()
		return {"key":"yuan","name":"本人元婴","type":"","fp":""} if st.ok and st.exists and not y.is_empty() and y.enabled and Yuan.source_ok(root) else {}
	if not key.begins_with("pet/") or births==null:return {}
	var roster=key.substr(4);var who=Care.new().subject(p,roster)
	if who.is_empty() or who.uid=="" or expected_avatar(who.pet)=="":return {}
	var rec=births.inspect(who.pet)
	if not rec.ok or rec.uid!=who.uid:return {}
	# No duplicated saved birth identity may redirect one spent item to another pet.
	var count=0
	for pet in p.get("pets",{}).values():
		if pet is Dictionary and pet.get("birth6") is Dictionary and pet.birth6.get("uid")==who.uid:count+=1
	if count!=1:return {}
	return {"key":"pet:"+who.uid,"name":who.name,"roster":roster,"type":str(who.pet.type_id),"fp":str(rec.rule_fingerprint)}
func ledger(p:Dictionary,t:int)->Dictionary:
	var owner=Yuan.owner(p)
	if owner.is_empty() or not Role._exact_int(t,1,MAX_TIME-1800):return {}
	if not p.has(KEY):return {"version":1,"owner":owner,"last_clock":t,"targets":{}}
	var d=p[KEY]
	if not d is Dictionary or d.size()!=4 or not Role._exact_int(d.get("version"),1,1) or not Yuan.owner_matches(d.get("owner"),owner) or not Role._exact_int(d.get("last_clock"),1,t) or not d.get("targets") is Dictionary or d.targets.size()>256:return {}
	for k in d.targets:
		if not k is String or (k not in ["hero","yuan"] and (not k.begins_with("pet:") or k.length()<5 or k.length()>164)):return {}
		var r=d.targets[k]
		if not r is Dictionary or r.size()!=8 or not r.get("item") is String or not FACTS.has(r.item) or r.get("mode") not in MODES or not Role._exact_int(r.get("pct"),percentage(r.item,r.mode),percentage(r.item,r.mode)) or not Role._exact_int(r.get("at"),1,int(d.last_clock)) or not Role._exact_int(r.get("until"),int(r.at)+1,int(r.at)+1800) or not r.get("breeder") is bool or not r.get("type") is String or not r.get("fp") is String:return {}
		if k.begins_with("pet:"):
			if not r.type.is_valid_int() or r.fp.length()!=64 or not r.fp.is_valid_hex_number() or r.breeder:return {}
		elif r.type!="" or r.fp!="" or (k=="yuan" and r.breeder):return {}
	return d.duplicate(true)
func active_record(p:Dictionary,key:String,t:int)->Dictionary:
	var d=ledger(p,t);var who=target(p,key)
	if d.is_empty() or who.is_empty():return {}
	var r=d.targets.get(who.key,{})
	return r if not r.is_empty() and int(r.at)<=t and int(r.until)>t and items.has(r.item) and r.type==who.type and r.fp==who.fp else {}
func check(p:Dictionary,key:String,id:String,t:int)->Dictionary:
	if not available_item(id) or not p.get("inventory") is Dictionary or not Role._exact_int(p.inventory.get(id),1,999999):return no("原经验丹未核/规则关闭，或实际背包没有该药。")
	var who=target(p,key);var d=ledger(p,t)
	if who.is_empty() or d.is_empty():return no("未核实际目标身份，药效记录或时钟异常。")
	var old=d.targets.get(who.key,{})
	var pct=percentage(id,cfg.mode)
	if not old.is_empty() and int(old.until)>t and int(old.pct)>=pct:return no("此身体已有同等或更强经验丹；不重复叠加、续时或消耗。")
	return {"ok":true,"who":who,"id":id,"name":items[id].name,"pct":pct,"mode":cfg.mode,"duration":int(cfg.duration_seconds),"breeder":bool(cfg.apply_breeder and key=="hero"),"count":int(p.inventory[id]),"old":old,"message":"给%s服%s：普通胜利实际自身基础经验 +%d%%，持续%d秒；仅该身体，强药替弱药。"%[who.name,items[id].name,pct,int(cfg.duration_seconds)]}
func quote(p:Dictionary,key:String,id:String)->Dictionary:
	pending={};var q=check(p,key,id,now())
	if not q.ok:return q
	serial+=1;pending={"token":serial,"key":key,"quote":q.duplicate(true),"before":p.duplicate(true)};q.token=serial;return q
func cancel()->void:pending={}
func commit(p:Dictionary,tok:int,write:Callable)->Dictionary:
	if pending.is_empty() or pending.token!=tok:return no("预览取消、过期或已结算。")
	var own=pending;pending={};var q=own.quote;var t=now()
	if p!=own.before or not write.is_valid() or not source_current(true) or check(p,own.key,q.id,t)!=q:return no("实际物品、身份、原表、时间或规则改变，请重新预览。")
	var d=ledger(p,t);d.last_clock=t
	for k in d.targets.keys():
		if int(d.targets[k].until)<=t:d.targets.erase(k)
	if d.targets.size()>=256 and not d.targets.has(q.who.key):return no("本机独立药效记录已满。")
	d.targets[q.who.key]={"item":q.id,"mode":q.mode,"pct":q.pct,"at":t,"until":t+q.duration,"breeder":q.breeder,"type":q.who.type,"fp":q.who.fp}
	var next=p.duplicate(true);next[KEY]=d
	if q.count==1:next.inventory.erase(q.id)
	else:next.inventory[q.id]=q.count-1
	var r=write.call(next)
	if not r is Dictionary or not r.get("ok",false):return no("保存失败，丹药和经验药效均未改变。")
	p.inventory=next.inventory;p[KEY]=d
	return {"ok":true,"message":"已为%s服药。只影响有效期内真实普通斗法实际经验份额。"%q.who.name}
# Called only for real owned ally pet bodies constructed by the simulator.
static func tag(unit:Dictionary,pet:Dictionary,birth_reader)->void:
	if birth_reader==null or unit.get("side")!="ally" or unit.get("id") not in ["pet1","pet2"]:return
	var info=birth_reader.inspect(pet)
	if info.ok:unit.xp_draught_uid=info.uid
# The actual battle units plus ONLY actually entered first-echelon/deputy bodies.
# Uncalled reserves in the bank are excluded even if their original models were prepared.
static func participants(sim)->Dictionary:
	var all=sim.units.values()
	if sim.relief!=null:
		for key in sim.relief.entered:
			if sim.relief.bank.has(key):all.append(sim.relief.bank[key])
	var result={}
	for u in all:
		if u.get("side")!="ally" or u.get("id") not in ["pet1","pet2"] or not u.get("xp_draught_uid") is String or str(u.get("source_pet_id",""))=="":continue
		result[u.source_pet_id]={"uid":u.xp_draught_uid,"type":u.source_type,"avatar":u.source_appearance}
	return result
# Source validation and actual victory time are evaluated atomically within
# the ordinary settlement candidate. No standalone XP grant or gold/item change.
static func stage(p:Dictionary,res:Dictionary,root_:String,birth_reader,ordinary:bool,completed_at:int=-1)->Dictionary:
	var out={"hero":0,"yuan":0,"breeder":false,"pets":{}}
	if not ordinary or not p.has(KEY) or Yuan.owner(p).is_empty() or root_=="":return out
	var wall=int(Time.get_unix_time_from_system());var t=wall if completed_at==-1 else completed_at
	if t<=0 or t>wall:return out
	if cached==null or cached.root!=root_ or not cached.source_current(true):
		cached=load("res://game/experience_draughts.gd").new()
		if not cached.load_source(root_,birth_reader,true):return out
	cached.births=birth_reader
	var d=cached.ledger(p,t)
	if d.is_empty():return out
	var r=cached.active_record(p,"hero",t)
	if not r.is_empty():out.hero=int(r.pct);out.breeder=r.breeder
	r=cached.active_record(p,"yuan",t) if res.has("yuanying") else {}
	if not r.is_empty():out.yuan=int(r.pct)
	var proof=res.get(RECEIPT,{})
	if proof is Dictionary and proof.get("battle_id")==res.get("battle_id") and proof.get("pets") is Dictionary and proof.pets.size()<=12:
		for key in proof.pets:
			if not key is String:continue
			var mark=proof.pets[key];var who=cached.target(p,"pet/"+key)
			if who.is_empty() or not mark is Dictionary or mark.size()!=3 or "pet:"+str(mark.get("uid",""))!=who.key or mark.get("type")!=who.type or mark.get("avatar")!=expected_avatar(p.pets[key]):continue
			var unit_rows=res.get("units",[]);var direct=unit_rows is Array and unit_rows.any(func(u):return u is Dictionary and u.get("side")=="ally" and u.get("id") in ["pet1","pet2"] and u.get("source_pet_id")==key and u.get("xp_draught_uid")==mark.uid and u.get("source_type")==mark.type and u.get("source_appearance")==mark.avatar)
			var relief=res.get("relief_participants",[])
			if not direct and (not relief is Array or key not in relief):continue
			var pet=cached.active_record(p,"pet/"+key,t)
			if not pet.is_empty():out.pets[key]=int(pet.pct)
	d.last_clock=t
	for key in d.targets.keys():
		if int(d.targets[key].until)<=t:d.targets.erase(key)
	out.ledger=d
	return out
