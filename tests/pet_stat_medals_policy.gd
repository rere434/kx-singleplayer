extends SceneTree
const Medal=preload("res://game/pet_stat_medals.gd")
const Birth=preload("res://game/pet_birth_stats.gd")
var failure=[];var n=0
func ok(b:bool,t:String):
	n+=1
	if not b:failure.append(t)
func cfg(v):
	var f=FileAccess.open(Medal.LOCAL,FileAccess.WRITE);f.store_string(JSON.stringify(v));f.close();return Medal.rules()
func _initialize():
	var home=OS.get_environment("HOME").simplify_path()
	if not home.get_file().begins_with("kx-medal-policy-") or not ProjectSettings.globalize_path("user://").simplify_path().begins_with(home+"/") or FileAccess.file_exists(Medal.LOCAL):quit(3);return
	var source="";var slot="";var seat=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):source=a.trim_prefix("--asset-root=")
		if a.begins_with("--verified-slot="):slot=a.trim_prefix("--verified-slot=")
		if a.begins_with("--pet-key="):seat=a.trim_prefix("--pet-key=")
	if not FileAccess.file_exists(slot) or source=="" or seat=="":quit(3);return
	var ledger=Birth.new();var r=ledger.open(source);var p=JSON.parse_string(FileAccess.get_file_as_string(slot)).profile
	var before=FileAccess.get_sha256(slot)
	var default=Medal.rules();ok(r.ok and default.enabled and default.rounding=="floor","real source and configured default")
	var s=Medal.inspect(p,seat,ledger,default);ok(s.ok and s.names==["敏捷"] and s.facts.agi.current==s.facts.agi.cap,"genuine pet verified")
	for v in [{"enabled":1},{"rounding":"ceil"},{"force_max":true},{"per_medal_percent":5},[],{"enabled":true,"rounding":2}]:
		ok(cfg(v).is_empty(),"reject unknown, invalid type or purported original-value override")
	var dis=cfg({"enabled":false});ok(not Medal.inspect(p,seat,ledger,dis).ok,"disabled does not grant")
	var near=cfg({"rounding":"nearest"});ok(near.rounding=="nearest" and Medal.inspect(p,seat,ledger,near).ok,"local rounding accepted without reroll")
	var old=p.duplicate(true);old.pets[seat].erase("birth6");ok(not Medal.inspect(old,seat,ledger,near).ok,"legacy unknown individual withheld")
	var locked=Medal.inspect(p,seat,null,near);ok(not locked.ok,"unknown local source withheld")
	ok(FileAccess.get_sha256(slot)==before,"no writes to genuine input")
	print("PET_MEDAL_POLICY ",JSON.stringify({"checks":n,"errors":failure,"real_same_stat":s.get("names",[])}));quit(0 if failure.is_empty() else 1)
