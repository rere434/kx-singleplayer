extends "res://tests/school_host.gd"
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-m13-field-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(home+"/") and not FileAccess.file_exists(SLOT),"empty isolated home"):done();return
	if not ck(await start_host() and click("进入斗法") and click("自动 / 手动"),"first ordinary fight"):done();return
	var t=Time.get_ticks_msec()+45000
	while ui.sim.result=="" and Time.get_ticks_msec()<t:ui.auto_t.timeout.emit();await process_frame
	if not ck(ui.sim.result=="win" and ui.profile.wins==1 and click("返回地图") and click("资源台") and click("本机原图游览 · 不改存档"),"ordinary win → original map visit without opening another slot"):done();return
	var baseline=FileAccess.get_file_as_bytes(SLOT);var roster_before=ui.sim;var pg=ui.body.get_child(0)
	pg.search.text="5topure05-01";pg.search.text_changed.emit(pg.search.text)
	if not ck(pg.selected=="5topure05-01" and click("核验这张原图"),"physical cave checked via UI"):done();return
	t=Time.get_ticks_msec()+45000
	while pg.check.phase=="checking" and Time.get_ticks_msec()<t:await process_frame
	if not ck(click("进入游览") and pg.viewer.state().tour and pg.viewer.state().map=="5topure05-01","real rendered cave terrain tour opened"):done();return
	ui.enter_battle()
	if not ck(ui.screen=="map_browser" and not pg.viewer.approach_encounter() and not click("进入斗法") and ui.sim==roster_before and FileAccess.get_file_as_bytes(SLOT)==baseline,"tour cannot enter/reward ordinary battle or touch save"):done();return
	if not ck(click("返回地图目录") and click("← 返回资源台") and click("进入地图　→") and ui.world_view.state().map=="bamboo" and ui.profile.wins==1 and ui.profile.gold==72,"return resumes previous paid map and ledger"):done();return
	if not ck(click("进入斗法") and ui.sim==roster_before and ui.sim.units.enemy1.source_type=="300800" and click("返回地图") and FileAccess.get_file_as_bytes(SLOT)==baseline,"re-enter normal with identical instance; abandon gives no second win"):done();return
	evidence={"tour":"5topure05-01","resumed":"bamboo","wins":ui.profile.wins,"silver":ui.profile.gold};done()
