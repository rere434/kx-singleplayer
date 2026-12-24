extends RefCounted
const C=preload("res://game/pet_dao_control.gd")
const V=preload("res://fx/native_counter_presentation.gd")
const R=preload("res://game/martial_ranks.gd")
static func proof(s,looks,events,i):
	var e=events[i];var id=str(e.get("skill",""));if not id in C.IDS:return {}
	var a=V.unit(s,str(e.actor));var b=V.unit(s,str(e.target))
	if a.is_empty() or b.is_empty() or a.get("side")==b.get("side") or e.get("uid")!=a.get("birth_source_uid") or e.get("pet_key")!=a.get("source_pet_id") or e.get("source_body")!=looks.get(e.actor) or e.get("target_body")!=looks.get(e.target):return {}
	var row=a.get(C.MARK,{}).get("rows",{}).get(id,{})
	return row if C.valid(a,id,row) and e.get("source_type")==a.get("source_type") and e.get("dao_rank")==a[C.MARK].dao_rank else {}
static func cast_plan(s,looks,events,i):
	var e=events[i];var row=proof(s,looks,events,i)
	if row.is_empty() or e.get("kind")!="cast" or e.get("amount")!=row.cost or e.get("mp_before",0)-e.get("mp_after",0)!=row.cost or e.get("authority")!=row.choice.authority or e.get("source_route")!=row.route_proof:return {}
	var n=0
	for x in events.slice(i+1):
		if x.get("kind")=="cast":break
		if x.get("actor")==e.actor and x.get("target")==e.target and x.get("skill")==e.skill and x.get("kind")=="damage" and x.get("uid")==e.uid:n+=int(x.amount)
	return {"damage":n,"proof":row.route_proof}
static func exact(row,cache,groups):
	if not R.exact_route(row,cache):return false
	for r in row.groups:
		if not groups.get(r.name,{}).has("src"):return false
	return true
