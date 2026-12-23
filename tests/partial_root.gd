extends SceneTree
## Refuse this integration test unless launched in a fresh disposable profile.
var failures:Array=[]
var count:=0
func _initialize():call_deferred("run")
func expect(value:bool,n:String):
	count+=1
	if not value:failures.append(n)
func button(where:Node,t:String):
	for n in where.find_children("*","Button",true,false):
		if n.text.begins_with(t):return n
	return null
func write(path:String,contents:String)->void:
	var f=FileAccess.open(path,FileAccess.WRITE);f.store_string(contents);f.close()
func run():
	var iso=OS.get_environment("KX_PARTIAL_HOME")
	if not iso.is_absolute_path() or not iso.get_file().begins_with("kx-partial-") or not ProjectSettings.globalize_path("user://").begins_with(iso+"/") or FileAccess.file_exists("user://slot-01.json"):quit(2);return
	var inputs=iso+"/fixture";DirAccess.make_dir_recursive_absolute(inputs+"/ani");DirAccess.make_dir_recursive_absolute(inputs+"/sound")
	write(inputs+"/ani/tiles.ani","[demo]\nFrame0=data/test.png");write(inputs+"/sound/sample.wav","fixture indexing only")
	var ui=load("res://app/main.tscn").instantiate();root.add_child(ui);ui.start_scan(inputs)
	for i in range(1000):
		if ui.scanning==null:break
		await process_frame
	var enter=button(ui.body,"进入地图")
	expect(ui.scan_result.get("ok",false) and ui.scan_result.counts.files==2,"catalog usable")
	expect(ui.scan_result.counts.world_candidates==0 and enter!=null and enter.disabled,"map disabled without dmap")
	expect(button(ui.body,"本机物品")!=null and not button(ui.body,"本机物品").disabled,"partial data access not hidden")
	ui.enter_world()
	expect(ui.screen=="home" and not FileAccess.file_exists("user://slot-01.json"),"no automatic fake map and no save")
	var train=button(ui.body,"体验原创");expect(train!=null,"explicit training remains available")
	if train!=null:
		train.pressed.emit();expect(ui.screen=="world" and ui.training and not ui.world_view.state().external,"only opted-in local fixture")
		ui.save();expect(not FileAccess.file_exists("user://slot-01.json"),"training still cannot write slot")
	print("PARTIAL_ROOT ",JSON.stringify({"checks":count,"failures":failures}));ui.free();quit(0 if failures.is_empty() else 1)
