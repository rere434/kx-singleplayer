extends RefCounted
## Local opt-in capture; owns no RNG, does not acquire or issue a pet.
const BASE="res://rules/auto_capture_orders.json"
const OVER="user://auto_capture_orders.local.json"
const Role=preload("res://game/role_creation.gd")
static func validate(x)->bool:
	return x is Dictionary and x.size()==4 and x.get("schema")=="kx.auto-capture-orders/1" and x.get("enabled") is bool and Role._exact_int(x.get("min_chance_bp"),0,10000) and Role._exact_int(x.get("max_attempts"),1,20)
static func settings()->Dictionary:
	var r=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not validate(r):return {}
	var d=DirAccess.open("user://")
	if d==null or d.is_link(OVER.get_file()) or d.dir_exists(OVER.get_file()):return {}
	if d.file_exists(OVER.get_file()):
		var f=FileAccess.open(OVER,FileAccess.READ)
		if not f or f.get_length()>4096:return {}
		var o=JSON.parse_string(f.get_as_text())
		if not o is Dictionary:return {}
		for k in o:
			if k not in ["enabled","min_chance_bp","max_attempts"]:return {}
			r[k]=o[k]
	if not validate(r):return {}
	return r
static func catalog(sys)->Dictionary:
	if sys==null:return {}
	var cfg=settings()
	if cfg.is_empty() or not cfg.enabled:return {}
	var types={}
	for slot in sys.allow:
		var spec=sys.allow[slot]
		if not spec is Dictionary or not spec.get("type_id") is String or not spec.get("name") is String:continue
		types[spec.type_id]=spec.name
	return types
static func allowed(sys,requested)->Array:
	var c=catalog(sys)
	if not requested is Array or requested.size()>c.size():return []
	var result=[]
	for id in requested:
		if not id is String or not c.has(id) or id in result:return []
		result.append(id)
	return result
static func choose_slot(sys,requested,attempts:int)->String:
	var cfg=settings();var allow=allowed(sys,requested)
	if cfg.is_empty() or allow.is_empty() or attempts<0 or attempts>=int(cfg.max_attempts):return ""
	# All eligibility, current owner, slot, cage, per-win quota and probability
	# come from the same real manual service, not another capture path.
	var eligible=sys.choices().filter(func(id):
		var u=sys.sim.units.get(id,{})
		return u.get("source_type","") in allow and sys.chance(u)>=int(cfg.min_chance_bp))
	eligible.sort_custom(func(a,b):
		var x=sys.chance(sys.sim.units[a]);var y=sys.chance(sys.sim.units[b])
		return str(a)<str(b) if x==y else x>y)
	return "" if eligible.is_empty() else str(eligible[0])
