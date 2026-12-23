extends "res://tests/created_school_route.gd"
func run():
	var h=OS.get_environment("HOME").simplify_path()
	if not h.get_file().begins_with("kx-bad-spawn-") or not ProjectSettings.globalize_path(SLOT).begins_with(h+"/") :quit(2);return
	var phase=OS.get_environment("KX_SPAWN_PHASE");var old=FileAccess.get_file_as_bytes(SLOT) if FileAccess.file_exists(SLOT) else PackedByteArray()
	if phase not in ["bad","good","cold"] or (phase=="cold")!=D.slot_artifacts(SLOT):quit(2);return
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui)
	var cap=Time.get_ticks_msec()+30000
	while ui.scan_result.is_empty() and Time.get_ticks_msec()<cap:await process_frame
	if not ui.scan_result.get("ok",false):printerr("fixture failed to resemble a recognized loose source");quit(2);return
	if phase=="bad" and OS.get_environment("KX_SPAWN_FIXTURE")=="bad_dds":
		var probe=load("res://world/kx_world.gd").new()
		var loaded=probe.setup(ui.source,"bamboo")
		var fact=probe.state();var visible=probe.has_viewable_source_terrain()
		probe.free()
		print("TILE_GATE ",JSON.stringify({"loaded":loaded,"reachable":fact.reachable,"tile_present":fact.tile_present,"viewable":visible}))
		if not loaded or not fact.external or fact.reachable!=2 or fact.tile_present!=1 or visible:
			printerr("fixture did not isolate tile-decode failure");quit(2);return
	if phase=="cold":
		var found=not click("创建人物 · 选择原生幻兽") and await world_from_home() and ui.world_view.state().map=="bamboo" and disk().profile.created_role.get("name")=="误选测试" and ui.world_view.save_state().cell==[22,22] and FileAccess.get_file_as_bytes(SLOT)==old
		ui.free();ui=null;print("BAD_SPAWN ",JSON.stringify({"phase":phase,"returned":found}));quit(0 if found else 1);return
	var can_start=click("创建人物 · 选择原生幻兽")
	if can_start:
		var form=scan_view(ui.body,"creation_page")
		# Only Luosha + male 0003 are included. Missing other resources are intentional.
		if form==null or not click("男修 · 0003"):printerr("fixture lacks creation controls");quit(2);return
		if form.chosen!=6:click("罗刹")
		if not form.model_ok or form.chosen!=6:printerr("fixture lacks intended original body/school");quit(2);return
		form.name_input.text="误选测试";form.name_input.text_changed.emit(form.name_input.text)
		if not click("体验养宠") or not click("核对创建信息") or not click("确认新建并保存"):printerr("missing confirmation controls");quit(2);return
	else:
		if ui.screen!="home":quit(2);return
	await process_frame
	var exist=D.slot_artifacts(SLOT)
	var screen=str(ui.screen);var note=str(ui.log_text)
	if ui.screen=="creation":note=scan_view(ui.body,"creation_page").why.text
	var o={"phase":phase,"slot_artifacts":exist,"screen":screen,"explanation":note,"created_button_initial":can_start}
	var okay=(not exist and ((not can_start and screen=="home") or (screen=="creation" and note.contains("没有建档")))) if phase=="bad" else (exist and screen=="world" and disk().profile.created_role.get("name")=="误选测试" and ui.world_view.state().map=="bamboo" and int(disk().world.cell[0])==22 and int(disk().world.cell[1])==22)
	ui.free();ui=null
	print("BAD_SPAWN ",JSON.stringify(o));quit(0 if okay else 1)
