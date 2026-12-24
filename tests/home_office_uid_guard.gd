extends SceneTree
## This uses an existing legitimate office appointment plus other real, separately born
## pets of the same species. Invalid and pre-fix states are private in-memory probes only.
const H=preload("res://game/local_home.gd")
const O=preload("res://game/pet_offices.gd")
var passed=0;var errors=[]
func ck(b:bool,text:String):
	if b:passed+=1
	else:errors.append(text)
func _initialize():
	var source=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--verified-slot="):source=a.trim_prefix("--verified-slot=")
	if not FileAccess.file_exists(source):printerr("Requires real office + two distinct same-species individuals");quit(2);return
	var sha=FileAccess.get_sha256(source);var root=JSON.parse_string(FileAccess.get_file_as_string(source));var p=root.profile;var offices=O.records(p)
	var key="";var other="";var rid=""
	for id in offices.get("roles",{}):
		var r=offices.roles[id]
		for n in p.pets:
			var v=p.pets[n]
			if n!=r.key and v.type_id==r.type and v.birth6.uid!=r.uid and v.get("deployed")==false:
				key=r.key;other=n;rid=id;break
		if key!="":break
	if key=="":printerr("No ordinary exact-species second owned individual");quit(2);return
	var uid=p.pets[key].birth6.uid;var second=p.pets[other].birth6.uid
	ck(H.office_move_reason(p,key,true).contains("先到幻兽官职"),"actual appointee refused")
	ck(H.office_move_reason(p,other,true)=="","same species, distinct owned UID unaffected")
	var broken=p.duplicate(true);broken[O.KEY].roles[rid].uid=second
	ck(not H.office_move_reason(broken,other,true).is_empty(),"UID/key disagreement locked")
	broken=p.duplicate(true);broken[O.KEY].roles[rid].key="missing"
	ck(not H.office_move_reason(broken,other,true).is_empty(),"orphan key locked")
	broken=p.duplicate(true);broken[O.KEY].roles[rid].type="0"
	ck(not H.office_move_reason(broken,other,true).is_empty(),"foreign species locked")
	broken=p.duplicate(true);broken[H.KEY]={"pets":{key:broken.pets[key].duplicate(true)}}
	ck(not H.office_move_reason(broken,key,false).is_empty(),"duplicate house+roster ownership cannot be withdrawn")
	broken.pets.erase(key)
	ck(H.office_move_reason(broken,key,false)=="","old stored exact officer can return to roster to resume prior appointment")
	ck(FileAccess.get_sha256(source)==sha,"no source save mutation")
	print("HOME_OFFICE_UID_GUARD ",JSON.stringify({"passed":passed,"errors":errors,"role":rid,"identical_species":p.pets[key].name,"protected":uid,"other_allowed":second}));quit(0 if errors.is_empty() else 1)
