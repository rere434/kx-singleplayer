extends RefCounted
## Native four independent families × ten initial places. The old single slot and
## its paid or in-flight individual are deliberately separate, never projected.
const H=preload("res://game/egg_hatch.gd")
const P=preload("res://game/egg_package.gd")
const E=preload("res://game/egg_family_evidence.gd")
const C=preload("res://game/capture_system.gd")
const B=preload("res://game/breeder_policy.gd")
const Journal=preload("res://game/pet_journal.gd")
const KEY="family_incubator_v1"
const RULES="res://rules/family_hatch.json"
const OVER="user://family_hatch.local.json"
const SLOTS=10
var model
var families=E.new()
var clock:Callable
static func no(s:String)->Dictionary:return {"ok":false,"message":s}
static func cfg()->Dictionary:
	var p=JSON.parse_string(FileAccess.get_file_as_string(RULES))
	if not p is Dictionary or p.size()!=3 or p.get("schema")!="kx.family-hatch/1":return {}
	var dir=DirAccess.open("user://")
	if dir==null or dir.is_link(OVER.get_file()) or dir.dir_exists(OVER.get_file()):return {}
	if FileAccess.file_exists(OVER):
		var f=FileAccess.open(OVER,FileAccess.READ)
		if f==null or f.get_length()>1024:return {}
		var v=JSON.parse_string(f.get_as_text());if not v is Dictionary:return {}
		for k in v:
			if k not in ["enabled","seconds"]:return {}
			p[k]=v[k]
	if not p.get("enabled") is bool or not P.n(p.get("seconds"),1,86400*30):return {}
	return p
func open(packs,clock_:Callable=Callable())->bool:
	model=packs;clock=clock_
	return families.prepare(model)
func now()->int:
	var t=clock.call() if clock.is_valid() else P.Rest.now()
	return int(t) if P.n(t,1,H.MAX_TIME) else 0
func state(p:Dictionary)->Dictionary:
	if not H.valid_save(p) or P.Rest.owner(p)=="":return {}
	var d=p.get(KEY,{"v":1,"owner":P.Rest.owner(p),"rev":0,"top":0,"slots":{}})
	if not d is Dictionary or d.size()!=5 or d.get("v")!=1 or d.get("owner")!=P.Rest.owner(p) or not P.n(d.get("rev"),0,1000000000) or not P.n(d.get("top"),0,100000000) or not d.get("slots") is Dictionary or d.slots.size()>SLOTS*4:return {}
	if int(d.rev)==0 and (int(d.top)>0 or not d.slots.is_empty()):return {}
	var seen={};var seen_uid={};var available=p.get(P.KEY,{}).get("receipts",{}) if p.get(P.KEY,{}) is Dictionary else null
	if not available is Dictionary or (int(d.top)>0 and not available.has(str(int(d.top)))):return {}
	var old_job=p.get(H.KEY,{}).get("job",{});var oldid=old_job.get("id","")
	for sk in d.slots:
		if not sk is String or sk.count(":")!=1:return {}
		var family=sk.get_slice(":",0);var place=sk.get_slice(":",1)
		if family not in E.Categories or not place.is_valid_int() or place!=str(int(place)) or int(place)<0 or int(place)>=SLOTS:return {}
		var j=d.slots[sk]
		if not j is Dictionary or j.size()!=7 or j.get("held")!=true or not P.n(j.get("paid"),0,0) or not P.n(j.get("started"),1,H.MAX_TIME) or not P.n(j.get("due"),int(j.started)+1,mini(H.MAX_TIME,int(j.started)+86400*30)) or not j.get("fingerprint") is String or j.fingerprint.length()!=64 or not j.get("pet") is Dictionary or not j.get("id") is String:return {}
		var serial=str(j.id).trim_prefix("hatched_")
		if not serial.is_valid_int() or str(int(serial))!=serial or j.id!="hatched_"+serial or not P.n(int(serial),1,int(d.top)) or seen.has(j.id) or p.pets.has(j.id) or oldid==j.id or not H.valid_pet(j.pet,j.id):return {}
		var a=j.pet.birth6.acquired;var r=available.get(serial,{})
		if a.get("native_held")!=true or a.get("egg_binding")!=j.fingerprint or not r is Dictionary or r.get("egg")!=a.egg_item_id or r.get("binding")!=j.fingerprint or r.get("uid")!=j.pet.birth6.get("uid") or seen_uid.has(r.get("uid")):return {}
		var verified=eligible_family(str(a.egg_item_id))
		if verified!="" and verified!=family:return {}
		seen[j.id]=true;seen_uid[r.uid]=true
	return d.duplicate(true)
func empty_slots(p:Dictionary,family:String)->Array:
	var d=state(p);var out=[]
	if d.is_empty() or family not in E.Categories:return out
	for i in SLOTS:
		var k=family+":"+str(i)
		if not d.slots.has(k):out.append(k)
	return out
func eligible_family(egg:String)->String:
	return str(families.by_egg.get(egg,{}).get("family",""))
func quote(p:Dictionary,family:String,e:String,amount,route:String)->Dictionary:
	var rules=cfg();var d=state(p);var source=eligible_family(e)
	if rules.is_empty() or not rules.enabled:return no("四系孵化参数无效或未开；已放入的蛋原样保留。")
	if model==null or not families.current() or source=="" or not model.facts.has(e):return no("缺真实物种或分系证据，未自动归类；可保留原持蛋。")
	var why=families.admission_reason(e);if why!="":return no(why)
	if source!=family:return no("不能跨系放蛋：该蛋属于"+source+"。")
	if d.is_empty() or not P.n(amount,1,SLOTS) or route not in ["held","exchange"]:return no("档位、数量或来源无效。")
	var spaces=empty_slots(p,family)
	if spaces.size()<int(amount):return no("%s仅余%d格，整笔拒绝。"%[family,spaces.size()])
	var raw=H.rules();var t=now();var n=H.next_serial(p)
	if raw.is_empty() or not raw.enabled or n<1 or n+int(amount)-1>100000000 or d.rev>=1000000000 or t<=0:return no("原出生、本机序号或时钟无效。")
	var timing=B.duration(p,int(rules.seconds),B.rules())
	if not timing.ok or t+int(timing.seconds)>H.MAX_TIME:return no("本机孵化时间无效。")
	if model.ledger(p).is_empty():return no("持蛋及付款记录未能对应。")
	var pay={}
	if route=="held":
		if int(p.inventory.get(e,0))<int(amount):return no("真正已付且持有的原蛋不够，未占格。")
	else:
		pay=model.quote_direct(p,e) if int(amount)==1 else model.quote_direct_batch(p,e,int(amount))
		if not pay.ok:return no(pay.message)
	var price=int(pay.get("price",0));var total=price*int(amount)
	return {"ok":true,"family":family,"egg":e,"route":route,"count":int(amount),"slots":spaces.slice(0,int(amount)),"revision":int(d.rev),"owner":d.owner,"top":n,"stock":int(p.inventory.get(e,0)),"binding":model.facts[e].fingerprint,"seconds":int(timing.seconds),"pay":pay,"price":price,"total":total,"message":"%s%s×%d，%s，直接放入%s空位；每枚%s后完成，可离线等待。"%["兑换" if route=="exchange" else "放入",model.facts[e].name,int(amount),"%d灵石"%total if route=="exchange" else "已付实物不再扣费",family,elapsed(int(timing.seconds))]}
static func elapsed(s:int)->String:
	return "%02d:%02d:%02d"%[int(s/3600),int(s/60)%60,s%60]
func place(p:Dictionary,request:Dictionary)->Dictionary:
	if model==null or not families.current(true) or not model.fresh(true):return no("本机来源有变化，请重新打开；原实物未动。")
	var q=quote(p,str(request.get("family","")),str(request.get("egg","")),request.get("count"),str(request.get("route","")))
	if not q.ok:return q
	for key in ["slots","revision","owner","top","stock","binding","seconds","pay","price","total"]:
		if request.get(key)!=q[key]:return no("格位、价格或时间规则已变；重新核对。")
	var candidate=p.duplicate(true)
	if q.route=="exchange":
		var tx=model.purchase_direct(p,q.pay) if q.count==1 else model.purchase_direct_batch(p,q.pay)
		if not tx.ok:return tx
		candidate=tx.profile
	var d=state(p);var fact=model.facts[q.egg];var first=now();var hcfg=H.rules()
	if first<=0 or first+int(q.seconds)>H.MAX_TIME or hcfg.is_empty():return no("时间或出生参数无效。")
	for idx in q.count:
		var serial=int(q.top)+idx;var id="hatched_"+str(serial)
		if candidate.pets.has(id):return no("个体已在队伍；交易取消。")
		var pet=H.newborn(candidate,id,fact,model.births,hcfg,true)
		if pet.is_empty() or not model.start(candidate,q.egg,serial,pet.birth6.uid,fact.fingerprint):return no("持蛋、出生或收据不一致；整笔未提交。")
		d.slots[q.slots[idx]]={"id":id,"started":first,"due":first+int(q.seconds),"paid":0,"fingerprint":fact.fingerprint,"pet":pet,"held":true}
		d.top=serial
	d.rev=int(d.rev)+1;candidate[KEY]=d
	if state(candidate).is_empty() or model.ledger(candidate).is_empty():return no("整笔格位/实物守恒校验失败。")
	return {"ok":true,"profile":candidate,"message":"已将%d枚%s蛋放入%s，逐枚独立计时。"%[q.count,fact.name,q.family],"slots":q.slots}
const Custody=preload("res://game/mature_egg_custody.gd")
func collect(p:Dictionary,slot:String,id:String,uid:String)->Dictionary:
	var d=state(p)
	if d.is_empty() or not d.slots.has(slot):return no("该格已空或存档不完整。")
	var j=d.slots[slot]
	if j.id!=id or j.pet.birth6.uid!=uid or p.pets.has(id):return no("所选个体已变；请重新选择。")
	var t=now()
	if t<=0 or t<int(j.due):return no("该枚尚未到期。")
	if model==null or not model.fresh(true) or not model.births.inspect(j.pet).ok or not model.receipt_valid(p,j) or eligible_family(str(j.pet.birth6.acquired.egg_item_id))!=slot.get_slice(":",0) or not families.current(true):return no("本机分系或出生原件未核；成蛋留在原格。")
	var cap=C.new();var c=p.duplicate(true)
	var conflict=Custody.conflict(p,id,uid,"family",slot)
	if conflict!="":return no(conflict)
	if not cap.attach_profile(c).ok:return no("随身名册未通过校验；原蛋保留，不自动修档。")
	var room_=cap.carry_room(c)
	if not room_.ok:return no(Custody.full_message(Custody.occupied(c),int(room_.limit)) if room_.get("full",false) else str(room_.message)+" 原蛋留格。")
	c.pets[id]=j.pet.duplicate(true);d.slots.erase(slot);d.rev=int(d.rev)+1;c[KEY]=d;Journal.released(c,id,model.births)
	if state(c).is_empty() or model.ledger(c).is_empty():return no("领取候选不一致；旧蛋保留。")
	return {"ok":true,"profile":c,"message":j.pet.name+"已领取，未强制出战。","id":id}
