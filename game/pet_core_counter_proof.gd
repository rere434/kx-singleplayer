extends RefCounted
## Only PetCore can derive these two entries from the verified current Dao rank.
const ROLE=preload("res://game/role_creation.gd")
const IMMUNE="6198030"
const RESPONSE="6198400"
const FLAG="earned_dao_counter"
const BASE="res://rules/pet_core_counter.json"
const OVER="user://pet_core_counter.local.json"
static func config(d,o):
	if not d is Dictionary or d.size()!=4 or d.get("schema")!="kx.dao-counter/1" or not o is Dictionary:return {}
	var r=d.duplicate();r.erase("schema")
	for k in o:
		if not r.has(k):return {}
		r[k]=o[k]
	return r if r.enabled is bool and r.first_window in ["round","battle"] and ROLE._exact_int(r.damage_pct,1,200) else {}
static func settings():
	var d=JSON.parse_string(FileAccess.get_file_as_string(BASE));var o={};var dir=DirAccess.open("user://")
	if dir==null or dir.is_link(OVER.get_file()) or dir.dir_exists(OVER.get_file()):return {}
	if FileAccess.file_exists(OVER):
		var f=FileAccess.open(OVER,FileAccess.READ);if f==null or f.get_length()>2048:return {}
		o=JSON.parse_string(f.get_as_text())
	return config(d,o)
static func install(u:Dictionary,pet:Dictionary,e:Dictionary):
	var src=e.get("counter_passives",[])
	if not src is Array or src.is_empty():return
	var cfg=settings()
	var uid=pet.get("birth6",{}).get("uid","")
	if cfg.is_empty() or not cfg.enabled or uid=="" or uid!=u.get("birth_source_uid") or not pet.get("deployed",false) or pet.get("type_id")!=u.get("source_type") or u.get("side")!="ally" or u.get("id") not in ["pet1","pet2"] or u.get("source_pet_id","")=="":return
	if src.any(func(id):return id not in [IMMUNE,RESPONSE]) or not ROLE._exact_int(e.get("rank"),1,15):return
	u[FLAG]={"uid":uid,"key":u.source_pet_id,"type":pet.type_id,"rank":int(e.rank),"points":int(e.points),"ids":src.duplicate(),"policy":cfg}
static func has_skill(u:Dictionary,id:String)->bool:
	var f=u.get(FLAG,{})
	return f is Dictionary and u.get("side")=="ally" and u.get("id") in ["pet1","pet2"] and f.get("policy",{}).get("enabled")==true and f.get("type","")!="" and f.type==u.get("source_type") and f.get("uid","")!="" and f.uid==u.get("birth_source_uid") and f.get("key","")!="" and f.key==u.get("source_pet_id") and f.get("ids",[]) is Array and id in f.ids
