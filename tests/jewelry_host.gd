extends "res://tests/journey_ui.gd"
## Real scene and normal controls; pass real external data only. Existing accounts never used.
func end_host()->void:
	if is_instance_valid(ui):ui.free();ui=null
	print("JEWELRY_HOST ",JSON.stringify({"passed":passed,"failed":failures}));quit(0 if failures.is_empty() else 1)
func run()->void:
	root.size=Vector2i(1280,800)
	var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-shop-host-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(h+"/") and not FileAccess.file_exists(SLOT),"isolated new account"):end_host();return
	if not ck(await start_host(),"boot real account and map"):end_host();return
	if not ck(click("进入斗法") and ui.screen=="battle" and click("自动 / 手动"),"normal battle from map"):end_host();return
	var t=Time.get_ticks_msec()+22000
	while ui.sim.result=="" and Time.get_ticks_msec()<t:
		ui.auto_t.timeout.emit();await process_frame
	if not ck(ui.sim.result=="win" and ui.profile.gold==72 and click("返回地图"),"earned 72 without seeding balance"):end_host();return
	if not ck(click("幻兽与装备") and click("装备与战利品") and click("饰品铺 · 单机试营业") and ui.screen=="market","real linked shop entrance"):end_host();return
	if not ck(click("购买 ×1") and click("确认购买") and ui.profile.gold==13 and disk().profile.gold==13 and disk().profile.inventory["111010"]==1,"real saved purchase 72→13"):end_host();return
	ck(not click("确认购买") and disk().profile.gold==13,"committed quote cannot re-fire")
	if not ck(click("佩戴") and disk().profile.equipped=="111010","wear survives persistence"):end_host();return
	if not ck(click("返回人物背包") and ui.screen=="equipment","return label matches gear scene"):end_host();return
	if not ck(await reload_host(),"new host reads saved game"):end_host();return
	ck(ui.profile.gold==13 and ui.profile.inventory["111010"]==1 and ui.profile.equipped=="111010","same item count, cost and equipment after reopening")
	end_host()
