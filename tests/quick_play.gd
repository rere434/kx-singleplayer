extends "res://tests/school_created_host.gd"
const Store=preload("res://app/persistence.gd")
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("QUICK_PLAY ",JSON.stringify({"passed":passed,"failed":failures,"observed":stations}));quit(0 if failures.is_empty() else 1)
func boot():
	if is_instance_valid(ui):ui.free()
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui)
	await process_frame
	await process_frame
	if ui.source.is_empty():return
	var limit=Time.get_ticks_msec()+90000
	while (ui.scanning!=null or ui.scan_result.is_empty()) and Time.get_ticks_msec()<limit:await process_frame
func run():
	var home=OS.get_environment("HOME").simplify_path();var local=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--chooser-source="):local=a.trim_prefix("--chooser-source=")
	if not ck(local.is_absolute_path() and home.get_file().begins_with("kx-quickplay-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(home+"/") and not Store.slot_artifacts(SLOT),"isolated empty real slot; explicit sample"):done();return
	await boot()
	if not ck(ui.screen=="home" and ui.play_pending and click("选择资源目录…") and ui.directory.visible,"no source: show normal folder selection, do not start a fixture"):done();return
	ui.directory.hide();ui.directory.dir_selected.emit(local)
	while ui.scanning!=null:await process_frame
	if not ck(ui.screen=="creation" and not FileAccess.file_exists(SLOT) and not ui.play_pending,"first successful scan goes to formal creation without saving"):done();return
	if not ck(click("返回资源台") and ui.screen=="home" and not Store.slot_artifacts(SLOT),"cancel creation leaves empty slot, does not reopen itself"):done();return
	await boot()
	if not ck(ui.screen=="creation" and not Store.slot_artifacts(SLOT),"remembered folder and empty slot reaches creation again on actual cold launch"):done();return
	var f=form(ui.body);f.school_buttons[4].pressed.emit();f.name_input.text="阿竹";f.name_input.text_changed.emit("阿竹")
	if not ck(click("体验养宠") and click("核对创建信息") and not FileAccess.file_exists(SLOT) and click("确认新建并保存") and ui.screen=="world","only explicit final click creates the character"):done();return
	var before=FileAccess.get_file_as_bytes(SLOT);var saved=disk();var coord=saved.world.cell
	await boot()
	if not ck(ui.screen=="world" and ui.profile.created_role.name=="阿竹" and Vector2i(int(ui.world_view.save_state().cell[0]),int(ui.world_view.save_state().cell[1]))==Vector2i(int(coord[0]),int(coord[1])) and FileAccess.get_file_as_bytes(SLOT)==before,"cold resume enters same real map and cell, no duplicate rewards or write"):done();return
	if not ck(click("资源台") and ui.screen=="home" and not ui.play_pending,"resource desk stays open on return, no restart loop"):done();return
	var wrong=saved.duplicate(true);wrong.world.map="not-a-real-player-map";Store.write_json(SLOT,wrong);var bytes=FileAccess.get_file_as_bytes(SLOT)
	await boot()
	if not ck(ui.screen=="home" and FileAccess.get_file_as_bytes(SLOT)==bytes,"missing saved map: remains on desk, never starts a substitute"):done();return
	var bad=saved.duplicate(true);bad.world.cell=[999999,999999];Store.write_json(SLOT,bad);bytes=FileAccess.get_file_as_bytes(SLOT)
	await boot()
	if not ck(ui.screen=="home" and FileAccess.get_file_as_bytes(SLOT)==bytes,"saved cell unreadable: no quiet relocation/no write"):done();return
	for stale in [{},{"map":"bamboo","cell":[22.5,22.0]}]:
		var partial=saved.duplicate(true);partial.world=stale;Store.write_json(SLOT,partial);bytes=FileAccess.get_file_as_bytes(SLOT)
		await boot()
		if not ck(ui.screen=="home" and FileAccess.get_file_as_bytes(SLOT)==bytes,"missing or fractional previous placement not turned into a new spawn"):done();return
	var old=saved.duplicate(true);old.profile.erase("created_role");Store.write_json(SLOT,old);bytes=FileAccess.get_file_as_bytes(SLOT)
	await boot()
	if not ck(ui.screen=="home" and ui.log_text.contains("旧示范队") and FileAccess.get_file_as_bytes(SLOT)==bytes,"legacy demonstration not silently reclassified as named character"):done();return
	stations.append({"name":saved.profile.created_role.name,"school":saved.profile.created_role.school_id,"map":saved.world.map,"original_cell":coord,"files":ui.scan_result.counts.files})
	done()
