extends RefCounted
## One shared direct-hit check (including the original inner-core chance).
## Source percentages are known, conversion to hit probability is explicitly
## a local policy: no invented basic miss pool or extra random draw.
const StarMelee=preload("res://game/pet_star_melee.gd")
const StarFirecloud=preload("res://game/pet_star_firecloud.gd")
const SKEY="school_support_status"
const UNIT="school_speed_delta"
const DIRTY="school_speed_dirty"
const IDS=["200011","200010","200009","300011","300010","300009"]
const DUAL="300101"
const DUAL_POS="200113"
const DEMON="600004"
const ALL=["200011","200010","200009","300011","300010","300009",DUAL,DUAL_POS,DEMON]
const NEGATIVE=["300011","300010","300009",DUAL]
const SPEED=["200009","300009",DEMON]
const STAT={"200011":"dodge_pct","200010":"accuracy_pct","200009":"spd_pct","300011":"dodge_pct","300010":"accuracy_pct","300009":"spd_pct",DUAL:"accuracy_evasion_pct",DUAL_POS:"accuracy_evasion_pct",DEMON:"attack_agility_pct"}
# Do not broaden the legacy native core's physical classification.
const CORE_PHYSICAL=["attack","900003",StarMelee.C1,StarMelee.C2,"6100178","6200178","400032","500021","400028","400027","501001","501003","500006","600008","600005"]
const SCHOOL_PHYSICAL=["attack","900003",StarMelee.C1,StarMelee.C2,"6100178","6200178","400032","500021","400028","400027","501001","501003","500006","600008","600005","100007","600007","400001","600003","500052","300072"]
static func number(v,lo:float,hi:float)->bool:
	return typeof(v) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(v)) and v>=lo and v<=hi
static func integer(v,lo:int,hi:int)->bool:
	return number(v,lo,hi) and v==floor(v)
static func states(u:Dictionary)->Dictionary:
	var all=u.get(SKEY,{})
	return all if all is Dictionary else {}
static func valid_state(id:String,r)->bool:
	if id not in ALL or not r is Dictionary or r.get("scope")!=STAT[id] or not integer(r.get("turns"),1,99) or not integer(r.get("percent"),-95,95) or not integer(r.get("rank"),1,12):return false
	if (id in NEGATIVE and r.percent>=0) or (id not in NEGATIVE and r.percent<=0):return false
	if id==DEMON:
		var d=r.get("compound_stats",{});var n=int(r.rank)
		return d is Dictionary and d.size()==2 and d.get("atk_pct")==n*2+3 and d.get("spd_pct")==n+4 and r.get("percent")==d.atk_pct and r.get("rounding") in ["nearest","truncate"]
	if id in SPEED:return r.get("rounding") in ["nearest","truncate"]
	return number(r.get("scale"),0,5) and r.get("hit_scope") in ["all_direct","physical"]
static func state(u:Dictionary,id:String)->Dictionary:
	var r=states(u).get(id,{})
	return r if valid_state(id,r) else {}
static func chance_terms(u:Dictionary,v:Dictionary,skill:String)->Dictionary:
	var core=int(v.get("core_evade",0))
	var conditional=skill in ["400306","400304"] and u.get("conditional_physical",true)
	if v.get("core_evade_scope","all_direct")=="physical" and skill not in CORE_PHYSICAL and not conditional:core=0
	var dodge=0.;var accuracy=0.;var used:Array[String]=[]
	for entry in [[v,"200011","dodge"],[v,"300011","dodge"],[v,DUAL,"dodge"],[v,DUAL_POS,"dodge"],[u,"200010","accuracy"],[u,"300010","accuracy"],[u,DUAL,"accuracy"],[u,DUAL_POS,"accuracy"]]:
		var id:String=entry[1];var r=state(entry[0],id)
		if r.is_empty() or (r.hit_scope=="physical" and skill not in SCHOOL_PHYSICAL and not conditional) or float(r.scale)==0.:continue
		var points=float(r.percent)*float(r.scale)
		if entry[2]=="dodge":dodge+=points
		else:accuracy+=points
		if id not in used:used.append(id)
	var star=StarMelee.accuracy(u,skill)
	if star.is_empty():star=StarFirecloud.accuracy(u,skill)
	if not star.is_empty():
		accuracy+=star.points
		if not star.id in used:used.append(star.id)
	return {"core":core,"dodge":dodge,"accuracy":accuracy,"ids":used,"chance":clampf(core+dodge-accuracy,0.,100.),"star_accuracy":star}
static func evades(sim,e:Array,u:Dictionary,v:Dictionary,skill:String)->bool:
	if int(v.hp)<=0:return false
	# Only legitimate actual attacks, including the existing confusion case.
	var confusion=skill=="attack" and not e.is_empty() and e[-1].get("kind")=="confusion_attack" and e[-1].get("actor")==u.id and e[-1].get("target")==v.id
	if u.get("side")==v.get("side") and not confusion:return false
	var r=chance_terms(u,v,skill)
	if r.chance<=0.:return false
	if sim.rng.randf()>=float(r.chance)*.01:return false
	var native=r.core>0
	sim._ev(e,"evade",u.id,v.id,str(v.get("core_evade_id","")) if native else "school_accuracy",0)
	e[-1].incoming_skill=skill
	if r.ids.is_empty():
		e[-1].chance=int(r.core) # Legacy native-only envelope and single roll.
	else:
		e[-1].merge({"chance":float(r.chance),"core_chance":int(r.core),"dodge_delta":r.dodge,"accuracy_delta":r.accuracy,"hit_statuses":r.ids})
		if not r.star_accuracy.is_empty():e[-1].pet_star_hit={"proof":r.star_accuracy,"final_evade_chance":r.chance,"core_chance":r.core,"school_dodge":r.dodge,"total_accuracy":r.accuracy}
	return true
static func speed_plan(u:Dictionary,next:Dictionary)->Dictionary:
	var current=u.get("spd");var previous=u.get(UNIT,0);var absolute=u.get("vital_draughts",{})
	if not integer(current,1,1000000000) or not integer(previous,-1000000000,1000000000) or not absolute is Dictionary:return {}
	var potion=absolute.get("spd",{})
	if not potion is Dictionary or not integer(potion.get("amount",0),0,1000000000):return {}
	var added=int(potion.get("amount",0));var base=int(current)-int(previous)-added
	if base<1:return {}
	var delta=0;var pct=0
	for id in SPEED:
		if not next.has(id):continue
		var r=next[id]
		if not valid_state(id,r):return {}
		var rate=int(r.compound_stats.spd_pct) if id==DEMON else int(r.percent)
		pct+=rate
		var contribution=float(base)*float(rate)*.01
		# Opposite same strengths cancel, also for truncated local rounding.
		delta+=(roundi(contribution) if r.rounding=="nearest" else int(contribution))
	var form=u.get("formation_speed_pct",0)
	if not integer(form,-30,30):return {}
	if form!=0:
		if u.get("formation_speed_rounding") not in ["nearest","truncate"]:return {}
		var raw=float(base)*float(form)*.01
		delta+=roundi(raw) if u.formation_speed_rounding=="nearest" else int(raw)
		pct+=int(form)
	var final=maxi(1,base+added+delta)
	if final>1000000000:return {}
	return {"base":base,"absolute":added,"delta":final-base-added,"before_spd":int(current),"after_spd":final,"speed_delta":final-int(current),"percent":pct}
static func recompose(u:Dictionary,next:Dictionary)->Dictionary:
	var affected=u.has(UNIT) or u.has("formation_speed_pct") or SPEED.any(func(id):return next.has(id))
	var plan=speed_plan(u,next) if affected else {}
	if affected and plan.is_empty():return {}
	if affected:
		u.spd=plan.after_spd
		if plan.delta==0:u.erase(UNIT)
		else:u[UNIT]=plan.delta
		if plan.speed_delta!=0:u[DIRTY]=true
	if next.is_empty():u.erase(SKEY)
	else:u[SKEY]=next
	return {"ok":true,"plan":plan}
static func can_apply(u:Dictionary,id:String)->bool:
	if id not in ALL or int(u.hp)<=0 or not u.get(SKEY,{}) is Dictionary:return false
	return not (id in SPEED or u.has(UNIT) or SPEED.any(func(k):return states(u).has(k))) or not speed_plan(u,states(u)).is_empty()
static func set_status(u:Dictionary,id:String,r:Dictionary,refresh:bool)->Dictionary:
	if not can_apply(u,id) or not valid_state(id,r):return {}
	var next=states(u).duplicate(true);var changed=not next.has(id) or refresh
	if changed:next[id]=r.duplicate(true)
	if not valid_state(id,next.get(id)):return {}
	var out=recompose(u,next)
	if not out.get("ok",false):return {}
	# A cancelled opposite layer can have no UNIT entry, but still has a
	# valid speed composition and must carry an actual zero change.
	return {"ok":true,"state":next[id],"refreshed":changed,"plan":out.plan}
static func remove(u:Dictionary,id:String)->bool:
	if id not in ALL or not states(u).has(id):return false
	var next=states(u).duplicate(true);next.erase(id)
	# Final unit may have an active zero-contribution speed status but no
	# old ledger; no numerical change is needed when removing it.
	return recompose(u,next).get("ok",false)
static func clear(u:Dictionary)->void:
	var next=states(u).duplicate(true);var changed=u.has(UNIT)
	for id in ALL:
		if next.erase(id):changed=true
	if changed:recompose(u,next)
static func age(u:Dictionary)->void:
	var next=states(u).duplicate(true);var changed=false
	for id in ALL:
		if id==DEMON or not next.has(id):continue
		var r=next[id]
		if not valid_state(id,r):continue
		changed=true;r.turns=int(r.turns)-1
		if r.turns<=0:next.erase(id)
	if changed:recompose(u,next)
static func new_body(u:Dictionary)->void:
	# Call only AFTER independent permanent attributes were reconstructed.
	# Never subtract another body's delta from the NEW body's base.
	u.erase(UNIT);u.erase(DIRTY)
	var all=states(u)
	for id in ALL:all.erase(id)
	if all.is_empty():u.erase(SKEY)
static func note_swap(a:Dictionary,b:Dictionary)->void:
	# Swap only dirties next-round ordering if this new speed layer is or
	# recently was involved; ordinary pre-existing swap timing is preserved.
	if (a.has(UNIT) or b.has(UNIT) or a.get(DIRTY,false) or b.get(DIRTY,false)) and a.spd!=b.spd:b[DIRTY]=true
