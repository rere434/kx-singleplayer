extends SceneTree
## New process with the real normal before/after saves. No game state is constructed.
const Disk=preload("res://app/persistence.gd")
const Birth=preload("res://game/pet_birth_stats.gd")
const Relief=preload("res://game/pet_relief.gd")
var checks=0;var bad=[]
func ck(v:bool,s:String)->bool:
	checks+=1
	if not v:bad.append(s);printerr("FAILED ",s)
	return v
func end():print("FUSION_RESERVE_COLD_RECEIPT ",JSON.stringify({"checks":checks,"failures":bad}));quit(0 if bad.is_empty() else 1)
func _initialize():
	var before="";var after="";var source=""
	for v in OS.get_cmdline_user_args():
		if v.begins_with("--before="):before=v.trim_prefix("--before=")
		if v.begins_with("--after="):after=v.trim_prefix("--after=")
		if v.begins_with("--asset-root="):source=v.trim_prefix("--asset-root=")
	if not ck(FileAccess.file_exists(before) and FileAccess.file_exists(after),"requires the actual host pre/post save files"):end();return
	var a=Disk.unpack_slot(JSON.parse_string(FileAccess.get_file_as_string(before)));var b=Disk.unpack_slot(JSON.parse_string(FileAccess.get_file_as_string(after)))
	if not ck(a.ok and b.ok,"brand-new Godot process decodes both slots with the production reader"):end();return
	var p=a.profile;var q=b.profile
	if not ck(p.pets.size()==21 and q.pets.size()==20 and p.gold==586 and q.gold==p.gold and p.wins==10 and q.wins==p.wins,"earned money and earlier wins preserved, one donor missing"):end();return
	var main=p.pets.hatched_16;var donor=p.pets.hatched_19;var reserve=p.pets.hatched_20
	ck(main.type_id=="100110" and donor.type_id==main.type_id and reserve.type_id==main.type_id and main.birth6.uid!=donor.birth6.uid and donor.birth6.uid!=reserve.birth6.uid,"genuine three unique sea lions")
	ck(not donor.has(Relief.KEY) and not donor.has(Relief.FIRST) and not q.pets.has("hatched_19"),"explicitly withdrawn deputy was the only consumed pet")
	ck(q.pets.hatched_20==reserve and reserve.get(Relief.FIRST)==9,"rank-9 member kept, same entire immutable individual")
	var births=Birth.new()
	if not ck(births.open(source,"").ok,"actual source ranges initialize"):end();return
	var rules=JSON.parse_string(FileAccess.get_file_as_string("res://rules/defaults.json"));var proj=births.preview(main,[donor],rules)
	var active=q.pets.hatched_16
	var equal_six=proj.ok and proj.after.size()==6 and active.birth6.current.size()==6
	if proj.ok:
		for k in proj.after:
			if not active.birth6.current.has(k) or float(active.birth6.current[k])!=float(proj.after[k]):equal_six=false
	print("COLD_SEA_LION_VALUES ",JSON.stringify({"projected":proj.get("after",{}),"recorded":active.birth6.current,"message":proj.get("message","")}))
	ck(equal_six and active.birth6.born==main.birth6.born and main.birth6.uid==active.birth6.uid,"actual persisted six values match the exact selected and withdrawn donor")
	ck(not main.has("fusion_daily") and int(active.fusion_daily.used)==1,"single committed daily confirmation")
	var h0=FileAccess.get_sha256(before);var h1=FileAccess.get_sha256(after)
	ck(h0!=h1 and FileAccess.get_sha256(before)==h0 and FileAccess.get_sha256(after)==h1,"distinct receipts and all inputs unchanged")
	end()
