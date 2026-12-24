extends RefCounted
## Optional explicit local auto commands. Existing smart AI, enemy AI, save,
## capture and medicine remain independent. Preferences only affect an actual
## currently-owned/visible actor, never a different pet or Yuan body.
const CFG="res://rules/auto_orders.json"
const OVER="user://auto_orders.local.json"
const MODES=["smart","attack","skill","defend"]
const Role=preload("res://game/role_creation.gd")

static func rules()->Dictionary:
	var r=JSON.parse_string(FileAccess.get_file_as_string(CFG))
	if not r is Dictionary or r.get("schema")!="kx.auto-orders/1":return {}
	var d=DirAccess.open("user://")
	if d==null or d.is_link(OVER.get_file()) or d.dir_exists(OVER.get_file()):return {}
	if FileAccess.file_exists(OVER):
		var f=FileAccess.open(OVER,FileAccess.READ)
		if not f or f.get_length()>4096:return {}
		var o=JSON.parse_string(f.get_as_text())
		if not o is Dictionary:return {}
		for k in o:
			if k not in ["enabled","round_limit"]:return {}
			r[k]=o[k]
	if not r.get("enabled") is bool or not Role._exact_int(r.get("round_limit"),1,100):return {}
	r.round_limit=int(r.round_limit);return r
static func actor_key(u:Dictionary)->String:
	if u.get("side")!="ally":return ""
	var id=str(u.get("id",""));var visual=str(u.get("source_appearance",""))
	if visual.is_empty():return ""
	if id in ["hero1","hero2"]:
		return JSON.stringify([id,visual,str(u.get("source_type",""))])
	if id in ["pet1","pet2"]:
		var ref=str(u.get("source_pet_id",""));var uid=str(u.get("assist_uid",""))
		if ref.is_empty():return ""
		return JSON.stringify(["pet",ref,uid,visual,str(u.get("source_type",""))])
	return ""
static func options(sim,u:Dictionary,display_rows=null)->Array:
	# Row names and IDs only in the existing preference contract. Optional
	# display rows are a separate snapshot; they never grant a skill or act.
	var want_display=display_rows is Dictionary
	if want_display:display_rows.clear()
	var out=[];var found={}
	if actor_key(u)=="" or not u.get("skills") is Array:return out
	for id in u.skills:
		if id in found or id in ["attack","defend"]:continue
		var row=sim._pet_rows.get(str(u.get("source_pet_id","")),{}).get(id,{})
		if row.is_empty() and u.id=="hero1":row=sim._school_rows.get(id,{})
		if row.is_empty():row=sim.book.catalog.skills.get(id,{})
		if row.is_empty() or str(row.get("name","")).is_empty():continue
		found[id]=true;out.append({"id":str(id),"name":str(row.name)})
		if want_display:display_rows[str(id)]=row.duplicate(true)
	return out
static func clean(sim,proposed:Dictionary)->Dictionary:
	var result={}
	for u in sim.units.values():
		var key=actor_key(u)
		if key=="" or not proposed.has(key):continue
		var r=proposed[key]
		if not r is Dictionary or r.size()!=2 or r.get("mode") not in MODES or not r.get("skill") is String:continue
		if r.mode=="smart":continue
		if r.mode=="skill" and not options(sim,u).any(func(o):return o.id==r.skill):continue
		result[key]={"mode":r.mode,"skill":r.skill if r.mode=="skill" else ""}
	return result
static func selected(sim)->Dictionary:
	if not sim.units.has(sim.actor):return {}
	var u=sim.units[sim.actor]
	var key=actor_key(u)
	var r=sim.auto_orders.get(key,{})
	if key=="" or not r is Dictionary or r.get("mode","smart")=="smart":return {}
	# Use the same authoritative dynamic conditions as manual casting.
	var id=str(r.get("skill","")) if r.mode=="skill" else str(r.mode)
	for code in [id,"attack","defend"]:
		if code not in u.skills and code not in ["attack","defend"]:continue
		var sk=sim._skill(code);var pool=sim.targets(code)
		if sk.is_empty() or pool.is_empty() or int(sk.get("cost",0))>int(u.mp):continue
		pool.sort_custom(func(a,b):
			var ua=sim.units[a];var ub=sim.units[b]
			var ra=float(ua.hp)/maxi(1,int(ua.max_hp));var rb=float(ub.hp)/maxi(1,int(ub.max_hp))
			return str(a)<str(b) if is_equal_approx(ra,rb) else ra<rb)
		return {"skill":code,"target":pool[0],"fallback":code!=id}
	return {}
