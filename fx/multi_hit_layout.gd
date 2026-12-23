extends RefCounted
## Derive *presentation* for the two pulses of Jianqi solely from committed per-target damage.
## No targeting, damage or state writes belong here. Ground origin uses the hit cohort's
## feet centroid (local staging, not a claimed source-engine coordinate).
const ID="100008"
static func plan(events:Array,start:int,actions:Dictionary,chest:Callable,feet:Callable,skill_id:String=ID)->Dictionary:
	if start<0 or start>=events.size() or actions.is_empty() or not chest.is_valid() or not feet.is_valid():return {}
	var cast=events[start]
	if cast.get("kind")!="cast" or str(cast.get("skill"))!=skill_id or int(actions.get("bHasHit",0))!=1:return {}
	var count=clampi(int(actions.get("uHitCount",0)),0,64)
	if count==0:return {}
	var by_target:Dictionary={};var by_event:Dictionary={};var pulses:Array=[]
	for _i in count:pulses.append({"contacts":[],"ground":Vector2.ZERO})
	var at=maxf(0,float(actions.get("uTimeDelayBeforeStart",0)))*.001
	if int(actions.get("bHasIntone",0)):at+=maxf(0,float(actions.get("uIntoneDelay",0)))*.001
	if int(actions.get("bHasAtk",0)):at+=maxf(0,float(actions.get("uAtkDelay",0)))*.001
	var gap=maxf(0,float(actions.get("uHitInterval",0)))*.001
	for j in range(start+1,events.size()):
		var e:Dictionary=events[j]
		if e.get("kind")=="cast":break
		if e.get("kind")!="damage" or str(e.get("skill"))!=skill_id or e.get("actor")!=cast.get("actor"):continue
		var dest=str(e.get("target",""))
		if dest.is_empty() or e.get("amount",0)<=0:continue
		var idx=int(by_target.get(dest,0))
		if idx>=count:continue
		by_target[dest]=idx+1
		var pos:Vector2=chest.call(dest);var foot:Vector2=feet.call(dest)
		pulses[idx].contacts.append({"id":dest,"pos":pos});pulses[idx].ground+=foot
		by_event[j]=at+gap*idx
	for p in pulses:
		if not p.contacts.is_empty():p.ground/=float(p.contacts.size())
	return {"pulses":pulses,"effect_time":by_event}
