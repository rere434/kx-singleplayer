extends "res://tests/school_created_host.gd"
var timing=[]
var raw_root=""
func done()->void:
	if is_instance_valid(ui):ui.free();ui=null
	print("SOURCE_PREPARE_QA ",JSON.stringify({"passed":passed,"errors":failures,"timing":timing}))
	quit(0 if failures.is_empty() else 1)
func find_button(name_:String):
	for b in ui.body.find_children("*","Button",true,false):
		if b.text==name_ and b.is_visible_in_tree() and not b.disabled:return b
	return null
func scan(path:String)->bool:
	var before=Time.get_ticks_msec()
	if not click("选择资源目录…"):return false
	ui.directory.hide();ui.directory.dir_selected.emit(path)
	var last=before;var max_gap=0;var frames=0
	while ui.scanning!=null and Time.get_ticks_msec()-before<90000:
		await process_frame
		var now=Time.get_ticks_msec();max_gap=maxi(max_gap,now-last);last=now;frames+=1
	timing.append({"phase":"scan","elapsed_ms":Time.get_ticks_msec()-before,"max_frame_gap_ms":max_gap,"frames":frames,"status":ui.scan_result.get("status","")})
	return ui.scanning==null
func wait_stage()->bool:
	var deadline=Time.get_ticks_msec()+90000
	while ui.scanning!=null and Time.get_ticks_msec()<deadline:
		if ui.scan_job.progress().fraction>=.35:return true
		await process_frame
	return false
func settle()->bool:
	var before=Time.get_ticks_msec();var frames=0;var last=before;var max_gap=0
	while ui.scanning!=null and Time.get_ticks_msec()-before<90000:
		await process_frame
		var now=Time.get_ticks_msec();max_gap=maxi(max_gap,now-last);last=now;frames+=1
	timing.append({"phase":"settle","elapsed_ms":Time.get_ticks_msec()-before,"max_frame_gap_ms":max_gap,"frames":frames})
	return ui.scanning==null
func run()->void:
	root.size=Vector2i(900,570)
	var home=OS.get_environment("HOME").simplify_path()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--qa-source="):raw_root=arg.trim_prefix("--qa-source=")
	if not ck(home.get_file().begins_with("kx-bgqa-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT) and DirAccess.dir_exists_absolute(raw_root),"isolated actual source and blank profile"):done();return
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui)
	for i in 4:await process_frame
	if not ck(await scan(raw_root) and ui.scan_result.get("ok",false),"actual folder chooser scans source root"):done();return
	if not ck(ui.scan_result.counts.files>=15000 and ui.scan_result.player_growth.ok and ui.scan_result.wearable_accessories.count==17 and ui.scan_result.native_pet_traits.ok and ui.scan_result.pet_birth_ranges.ok and ui.scan_result.school_training.ok,"all genuine rule services loaded together"):done();return
	if OS.get_cmdline_user_args().has("--baseline-only"):
		done();return
	if not ck(ui.book.armor.rows.size()>=40 and ui.book.egg_catalog.root_path==raw_root and ui.growth.initials.root_path==raw_root and ui.book.egg_catalog.ledger==ui.growth.initials and ui.sim.book==ui.book,"shared main-thread committed ownership, actual catalogs and lazy egg service"):done();return
	if not ck(click("创建人物 · 选择原生幻兽"),"ordinary formal creation still reachable"):done();return
	var f=form(ui.body);f.school_buttons[4].pressed.emit();f.name_input.text="试行";f.name_input.text_changed.emit("试行")
	if not ck(click("核对创建信息") and click("确认新建并保存") and ui.screen=="world","actual named role written only by confirm"):done();return
	if not ck(click("进入斗法") and ui.screen=="battle","actual ordinary encounter after detached service publication"):done();return
	if not ck(click("自动 / 手动"),"existing ordinary battle command"):done();return
	var start=Time.get_ticks_msec()
	while ui.sim.result=="" and Time.get_ticks_msec()-start<90000:await process_frame
	if not ck(ui.sim.result=="win" and int(ui.profile.gold)==72 and int(ui.profile.wins)==1 and click("返回地图"),"real first win accounted once through actual timers"):done();return
	if not ck(click("资源台"),"ordinary return to desk"):done();return
	var bytes=FileAccess.get_file_as_bytes(SLOT);var before=ui.profile.duplicate(true);var conn=FileAccess.get_file_as_bytes("user://connection.json")
	var old_book=ui.book
	ui.start_scan(raw_root)
	if not ck(await wait_stage() and ui.book==old_book and not ui.scan_result.get("ok",false),"old live book untouched during detached expensive stage"):done();return
	if not ck(find_button("选择资源目录…")!=null and find_button("取消本次读取")!=null and find_button("进入地图　→")==null and is_instance_valid(ui.scan_progress),"responsive actual cancel and choose controls; play disabled until commit"):done();return
	if not ck(click("取消本次读取") and await settle() and ui.scan_result.get("status")=="cancelled" and ui.book==old_book and FileAccess.get_file_as_bytes("user://connection.json")==conn,"cancel discards whole result and never rewrites connection or saves"):done();return
	ui.start_scan(raw_root)
	if not ck(await wait_stage(),"begin independent second worker"):done();return
	if not ck(click("选择资源目录…"),"can invoke actual choose while previous worker active"):done();return
	ui.directory.hide();var missing=home.path_join("missing-root");ui.directory.dir_selected.emit(missing)
	if not ck(await settle() and ui.source==missing and not ui.scan_result.get("ok",false) and ui.scan_result.get("status")=="missing_root" and ui.growth.initials.root_path=="" and ui.growth.initials.rows.is_empty(),"new invalid root wins; stale success does not publish"):done();return
	if not ck(await scan(raw_root) and ui.scan_result.player_growth.ok and ui.sim.book==ui.book and ui.profile==before and FileAccess.get_file_as_bytes(SLOT)==bytes,"restore actual root without overwriting earned profile bytes"):done();return
	ui.start_scan(raw_root)
	if not ck(await wait_stage(),"start work before destroying host"):done();return
	var before_free=Time.get_ticks_msec();ui.free();ui=null
	timing.append({"phase":"exit_join","elapsed_ms":Time.get_ticks_msec()-before_free})
	if not ck(FileAccess.get_file_as_bytes(SLOT)==bytes,"exit cancels/joins detached thread, earned slot untouched"):done();return
	done()
