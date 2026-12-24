extends RefCounted
## Read-only presentation receipts for 600006; no game HP/GP computation.
const ID="600006"
const NAME="雷霆之刃"
const MP=70
const GP=300
const Native=preload("res://fx/native_pet_presentation.gd")
static func integer(v,lo:int,hi:int)->bool:
	return typeof(v) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(v)) and float(v)==floorf(float(v)) and float(v)>=lo and float(v)<=hi
static func owner(snapshot:Dictionary,looks:Dictionary={}) -> Dictionary:
	var yuan=snapshot.get("yuanying",{})
	if not yuan is Dictionary or yuan.get("active","")=="yuan":return {}
	for u in snapshot.get("units",[]):
		if u.get("id")!="hero1" or u.get("side")!="ally":continue
		if not integer(u.get("god_rank"),11,999) or not integer(u.get("max_god_power"),1,1000000000) or not integer(u.get("god_power"),0,int(u.max_god_power)):return {}
		if u.get("source_type")=="yuan" or str(u.get("source_appearance","")).is_empty():return {}
		if not looks.is_empty() and u.get("source_appearance")!=looks.get("hero1"):return {}
		return u
	return {}
static func original_recipe(r:Dictionary)->bool:
	var a=r.get("actions",{})
	return a is Dictionary and [a.get("bHasIntone"),a.get("uIntoneAction"),a.get("bHasAtk"),a.get("uAtkAction"),a.get("bHasFly"),a.get("bHasHit"),a.get("uHitAction"),a.get("uHitCount"),a.get("uHitInterval"),a.get("uIntoneDelay"),a.get("uAtkDelay"),a.get("bHasBack"),a.get("uTimeDelayBeforeStart"),a.get("uNextDelay")]==["1","903","0","401","0","1","320","1","0","0","0","0","0","1000"] and r.get("groups")==[{"field":"strIntoneEffect","phase":"intone","anchor":"caster","name":"100knife1_conjure"},{"field":"strHitEffect","phase":"hit","anchor":"target","name":"twilightdance_hit"}] and r.get("sounds")=={"intone":"sound/skill-ltzr.wav"}
static func cast_valid(snapshot:Dictionary,looks:Dictionary,e:Dictionary)->bool:
	var u=owner(snapshot,looks)
	if u.is_empty() or int(u.get("hp",0))<=0 or e.get("kind")!="cast" or e.get("skill")!=ID or e.get("actor")!="hero1" or e.get("learned_immortal")!=true or not e.has("rank") or not integer(e.rank,1,12) or e.get("amount")!=MP or e.get("gp_cost")!=GP or e.get("source_body")!=u.get("source_appearance"):return false
	if not integer(e.get("gp_before"),GP,int(u.max_god_power)) or not integer(e.get("gp_after"),0,int(u.max_god_power)) or int(e.gp_before)!=int(u.god_power) or int(e.gp_before)-int(e.gp_after)!=GP:return false
	if not e.get("source_route") is Dictionary or not original_recipe(e.source_route):return false
	var targets=snapshot.get("units",[]).filter(func(v):return v.get("side")=="enemy" and int(v.get("hp",0))>0)
	if not integer(e.get("target_count"),1,2) or int(e.target_count)!=mini(2,targets.size()):return false
	return targets.any(func(v):return v.get("id")==e.get("target") and v.get("source_appearance")==looks.get(v.id))
static func plan(snapshot:Dictionary,looks:Dictionary,events:Array,i:int,chest:Callable,foot:Callable)->Dictionary:
	if i<0 or i>=events.size() or not chest.is_valid() or not foot.is_valid():return {}
	var c:Dictionary=events[i]
	if not cast_valid(snapshot,looks,c):return {}
	var alive={}
	for v in snapshot.get("units",[]):
		if v.get("side")=="enemy" and int(v.get("hp",0))>0 and v.get("source_appearance")==looks.get(v.get("id")):alive[v.id]=v.source_appearance
	# Current actual selection order: clicked target plus first other actual
	# live enemy seat in the same authoritative snapshot order. A body
	# outside that real pair cannot borrow this spell's target art.
	var expected=[str(c.target)]
	for v in snapshot.get("units",[]):
		if expected.size()>=int(c.target_count):break
		if v.get("side")=="enemy" and int(v.get("hp",0))>0 and str(v.get("id")) not in expected:expected.append(str(v.id))
	var found={};var numerals={};var contacts=[];var middle=Vector2.ZERO
	for j in range(i+1,events.size()):
		var e:Dictionary=events[j]
		if e.get("kind")=="cast":break
		if e.get("skill")!=ID or e.get("kind")!="damage":continue
		var dst=str(e.get("target",""))
		if e.get("actor")!="hero1" or e.get("learned_immortal")!=true or e.get("source_body")!=c.source_body or dst not in expected or not alive.has(dst) or alive[dst]!=e.get("target_body") or e.get("rank")!=c.rank or not integer(e.get("amount"),0,1000000000) or found.has(dst) or found.size()>=int(c.target_count):return {}
		var p=chest.call(dst)
		if not p is Vector2:return {}
		found[dst]=true;contacts.append({"id":dst,"pos":p});middle+=Vector2(foot.call(dst))
		numerals[j]=.0 # source one hit, all true target receipts simultaneous.
	# None hit (for example two actual evades) still has one true caster
	# phase. Empty impacts explicitly suppress the target-side hit group.
	return {"motions":[{"code":903,"at":0.0}],"pulses":[{"contacts":contacts,"ground":middle/maxi(1,contacts.size())}],"effect_time":numerals,"first_impact":0.0}
static func gain_label(snapshot:Dictionary,looks:Dictionary,events:Array,i:int)->String:
	if i<0 or i>=events.size():return ""
	var u=owner(snapshot,looks);var e:Dictionary=events[i]
	if u.is_empty() or e.get("kind")!="god_power_gain" or e.get("skill")!="" or e.get("actor")!="hero1" or e.get("target")!="hero1" or e.get("source_body")!=u.source_appearance or e.get("god_rank")!=u.god_rank or e.get("max_god_power")!=u.max_god_power:return ""
	var prev=int(u.god_power);var paid=false
	for j in i:
		var c:Dictionary=events[j]
		if c.get("kind")=="god_power_gain":return "" # one positive committed recovery
		if c.get("kind")=="cast" and c.get("skill")==ID:
			if paid or not cast_valid(snapshot,looks,c):return ""
			prev=int(c.gp_after);paid=true
	if not integer(e.get("gp_before"),0,int(u.max_god_power)) or not integer(e.get("gp_after"),1,int(u.max_god_power)) or not integer(e.get("amount"),1,int(u.max_god_power)) or e.gp_before!=prev or int(e.gp_after)-prev!=int(e.amount):return ""
	return "神力 +%d"%int(e.amount)
