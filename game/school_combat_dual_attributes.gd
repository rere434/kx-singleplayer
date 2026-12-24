extends RefCounted
## Two combat stats composed atomically from their own permanent bases.
## Removing the state does not manufacture healing or a direct wound.
const ID="300102"
const SKEY="school_support_status"
const UNIT="school_dual_attribute_delta"
const STATS=["atk","def"]
static func integer(v,lo:int,hi:int)->bool:
	return typeof(v) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(v)) and v==floor(v) and v>=lo and v<=hi
static func states(u:Dictionary)->Dictionary:
	return u.get(SKEY,{}) if u.get(SKEY,{}) is Dictionary else {}
static func valid(r)->bool:
	return r is Dictionary and r.get("scope")=="attack_defense_pct" and integer(r.get("turns"),1,99) and integer(r.get("percent"),-95,-1) and integer(r.get("rank"),1,12) and r.get("rounding") in ["nearest","truncate"]
static func state(u:Dictionary)->Dictionary:
	var r=states(u).get(ID,{})
	return r if valid(r) else {}
static func plan(u:Dictionary,next:Dictionary)->Dictionary:
	var old=u.get(UNIT,{})
	if not old is Dictionary:return {}
	var r=next.get(ID,{})
	if next.has(ID) and not valid(r):return {}
	var out={}
	for k in STATS:
		var cur=u.get(k);var delta=old.get(k,0)
		if not integer(cur,0,1000000000) or not integer(delta,-1000000000,1000000000):return {}
		var basis=int(cur)-int(delta)
		if basis<0:return {}
		var part=basis*float(r.get("percent",0))*.01
		var prop=roundi(part) if r.get("rounding","nearest")=="nearest" else int(part)
		var final=maxi(1 if k=="atk" and basis>0 else 0,basis+prop)
		out[k]={"base":basis,"delta":final-basis,"before":int(cur),"after":final}
	return out
static func can_apply(u:Dictionary)->bool:return int(u.get("hp",0))>0 and u.get(SKEY,{}) is Dictionary and not plan(u,states(u)).is_empty()
static func recompose(u:Dictionary,next:Dictionary)->Dictionary:
	var p=plan(u,next)
	if p.is_empty():return {}
	var deltas={}
	for k in STATS:
		u[k]=p[k].after
		if p[k].delta!=0:deltas[k]=p[k].delta
	if deltas.is_empty():u.erase(UNIT)
	else:u[UNIT]=deltas
	if next.is_empty():u.erase(SKEY)
	else:u[SKEY]=next
	return {"ok":true,"plans":p}
static func set_status(u:Dictionary,r:Dictionary,refresh:bool)->Dictionary:
	if not can_apply(u) or not valid(r):return {}
	var next=states(u).duplicate(true);var changed=not next.has(ID) or refresh
	if changed:next[ID]=r.duplicate(true)
	var q=recompose(u,next)
	if q.is_empty():return {}
	return {"ok":true,"refreshed":changed,"state":next[ID],"plans":q.plans}
static func remove(u:Dictionary)->bool:
	var next=states(u).duplicate(true)
	if not next.erase(ID) and not u.has(UNIT):return false
	return recompose(u,next).get("ok",false)
static func clear(u:Dictionary)->void:
	if states(u).has(ID) or u.has(UNIT):remove(u)
static func age(u:Dictionary)->void:
	var r=state(u)
	if r.is_empty():return
	if int(r.turns)<=1:remove(u)
	else:r.turns=int(r.turns)-1
static func new_body(u:Dictionary)->void:
	u.erase(UNIT);var next=states(u)
	next.erase(ID)
	if next.is_empty():u.erase(SKEY)
