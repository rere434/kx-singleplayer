extends SceneTree
## An independent, read-only process checks the genuinely acquired cage entry; never writes player saves.
func _initialize():
	var path="";var expected=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--cold-slot="):path=a.trim_prefix("--cold-slot=")
		if a.begins_with("--expected-uid="):expected=a.trim_prefix("--expected-uid=")
	if path=="" or not FileAccess.file_exists(path) or FileAccess.get_size(path)>4194304:quit(2);return
	var sha=FileAccess.get_sha256(path);var f=JSON.parse_string(FileAccess.get_file_as_string(path))
	if not f is Dictionary or not f.get("profile") is Dictionary:quit(2);return
	var p=f.profile;var cages=p.get("capture",{}).get("cages",{})
	if not cages is Dictionary or cages.size()!=1:quit(2);return
	var single=cages.values()[0];var pet=single.get("pet",{});var info=pet.get("birth6",{});var uid=str(info.get("uid",""));var receipt=single.get("battle_id","");var src=info.get("acquired",{})
	var role=preload("res://game/role_creation.gd").get_role(p)
	if role.is_empty():quit(2);return
	var owner=[str(role.name),int(role.school_id),int(role.leader)];var digest=JSON.stringify([owner,receipt,cages.keys()[0],"ordinary_local",pet.type_id]).sha256_text()
	var checks=[p.get("wins")==0 and p.get("gold")==0,pet.get("origin")=="ordinary_local" and pet.get("name")=="海狮",pet.get("type_id")=="100110" and src.get("monster_id")=="10033",str(receipt).begins_with("ordinary:southgate:") and receipt==src.get("receipt"),uid=="caught-"+digest and (expected=="" or expected==uid),info.get("born",{}).size()==6 and info.get("current")==info.get("born"),FileAccess.get_sha256(path)==sha]
	print("FIELD_CAPTURE_TUG_COLD ",JSON.stringify({"checks":checks,"uid":uid,"slot_sha256":sha}))
	quit(0 if not checks.has(false) else 1)
