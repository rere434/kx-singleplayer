extends RefCounted
const R=preload("res://game/pet_star_bite.gd")
const Role=preload("res://game/role_creation.gd")
static func unit(s:Dictionary,id:String)->Dictionary:
	for q in s.get("units",[]):
		if q.get("id")==id:return q
	return {}
static func plan(snap:Dictionary,looks:Dictionary,events:Array,i:int,route:Dictionary)->Dictionary:
	if i<0 or i>=events.size() or route!=R.ROUTE:return {}
	var e:Dictionary=events[i];var who=str(e.get("actor",""));var dst=str(e.get("target",""));var u=unit(snap,who);var v=unit(snap,dst);var row=u.get(R.KEY,{})
	if u.is_empty() or v.is_empty() or not row is Dictionary or not R.stamp_ok(u,row) or e.get("kind")!="cast" or e.get("skill")!=row.id or e.get("source_route")!=R.ROUTE or e.get("art_scope")!="owned_star_rend" or e.get("source_uid")!=row.source_uid or e.get("source_key")!=row.source_key or e.get("source_body")!=R.BODY or e.get("source_type")!=R.SID or e.get("source_mode")!=row.source_mode or e.get("rank")!=1 or e.get("trait_tier")!=row.trait_tier or e.get("source_stars")!=row.stars or e.get("source_gate")!=row.gate or e.get("source_trait")!=row.trait or e.get("damage_pct")!=row.damage_pct or e.get("bleed_pct")!=row.bleed_pct or e.get("turns",3)!=3 or e.get("target_count")!=1 or e.get("source_visual_beats")!=1 or e.get("policy")!=row.policy:return {}
	if looks.get(who)!=R.BODY or looks.get(dst)!=v.get("source_appearance") or u.side==v.side or u.hp<=0 or v.hp<=0 or e.get("mp_before")!=u.mp or e.get("mp_after")!=int(u.mp)-int(row.cost) or e.get("mp_cost")!=row.cost or e.get("amount")!=row.cost:return {}
	var identity=R.target_proof(v)
	if not identity.keys().all(func(k):return e.get(k)==identity[k]) or not Role._exact_int(e.get("normal_hit_baseline"),1,1000000000) or e.get("requested_damage")!=maxi(1,roundi(float(e.normal_hit_baseline)*float(row.damage_pct)/100.)):return {}
	var contact={}
	for j in range(i+1,events.size()):
		var q:Dictionary=events[j]
		if q.get("kind")=="cast":break
		if q.get("actor")!=who or q.get("target")!=dst or q.get("phase")!="rend_initial":continue
		if q.get("kind") not in ["damage","evade"]:continue
		if not contact.is_empty() or q.get("rank")!=1 or q.get("source_uid")!=row.source_uid or q.get("source_body")!=R.BODY or q.get("source_key")!=row.source_key or q.get("trait_tier")!=row.trait_tier or q.get("requested_damage")!=e.requested_damage or not identity.keys().all(func(k):return q.get(k)==identity[k]) or q.get("hp_before")!=v.hp or not Role._exact_int(q.get("amount"),0,int(v.hp)) or q.get("hp_after")!=int(v.hp)-int(q.amount):return {}
		if q.kind=="damage" and q.get("skill")!=row.id or q.kind=="evade" and (q.get("incoming_skill")!=row.id or q.amount!=0):return {}
		contact={"kind":q.kind,"amount":q.amount,"index":j}
	return {"actor":who,"target":dst,"motion":901,"delay":1.8,"contact":contact} if not contact.is_empty() else {}
static func tick_ok(snap:Dictionary,looks:Dictionary,events:Array,i:int)->bool:
	var e:Dictionary=events[i];var dst=str(e.get("target",""));var v=unit(snap,dst)
	if v.is_empty() or looks.get(dst)!=v.source_appearance or e.get("kind")!="damage" or e.get("skill") not in R.IDS or e.get("phase")!="rend_tick":return false
	var s=R.state(v)
	for j in range(i-1,-1,-1):
		var y:Dictionary=events[j]
		if y.get("kind")=="bleed_apply" and y.get("target")==dst and y.get("active_skill")==e.skill and y.get("refreshed",false):
			s=y;break
	if s.is_empty():return false
	for k in ["source_body","source_type","source_uid","source_key","source_seat","target_body","target_type","target_uid","target_key","bleed_pct","trait_tier","policy","source_status_group","source_event_group","cast_maximum"]:
		if s.get(k)!=e.get(k):return false
	if e.get("skill")!=(s.get("active_skill") if s.get("kind")=="bleed_apply" else s.get("skill")) or not R.policy_ok(e.policy) or not Role._exact_int(e.get("hp_basis"),1,1000000000) or not Role._exact_int(e.get("hp_before"),1,1000000000) or not Role._exact_int(e.get("amount"),0,int(e.hp_before)) or e.get("hp_after")!=int(e.hp_before)-int(e.amount):return false
	var raw=float(e.hp_basis)*float(e.bleed_pct)/100.;var expected=roundi(raw) if e.policy.rounding=="nearest" else floori(raw)
	return e.get("requested_damage")==expected and int(e.amount)<=expected and (e.policy.hp_basis!="cast_maximum" or e.hp_basis==e.cast_maximum)
static func present(a,events:Array,i:int):
	var e:Dictionary=events[i];var r=a.sk_fx.describe(str(e.skill),1)
	var p=plan(a.source_state,a.actor_sources,events,i,r)
	if p.is_empty():
		a.toast="撕咬 · 原普通星档/实际个体或数值收据未核";a.title_time=1.5;return
	var who:String=p.actor;var dst:String=p.target
	if a.actors.has(who) and a.loaded.get(who,false) and a.actors[who].has_source_action(901):
		a.flags[who].last_order=int(a.flags[who].get("last_order",0))+1
		a._secondary_motion(who,[{"at":0.,"code":901}],int(a.flags[who].last_order))
		a.toast="撕咬 · 原本人901（无原技能光声）"
	else:a.toast="撕咬 · 缺本人901，不借动作"
	a.title_time=1.5
	if a.actors.has(dst):
		var label="−%d"%int(p.contact.amount) if p.contact.kind=="damage" else "闪避"
		a._after(float(p.delay),func():a._pop(dst,label,Color("#ffde59")),[who,dst])
