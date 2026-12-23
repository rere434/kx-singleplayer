extends "res://tests/vital_draughts_host.gd"
func finish():
	if is_instance_valid(ui):ui.free()
	print("VITAL_CLOCK_HOST ",JSON.stringify({"passed":passed,"errors":failures,"observed":observed}));quit(0 if failures.is_empty() else 1)
func displayed(id:String,rows:Array,k:String)->int:
	for u in rows:
		if u.id==id:return int(u[k])
	return -1
func run():
	var old_path=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--profile="):old_path=a.trim_prefix("--profile=")
	var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-vital-clock-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT) and FileAccess.file_exists(old_path),"isolated copy path of prior actual earned M41 profile"):finish();return
	var original=FileAccess.get_sha256(old_path)
	DirAccess.copy_absolute(old_path,ProjectSettings.globalize_path(SLOT))
	put(Vitals.LOCAL,{"duration_seconds":35});put(Yuan.OVERRIDE,{"unlock_level":13})
	if not ck(await start_host() and ui.profile.wins==12 and ui.profile.gold==576,"cold actual earned prior route; no edited inventory"):finish();return
	if not ck(click("进入斗法") and await auto_win() and click("返回地图") and ui.profile.gold==648 and ui.profile.wins==13,"genuine extra win earns new commission"):finish();return
	var pg=alchemy_page()
	if not ck(pg!=null and await one_recipe(pg,"10601",false) and ui.profile.inventory.get("1100025",0)==1 and ui.profile.gold==636 and click("返回背包"),"ordinary earned actual real base pill before timer check"):finish();return
	var ep=equip_page_widget()
	var idx=-1
	for i in ep.cells.size():
		if ep.cells[i].get_meta("item_id","")=="1100025":idx=i;break
	if not ck(idx>=0 and ep._name("1100025")=="小神丹","actual right-clickable bag cell for new pill"):finish();return
	var event=InputEventMouseButton.new();event.button_index=MOUSE_BUTTON_RIGHT;event.pressed=true;ep.cells[idx].gui_input.emit(event)
	var w=ep.vital_popup
	if not ck(w!=null and w.item()=="1100025" and w.key()=="hero" and press(w.request) and press(w.approve),"actual bag right-click confirms own fresh timed item"):finish();return
	var due=int(ui.profile[Vitals.KEY].targets.hero.max_hp.until)
	w.close();await process_frame
	if not ck(click("返回探索") and click("进入斗法") and ui.stage.has_node("VitalBattleClock") and await actual_hero_turn(),"normal fight paused on own manual turn with actual clock"):finish();return
	var sim=ui.sim;var arena=ui.stage;var hud=arena.get_node("BattleHUD");var max_=int(sim.units.hero1.max_hp);var hp=int(sim.units.hero1.hp);var actor=sim.actor;var round_=sim.round_no;var pos=sim.pos;var raw=FileAccess.get_file_as_bytes(SLOT)
	if not ck(sim.units.hero1.has(Vitals.UNIT) and displayed("hero1",arena.source_state.units,"max_hp")==max_ and displayed("hero1",hud.snap.units,"max_hp")==max_,"real arena and HUD initially show timed extra300"):finish();return
	# No snapshot/refresh/weapon commands while waiting; only actual frame clock.
	if not ck(await wait_until(func():return Time.get_unix_time_from_system()>due and displayed("hero1",arena.source_state.units,"max_hp")==max_-300,45000),"real idle frame clock updates visible arena after exact wall-clock expiry"):finish();return
	ck(sim.units.hero1.max_hp==max_-300 and sim.units.hero1.hp==mini(hp,max_-300) and displayed("hero1",hud.snap.units,"max_hp")==max_-300 and sim.actor==actor and sim.round_no==round_ and sim.pos==pos and FileAccess.get_file_as_bytes(SLOT)==raw,"idle HUD and actual stats synchronized; no turn, HP refill, reward or save")
	ck(FileAccess.get_sha256(old_path)==original,"previous actual profile copy source not changed")
	observed={"HP_caps":[max_,int(sim.units.hero1.max_hp)],"HP_current":[hp,int(sim.units.hero1.hp)],"actor":actor,"round":round_,"silver":ui.profile.gold,"timer_seconds":35}
	finish()
