extends RefCounted
## Three independently learned compound immortal curses. Presentation only.
## No direct HP/MP damage: the simulator has already applied two attributes once.
const NAMES={"300101":"扰心迷魂咒","300102":"化兵破甲咒","300103":"血煞化魔咒"}
const MP={"300101":121,"300102":72,"300103":140}
const GP=500
const STATS={"300101":["accuracy_pct","dodge_pct"],"300102":["atk_pct","def_pct"],"300103":["max_hp_pct","max_mp_pct"]}
const LABELS={"300101":"命中/闪避","300102":"攻击/防御","300103":"生命/法力上限"}
const CAPS={"300101":[3,3,3,4,4,4,5,5,5,5,5,5],"300102":[3,3,3,4,4,4,4,5,5,5,5,5],"300103":[3,3,3,3,3,3,5,5,5,5,5,5]}
const PCTS={"300101":[20,25,30,30,35,35,40,45,50,55,60,65],"300102":[10,11,12,12,14,16,18,18,20,22,24,25],"300103":[10,11,12,13,14,15,16,18,20,22,24,25]}
const VARIANTS=["","","_2","_2","_3","_3","_4","_4","_5","_5","_5","_5"]
const Thunder=preload("res://fx/immortal_thunder_presentation.gd")
const Direct=preload("res://fx/immortal_direct_presentation.gd")
const Native=preload("res://fx/native_pet_presentation.gd")

static func stats_for(id:String,grade:int)->Dictionary:
	if not PCTS.has(id) or grade<1 or grade>12:return {}
	var out={}
	for key in STATS[id]:out[key]=-PCTS[id][grade-1]
	return out

# JSON cold receipts may represent every integer as a float. Require exact
# finite integer values and the complete two-key set, not Variant type identity.
static func stats_match(id:String,grade:int,values)->bool:
	var expected=stats_for(id,grade)
	if expected.is_empty() or not values is Dictionary or values.size()!=expected.size():return false
	for key in expected:
		if not values.has(key) or not Thunder.integer(values[key],-100,100) or int(values[key])!=int(expected[key]):return false
	return true

static func original(id:String,grade:int,r:Dictionary)->bool:
	if not NAMES.has(id) or grade<1 or grade>12 or not r.get("actions") is Dictionary:return false
	var a=r.actions
	return [a.get("bHasIntone"),a.get("uIntoneAction"),a.get("uIntoneDelay"),a.get("bHasAtk"),a.get("uAtkAction"),a.get("uAtkDelay"),a.get("bHasFly"),a.get("uFlyIndex"),a.get("bHasHit"),a.get("uHitAction"),a.get("uHitCount"),a.get("uHitInterval"),a.get("bHasBack"),a.get("uBackAction"),a.get("uTimeDelayBeforeStart"),a.get("uNextDelay")]==["0","0","0","1","612","1800","0","0","1","320","1","0","0","0","0","1000"] and r.get("groups")==[
		{"field":"strAtkEffect","phase":"attack","anchor":"caster","name":"conjure-xiuluo"+VARIANTS[grade-1]},
		{"field":"strGScreenEffect","phase":"hit","anchor":"screen","name":"magic_300007_screen"},
		{"field":"strHitEffect","phase":"hit","anchor":"target","name":"magic_300007"}] and r.get("sounds")=={"attack":"sound/tskill-magic.wav"}

static func picked_units(snap:Dictionary,looks:Dictionary,c:Dictionary)->Dictionary:
	var picked=c.get("immortal_compound_targets")
	var id=str(c.get("skill",""));var grade=Native.rank(c)
	if not NAMES.has(id) or grade<1 or grade>12 or not picked is Array or picked.is_empty() or not Thunder.integer(c.get("target_count"),1,CAPS[id][grade-1]) or picked.size()!=int(c.target_count) or picked[0]!=c.get("target"):return {}
	var living={}
	for u in snap.get("units",[]):
		if u.get("side")=="enemy" and int(u.get("hp",0))>0 and not str(u.get("source_appearance","")).is_empty() and u.source_appearance==looks.get(u.get("id")):living[u.id]=u
	var out={}
	for key in picked:
		if not key is String or out.has(key) or not living.has(key):return {}
		out[key]=living[key]
	if c.get("target_body")!=out[c.target].source_appearance:return {}
	return out

static func cast_valid(snap:Dictionary,looks:Dictionary,c:Dictionary)->bool:
	var id=str(c.get("skill",""));var owner=Thunder.owner(snap,looks);var grade=Native.rank(c)
	if not MP.has(id) or owner.is_empty() or int(owner.get("hp",0))<=0 or c.get("actor")!="hero1" or c.get("kind")!="cast" or c.get("source_id")!="hero1" or c.get("learned_immortal")!=true or not c.has("rank") or not Thunder.integer(c.rank,1,12) or c.get("amount")!=MP[id] or c.get("gp_cost")!=GP or c.get("source_body")!=owner.get("source_appearance") or c.get("source_appearance")!=c.get("source_body"):return false
	if not Thunder.integer(c.get("gp_before"),GP,int(owner.max_god_power)) or not Thunder.integer(c.get("gp_after"),0,int(owner.max_god_power)) or int(c.gp_before)!=int(owner.god_power) or int(c.gp_before)-int(c.gp_after)!=GP:return false
	return c.get("source_route") is Dictionary and original(id,grade,c.source_route) and not picked_units(snap,looks,c).is_empty()

static func state_valid(u:Dictionary,id:String,r:Dictionary)->bool:
	var grade=Native.rank(r)
	if not NAMES.has(id) or grade<1 or grade>12 or not r.has("rank") or not Thunder.integer(r.rank,1,12) or not Thunder.integer(r.get("turns"),1,3) or int(u.get("hp",0))<=0:return false
	return stats_match(id,grade,r.get("compound_stats")) and Thunder.integer(r.get("percent"),-100,-1) and int(r.percent)==-PCTS[id][grade-1] and not str(r.get("source_id","")).is_empty() and not str(r.get("source_body","")).is_empty() and r.get("source_appearance")==r.get("source_body") and not str(r.get("target_body","")).is_empty() and r.get("target_body")==u.get("source_appearance") and r.get("target_seat")==u.get("id") and r.get("status_group")=="buff507" and r.get("tick_group")=="NULL"

static func states(u:Dictionary)->Dictionary:
	var out={};var statuses=u.get("school_support_status",{})
	if not statuses is Dictionary or u.get("side")!="enemy" or int(u.get("hp",0))<=0:return out
	for id in NAMES:
		var st=statuses.get(id,{})
		if st is Dictionary and state_valid(u,id,st):out[id]=int(st.turns)
	return out

static func same_applied(id:String,c:Dictionary,e:Dictionary,u:Dictionary)->bool:
	var grade=Native.rank(e)
	if e.get("kind")!="debuff" or e.get("skill")!=id or e.get("actor")!=c.get("actor") or e.get("target")!=u.get("id") or e.get("target_body")!=u.get("source_appearance") or not e.has("rank") or not Thunder.integer(e.rank,1,12) or not Thunder.integer(e.get("attempt_rank"),1,12) or int(e.attempt_rank)!=Native.rank(c) or not e.get("refreshed") is bool or not Thunder.integer(e.get("amount"),1,3):return false
	if not stats_match(id,grade,e.get("compound_stats")) or not Thunder.integer(e.get("percent"),-100,-1) or int(e.percent)!=-PCTS[id][grade-1] or e.get("source_status_group")!="buff507" or e.get("source_event_group")!="NULL":return false
	if e.refreshed:
		return grade==Native.rank(c) and int(e.amount)==3 and ["source_id","source_body","source_appearance"].all(func(k):return e.get(k)==c.get(k))
	var states_=u.get("school_support_status",{});var prior=states_.get(id,{}) if states_ is Dictionary else {}
	return prior is Dictionary and state_valid(u,id,prior) and int(prior.rank)==grade and int(prior.turns)==int(e.amount) and ["source_id","source_body","source_appearance","target_body"].all(func(k):return prior.get(k)==e.get(k)) and int(prior.percent)==int(e.percent)

static func resist_bound(c:Dictionary,e:Dictionary,u:Dictionary)->bool:
	return e.get("kind")=="resist" and e.get("skill")==c.get("skill") and e.get("actor")==c.get("actor") and e.get("target")==u.get("id") and e.get("target_body")==u.get("source_appearance") and e.has("rank") and Native.rank(e)==Native.rank(c) and ["source_id","source_body","source_appearance"].all(func(k):return e.get(k)==c.get(k)) and not e.has("compound_stats") and not e.has("source_status_group")

static func plan(snap:Dictionary,looks:Dictionary,events:Array,i:int,chest:Callable,foot:Callable)->Dictionary:
	if i<0 or i>=events.size() or not chest.is_valid() or not foot.is_valid():return {}
	var c:Dictionary=events[i]
	if not cast_valid(snap,looks,c):return {}
	var id=str(c.skill);var picked=picked_units(snap,looks,c)
	var labels={};var fresh=[];var found={};var contacts=[];var ground=Vector2.ZERO
	for j in range(i+1,events.size()):
		var e:Dictionary=events[j]
		if e.get("kind")=="cast":break
		if e.get("skill")!=id:continue
		var dst=str(e.get("target",""))
		if not picked.has(dst) or found.has(dst):return {}
		var actual=picked[dst]
		if resist_bound(c,e,actual):
			labels[j]="抵抗"
		elif same_applied(id,c,e,actual):
			labels[j]="%s −%d%% · %s%d回合"%[LABELS[id],absi(int(e.percent)),"" if e.refreshed else "余",int(e.amount)]
			if e.refreshed:
				var p=chest.call(dst);var feet=foot.call(dst)
				if not p is Vector2 or not feet is Vector2:return {}
				fresh.append(j);contacts.append({"id":dst,"pos":p});ground+=feet
		else:return {} # no fabricated compound damage, duplicated results or mismatched body.
		found[dst]=true
	if found.size()!=picked.size():return {}
	return {"motions":[{"code":612,"at":0.}],"pulses":[{"at":1.8,"contacts":contacts,"ground":ground/maxi(1,contacts.size())}],"labels":labels,"fresh":fresh,"first_impact":1.8}

static func gain_label(snap:Dictionary,looks:Dictionary,events:Array,idx:int)->String:
	if idx<0 or idx>=events.size():return ""
	var prior={}
	for i in idx:
		var c=events[i]
		if c.get("kind")=="god_power_gain":return ""
		if c.get("kind")=="cast" and NAMES.has(str(c.get("skill",""))):
			if not prior.is_empty() or not cast_valid(snap,looks,c):return ""
			prior=c
	if prior.is_empty():return Direct.gain_label(snap,looks,events,idx)
	var owner=Thunder.owner(snap,looks);var e=events[idx]
	if owner.is_empty() or e.get("kind")!="god_power_gain" or e.get("skill")!="" or e.get("actor")!="hero1" or e.get("target")!="hero1" or e.get("source_body")!=owner.source_appearance or e.get("god_rank")!=owner.god_rank or e.get("max_god_power")!=owner.max_god_power or e.get("gp_before")!=prior.gp_after:return ""
	if not Thunder.integer(e.get("amount"),1,int(owner.max_god_power)) or not Thunder.integer(e.get("gp_after"),1,int(owner.max_god_power)) or int(e.gp_after)-int(e.gp_before)!=int(e.amount):return ""
	return "神力 +%d"%int(e.amount)
