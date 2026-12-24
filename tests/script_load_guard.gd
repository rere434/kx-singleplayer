extends SceneTree
## Fast parser / dependency smoke for changed scripts, without executing
## each independent fixture's _initialize() or mutating any real save.
func _initialize():
	call_deferred("run")
func run():
	var paths={}
	var bad=[]
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("res://") and arg.ends_with(".gd") and not arg.contains(".."):
			paths[arg]=true
		else:
			bad.append(arg)
	if paths.is_empty() or not bad.is_empty():
		printerr("SCRIPT_LOAD_GUARD requires explicit res://...gd paths")
		quit(2)
		return
	var pass_count=0
	for path in paths:
		var script=ResourceLoader.load(path,"GDScript") as GDScript
		if script==null or not script.can_instantiate():
			bad.append(path)
		else:
			pass_count+=1
	print("SCRIPT_LOAD_GUARD ",JSON.stringify({"passed":pass_count,"requested":paths.size(),"errors":bad}))
	quit(0 if bad.is_empty() else 1)
