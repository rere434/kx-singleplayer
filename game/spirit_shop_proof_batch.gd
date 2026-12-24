extends RefCounted
## Short-lived synchronous catalogue admission only. Unique logical source path
## is resolved and hashed once; each consumer's own stamped expectation must
## still match. Never retain this object after prepare or use it for a debit.
const DB=preload("res://runtime/content_db.gd")
const Socket=preload("res://game/socket_source.gd")
const Quality=preload("res://game/quality_source.gd")
const Add=preload("res://game/addition_source.gd")
var root=""
var db=DB.new()
var checked={}
func _init(source:String=""):
	root=source;db.root_path=source
func match_stamp(rel:Array,path:String,size:int,mtime:int,sha:String)->bool:
	var key="/".join(PackedStringArray(rel)).to_lower()
	if not checked.has(key):
		var actual=db._safe_file(rel);var f=FileAccess.open(actual,FileAccess.READ) if actual!="" else null
		if f==null:checked[key]={}
		else:
			var n=f.get_length();var t=FileAccess.get_modified_time(actual);var digest=FileAccess.get_sha256(actual)
			checked[key]={"path":actual,"size":n,"mtime":t,"sha":digest} if digest!="" and FileAccess.get_size(actual)==n and FileAccess.get_modified_time(actual)==t else {}
	return checked[key]=={"path":path,"size":size,"mtime":mtime,"sha":sha}
func json_current(source:String,rels:Array,records:Array)->bool:
	if source!=root or records.size()!=rels.size():return false
	for i in rels.size():
		var r=records[i]
		if not match_stamp(rels[i],r.path,r.size,r.mtime,r.sha):return false
	return true
func armor_current(armor)->bool:
	# Match local_armor.current(true)'s complete three-source requirements.
	if armor.root!=root or armor.rows.is_empty() or armor.sources.size()!=3:return false
	for s in armor.sources:
		if not match_stamp(s[4],s[0],s[2],s[1],s[3]):return false
	return true
func weapon_current(weapon)->bool:
	if weapon.root!=root or weapon.files.size()!=5:return false
	for old in weapon.files:
		if not match_stamp(Array(str(old[4]).split("/")),old[0],old[2],old[1],old[3]):return false
	return true
func socket_reusable(proof)->bool:
	# Unloaded/partial child source can gain a newly installed table; do not
	# reuse in that case. A full reload will recover the newly valid route.
	# Quality tiers don't determine mall material admission; base accessories
	# come from the very same ItemType and EquipmentName snapshots.
	return proof!=null and json_current(proof.root,Socket.FILES,proof.snapshots) and armor_current(proof.belt_source) and armor_current(proof.robe_source) and weapon_current(proof.weapon_source)
func quality_current(proof)->bool:
	return proof!=null and json_current(proof.source,Quality.FILES,proof.snapshots)
func addition_current(proof)->bool:
	return proof!=null and json_current(proof.root,Add.Paths,proof.files)
