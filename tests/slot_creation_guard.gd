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
	# Fixed slot path with explicit revisions, in this same disposable profile root.
	var slot=Disk.slot_path(6);var path=ProjectSettings.globalize_path(slot)
	if Disk.slot_artifacts(slot):quit(2);return
	var a=Disk.write_json_if_sha(slot,{"token":"revA"},"")
	ck(a.ok and a.sha256==FileAccess.get_sha256(slot) and Disk.read_json(slot).sha256==a.sha256,"absent-only commit and exact read byte digest")
	var x=Disk.write_json_if_sha(slot,{"token":"inappropriate empty expected"},"")
	ck(not x.ok and x.code=="conflict" and FileAccess.get_sha256(slot)==a.sha256,"empty expected never means any version")
	var b=Disk.write_json_if_sha(slot,{"token":"revB"},a.sha256)
	ck(b.ok and b.sha256==FileAccess.get_sha256(slot) and Disk.read_json(path+".bak").sha256==a.sha256,"legitimate next revision and exact previous backup")
	var c=Disk.write_json_if_sha(slot,{"token":"revC"},b.sha256)
	x=Disk.write_json_if_sha(slot,{"token":"revD"},b.sha256)
	ck(c.ok and not x.ok and x.code=="conflict" and FileAccess.get_sha256(slot)==c.sha256 and Disk.read_json(path+".bak").sha256==b.sha256,"stale concurrent writer cannot replace newer slot or its backup")
	ck(not Disk.write_json_if_sha("user://outside.json",{},"").ok and not Disk.write_json_if_sha(slot,{},"not-a-sha").ok and not FileAccess.file_exists("user://outside.json"),"CAS only permits a fixed slot and exact revision")
	ck(DirAccess.make_dir_absolute(path+".writing")==OK and not Disk.write_json_if_sha(slot,{},c.sha256).ok and DirAccess.dir_exists_absolute(path+".writing"),"CAS honors foreign lock")
	DirAccess.remove_absolute(path+".writing")
	var other_tmp=FileAccess.open(path+".next",FileAccess.WRITE);other_tmp.store_string("foreign next");other_tmp.close()
	ck(not Disk.write_json_if_sha(slot,{},c.sha256).ok and FileAccess.get_file_as_string(path+".next")=="foreign next","CAS never consumes preexisting next")
	DirAccess.remove_absolute(path+".next")
	var old_backup=FileAccess.get_sha256(path+".bak")
	ck(DirAccess.rename_absolute(path+".bak",path+".test-backup")==OK and DirAccess.make_dir_absolute(path+".bak")==OK,"isolated real backup rename conflict")
	x=Disk.write_json_if_sha(slot,{"token":"do not commit"},c.sha256)
	ck(not x.ok and FileAccess.get_sha256(slot)==c.sha256 and not FileAccess.file_exists(path+".next") and FileAccess.get_sha256(path+".test-backup")==old_backup,"failed rename cleans only own temp with original intact")
	DirAccess.remove_absolute(path+".bak");DirAccess.rename_absolute(path+".test-backup",path+".bak")
	var final=Disk.write_json_if_sha(slot,{"token":"retry"},c.sha256)
	ck(final.ok and Disk.read_json(slot).value.token=="retry" and Disk.read_json(path+".bak").sha256==c.sha256,"same legitimate revision can retry after transient failure")
	ck(DirAccess.rename_absolute(path,path+".moved")==OK and not Disk.write_json_if_sha(slot,{},"").ok and not FileAccess.file_exists(path),"empty expected with backup-only recovery never creates")
	print("SLOT_FIRST_GUARD ",JSON.stringify({"ok":bad.is_empty(),"pass":good,"fail":bad}));quit(0 if bad.is_empty() else 1)
