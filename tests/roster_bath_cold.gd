extends SceneTree
const Bath=preload("res://game/roster_bath.gd")
func _initialize():
	var path="";var seed=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--slot="):path=a.trim_prefix("--slot=")
		if a.begins_with("--seed="):seed=a.trim_prefix("--seed=")
	if path=="" or seed=="" or path==seed or not FileAccess.file_exists(seed) or not FileAccess.file_exists(path):quit(2);return
	var before=JSON.parse_string(FileAccess.get_file_as_string(seed)).profile;var sha=FileAccess.get_sha256(path);var p=JSON.parse_string(FileAccess.get_file_as_string(path)).profile
	var hist=Bath.last(p);var checks=[hist.ok and int(hist.n)==1,p.gold+10000==before.gold and p.wins==before.wins,p.pets.size()==before.pets.size()+1 and p.pets.size()>=2]
	var ids=[];for pet in p.pets.values():
		var r=Bath.row(pet);checks.append(r.ok and r.known);ids.append(r.uid)
	ids.sort();var paid=p.get(Bath.RECEIPT,{}).get("uids",[]).duplicate();paid.sort();checks.append(paid==ids);checks.append(sha==FileAccess.get_sha256(path))
	print("ROSTER_BATH_COLD ",JSON.stringify({"checks":checks,"gold":p.gold,"uids":ids,"sha":sha}));quit(0 if not checks.has(false) else 1)
