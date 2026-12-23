extends RefCounted
## The native spell's own hit check is outside this method. Exactly one
## subsequent resistance check, shared with the QA source-backed draught
## if that optional integration exists. Never run both implementations.
const DRAUGHT="res://game/sleep_draughts.gd"
static func native_pct(u:Dictionary,group:String)->int:
	var field={"sleep":"core_sleep_resist","stone":"core_stone_resist","confusion":"core_confusion_resist"}.get(group,"")
	var raw=u.get(field,0)
	if typeof(raw) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(float(raw)) or raw!=floor(raw) or raw<0 or raw>100:return 0
	return int(raw)
static func available(group:String)->bool:
	if not ResourceLoader.exists(DRAUGHT):return false
	var helper=load(DRAUGHT)
	if helper==null:return false
	var name="resists_sleep" if group=="sleep" else "resists_school"
	return helper.get_script_method_list().any(func(x):return x.name==name)
static func resists(sim,e:Array,u:Dictionary,v:Dictionary,spell:String,group:String)->bool:
	if group not in ["sleep","stone","confusion"]:return false
	var pct=native_pct(v,group)
	if available(group):
		var helper=load(DRAUGHT)
		if group=="sleep":return helper.resists_sleep(sim,e,u,v,spell,pct)
		return helper.resists_school(sim,e,u,v,spell,group,pct)
	if pct<=0:return false
	# Prior central Core consumes exactly one draw even at 100%. The
	# optional medicine integration has exactly the same native-only path.
	var r=sim.rng.randf()
	if pct<100 and r>=pct*.01:return false
	sim._ev(e,"resist",u.id,v.id,spell,0)
	e[-1].reason="内丹抗昏睡" if group=="sleep" else "内丹抵抗"
	if group!="sleep":e[-1].core_resist_pct=pct
	return true
