extends RefCounted
## Receiver locations come from performed actions; no ally search, healing or buff here.
const KINDS={"200022":"heal","200005":"buff"}
const NAMES={"200022":"先天愈伤术","200005":"神兵护法"}
static func plan(events:Array,start:int,actions:Dictionary,chest:Callable,feet:Callable)->Dictionary:
	if start<0 or start>=events.size() or not chest.is_valid() or not feet.is_valid():return {}
	var cast:Dictionary=events[start];var id=str(cast.get("skill",""))
	if not KINDS.has(id) or cast.get("kind")!="cast":return {}
	var contacts:Array=[];var ids:Dictionary={};var by_event:Dictionary={};var center=Vector2.ZERO
	# If no local manifest is supplied, no pretend original timing: only UI evidence is shown.
	var timed=not actions.is_empty() and int(actions.get("bHasHit",0))==1
	var lead=float(actions.get("uTimeDelayBeforeStart",0))
	if int(actions.get("bHasIntone",0)):lead+=float(actions.get("uIntoneDelay",0))
	if int(actions.get("bHasAtk",0)):lead+=float(actions.get("uAtkDelay",0))
	for j in range(start+1,events.size()):
		var e:Dictionary=events[j]
		if e.get("kind")=="cast":break
		if e.get("kind")!=KINDS[id] or e.get("actor")!=cast.get("actor") or str(e.get("skill"))!=id:continue
		var dst=str(e.get("target",""))
		if dst.is_empty() or ids.has(dst):continue
		ids[dst]=true
		contacts.append({"id":dst,"pos":chest.call(dst)});center+=Vector2(feet.call(dst))
		if timed:by_event[j]=maxf(0.,lead)/1000.
	if contacts.size()>0:center/=float(contacts.size())
	return {"pulses":[{"contacts":contacts,"ground":center}],"effect_time":by_event}
