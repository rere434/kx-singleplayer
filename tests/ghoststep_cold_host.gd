extends "res://tests/ghoststep_host.gd"
func run():
	root.size=Vector2i(1280,800)
	var h=OS.get_environment("HOME")
	if not ck(h.get_file().begins_with("kx-ghoststep-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and FileAccess.file_exists(SLOT),"same genuine isolated learned save"):done();return
	var old=disk().profile
	if not ck(old.created_role.name=="鬼影真修" and old.wins==2 and old.level==103 and old.gold==57 and old.martial_lessons.known[Ghost.ID]==1,"resume only actual original learned receipt from first test"):done();return
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui)
	var t=Time.get_ticks_msec()+150000
	while (ui.scan_result.is_empty() or ui.scanning!=null) and Time.get_ticks_msec()<t:await process_frame
	var loaded=ui.scan_result.get("ok",false)
	var opened=false
	for b in ui.body.find_children("*","Button",true,false):
		if b.text.begins_with("进入地图") and not b.disabled and b.is_visible_in_tree():b.pressed.emit();opened=true;break
	await process_frame;await process_frame
	var m=ui.book.combat_school_advanced.get(6)
	var info={"loaded":loaded,"opened":opened,"screen":ui.screen,"blocked":ui.block_save,"mismatch":ui.xp_source_mismatch,"source_error":m.ghoststep.error if m!=null else "no model","current":not m.current_row(ui.profile,Ghost.ID).is_empty() if m!=null else false,"active":ui.world_view.ghoststep_pct() if is_instance_valid(ui.world_view) and ui.screen=="world" else -1}
	print("GHOSTSTEP_COLD_DEBUG ",JSON.stringify(info))
	if not ck(loaded and opened and ui.screen=="world" and ui.world_view.ghoststep_pct()==50 and disk().profile.martial_lessons.known[Ghost.ID]==1,"cold real resume permanent learned passive "+str(info)):done();return
	var sim=Sim.new().setup(ui.book);var pre=old.duplicate(true);pre.martial_lessons.known.erase(Ghost.ID);sim.start(pre,42)
	var spd=sim.units.hero1.spd
	var w=ui.world_view;var c=ui.local_auto_patrol
	var wins=ui.profile.wins
	var opt=FileAccess.open("user://local_autopatrol.local.json",FileAccess.WRITE)
	if opt:opt.store_string('{"walk_steps":6,"max_battles":4}');opt.close()
	c.button.pressed.emit()
	if not ck(c.active and c.mode=="walking" and w.walk_speed()==285.,"original auto patrol starts legal boosted movement: "+str(c.why)):done();return
	t=Time.get_ticks_msec()+15000
	while c.active and c.total_steps<1 and Time.get_ticks_msec()<t:await process_frame
	if not ck(c.active and c.total_steps>=1 and ui.screen=="world","actual automatic step without battle"):done();return
	c.button.pressed.emit()
	if not ck(not c.active and ui.profile.wins==wins,"manual stop still stops patrol before reward"):done();return
	if not ck(click("进入斗法") and not ui.sim._school_rows.has(Ghost.ID) and not Ghost.ID in ui.sim.units.hero1.skills and ui.sim.units.hero1.spd==spd,"battle stats and active skills unchanged"):done();return
	evidence={"cold_learned":true,"walk_speed":285,"ordinary_wins":wins,"battle_spd":spd}
	done()
