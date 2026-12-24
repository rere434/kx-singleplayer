extends SceneTree
const Space=preload("res://game/pet_roster_space.gd")
const Role=preload("res://game/role_creation.gd")
const Book=preload("res://rules/rule_book.gd")
const Growth=preload("res://game/progression.gd")
var checks=0;var errors=[]
func ck(v:bool,n:String):checks+=1;if not v:errors.append(n)
func end():print("PET_SPACE_POLICY ",JSON.stringify({"checks":checks,"failures":errors}));quit(0 if errors.is_empty() else 1)
func _initialize():
	var src=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
	if not OS.get_environment("HOME").get_file().begins_with("kx-space-policy-") or FileAccess.file_exists(Space.OVER):printerr("fresh isolated directory required");quit(2);return
	var role=Role.new();var rules=Book.new();rules.setup();var growth=Growth.new().setup(rules)
	if not role.load_local(src).ok:printerr("original role data required");quit(2);return
	var fresh=role.candidate(growth,2,1,"空间规则","adventure")
	if not fresh.ok:printerr(fresh.message);quit(2);return
	var field=fresh.profile;var over=FileAccess.open(Space.OVER,FileAccess.WRITE);over.store_string('{"new_adventure_mode":"legacy_floor"}');over.close()
	var legacy=role.candidate(growth,2,1,"兼容规则","adventure");ck(legacy.ok and Space.inspect(legacy.profile,24).get("limit")==24,"explicit workbench toggle at birth")
	ck(Space.inspect(field,24).get("limit")==13,"changing settings does not silently convert an existing story")
	var copy=field.duplicate(true);copy.erase(Space.KEY);ck(Space.inspect(copy,24).get("limit")==24 and not copy.has(Space.KEY),"unmarked earlier ordinary save remains compatible even if source choices change")
	var invalid=field.duplicate(true);invalid[Space.KEY].owner.name="其他";ck(not Space.room(invalid,24).ok,"foreign owner fails without eviction")
	over=FileAccess.open(Space.OVER,FileAccess.WRITE);over.store_string('{"bad":true}');over.close()
	ck(not role.candidate(growth,2,1,"坏规则","adventure").ok and not Space.room(field,24).ok and field.pets.has("starter"),"unknown override refuses new role/admission without deleting in-hand original starter")
	over=FileAccess.open(Space.OVER,FileAccess.WRITE);over.store_string('{"new_adventure_mode":"free_all"}');over.close()
	ck(Space.config().is_empty() and not Space.preview(legacy.profile,24,0).ok,"invalid enum cannot grant18 seats")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Space.OVER))
	var c=Space.config();var levels=c.levels
	for i in 18:
		# Explicit threshold-boundary fixture only, not a claimed playthrough.
		var x=field.duplicate(true)
		for j in i:x[Space.KEY].opened_at.append(int(levels[j]))
		x.level=int(levels[i])-1;ck(not Space.preview(x,24,i).ok,"level minus one "+str(i))
		x.level=int(levels[i]);ck(Space.preview(x,24,i).ok,"at guide threshold "+str(i))
	ck(Space.inspect(legacy.profile,24).get("limit")==24 and Space.inspect(field,24).get("limit")==13,"reset only changes future default")
	end()
