extends RefCounted
## Presentation only; the owner’s exact-row source is read by the skill loader.
## Attack (641) immediately supersedes intone (901) if the original intone has 0 delay.
const ID="100008"
static func timeline(a:Dictionary)->Array:
	var t=clampi(int(a.get("uTimeDelayBeforeStart",0)),0,60000)*.001;var out:Array=[]
	for phase in [["bHasIntone","uIntoneAction","uIntoneDelay"],["bHasAtk","uAtkAction","uAtkDelay"]]:
		if int(a.get(phase[0],0))!=1:continue
		var code=int(a.get(phase[1],0))
		if code>0 and code<1000:out.append({"at":t,"code":code})
		t+=clampi(int(a.get(phase[2],0)),0,60000)*.001
	return out
