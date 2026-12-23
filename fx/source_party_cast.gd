extends RefCounted
## These IDs are assignments in the offline party, not proof of original class ownership.
## Restore their actual source cues; the simulator already decided HP, heal and status.
const OUTCOME={"760023":"damage","300077":"weaken","6101364":"heal","6197192":"heal","6297192":"heal"}
const CORE_HEALS={"6197192":"1级治疗","6297192":"2级治疗"}

static func core_owner(snap:Dictionary,appearances:Dictionary,cast:Dictionary)->bool:
	if not CORE_HEALS.has(str(cast.get("skill",""))):return false
	var who=str(cast.get("actor",""));var ty=str(cast.get("core_source_type",""));var look=str(cast.get("core_actor_appearance",""))
	if who not in ["pet1","pet2"] or ty.is_empty() or not ty.is_valid_int() or not look.begins_with("monster_") or appearances.get(who)!=look:return false
	for unit in snap.get("units",[]):
		if unit.get("id")==who:return unit.get("side")=="ally" and str(unit.get("source_type",""))==ty and str(unit.get("source_appearance",""))==look
	return false

static func core_results(events:Array,start:int)->Dictionary:
	if start<0 or start>=events.size():return {}
	var c:Dictionary=events[start];var id=str(c.get("skill",""));var who=str(c.get("actor",""));var dst=str(c.get("target",""))
	if not CORE_HEALS.has(id) or c.get("kind")!="cast" or who.is_empty() or dst.is_empty():return {}
	for j in range(start+1,events.size()):
		var e:Dictionary=events[j]
		if e.get("kind")=="cast":break
		if e.get("kind")=="heal" and str(e.get("skill",""))==id and str(e.get("actor",""))==who and str(e.get("target",""))==dst and (not e.has("rank") or e.rank==c.get("rank",1)) and int(e.get("amount",-1))>=0:return {j:true}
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
	var recipients=[];var seen={};var ground=Vector2.ZERO;var timing={};var one=core_results(events,start) if CORE_HEALS.has(id) else {}
	for j in range(start+1,events.size()):
		var e=events[j]
		if e.get("kind")=="cast":break
		if e.get("kind")!=OUTCOME[id] or e.get("actor")!=who or e.get("skill")!=id:continue
		if CORE_HEALS.has(id) and not one.has(j):continue
		if e.has("rank") and e.rank!=cast.get("rank",1):continue
		var dst=str(e.get("target",""))
		if dst=="" or seen.has(dst):continue
		# A legal heal resolves on both selected recipients, including full HP for +0;
		# positive recovery is never invented. The outcome event decides the targets.
		if int(e.get("amount",0))<0 or (e.get("kind")!="heal" and int(e.get("amount",0))==0):continue
		seen[dst]=true;timing[j]=delay
		recipients.append({"id":dst,"pos":chest.call(dst)});ground+=Vector2(feet.call(dst))
	if not recipients.is_empty():ground/=float(recipients.size())
	return {"pulses":[{"contacts":recipients,"ground":ground}],"effect_time":timing}
