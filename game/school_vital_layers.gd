extends RefCounted
## Per-body, reversible permanent-base percentage layer. The existing
## vital_draughts marker belongs to a different, absolute additive layer.
## A temporary number is never used again as another percentage base.
const UNIT="school_vital_delta"
const ABSOLUTE="vital_draughts"
const SKEY="school_support_status"
const F=preload("res://game/pet_fortitude_contract.gd")
const FORTITUDE=F.ID
const IDS=["200000","200001","300000","300001"]
const SPRING="200115"
const DUAL_NEG="300103"
const DUAL=[SPRING,DUAL_NEG]
const ALL=["200000","200001","300000","300001",SPRING,DUAL_NEG,FORTITUDE]
const NEGATIVE=["300000","300001",DUAL_NEG]
const STAT={"200000":"max_hp","200001":"max_mp","300000":"max_hp","300001":"max_mp",FORTITUDE:"max_hp"}
const STATS=["max_hp","max_mp"]
static func integer(v,lo:int,hi:int)->bool:
	return typeof(v) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(v)) and v==floor(v) and v>=lo and v<=hi
static func states(u:Dictionary)->Dictionary:
	var r=u.get(SKEY,{})
	return r if r is Dictionary else {}
static func plan(u:Dictionary,stat:String,next:Dictionary)->Dictionary:
	if stat not in STATS:return {}
	var old=u.get(UNIT,{})
	var absolute=u.get(ABSOLUTE,{})
	if not old is Dictionary or not absolute is Dictionary:return {}
	var current=stat.trim_prefix("max_")
	var maximum=u.get(stat);var value=u.get(current)
	if not integer(maximum,1,1000000000) or not integer(value,0,int(maximum)):return {}
	var previous=old.get(stat,0);var rec=absolute.get(stat,{})
	if not rec is Dictionary or not integer(previous,-1000000000,1000000000):return {}
	var added=rec.get("amount",0)
	if not integer(added,0,1000000000):return {}
	var basis=int(maximum)-int(added)-int(previous)
	if basis<1:return {}
	var percentage=0
	for id in ALL:
		if not next.has(id) or (id not in DUAL and STAT[id]!=stat):continue
		var r=next[id]
		if not r is Dictionary or r.get("scope")!=("both" if id in DUAL else stat) or not integer(r.get("turns"),1,99) or not integer(r.get("percent"),-95,95) or (id in NEGATIVE and int(r.percent)>=0) or (id not in NEGATIVE and int(r.percent)<=0):return {}
		if id==FORTITUDE and not F.state_ok(u,r):return {}
		percentage+=int(r.percent)
	var candidate=roundi(float(basis)*.01*percentage);var final_max=maxi(1,basis+int(added)+candidate)
	if final_max>1000000000:return {}
	var after_current=mini(int(value),final_max)
	# Optional local proportional interpretation only when this layer's
	# contribution changes; equal-rank refresh is never another free heal.
	if stat=="max_hp" and final_max!=int(maximum):
		var before_f=states(u).get(FORTITUDE,{})
		var next_f=next.get(FORTITUDE,{})
		if before_f is Dictionary and next_f is Dictionary and before_f.get("percent",0)!=next_f.get("percent",0):
			var mode=next_f.get("hp_relation",before_f.get("hp_relation","keep") if F.state_ok(u,before_f) else "keep")
			if mode=="proportional":after_current=clampi(roundi(float(value)*final_max/float(maximum)),0,final_max)
	return {"stat":stat,"current":current,"base":basis,"absolute":int(added),"delta":final_max-basis-int(added),"previous_delta":int(previous),"before_max":int(maximum),"before_current":int(value),"after_max":final_max,"after_current":after_current}
static func can_apply(u:Dictionary,id:String)->bool:
	if not id in ALL or u.hp<=0:return false
	var a=u.get(SKEY,{})
	if not a is Dictionary:return false
	if id in DUAL:return not plan(u,"max_hp",a).is_empty() and not plan(u,"max_mp",a).is_empty()
	return not plan(u,STAT[id],a).is_empty()
static func recompose(u:Dictionary,next:Dictionary)->Dictionary:
	# Calculate every affected stat before committing any change; never
	# clamp at an intermediate cap while combining +/- percentages.
	var old=u.get(UNIT,{})
	if not old is Dictionary:return {}
	var calculations={};var ledger=old.duplicate()
	for stat in STATS:
		if not old.has(stat) and not DUAL.any(func(id):return next.has(id)) and not (IDS+[FORTITUDE]).any(func(id):return STAT[id]==stat and next.has(id)):continue
		var p=plan(u,stat,next)
		if p.is_empty():return {}
		calculations[stat]=p
		if p.delta==0:ledger.erase(stat)
		else:ledger[stat]=p.delta
	for stat in calculations:
		var p=calculations[stat]
		u[stat]=p.after_max;u[p.current]=p.after_current
	if ledger.is_empty():u.erase(UNIT)
	else:u[UNIT]=ledger
	if next.is_empty():u.erase(SKEY)
	else:u[SKEY]=next
	return {"ok":true,"plans":calculations}
static func set_status(u:Dictionary,id:String,turns:int,pct:int,refresh:bool,identity:Dictionary={})->Dictionary:
	if not can_apply(u,id):return {}
	var next=states(u).duplicate(true);var updated=not next.has(id) or refresh
	if updated:
		next[id]={"turns":turns,"percent":pct,"scope":("both" if id in DUAL else STAT[id])}
		if not identity.is_empty():
			if not integer(identity.get("rank"),1,12) or not identity.get("source_body") is String or not identity.get("target_body") is String:return {}
			next[id].merge({"rank":int(identity.rank),"source_body":identity.source_body,"target_body":identity.target_body})
			if identity.has("source_seat") and identity.has("target_seat"):
				next[id].source_seat=identity.source_seat;next[id].target_seat=identity.target_seat
			for key in ["skill","source_id","source_appearance","status_group","tick_group","compound_stats"]:
				if identity.has(key):next[id][key]=identity[key]
			if id==FORTITUDE:
				for key in ["source_type","target_type","source_pet_uid","target_pet_uid","source_pet_key","target_pet_key","source_mode","hp_relation","guide_duration","source_duration","source_status_good","source_status_show"]:
					if identity.has(key):next[id][key]=identity[key]
	if not updated:
		if id in DUAL:return {"ok":true,"refreshed":false,"state":next[id],"plans":{"max_hp":plan(u,"max_hp",next),"max_mp":plan(u,"max_mp",next)}}
		var prev=plan(u,STAT[id],next)
		return {"ok":true,"refreshed":false,"state":next[id],"plan":prev} if not prev.is_empty() else {}
	var p=recompose(u,next)
	if not p.get("ok",false):return {}
	return {"ok":true,"refreshed":true,"state":next[id],"plans":p.plans} if id in DUAL else {"ok":true,"refreshed":true,"state":next[id],"plan":p.plans[STAT[id]]}
static func remove(u:Dictionary,id:String)->bool:
	if id not in ALL or not states(u).has(id):return false
	var next=states(u).duplicate(true);next.erase(id)
	return recompose(u,next).get("ok",false)
static func clear(u:Dictionary)->bool:
	var next=states(u).duplicate(true);var changed=u.has(UNIT)
	for id in ALL:
		if next.erase(id):changed=true
	return recompose(u,next).get("ok",false) if changed else true
static func age(u:Dictionary,fresh_id:String="")->void:
	var next=states(u).duplicate(true);var changed=false
	for id in ALL:
		if not next.has(id):continue
		var r=next[id]
		if id==FORTITUDE and (not r is Dictionary or not F.state_ok(u,r)):
			next.erase(id);changed=true;continue
		if id==fresh_id:continue
		if not r is Dictionary or not integer(r.get("turns"),1,99):return
		r.turns=int(r.turns)-1;changed=true
		if r.turns<=0:next.erase(id)
	if changed:recompose(u,next)
