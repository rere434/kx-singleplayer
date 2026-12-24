extends "res://tests/school_created_host.gd"
func run():
	var h=OS.get_environment("HOME").simplify_path()
	var before="--observe-old" in OS.get_cmdline_user_args();var local=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--chooser-source="):local=a.trim_prefix("--chooser-source=")
	if not ck(h.get_file().begins_with("kx-firstjourney-") and local.is_absolute_path() and not FileAccess.file_exists(SLOT) and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(h+"/"),"empty isolated home; no CLI asset-root override"):done();return
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui);root.size=Vector2i(900,570)
	await process_frame;await process_frame
	if not ck(ui.source.is_empty() and click("选择资源目录…") and ui.directory.visible,"bare source checkout opens real source folder picker"):done();return
	# Headless cannot use the OS mouse. Confirm the chosen real folder via the FileDialog signal.
	ui.directory.hide();ui.directory.dir_selected.emit(local);var until=Time.get_ticks_msec()+80000
	while ui.scanning!=null and Time.get_ticks_msec()<until:await process_frame
	if not ck(ui.scan_result.get("ok",false) and ui.screen=="home" and not FileAccess.file_exists(SLOT),"real native scanner completed; selection created no save"):done();return
	if before:
		if not ck(click("查看原作新手引导") and ui.screen=="world" and not ui.profile.has("created_role"),"old guide directly entered world without named role"):done();return
	else:
		if not ck(click("建角后查看原作新手引导") and ui.screen=="creation" and not FileAccess.file_exists(SLOT),"fresh guide unambiguously enters normal creation without writing"):done();return
		if not ck(click("返回资源台") and ui.screen=="home" and not FileAccess.file_exists(SLOT) and not ui.profile.has("created_role"),"cancelled guide creation did not occupy slot or change identity"):done();return
		if not ck(click("建角后查看原作新手引导") and ui.screen=="creation","guide can be restarted"):done();return
		var f=form(ui.body);f.school_buttons[4].pressed.emit();f.body_buttons[1].pressed.emit();f.name_input.text="小禅";f.name_input.text_changed.emit("小禅")
		if not ck(click("体验养宠") and click("核对创建信息") and click("确认新建并保存") and ui.screen=="world" and disk().profile.created_role.school_id==4,"explicit formal role, bamboo and guide"):done();return
	var j=ui.world_view.find_child("QuestJournalHost",true,false)
	if not ck(j!=null and j.page.visible and j.page.tab=="beginner" and ui.world_view.state().map=="bamboo","requested original guide opens on real bamboo map"):done();return
	while j.newplayer.scanning:await process_frame
	j.page.close_requested.emit()
	var school_available=false
	for btn in ui.body.find_children("*","Button",true,false):
		if btn.text=="本门修习" and btn.is_visible_in_tree() and not btn.disabled:school_available=true
	if not ck(school_available!=before and click("进入斗法") and click("自动 / 手动"),"expected school quick command visibility; real first battle"):done();return
	var n=0
	while ui.sim.result=="" and n<120:ui.auto_t.timeout.emit();n+=1;await process_frame
	if not ck(ui.sim.result=="win" and disk().profile.gold==72 and click("返回地图"),"real first victory awards 72, returns to map"):done();return
	if before:
		ck(not click("本门修习") and click("资源台") and not click("创建人物 · 选择原生幻兽") and not disk().profile.has("created_role"),"old route now holds slot as demo; no creation or school")
	else:
		var w=ui.world_view.save_state()
		if not ck(click("本门修习") and click("横扫千军") and preload("res://tests/school_ui_actions.gd").pay(ui) and disk().profile.gold==60 and disk().profile.martial_lessons.known.has("400028"),"map shortcut, real 12-silver purchase"):done();return
		if not ck(click("返回探索") and ui.world_view.save_state().cell==w.cell and click("进入斗法"),"same position, second ordinary battle"):done();return
		var used=false
		for i in 60:
			if not await active():continue
			var a=ui.sim.actor
			if a.begins_with("enemy"):ui.auto_t.timeout.emit();continue
			if a!="hero1":click("防御");continue
			var mp=ui.sim.units.hero1.mp;var hp1=ui.sim.units.enemy1.hp;var hp2=ui.sim.units.enemy2.hp
			if not ck(click("法术") and click("横扫千军　·　1 法力"),"actual player's skill menu after learning"):done();return
			ui.stage.target_picked.emit("enemy2")
			used=ui.sim.units.hero1.mp==mp-1 and ui.sim.units.enemy1.hp<hp1 and ui.sim.units.enemy2.hp<hp2;break
		if not ck(used,"target confirmation: MP and both enemies changed"):done();return
		var raw=FileAccess.get_file_as_bytes(SLOT)
		ui.free();ui=load("res://app/main.tscn").instantiate();root.add_child(ui)
		var deadline=Time.get_ticks_msec()+80000
		while (ui.scanning!=null or ui.scan_result.is_empty()) and Time.get_ticks_msec()<deadline:await process_frame
		if not ck(ui.screen=="home" and not click("建角后查看原作新手引导") and click("查看原作新手引导") and ui.screen=="world","cold restart existing formal character uses ordinary guide, not creation"):done();return
		var saved_j=ui.world_view.find_child("QuestJournalHost",true,false)
		ck(saved_j!=null and saved_j.page.visible and saved_j.page.tab=="beginner" and FileAccess.get_file_as_bytes(SLOT)==raw and int(ui.profile.created_role.school_id)==4 and ui.profile.martial_lessons.known.has("400028"),"reading guide on saved formal role: same identity, learned skill, entire slot untouched")
	stations.append({"old":before,"source_files":ui.scan_result.counts.files,"first_win_actions":n,"gold":disk().profile.gold,"formal":disk().profile.has("created_role")});done()
func active()->bool:
	if ui.sim.result!="" or ui.screen!="battle":return false
	# Let the actual cast-complete deadline pass without patching the guard variable.
	var hud=ui.stage.get_node("BattleHUD")
	if hud.cast_lock:
		var t=Time.get_ticks_msec()+1200
		while hud.cast_lock and Time.get_ticks_msec()<t:await process_frame
	return not hud.cast_lock
