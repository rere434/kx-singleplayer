extends SceneTree
const Prepare=preload("res://runtime/source_prepare.gd")
const Admission=preload("res://runtime/source_admission.gd")
func _initialize():call_deferred("run")
func run():
	var source="";var json_only=false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):source=a.trim_prefix("--asset-root=")
		elif a=="--json":json_only=true
		else:printerr("source_admission: unrecognized argument");quit(2);return
	if source=="" or not source.is_absolute_path():printerr("source_admission: supply --asset-root=ABSOLUTE_DIRECTORY");quit(2);return
	var prepared=Prepare.new().run(source,1,{},true,"")
	var scan=prepared.get("scan",{});var b=prepared.get("book")
	if b!=null:b.attach_egg_source(source if scan.get("ok",false) else "",prepared.births)
	var d=Admission.build(scan,b)
	print("SOURCE_ADMISSION "+JSON.stringify(d) if json_only else Admission.human(d));quit(0 if d.state=="observed" else 2)
