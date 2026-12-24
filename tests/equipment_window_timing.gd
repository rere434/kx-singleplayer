extends "res://tests/equipment_convert_host.gd"
func run():
	var h=OS.get_environment("HOME")
	if not h.get_file().begins_with("kx-equip-bench-") or not ProjectSettings.globalize_path(SLOT).begins_with(h+"/"):quit(2);return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	if not await start_host() or not open_bag():quit(3);return
	var disk0=FileAccess.get_sha256(SLOT);var measured=[]
	for n in 2:
		var t=Time.get_ticks_usec();var f=open_forge();var dt=Time.get_ticks_usec()-t
		if f==null or not f.system.target("140034")=="140044":quit(4);return
		var a=Time.get_ticks_usec();var found=select_id(f,"140034");var glimpse=Time.get_ticks_usec()-a
		if not found or not click("返回人物背包"):quit(5);return
		var z=Time.get_ticks_usec()
		if not click("装备降级 · 童小灵"):quit(6);return
		var down=ui.body.find_child("EquipmentDowngrade",true,false);var td=Time.get_ticks_usec()-z
		if down==null or down.system.routes.get("140044")!="140034" or not click("返回人物背包"):quit(7);return
		var item={"run":n+1,"forge_sec":float(dt)/1e6,"select_secs":float(glimpse)/1e6,"lower_sec":float(td)/1e6,"routes":down.system.routes.size()}
		measured.append(item);print("KX_EQUIP_WINDOW_TIMING ",JSON.stringify(item))
	var disk1=FileAccess.get_sha256(SLOT)
	if is_instance_valid(ui):ui.free()
	print("KX_EQUIP_BENCH_DONE ",JSON.stringify({"timings":measured,"no_save_change":disk0==disk1}));quit(0 if disk0==disk1 else 8)
