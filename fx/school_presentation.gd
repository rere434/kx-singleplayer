extends RefCounted
## Local display only. Combat has already debited its cost and committed each HP delta.
## One recipient is never inferred from the selected unit or from its screen position.
const NAMES={"100001":"飞仙剑阵","100701":"万剑诀","600008":"绝命之刃","600005":"幻雷之刃"}
const TIMING_UI_STRIKE:=0.16 # ONLY separates three result labels; not an original strike interval.
static func plan(events:Array,start:int,actions:Dictionary,chest:Callable,feet:Callable)->Dictionary:
	if start<0 or start>=events.size() or not chest.is_valid() or not feet.is_valid():return {}
	var cast:Dictionary=events[start];var id:=str(cast.get("skill",""));var actor:=str(cast.get("actor",""))
	if not NAMES.has(id) or cast.get("kind")!="cast" or actor=="":return {}
	var motion:int=0
	for phase in [["bHasIntone","uIntoneAction"],["bHasAtk","uAtkAction"]]:
		if int(actions.get(phase[0],0)) and int(actions.get(phase[1],0))>0:
			motion=int(actions[phase[1]]);break
	var show:int=clampi(int(actions.get("uHitCount",0)),0,32) if int(actions.get("bHasHit",0)) else 0
	var when:float=maxf(0,float(actions.get("uTimeDelayBeforeStart",0)))*.001
	if int(actions.get("bHasIntone",0)):when+=maxf(0,float(actions.get("uIntoneDelay",0)))*.001
	if int(actions.get("bHasAtk",0)):when+=maxf(0,float(actions.get("uAtkDelay",0)))*.001
	var dt:float=maxf(0,float(actions.get("uHitInterval",0)))*.001
	var inds:Dictionary={};var dests:Array=[];var dead={};var floats:Dictionary={};var count_by:Dictionary={}
	for i in range(start+1,events.size()):
		var e:Dictionary=events[i];var dst=str(e.get("target",""));var k=str(e.get("kind",""))
		if k=="cast":break
		if not NAMES.has(id) or str(e.get("actor",""))!=actor or str(e.get("skill",""))!=id or dst.is_empty():continue
		if k=="defeat":dead[dst]=true;continue
		if k=="self_cost":
			if dst==actor:floats[i]=0.
			continue
		if k=="fatigue":
			floats[i]=when+(maxi(1,count_by.get(str(cast.get("target","")),0)))*TIMING_UI_STRIKE
			continue
		if k!=("buff" if id=="100001" else "damage"):continue
		if id!="100001" and int(e.get("amount",0))<=0:continue
		var prev=int(count_by.get(dst,0))
		if id=="600008":
			if dst!=str(cast.get("target","")) or prev>=3:continue
		elif prev>0:continue
		count_by[dst]=prev+1;inds[i]=dst
		if dst not in dests:dests.append(dst)
		# A measured net result is shown only once. For 100701 defer its single pop to the
		# last visual beat unless the authoritative battle event already killed the target.
		floats[i]=when+TIMING_UI_STRIKE*prev if id=="600008" else when
	for i in inds:
		if id=="100701" and not dead.has(inds[i]):floats[i]=when+dt*maxi(0,show-1)
	var pulses:Array=[]
	for beat in show:
		var c:Array=[];var mid:=Vector2.ZERO
		for dst in dests:
			if dead.has(dst) and beat>0:continue
			c.append({"id":dst,"pos":chest.call(dst)});mid+=Vector2(feet.call(dst))
		if not c.is_empty():mid/=float(c.size())
		pulses.append({"contacts":c,"ground":mid})
	return {"motion":motion,"pulses":pulses,"effect_time":floats}
