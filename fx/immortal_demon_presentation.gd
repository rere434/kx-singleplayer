extends RefCounted
## Original ordinary 600004 native media, independent of the explicitly
## selected gameplay duration/qualification policy. The latent 901/320
## fields are not a second cast or an attack on the caster's body.
const ID="600004"
const NAME="天魔附体"
const NAMES={ID:NAME}
const MP=200
const GP=500
const SOUND="sound/skill-tmft.wav"
const STATE="demon_continue2"
const Native=preload("res://fx/native_pet_presentation.gd")
const Thunder=preload("res://fx/immortal_thunder_presentation.gd")
static func original(grade:int,r:Dictionary)->bool:
	if grade<1 or grade>12 or not r.get("actions") is Dictionary:return false
	var a=r.actions
	return [a.get("bHasIntone"),a.get("uIntoneAction"),a.get("uIntoneDelay"),a.get("bHasAtk"),a.get("uAtkAction"),a.get("uAtkDelay"),a.get("bHasFly"),a.get("uFlyIndex"),a.get("bHasHit"),a.get("uHitAction"),a.get("uHitCount"),a.get("uHitInterval"),a.get("bHasBack"),a.get("uBackAction"),a.get("uTimeDelayBeforeStart"),a.get("uNextDelay")]==["0","901","0","1","401","0","0","0","1","320","1","0","0","0","0","1000"] and r.get("groups")==[{"field":"strAtkEffect","phase":"attack","anchor":"caster","name":"twilightdance_atk"}] and r.get("sounds")=={"attack":SOUND}

static func source_status_specs()->Dictionary:
	var out={}
	for grade in range(1,13):out[ID+":"+str(grade)]=[ID+"%02d"%grade,STATE,"NULL","4"]
	return out

static func source_activation(grade:int,r:Dictionary)->Dictionary:
	if not original(grade,r):return {}
	# Original MagicType contains a single own 401 with attack group/voice.
	# No target-side graphic is bound and this is a self buff; the raw
	# no-hit-graphics 320 stub never becomes a false self-damage effect.
	return {"motions":[{"code":401,"at":0.}],"pulses":[{"contacts":[]}],"state_group":STATE,"state_event_group":"NULL"}

const MODES=["actual_5670","current_explain","historical_guide"]
const TURNS=[2,2,2,3,3,3,4,4,4,5,5,5]
static func duration(mode:String,grade:int)->int:
	if mode not in MODES or grade<1 or grade>12:return 0
	return 4 if mode=="actual_5670" else TURNS[grade-1]

static func stats(grade:int)->Dictionary:
	return {"atk_pct":2*grade+3,"spd_pct":grade+4} if grade>=1 and grade<=12 else {}

static func identity(u:Dictionary,r:Dictionary)->bool:
	if u.get("id")!="hero1" or u.get("side")!="ally" or int(u.get("hp",0))<=0 or u.get("source_type")=="yuan" or str(u.get("source_appearance","")).is_empty():return false
	var body=str(u.source_appearance);var key=str(u.get("source_pet_id",""));var uid=str(u.get("assist_uid",""))
	return r.get("source_id")=="hero1" and r.get("source_body")==body and r.get("source_appearance")==body and r.get("source_pet_key")==key and r.get("source_pet_uid")==uid and r.get("target_id")=="hero1" and r.get("target_seat")=="hero1" and r.get("target_body")==body and r.get("target_pet_key")==key and r.get("target_pet_uid")==uid

static func state_bound(u:Dictionary,r:Dictionary)->bool:
	var grade=Native.rank(r);var mode=str(r.get("source_mode",""))
	if not Thunder.integer(r.get("rank"),1,12) or r.get("skill")!=ID or r.get("active_skill")!=ID or mode not in MODES or not Thunder.integer(r.get("turns"),1,duration(mode,grade)) or r.get("scope")!="attack_agility_pct" or r.get("status_group")!=STATE or r.get("tick_group")!="NULL" or r.get("learned_immortal")!=true or r.get("source_visual_beats")!=1 or r.get("rounding") not in ["nearest","truncate"] or not identity(u,r):return false
	var expected=stats(grade);var actual=r.get("compound_stats",{})
	return actual is Dictionary and actual.size()==2 and expected.keys().all(func(k):return actual.get(k)==expected[k]) and r.get("percent")==expected.atk_pct

static func state(u:Dictionary)->Dictionary:
	var all=u.get("school_support_status",{})
	if not all is Dictionary:return {}
	var r=all.get(ID,{})
	return r if r is Dictionary and state_bound(u,r) else {}

static func state_match(a:Dictionary,b:Dictionary)->bool:
	return ["skill","active_skill","rank","source_mode","turns","scope","status_group","tick_group","source_id","source_body","source_appearance","source_pet_key","source_pet_uid","target_id","target_seat","target_body","target_pet_key","target_pet_uid","learned_immortal","source_visual_beats","rounding","compound_stats","percent"].all(func(k):return a.has(k) and a.get(k)==b.get(k))

static func cast_valid(snap:Dictionary,looks:Dictionary,c:Dictionary)->bool:
	var u=Thunder.owner(snap,looks);var grade=Native.rank(c);var mode=str(c.get("source_mode",""))
	if u.is_empty() or not state_bound(u,c) or c.get("kind")!="cast" or c.get("actor")!="hero1" or c.get("target")!="hero1" or c.get("immortal_demon_targets")!=["hero1"] or c.get("target_count")!=1 or c.get("turns")!=duration(mode,grade) or int(u.god_rank)<(11 if mode=="historical_guide" else 18):return false
	if c.get("amount")!=MP or c.get("mp_cost")!=MP or not Thunder.integer(c.get("mp_before"),MP,1000000000) or not Thunder.integer(c.get("mp_after"),0,1000000000) or int(c.mp_before)!=int(u.get("mp",-1)) or int(c.mp_before)-int(c.mp_after)!=MP:return false
	if c.get("gp_cost")!=GP or not Thunder.integer(c.get("gp_before"),GP,int(u.max_god_power)) or not Thunder.integer(c.get("gp_after"),0,int(u.max_god_power)) or int(c.gp_before)!=int(u.god_power) or int(c.gp_before)-int(c.gp_after)!=GP:return false
	return c.get("source_status_group")==STATE and c.get("source_event_group")=="NULL" and c.get("source_route") is Dictionary and original(grade,c.source_route)

static func plan(snap:Dictionary,looks:Dictionary,events:Array,idx:int)->Dictionary:
	if idx<0 or idx>=events.size():return {}
	var c=events[idx]
	if not c is Dictionary or not cast_valid(snap,looks,c):return {}
	var u=Thunder.owner(snap,looks);var found=-1
	for j in range(idx+1,events.size()):
		var e=events[j]
		if not e is Dictionary:return {}
		if e.get("kind")=="cast":break
		if e.get("skill")!=ID:continue
		if found>=0 or e.get("kind")!="buff" or e.get("actor")!="hero1" or e.get("target")!="hero1" or e.get("stat")!="attack_agility_pct" or e.get("attempt_rank")!=c.rank or e.get("source_status_group")!=STATE or e.get("source_event_group")!="NULL" or not e.get("refreshed") is bool or not state_bound(u,e) or e.get("amount")!=e.get("turns"):return {}
		if not Thunder.integer(e.get("before_atk"),1,1000000000) or not Thunder.integer(e.get("after_atk"),1,1000000000) or not Thunder.integer(e.get("before_spd"),1,1000000000) or not Thunder.integer(e.get("after_spd"),1,1000000000) or int(e.before_atk)!=int(u.get("atk",-1)) or int(e.before_spd)!=int(u.get("spd",-1)):return {}
		var prior=state(u)
		if e.refreshed:
			if not state_match(c,e):return {}
			if prior.is_empty() and (int(e.after_atk)<int(e.before_atk) or int(e.after_spd)<int(e.before_spd)):return {}
		else:
			if prior.is_empty() or not state_match(prior,e) or e.before_atk!=e.after_atk or e.before_spd!=e.after_spd:return {}
		found=j
	if found<0:return {}
	var e=events[found];var p=source_activation(Native.rank(c),c.source_route)
	if p.is_empty():return {}
	p.index=found;p.fresh=e.refreshed;p.state_rank=Native.rank(e);p.mode=e.source_mode
	p.label="攻击+%d%% · 敏捷+%d%% · %d回合"%[int(e.compound_stats.atk_pct),int(e.compound_stats.spd_pct),int(e.turns)]
	p.label+=" · 保留旧状态" if not e.refreshed else ""
	return p

static func gain_label(snap:Dictionary,looks:Dictionary,events:Array,idx:int)->String:
	if idx<0 or idx>=events.size():return ""
	var prior={}
	for i in idx:
		var c=events[i]
		if not c is Dictionary:return ""
		if c.get("kind")=="god_power_gain":return ""
		if c.get("kind")=="cast" and c.get("skill")==ID:
			if not prior.is_empty() or not cast_valid(snap,looks,c):return ""
			prior=c
	if prior.is_empty():return ""
	var u=Thunder.owner(snap,looks);var e=events[idx]
	if u.is_empty() or not e is Dictionary or e.get("kind")!="god_power_gain" or e.get("skill")!="" or e.get("actor")!="hero1" or e.get("target")!="hero1" or e.get("source_body")!=u.source_appearance or e.get("god_rank")!=u.god_rank or e.get("max_god_power")!=u.max_god_power or e.get("gp_before")!=prior.gp_after:return ""
	if not Thunder.integer(e.get("amount"),1,int(u.max_god_power)) or not Thunder.integer(e.get("gp_after"),1,int(u.max_god_power)) or int(e.gp_after)-int(e.gp_before)!=int(e.amount):return ""
	return "神力 +%d"%int(e.amount)
