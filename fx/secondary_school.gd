extends RefCounted
## Visual cues only. Results come exclusively from the action's actual battle events.
const NAMES={"300005":"化兵咒","400028":"横扫千军","501001":"六合箭","300526":"凶兽离魂","400027":"猛虎破","501003":"万箭穿心","300054":"烈风蚀骨","400020":"天雷返"}
static func plan(events:Array,idx:int,actions:Dictionary,chest:Callable,foot:Callable)->Dictionary:
	if idx<0 or idx>=events.size() or not chest.is_valid() or not foot.is_valid():return {}
	var cast:Dictionary=events[idx];var id=str(cast.get("skill",""));var who=str(cast.get("actor",""))
	if not NAMES.has(id) or cast.get("kind")!="cast" or who=="":return {}
	# 400020's verified original row is self-target charge only, not release.
	if id=="400020" and (cast.get("phase","")!="charge" or cast.get("target","")!=who):return {}
	var beats:=clampi(int(actions.get("uHitCount",0)),0,32) if int(actions.get("bHasHit",0)) else 0
	var gap:=maxi(int(actions.get("uHitInterval",0)),0)*.001
	var t:=maxi(int(actions.get("uTimeDelayBeforeStart",0)),0)*.001
	var timeline:Array=[]
	for p in [["bHasIntone","uIntoneAction","uIntoneDelay"],["bHasAtk","uAtkAction","uAtkDelay"]]:
		if int(actions.get(p[0],0))==0:continue
		var n:=int(actions.get(p[1],0));if n>0:timeline.append({"at":t,"code":n})
		t+=maxi(int(actions.get(p[2],0)),0)*.001
	var last:=t+maxi(0,beats-1)*gap
	if int(actions.get("bHasBack",0)) and int(actions.get("uBackAction",0))>0:timeline.append({"at":last,"code":int(actions.uBackAction)})
	var got={};var dead={};var result={}
	for i in range(idx+1,events.size()):
		var e:Dictionary=events[i];if e.get("kind")=="cast":break
		if str(e.get("skill",""))!=id or str(e.get("actor",""))!=who:continue
		var dst:=str(e.get("target",""));if dst=="":continue
		if e.get("kind")=="defeat":dead[dst]=true
		elif not got.has(dst):
			if id=="300005":
				if e.get("kind")!="debuff" or e.get("stat")!="outgoing_damage" or int(e.get("percent",0))<=0 or int(e.get("amount",0))<=0:continue
			elif id=="300526":
				# Only committed sleep creates an original impact. A resisted attempt,
				# later skip or an awakening event never fabricates a hit.
				if e.get("kind")!="sleep" or int(e.get("amount",0))<=0:continue
			elif id=="400020":
				if e.get("kind")!="charge" or dst!=who or int(e.get("amount",0))<=0:continue
			elif e.get("kind")!="damage" or int(e.get("amount",0))<=0:continue
			got[dst]=i
	for dst in got:result[got[dst]]=t if dead.has(dst) else last
	var pulses:Array=[]
	for i in beats:
		var entries=[];var mid=Vector2.ZERO
		for dst in got:
			if i>0 and dead.has(dst):continue
			var aim=chest.call(dst)
			if not aim is Vector2:continue
			entries.append({"id":dst,"pos":aim});mid+=Vector2(foot.call(dst))
		pulses.append({"contacts":entries,"ground":mid/maxi(1,entries.size())})
	return {"motions":timeline,"pulses":pulses,"effect_time":result}

static func release_effect_time(events:Array,idx:int)->Dictionary:
	# No release route is recovered. Use local result-label timing ONLY, not the
	# source charge timing, sound, actor movement, or caster/target groups.
	if idx<0 or idx>=events.size():return {}
	var cast:Dictionary=events[idx]
	if cast.get("kind")!="cast" or str(cast.get("skill"))!="400020" or cast.get("phase")!="release" or cast.get("actor")==cast.get("target"):return {}
	var result={}
	for i in range(idx+1,events.size()):
		var e:Dictionary=events[i]
		if e.get("kind")=="cast":break
		if e.get("kind")=="damage" and str(e.get("skill"))=="400020" and e.get("actor")==cast.get("actor") and e.get("target")==cast.get("target") and int(e.get("amount",0))>0:
			result[i]=.15
			break
	return result
