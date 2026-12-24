extends RefCounted
## Only battle-local target-side layers. Source actor may die later; effect
## belongs to the exact receiving body and expires in that body's own turns.
const C=preload("res://game/pet_batch_art_contract.gd")
const Role=preload("res://game/role_creation.gd")
const J=preload("res://game/pet_journal.gd")
static func state(u:Dictionary,id:String)->Dictionary:
	var bag=u.get(C.STATUS,{});var s=bag.get(id,{}) if bag is Dictionary else {}
	if id not in [C.SHIELD,C.WOUND] or not s is Dictionary or s.get("skill")!=id or not Role._exact_int(s.get("rank"),1,9) or not Role._exact_int(s.get("turns"),1,2) or not C.policy_ok(s.get("policy")) or s.get("target")!=C.identity(u) or not s.get("source") is Dictionary:return {}
	if u.get("side")!=("ally" if id==C.SHIELD else "enemy"):return {}
	var a=s.source;var sp=C.SPEC.get(a.get("type"),[])
	if sp.is_empty() or sp[0]!=id or a.get("body")!="monster_"+sp[2] or a.get("seat") not in ["pet1","pet2"] or not J.text_ok(a.get("uid")) or not J.text_ok(a.get("key")):return {}
	if s.get("percent")!=C.FACT[id].pct[int(s.rank)-1] or s.get("source_status_group")!=C.status_group(id) or s.get("source_event_group")!="NULL":return {}
	return s
static func remove(u:Dictionary,id:String)->bool:
	if state(u,id).is_empty():return false
	u[C.STATUS].erase(id)
	if u[C.STATUS].is_empty():u.erase(C.STATUS)
	return true
static func clear(u:Dictionary)->void:u.erase(C.STATUS)
static func age(u:Dictionary,fresh:String="")->void:
	if not u.get(C.STATUS) is Dictionary:return
	for id in [C.SHIELD,C.WOUND]:
		var s=state(u,id)
		if s.is_empty():u[C.STATUS].erase(id);continue
		if id!=fresh:s.turns-=1
		if s.turns<=0:u[C.STATUS].erase(id)
	if u[C.STATUS].is_empty():u.erase(C.STATUS)
static func scale(s:Dictionary,n:int)->int:
	if s.is_empty() or n<=0:return n
	var raw=float(n)*(1.-.01*int(s.percent))
	return clampi(roundi(raw) if s.policy.rounding=="nearest" else floori(raw),0,n)
static func reduce(u:Dictionary,n:int,scope:String="direct")->int:
	var s=state(u,C.SHIELD)
	if s.is_empty() or scope not in ["direct","periodic"] or (scope=="periodic" and s.policy.damage_scope=="direct_only"):return n
	return scale(s,n)
static func heal(u:Dictionary,n:int,scope:String="skill")->int:
	var s=state(u,C.WOUND)
	if s.is_empty() or scope not in ["skill","regen","drain","medicine"] or (scope in ["drain","medicine"] and s.policy.heal_scope!="all_living_recovery"):return n
	return scale(s,n)
static func label(u:Dictionary)->String:
	var out=PackedStringArray()
	for id in [C.SHIELD,C.WOUND]:
		var s=state(u,id)
		if not s.is_empty():out.append("%s %s%d%%/%d回合"%[C.FACT[id].name,"减伤" if id==C.SHIELD else "减疗",int(s.percent),int(s.turns)])
	return " · ".join(out)
