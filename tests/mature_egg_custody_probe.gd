extends SceneTree
# Read-only across a real paid family incubator save. Optional separate controlled
# 30-star seal fixture exercises shape/identity only, not how a 30-star pet is earned.
const Guard=preload("res://game/mature_egg_custody.gd")
const Add=preload("res://game/addition_state.gd")
var n=0;var errors=[]
func check(v:bool,note:String):
	if v:n+=1
	else:errors.append(note)
func _initialize():
	var source="";var seal_file=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--verified-slot="):source=arg.trim_prefix("--verified-slot=")
		if arg.begins_with("--seal-control-slot="):seal_file=arg.trim_prefix("--seal-control-slot=")
	if source=="" or not FileAccess.file_exists(source):printerr("provide --verified-slot=/path/to/an-actually-paid-family-save.json");quit(2);return
	var digest=FileAccess.get_sha256(source);var p=JSON.parse_string(FileAccess.get_file_as_string(source)).profile;var slots=p.get("family_incubator_v1",{}).get("slots",{})
	if slots.is_empty():printerr("no genuine paid family bay in the supplied save");quit(2);return
	var slot=slots.keys()[0];var j=slots[slot];var uid=j.pet.birth6.uid;var id=j.id
	check(Guard.conflict(p,id,uid,"family",slot)=="","exclude only the current physical bay")
	check(Guard.conflict(p,"another",uid,"single").contains("其他批量孵化格"),"block other key / same UID from single")
	for desc in [["singleplayer_home","pets"],["capture","cages"],["egg_hatch","job"],["family_incubator_v1","slots"]]:
		var v=p.duplicate(true);v[desc[0]]={}
		check(Guard.conflict(v,id,uid,"family",slot)==Guard.BAD,"malformed present ledger "+desc[0])
	var compat={"pets":{}};check(Guard.conflict(compat,id,uid,"single")=="","without a subsystem the old save still works")
	check(FileAccess.get_sha256(source)==digest,"real source untouched")
	if seal_file!="":
		if not FileAccess.file_exists(seal_file):printerr("missing optional previously exercised equipment seal control");quit(2);return
		var sh=FileAccess.get_sha256(seal_file);var sp=JSON.parse_string(FileAccess.get_file_as_string(seal_file)).profile;var marks=Add.inspect(sp);var tested=false
		for piece in marks.get("pieces",{}).values():
			if not piece.has("seal"):continue
			var seal=piece.seal;var old_uid=seal.pet.birth6.uid
			check(Guard.conflict(sp,"alternative-id",old_uid,"single").contains("装备封印"),"held seal blocks alias on UID")
			check(Guard.conflict(sp,seal.key,"other-uid","single").contains("装备封印"),"held seal blocks alias on key")
			check(Guard.conflict(sp,"unrelated-key","unrelated-uid","single")=="","valid occupied but unrelated seal is not a global lock");tested=true;break
		check(tested and sh==FileAccess.get_sha256(seal_file),"control fixture exists and is not modified")
	print("MATURE_CUSTODY_READONLY ",JSON.stringify({"passed":n,"failed":errors,"equipment_seal_control_only":seal_file!=""}));quit(0 if errors.is_empty() else 1)
