extends RefCounted
## Two combat stats composed atomically from their own permanent bases.
## Removing the state does not manufacture healing or a direct wound.
const ID="300102"
const POS="200114"
const DEMON="600004"
const ALL=[ID,POS,DEMON]
const SKEY="school_support_status"
const UNIT="school_dual_attribute_delta"
const STATS=["atk","def"]
static func integer(v,lo:int,hi:int)->bool:
	return typeof(v) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(v)) and v==floor(v) and v>=lo and v<=hi
static func states(u:Dictionary)->Dictionary:
	return u.get(SKEY,{}) if u.get(SKEY,{}) is Dictionary else {}
static func valid(r,id:String=ID)->bool:
	if id==DEMON:
		if not r is Dictionary or r.get("scope")!="attack_agility_pct" or not integer(r.get("turns"),1,5) or not integer(r.get("rank"),1,12) or r.get("rounding") not in ["nearest","truncate"]:return false
		var d=r.get("compound_stats",{});var n=int(r.rank)
		return d is Dictionary and d.size()==2 and d.get("atk_pct")==n*2+3 and d.get("spd_pct")==n+4 and r.get("percent")==d.atk_pct
	return id in ALL and r is Dictionary and r.get("scope")=="attack_defense_pct" and integer(r.get("turns"),1,99) and integer(r.get("percent"),1 if id==POS else -95,95 if id==POS else -1) and integer(r.get("rank"),1,12) and r.get("rounding") in ["nearest","truncate"]
static func state(u:Dictionary,id:String=ID)->Dictionary:
	var r=states(u).get(id,{})
	return r if valid(r,id) else {}
static func plan(u:Dictionary,next:Dictionary)->Dictionary:
	var old=u.get(UNIT,{})
	if not old is Dictionary:return {}
	for id in ALL:
		if next.has(id) and not valid(next[id],id):return {}
	var out={}
	for k in STATS:
		var cur=u.get(k);var delta=old.get(k,0)
		if not integer(cur,0,1000000000) or not integer(delta,-1000000000,1000000000):return {}
		var basis=int(cur)-int(delta)
		if basis<0:return {}
		var prop=0
		for id in ALL:
			if not next.has(id):continue
			var r=next[id];var rate=int(r.compound_stats.atk_pct) if id==DEMON and k=="atk" else 0 if id==DEMON else int(r.percent)
			var part=basis*float(rate)*.01
			prop+=roundi(part) if r.rounding=="nearest" else int(part)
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
static func set_status(u:Dictionary,r:Dictionary,refresh:bool,id:String=ID)->Dictionary:
	if id not in ALL or not can_apply(u) or not valid(r,id):return {}
	var next=states(u).duplicate(true);var changed=not next.has(id) or refresh
	if changed:next[id]=r.duplicate(true)
	var q=recompose(u,next)
	if q.is_empty():return {}
	return {"ok":true,"refreshed":changed,"state":next[id],"plans":q.plans}
static func remove(u:Dictionary,id:String=ID)->bool:
	if id not in ALL:return false
	var next=states(u).duplicate(true)
	if not next.erase(id):return false
	return recompose(u,next).get("ok",false)
static func clear(u:Dictionary)->void:
	var next=states(u).duplicate(true);var changed=u.has(UNIT)
	for id in ALL:
		if next.erase(id):changed=true
	if changed:recompose(u,next)
static func age(u:Dictionary)->void:
	var next=states(u).duplicate(true);var changed=false
	for id in ALL:
		if id==DEMON or not next.has(id) or not valid(next[id],id):continue
		changed=true;next[id].turns=int(next[id].turns)-1
		if int(next[id].turns)<=0:next.erase(id)
	if changed:recompose(u,next)
static func new_body(u:Dictionary)->void:
	u.erase(UNIT);var next=states(u)
	for id in ALL:next.erase(id)
	if next.is_empty():u.erase(SKEY)
