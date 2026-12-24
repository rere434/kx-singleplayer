extends RefCounted
## The two original positive compound immortals. The client 5670 and historical
## guide differ at exact ranks; visual source is the same but paid values are not.
## Strict mode cannot create a cast. All actual combat changes already occurred.
const NAMES={"200113":"风雷御空法","200114":"天罡玄元术"}
const STATS={"200113":["accuracy_pct","dodge_pct"],"200114":["atk_pct","def_pct"]}
const SCOPE={"200113":"accuracy_evasion_pct","200114":"attack_defense_pct"}
const LABELS={"200113":"命中/闪避","200114":"攻击/防御"}
const PCTS={"200113":[20,25,30,30,35,35,40,45,50,52,54,55],"200114":[10,11,12,12,14,16,18,19,20,21,22,23]}
const CAPS=[3,3,3,4,4,4,5,5,5,5,5,5]
const Thunder=preload("res://fx/immortal_thunder_presentation.gd")
const Prior=preload("res://fx/immortal_compound_presentation.gd")
const Native=preload("res://fx/native_pet_presentation.gd")

static func profile(id:String,grade:int,mode:String)->Dictionary:
	if not NAMES.has(id) or grade<1 or grade>12 or mode not in ["actual_5670","historical_guide"]:return {}
	var historical=mode=="historical_guide"
	var p=PCTS[id][grade-1]
	if historical and id=="200114" and grade>=10:p=[22,24,25][grade-10]
	var mp=(144 if id=="200113" else 121) if not historical and grade==1 else 121 if id=="200113" else 72
	var gp=1000 if id=="200113" and grade==1 and not historical else 500
	var cap=4 if historical and grade==7 else CAPS[grade-1]
	var stats={}
	for key in STATS[id]:stats[key]=p
	return {"mp":mp,"gp":gp,"cap":cap,"percent":p,"stats":stats}

static func stats_match(expected:Dictionary,actual)->bool:
	if expected.is_empty() or not actual is Dictionary or actual.size()!=expected.size():return false
	for key in expected:
		if not actual.has(key) or not Thunder.integer(actual[key],1,100) or int(actual[key])!=int(expected[key]):return false
	return true

static func original(id:String,r:Dictionary)->bool:
	if not NAMES.has(id) or not r.get("actions") is Dictionary:return false
	var a=r.actions
	return [a.get("bHasIntone"),a.get("uIntoneAction"),a.get("uIntoneDelay"),a.get("bHasAtk"),a.get("uAtkAction"),a.get("uAtkDelay"),a.get("bHasFly"),a.get("uFlyIndex"),a.get("bHasHit"),a.get("uHitAction"),a.get("uHitCount"),a.get("uHitInterval"),a.get("bHasBack"),a.get("uBackAction"),a.get("uTimeDelayBeforeStart"),a.get("uNextDelay")]==["1","902","0","1","612","1800","0","0","1","320","1","0","0","0","0","1000"] and r.get("groups")==[] and r.get("sounds")=={"attack":"sound/tskill-magic.wav"}

static func picked_units(snap:Dictionary,looks:Dictionary,c:Dictionary)->Dictionary:
	var w=profile(str(c.get("skill","")),Native.rank(c),str(c.get("source_mode","")))
	var picked=c.get("immortal_compound_targets")
	if w.is_empty() or not picked is Array or picked.is_empty() or not Thunder.integer(c.get("target_count"),1,w.cap) or picked.size()!=int(c.target_count) or picked[0]!=c.get("target"):return {}
	var living={}
	for u in snap.get("units",[]):
		if u.get("side")=="ally" and int(u.get("hp",0))>0 and not str(u.get("source_appearance","")).is_empty() and u.source_appearance==looks.get(u.get("id")):living[u.id]=u
	var out={}
	for key in picked:
		if not key is String or out.has(key) or not living.has(key):return {}
		out[key]=living[key]
	if c.get("target_body")!=out[c.target].source_appearance:return {}
	return out

static func cast_valid(snap:Dictionary,looks:Dictionary,c:Dictionary)->bool:
	var id=str(c.get("skill",""));var owner=Thunder.owner(snap,looks);var w=profile(id,Native.rank(c),str(c.get("source_mode","")))
	if w.is_empty() or owner.is_empty() or int(owner.get("hp",0))<=0 or c.get("actor")!="hero1" or c.get("kind")!="cast" or c.get("source_id")!="hero1" or c.get("learned_immortal")!=true or not Thunder.integer(c.get("source_visual_beats"),1,1) or not c.has("rank") or not Thunder.integer(c.rank,1,12) or c.get("amount")!=w.mp or c.get("gp_cost")!=w.gp or c.get("source_body")!=owner.get("source_appearance") or c.get("source_appearance")!=c.get("source_body"):return false
	if not Thunder.integer(c.get("gp_before"),w.gp,int(owner.max_god_power)) or not Thunder.integer(c.get("gp_after"),0,int(owner.max_god_power)) or int(c.gp_before)!=int(owner.god_power) or int(c.gp_before)-int(c.gp_after)!=w.gp:return false
	return c.get("source_route") is Dictionary and original(id,c.source_route) and not picked_units(snap,looks,c).is_empty()

static func state_valid(u:Dictionary,id:String,r:Dictionary)->bool:
	var w=profile(id,Native.rank(r),str(r.get("source_mode","")))
	if w.is_empty() or not r.has("rank") or not Thunder.integer(r.rank,1,12) or not Thunder.integer(r.get("turns"),1,3) or int(u.get("hp",0))<=0:return false
	return r.get("skill")==id and r.get("scope")==SCOPE[id] and stats_match(w.stats,r.get("compound_stats")) and Thunder.integer(r.get("percent"),1,100) and int(r.percent)==w.percent and r.get("source_id")=="hero1" and not str(r.get("source_body","")).is_empty() and r.get("source_appearance")==r.get("source_body") and not str(r.get("target_body","")).is_empty() and r.get("target_body")==u.get("source_appearance") and r.get("target_seat")==u.get("id") and r.get("status_group")=="NULL" and r.get("tick_group")=="NULL"

static func states(u:Dictionary)->Dictionary:
	var out={};var statuses=u.get("school_support_status",{})
	if not statuses is Dictionary or u.get("side")!="ally" or int(u.get("hp",0))<=0:return out
	for id in NAMES:
		var st=statuses.get(id,{})
		if st is Dictionary and state_valid(u,id,st):out[id]=int(st.turns)
	return out

static func applied(id:String,c:Dictionary,e:Dictionary,u:Dictionary)->bool:
	var grade=Native.rank(e);var w=profile(id,grade,str(e.get("source_mode","")))
	if w.is_empty() or e.get("kind")!="buff" or e.get("skill")!=id or e.get("actor")!=c.get("actor") or e.get("target")!=u.get("id") or e.get("target_seat")!=u.get("id") or e.get("target_body")!=u.get("source_appearance") or not e.has("rank") or not Thunder.integer(e.rank,1,12) or not Thunder.integer(e.get("attempt_rank"),1,12) or int(e.attempt_rank)!=Native.rank(c) or not e.get("refreshed") is bool or not Thunder.integer(e.get("amount"),1,3):return false
	if e.get("stat")!=SCOPE[id] or not stats_match(w.stats,e.get("compound_stats")) or not Thunder.integer(e.get("percent"),1,100) or int(e.percent)!=w.percent or e.get("source_status_group")!="NULL" or e.get("source_event_group")!="NULL":return false
	if e.refreshed:
		return grade==Native.rank(c) and int(e.amount)==3 and e.get("source_mode")==c.get("source_mode") and ["source_id","source_body","source_appearance"].all(func(k):return e.get(k)==c.get(k))
	var q=u.get("school_support_status",{});var prior=q.get(id,{}) if q is Dictionary else {}
	return prior is Dictionary and state_valid(u,id,prior) and int(prior.rank)==grade and int(prior.turns)==int(e.amount) and int(prior.percent)==int(e.percent) and ["source_id","source_body","source_appearance","source_mode","target_body"].all(func(k):return prior.get(k)==e.get(k))

static func resist_bound(c:Dictionary,e:Dictionary,u:Dictionary)->bool:
	return e.get("kind")=="resist" and e.get("skill")==c.get("skill") and e.get("actor")==c.get("actor") and e.get("target")==u.get("id") and e.get("target_body")==u.get("source_appearance") and e.has("rank") and Native.rank(e)==Native.rank(c) and e.get("source_mode")==c.get("source_mode") and ["source_id","source_body","source_appearance"].all(func(k):return e.get(k)==c.get(k)) and not e.has("compound_stats") and not e.has("source_status_group")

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
		if resist_bound(c,e,actual):labels[j]="抵抗"
		elif applied(id,c,e,actual):
			labels[j]="%s +%d%% · %s%d回合"%[LABELS[id],int(e.percent),"" if e.refreshed else "余",int(e.amount)]
			if e.refreshed:
				var p=chest.call(dst);var feet=foot.call(dst)
				if not p is Vector2 or not feet is Vector2:return {}
				fresh.append(j);contacts.append({"id":dst,"pos":p});ground+=feet
		else:return {}
		found[dst]=true
	if found.size()!=picked.size():return {}
	return {"motions":[{"code":902,"at":0.},{"code":612,"at":0.}],"pulses":[{"at":1.8,"contacts":contacts,"ground":ground/maxi(1,contacts.size())}],"labels":labels,"fresh":fresh,"first_impact":1.8}

static func gain_label(snap:Dictionary,looks:Dictionary,events:Array,idx:int)->String:
	if idx<0 or idx>=events.size():return ""
	var prior={}
	for i in idx:
		var c=events[i]
		if c.get("kind")=="god_power_gain":return ""
		if c.get("kind")=="cast" and NAMES.has(str(c.get("skill",""))):
			if not prior.is_empty() or not cast_valid(snap,looks,c):return ""
			prior=c
	if prior.is_empty():return Prior.gain_label(snap,looks,events,idx)
	var owner=Thunder.owner(snap,looks);var e=events[idx]
	if owner.is_empty() or e.get("kind")!="god_power_gain" or e.get("skill")!="" or e.get("actor")!="hero1" or e.get("target")!="hero1" or e.get("source_body")!=owner.source_appearance or e.get("god_rank")!=owner.god_rank or e.get("max_god_power")!=owner.max_god_power or e.get("gp_before")!=prior.gp_after:return ""
	if not Thunder.integer(e.get("amount"),1,int(owner.max_god_power)) or not Thunder.integer(e.get("gp_after"),1,int(owner.max_god_power)) or int(e.gp_after)-int(e.gp_before)!=int(e.amount):return ""
	return "神力 +%d"%int(e.amount)
