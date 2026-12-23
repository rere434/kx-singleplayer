extends "res://tests/school_coop_ranks_host.gd"
func start_host()->bool:
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui)
	var until=Time.get_ticks_msec()+150000
	while ui.scan_result.is_empty() and Time.get_ticks_msec()<until:await process_frame
	if not ui.scan_result.get("ok",false) or ui.sim==null or ui.block_save:
		printerr("COLD_SCAN ",ui.scan_result," / ",ui.block_save);return false
	for b in ui.body.find_children("*","Button",true,false):
		if b.text.begins_with("进入地图") and not b.disabled and b.is_visible_in_tree():
			b.pressed.emit();await process_frame;await process_frame;return ui.screen=="world" and is_instance_valid(ui.map_picker)
	return false
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-school-coop-ranks-host-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(h+"/") and FileAccess.file_exists(SLOT),"only prior isolated legitimate source fixture"):done();return
	var before=FileAccess.get_file_as_bytes(SLOT);var save=disk().profile
	if not ck(save.created_role.school_id==1 and save.level==193 and save.wins==4 and int(save.martial_lessons.known["100007"])==12 and int(save.gold)==3752,"previous actual training and wins, not modified rank or wallet"):done();return
	if not ck(await start_host(),"real independent cold startup longer scan allowance"):done();return
	if not ck(ui.profile.martial_lessons.known["100007"]==12 and ui.profile.level==save.level,"same cold exact rank and save"):done();return
	ui.home()
	if not ck(enter_three_native() and ["enemy1","enemy2","enemy3"].all(func(id):return ui.stage.loaded.get(id,false)),"real actual source arena"):done();return
	var actual=await actual_damage("100007",2)
	if not ck(not actual.is_empty() and actual.rank==12 and actual.cost==180 and actual.percent==43,"true cold rank XII native battle two real hits"):done();return
	evidence["100007"]=actual;evidence.level=save.level;evidence.wins=save.wins;evidence.silver=save.gold
	await create_timer(2.4).timeout
	ck(click("返回资源台") and FileAccess.get_file_as_bytes(SLOT)==before,"unawarded fight no save mutation")
	done()
