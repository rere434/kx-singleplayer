extends SceneTree
const Disk=preload("res://app/persistence.gd")
var good=0
var bad=[]
func ck(v:bool,name:String):
	if v:good+=1
	else:bad.append(name)
func _initialize():
	var p="user://isolated-guard/new-slot.json"
	if OS.get_environment("KX_SLOT_GUARD_DISPOSABLE")!="yes" or Disk.slot_artifacts(p):quit(2);return
	var where=ProjectSettings.globalize_path(p)
	ck(Disk.write_first_slot(p,{"token":"A"}).ok,"create without prior save")
	var before=FileAccess.get_file_as_bytes(where);ck(not Disk.write_first_slot(p,{"token":"B"}).ok,"no overwrite after creation")
	ck(before==FileAccess.get_file_as_bytes(where) and not FileAccess.file_exists(where+".bak"),"unchanged first file")
	ck(Disk.write_json(p,{"token":"ordinary"}).ok and Disk.read_json(where+".bak").value.token=="A","normal save after clear guard")
	ck(DirAccess.rename_absolute(where,where+".moved")==OK,"simulate absent main with backup")
	ck(Disk.slot_artifacts(p) and not Disk.write_first_slot(p,{"token":"bad"}).ok and not FileAccess.file_exists(where),"refuse backup-only slot")
	var q="user://isolated-guard/inflight.json";var qa=ProjectSettings.globalize_path(q)
	ck(DirAccess.make_dir_absolute(qa+".writing")==OK,"other writer holds guard")
	ck(not Disk.write_first_slot(q,{"token":"a"}).ok and not Disk.write_json(q,{"token":"b"}).ok and not FileAccess.file_exists(qa),"first/normal writers honour guard")
	ck(DirAccess.remove_absolute(qa+".writing")==OK and Disk.write_first_slot(q,{"token":"C"}).ok,"new create works once guard is released")
	var broken="user://isolated-guard/broken.json";var bb=ProjectSettings.globalize_path(broken)
	var f=FileAccess.open(bb+".next",FileAccess.WRITE);f.store_string("{ partial");f.close()
	ck(Disk.slot_artifacts(broken) and not Disk.write_first_slot(broken,{}).ok and not FileAccess.file_exists(bb),"leftover temporary file never overwritten by create")
	ck(not DirAccess.dir_exists_absolute(qa+".writing") and not DirAccess.dir_exists_absolute(where+".writing"),"successful guards released")
	print("SLOT_FIRST_GUARD ",JSON.stringify({"ok":bad.is_empty(),"pass":good,"fail":bad}));quit(0 if bad.is_empty() else 1)
