extends RefCounted
## These IDs are assignments in the offline party, not proof of original class ownership.
## Restore their actual source cues; the simulator already decided HP, heal and status.
const OUTCOME={"760023":"damage","300077":"weaken","6101364":"heal","6197192":"heal","6297192":"heal","6197196":"cleanse","6197191":"revive"}
const CORE_HEALS={"6197192":"1级治疗","6297192":"2级治疗"}
const CORE_ACTIVE={"6197192":"1级治疗","6297192":"2级治疗","6197196":"解除不良","6197191":"复生"}
const CORE_AUTO_REVIVE=["6197197","6297197","6397197","6497197","6597197","6697197","6797197","6897197"]
const CORE_REGEN=["6198076","6298076","6398076","6498076"]
const CORE_EVADE=["6197200","6297200","6397200","6497200","6597200","6198200"]

static func core_active_result(id:String,e:Dictionary)->bool:
	if not CORE_ACTIVE.has(id) or e.get("kind")!=OUTCOME[id]:return false
	var amount=int(e.get("amount",-1))
	if CORE_HEALS.has(id):return amount>=0
	if id=="6197191":return e.get("phase")=="core_active_revive" and amount>0
	var removed=e.get("removed",null)
	return e.get("phase")=="core_cleanse" and amount>=0 and removed is Array and amount==removed.size() and removed.all(func(x):return x is String and not x.is_empty())

static func core_active_label(id:String,e:Dictionary)->String:
	if not core_active_result(id,e):return ""
	var n=int(e.amount)
	if CORE_HEALS.has(id):return "生命已满" if n==0 else "+%d"%n
	if id=="6197191":return "复生 +%d"%n
	return "解除%d项不良状态"%n if n>0 else "无不良状态"

static func auto_revive_result(snap:Dictionary,appearances:Dictionary,events:Array,idx:int)->bool:
	if idx<1 or idx>=events.size():return false
	var e:Dictionary=events[idx];var dead:Dictionary=events[idx-1];var id=str(e.get("target",""));var ty=str(e.get("core_source_type",""));var look=str(e.get("core_actor_appearance",""));var key=str(e.get("core_pet_key",""))
	if e.get("kind")!="revive" or e.get("phase")!="core_auto_revive" or str(e.get("skill","")) not in CORE_AUTO_REVIVE or e.get("actor")!=id or id not in ["pet1","pet2"] or int(e.get("amount",0))<=0 or dead.get("kind")!="defeat" or dead.get("target")!=id or ty.is_empty() or look.is_empty() or key.is_empty() or appearances.get(id)!=look:return false
	for u in snap.get("units",[]):
		if u.get("id")==id:return u.get("side")=="ally" and str(u.get("source_type",""))==ty and str(u.get("source_appearance",""))==look and str(u.get("source_pet_id",""))==key
	return false

static func passive_regen(e:Dictionary)->bool:
	return str(e.get("skill","")) in CORE_REGEN and e.get("phase")=="core_regen" and e.get("kind")=="heal" and e.get("actor")==e.get("target") and str(e.get("target","")) in ["pet1","pet2"] and int(e.get("amount",0))>0

static func passive_evade(e:Dictionary)->bool:
	return str(e.get("skill","")) in CORE_EVADE and e.get("kind")=="evade" and int(e.get("amount",-1))==0 and e.get("actor")!=e.get("target") and str(e.get("target","")) in ["pet1","pet2"] and not str(e.get("incoming_skill","" )).is_empty()


static func core_owner(snap:Dictionary,appearances:Dictionary,cast:Dictionary)->bool:
	if not CORE_ACTIVE.has(str(cast.get("skill",""))):return false
	var who=str(cast.get("actor",""));var ty=str(cast.get("core_source_type",""));var look=str(cast.get("core_actor_appearance",""))
	if who not in ["pet1","pet2"] or ty.is_empty() or not ty.is_valid_int() or not look.begins_with("monster_") or appearances.get(who)!=look:return false
	for unit in snap.get("units",[]):
		if unit.get("id")==who:return unit.get("side")=="ally" and str(unit.get("source_type",""))==ty and str(unit.get("source_appearance",""))==look
	return false

static func core_results(events:Array,start:int)->Dictionary:
	if start<0 or start>=events.size():return {}
	var c:Dictionary=events[start];var id=str(c.get("skill",""));var who=str(c.get("actor",""));var dst=str(c.get("target",""))
	if not CORE_ACTIVE.has(id) or c.get("kind")!="cast" or who.is_empty() or dst.is_empty():return {}
	for j in range(start+1,events.size()):
		var e:Dictionary=events[j]
		if e.get("kind")=="cast":break
		if core_active_result(id,e) and str(e.get("skill",""))==id and str(e.get("actor",""))==who and str(e.get("target",""))==dst and (not e.has("rank") or e.rank==c.get("rank",1)):return {j:true}
	return {}
static func contacts(events:Array,start:int,actions:Dictionary,chest:Callable,feet:Callable)->Dictionary:
	if start<0 or start>=events.size() or actions.is_empty() or not chest.is_valid() or not feet.is_valid():return {}
	var cast=events[start];var id=str(cast.get("skill",""));var who=str(cast.get("actor",""))
	if cast.get("kind")!="cast" or who=="" or not OUTCOME.has(id) or int(actions.get("bHasHit",0))!=1:return {}
	# These three actual source rows have exactly one hit phase, even with two
	# individual heal receipts. Unknown source variants must not fabricate extra pulses.
	if int(actions.get("uHitCount",0))!=1:return {}
	var delay=0.001*int(actions.get("uTimeDelayBeforeStart",0))
	if int(actions.get("bHasIntone",0))==1:delay+=0.001*int(actions.get("uIntoneDelay",0))
	if int(actions.get("bHasAtk",0))==1:delay+=0.001*int(actions.get("uAtkDelay",0))
	var recipients=[];var seen={};var ground=Vector2.ZERO;var timing={};var one=core_results(events,start) if CORE_ACTIVE.has(id) else {}
	for j in range(start+1,events.size()):
		var e=events[j]
		if e.get("kind")=="cast":break
		if e.get("kind")!=OUTCOME[id] or e.get("actor")!=who or e.get("skill")!=id:continue
		if CORE_ACTIVE.has(id) and not one.has(j):continue
		if e.has("rank") and e.rank!=cast.get("rank",1):continue
		var dst=str(e.get("target",""))
		if dst=="" or seen.has(dst):continue
		# A legal heal resolves on both selected recipients, including full HP for +0;
		# positive recovery is never invented. The outcome event decides the targets.
		if not CORE_ACTIVE.has(id) and (int(e.get("amount",0))<0 or (e.get("kind")!="heal" and int(e.get("amount",0))==0)):continue
		seen[dst]=true;timing[j]=delay
		recipients.append({"id":dst,"pos":chest.call(dst)});ground+=Vector2(feet.call(dst))
	if not recipients.is_empty():ground/=float(recipients.size())
	return {"pulses":[{"contacts":recipients,"ground":ground}],"effect_time":timing}
