extends "res://tests/auto_orders_host.gd"
const AutoCap=preload("res://game/auto_capture_policy.gd")
func finish():
	if is_instance_valid(ui):ui.free()
	print("AUTO_CAPTURE_ORDERS_HOST ",JSON.stringify({"passed":passed,"errors":failures,"actual":measures}));quit(0 if failures.is_empty() else 1)
func actual_tick():
	# Headless fixed-FPS acceleration is explicit; every submitted action still
	# goes through the real stage/HUD timer. Await actual gate release if present.
	var deadline=Time.get_ticks_msec()+20000
	while ui.screen=="battle" and ui.has_method("battle_presentation_blocked") and ui.battle_presentation_blocked() and Time.get_ticks_msec()<deadline:await process_frame
	if ui.screen!="battle":return
	ui.advance_auto();await process_frame
func owner_ready()->bool:
	for _i in 90:
		if ui.sim.result!="" or ui.screen!="battle":return false
		if ui.sim.actor=="hero1":
			var timeout=Time.get_ticks_msec()+18000
			while ui.stage.get_node("BattleHUD").cast_lock and Time.get_ticks_msec()<timeout:await process_frame
			return not ui.stage.get_node("BattleHUD").cast_lock
		await actual_tick()
	return false
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-auto-capture-host-") and not FileAccess.file_exists(SLOT),"isolated pristine formal profile"):finish();return
	if not ck(await new_adventure() and choose_map("southgate"),"actual map source and new formal role"):finish();return
	for _i in 10:await process_frame
	if not ck(click("进入斗法") and await owner_ready(),"southgate genuine ordinary encounter and actual owner turn"):finish();return
	var hud=ui.stage.get_node("BattleHUD");var br=hud.wild_capture
	if not ck(is_instance_valid(br) and br.sys.choices().size()==2 and br.auto_catalog().has("100110") and br.auto_catalog().has("401800"),"two exact actual original locally eligible source species; no unrelated monster"):finish();return
	var aim=""
	for key in br.sys.choices():
		if ui.sim.units[key].source_type=="100110":aim=key
	var stable=FileAccess.get_file_as_bytes(SLOT);var cfg=AutoCap.settings()
	if not ck(not aim.is_empty() and AutoCap.choose_slot(br.sys,[],0)=="" and AutoCap.allowed(br.sys,["unknown"])==[] and AutoCap.choose_slot(br.sys,["100110"],int(cfg.max_attempts))=="","default no request, unknown types and attempt ceiling do not acquire"):finish();return
	hud.auto_settings_btn.pressed.emit();await process_frame
	var d=find_dialog()
	if not ck(d!=null and d.original_skin and d.capture_checks.has("100110") and not d.capture_checks["100110"].button_pressed and not d.capture_checks["401800"].button_pressed,"actual source-skin settings exact species opt-in defaults off"):finish();return
	d.capture_checks["100110"].button_pressed=true;d.canceled.emit();await process_frame;await process_frame
	if not ck(ui.local_auto_capture.is_empty() and FileAccess.get_file_as_bytes(SLOT)==stable,"cancel exact capture selection no profile mutation"):finish();return
	hud.auto_settings_btn.pressed.emit();await process_frame;d=find_dialog();d.capture_checks["100110"].button_pressed=true;d.confirmed.emit();await process_frame;await process_frame
	if not ck(ui.local_auto_capture.southgate==["100110"] and FileAccess.get_file_as_bytes(SLOT)==stable and AutoCap.choose_slot(br.sys,ui.local_auto_capture.southgate,0)==aim,"confirmed current role per-map selection only exact sea lion"):finish();return
	# An explicitly controlled RNG seed for the successful save rollback probe,
	# not a fabricated natural guaranteed success rate.
	br.sys.rng.seed=roll(br.sys.chance(ui.sim.units[aim]),true);var rng_state=br.sys.rng.state;var ticket=br.sys.ticket()
	var lock=ProjectSettings.globalize_path(SLOT)+".writing";DirAccess.make_dir_absolute(lock)
	ui.toggle_auto();await actual_tick()
	var locked_ok=not ui.automated and br.response.get("code")=="disk" and br.auto_attempts==0 and br.sys.ticket()==ticket and br.sys.rng.state==rng_state and ui.sim.units.has(aim) and FileAccess.get_file_as_bytes(SLOT)==stable
	DirAccess.remove_absolute(lock)
	if not ck(locked_ok,"actual write failure pauses auto, no RNG consumption, target/cage/turn or disk changes"):finish();return
	ui.toggle_auto();await actual_tick()
	if not ck(br.response.get("code")=="caught" and br.auto_attempts==1 and not ui.sim.units.has(aim) and ui.sim.units.values().any(func(u):return u.side=="enemy" and u.source_type=="401800") and int(ui.profile.wins)==0 and int(ui.profile.gold)==0,"actual same backend successful auto capture only sea lion; other enemy real and no victory payout"):finish();return
	var key=str(br.response.pet_id);var born=ui.profile.capture.cages[key].pet.birth6
	if not ck(born.type_id=="100110" and born.acquired.route=="ordinary_local" and born.acquired.monster_id=="10033" and ui.profile.ordinary_catch_receipt.individual==key and AutoCap.choose_slot(br.sys,["401800"],0)=="","actual born individual and one-per-victory quota remain true after automated catch"):finish();return
	var deadline=Time.get_ticks_msec()+75000
	while ui.sim.result=="" and Time.get_ticks_msec()<deadline:
		await actual_tick()
	if not ck(ui.sim.result=="win" and int(ui.profile.wins)==1 and int(ui.profile.gold)==72 and ui.profile.capture.cages.size()==1,"remaining actual defeated; exactly one ordinary victory/reward plus one genuine capture"):finish();return
	if not ck(click("返回地图") and click("进入斗法") and await owner_ready() and ui.local_auto_capture.southgate==["100110"],"same session remembers exact source preference on next ordinary battle"):finish();return
	if not ck(click("返回地图") and await reload_host() and ui.local_auto_capture.is_empty() and disk().profile.capture.cages[key].pet.birth6.uid==born.uid and int(disk().profile.wins)==1,"cold reload retains actual captive/win, not runtime auto preferences"):finish();return
	measures={"actual_species":"100110","source_monster":"10033","attempts":1,"controlled_rng":true,"real_victory":1,"silver":72,"failed_store_pauses":true,"saved_individual":born.uid!="","session_only":true};finish()
