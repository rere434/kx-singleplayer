extends RefCounted
## Source-only direct immortal recipes. Original rows have no graphic group or sound.
## The simulator is sole owner of GP and HP; multiple source beats never add damage.
const NAMES={"400040":"金刚破","500055":"漫天箭雨"}
const GP={"400040":200,"500055":300}
const MP=65
const Thunder=preload("res://fx/immortal_thunder_presentation.gd")
const Spring=preload("res://fx/immortal_spring_presentation.gd")
const Native=preload("res://fx/native_pet_presentation.gd")
static func original(id:String,r:Dictionary)->bool:
	if not NAMES.has(id) or not r.get("actions") is Dictionary or r.get("groups")!=[] or r.get("sounds")!={}:return false
	var a=r.actions;var arrow=id=="500055"
	return [a.get("bHasIntone"),a.get("uIntoneAction"),a.get("uIntoneDelay"),a.get("bHasAtk"),a.get("uAtkAction"),a.get("uAtkDelay"),a.get("bHasFly"),a.get("uFlyIndex"),a.get("bHasHit"),a.get("uHitAction"),a.get("uHitCount"),a.get("uHitInterval"),a.get("bHasBack"),a.get("uBackAction"),a.get("uTimeDelayBeforeStart"),a.get("uNextDelay")]==(["1","901","0","1","610","2000","0","2","1","320","3","1800","0","0","0","1000"] if arrow else ["0","0","0","1","607","1000","0","0","1","320","1","0","0","0","0","1000"])

static func cast_valid(snap:Dictionary,looks:Dictionary,c:Dictionary)->bool:
	var id=str(c.get("skill",""));var u=Thunder.owner(snap,looks);var rank_=Native.rank(c)
	if not GP.has(id) or u.is_empty() or int(u.get("hp",0))<=0 or c.get("kind")!="cast" or c.get("actor")!="hero1" or c.get("source_id")!="hero1" or c.get("learned_immortal")!=true or not c.has("rank") or rank_<1 or rank_>12 or int(c.get("amount",-1))!=MP or c.get("gp_cost")!=GP[id] or c.get("source_body")!=u.get("source_appearance") or c.get("source_appearance")!=c.get("source_body"):return false
	if not Thunder.integer(c.get("gp_before"),GP[id],int(u.max_god_power)) or not Thunder.integer(c.get("gp_after"),0,int(u.max_god_power)) or int(c.gp_before)!=int(u.god_power) or int(c.gp_before)-int(c.gp_after)!=GP[id]:return false
	if not c.get("source_route") is Dictionary or not original(id,c.source_route) or not Thunder.integer(c.get("percent"),1,1000) or int(c.get("source_visual_beats",0))!=(3 if id=="500055" else 1):return false
	var picked=c.get("immortal_direct_targets",[])
	if not picked is Array or picked.size()!=1 or picked[0]!=c.get("target") or c.get("target_count")!=1 or str(c.get("target_body","")).is_empty() or looks.get(c.target)!=c.target_body:return false
	return snap.get("units",[]).any(func(v):return v.get("id")==c.target and v.get("side")=="enemy" and int(v.get("hp",0))>0 and v.get("source_appearance")==c.target_body)

static func damage_bound(c:Dictionary,e:Dictionary)->bool:
	return e.get("skill")==c.get("skill") and e.get("actor")==c.get("actor") and e.get("source_id")==c.get("source_id") and e.get("source_body")==c.get("source_body") and e.get("source_appearance")==c.get("source_appearance") and e.get("target")==c.get("target") and e.get("target_body")==c.get("target_body") and e.has("rank") and Native.rank(e)==Native.rank(c) and e.get("learned_immortal")==true and e.get("percent")==c.get("percent") and e.get("source_visual_beats")==c.get("source_visual_beats")

static func plan(snap:Dictionary,looks:Dictionary,events:Array,idx:int,chest:Callable,foot:Callable)->Dictionary:
	if idx<0 or idx>=events.size() or not chest.is_valid() or not foot.is_valid():return {}
	var c:Dictionary=events[idx]
	if not cast_valid(snap,looks,c):return {}
	var id=str(c.skill);var arrow=id=="500055";var found=-1;var dead=false
	for i in range(idx+1,events.size()):
		var e:Dictionary=events[i]
		if e.get("kind")=="cast":break
		if e.get("skill")!=id:continue
		if e.get("kind") not in ["damage","defeat"]:continue
		if not damage_bound(c,e):return {}
		if e.get("kind")=="damage":
			if found>=0 or not Thunder.integer(e.get("amount"),0,1000000000):return {}
			found=i
		elif found<0 or dead:return {}
		else:dead=true
	var spans=[2.,3.8,5.6] if arrow else [1.]
	var pulses=[];var effect_time={}
	for i in spans.size():
		var contacts=[]
		if found>=0 and (i==0 or not dead):
			var chest_pos=chest.call(c.target)
			if not chest_pos is Vector2:return {}
			contacts.append({"id":c.target,"pos":chest_pos})
		pulses.append({"at":spans[i],"contacts":contacts,"ground":Vector2(foot.call(c.target)) if not contacts.is_empty() else Vector2.ZERO})
	if found>=0:effect_time[found]=spans[0] if dead else spans[-1]
	return {"motions":[{"at":0.,"code":901},{"at":0.,"code":610}] if arrow else [{"at":0.,"code":607}],"pulses":pulses,"effect_time":effect_time,"first_impact":spans[0]}

static func gain_label(snap:Dictionary,looks:Dictionary,events:Array,idx:int)->String:
	# Verify one actual debit for this family before displaying a recovery.
	if idx<0 or idx>=events.size():return ""
	var prior={}
	for i in idx:
		var c=events[i]
		if c.get("kind")=="god_power_gain":return ""
		if c.get("kind")=="cast" and NAMES.has(str(c.get("skill",""))):
			if not prior.is_empty() or not cast_valid(snap,looks,c):return ""
			prior=c
	if prior.is_empty():return Spring.gain_label(snap,looks,events,idx)
	var u=Thunder.owner(snap,looks);var e:Dictionary=events[idx]
	if u.is_empty() or e.get("kind")!="god_power_gain" or e.get("skill")!="" or e.get("actor")!="hero1" or e.get("target")!="hero1" or e.get("source_body")!=u.source_appearance or e.get("god_rank")!=u.god_rank or e.get("max_god_power")!=u.max_god_power or e.get("gp_before")!=prior.gp_after:return ""
	if not Thunder.integer(e.get("amount"),1,int(u.max_god_power)) or not Thunder.integer(e.get("gp_after"),1,int(u.max_god_power)) or int(e.gp_after)-int(e.gp_before)!=int(e.amount):return ""
	return "神力 +%d"%int(e.amount)
