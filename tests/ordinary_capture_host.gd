extends "res://tests/pet_relief_host.gd"
const Catch=preload("res://game/ordinary_capture.gd")
func finish():
	if is_instance_valid(ui):ui.free()
	print("ORDINARY_CAPTURE_HOST ",JSON.stringify({"passed":passed,"errors":failures,"example":measures}));quit(0 if failures.is_empty() else 1)
func choose_map(key:String)->bool:
	if not ui.map_picker.is_visible_in_tree():click("地图")
	if not pick_map(key):return false
	if ui.world_view.get_node("ExplorationHUD").drawer.visible:click("×")
	return ui.world_view.state().map==key
func step_target(id:String):
	# Actual Control input hit-tests the on-screen unit in arena-local coordinates.
	var me=InputEventMouseButton.new();me.button_index=MOUSE_BUTTON_LEFT;me.pressed=true;me.position=ui.stage._chest(id);ui.stage._gui_input(me)
	me.pressed=false;ui.stage._gui_input(me)
func roll(chance:int,success:bool)->int:
	var rr=RandomNumberGenerator.new()
	for i in 400:
		rr.seed=i
		if (rr.randi_range(0,9999)<chance)==success:return i
	return -1
func auto_win()->bool:
	if not click("自动 / 手动"):return false
	var deadline=Time.get_ticks_msec()+160000
	while ui.sim.result=="" and Time.get_ticks_msec()<deadline:
		if not ui.battle_presentation_blocked():ui.auto_t.timeout.emit()
		await process_frame
	if ui.sim.result!="win":printerr("AUTO_CATCH_REGRESSION ",JSON.stringify({"result":ui.sim.result,"actor":ui.sim.actor,"presentation":ui.battle_presentation_blocked()}))
	return ui.sim.result=="win"
func leave_seal_last()->bool:
	var deadline=Time.get_ticks_msec()+50000
	while Time.get_ticks_msec()<deadline and ui.sim.result=="":
		var sim=ui.sim
		if sim.actor.begins_with("enemy"):ui.auto_t.timeout.emit();await process_frame;continue
		var hud=ui.stage.get_node("BattleHUD")
		if hud.cast_lock:await process_frame;continue
		if sim.units.enemy2.hp>0:
			if not click("普攻"):return false
			step_target("enemy2")
		elif sim.actor=="hero1":return sim.units.enemy1.hp>0
		elif not click("防御"):return false
		await process_frame
	return false
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-field-catch-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and not FileAccess.file_exists(SLOT),"isolated empty profile"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	if not ck(await launch_new() and click("进入斗法") and await wait_for_owner(),"named real new avatar → bamboo → first manual turn"):finish();return
	ck(ui.stage.get_node("BattleHUD").wild_capture==null and not click("捕捉") and ui.sim.units.enemy1.name=="骨将军","bamboo baseline has zero authorized targets")
	if not ck(click("返回地图") and choose_map("southgate") and click("进入斗法") and await wait_for_owner(),"original southgate regular combat, no training/commission"):finish();return
	var hud=ui.stage.get_node("BattleHUD");var br=hud.wild_capture
	if not ck(br!=null and br.available() and br.sys.choices()==["enemy1","enemy2"] and hud.buttons["捕捉"].get_meta("source_stem","")=="catch","two exact licensed IDs and real original catch button skin"):finish();return
	var true_profile=br.sys.profile;var full=true_profile.duplicate(true);var cap=Cages.new();cap.attach_profile(full)
	for k in 6:full.capture.cages["demo"+str(k)]={"pet":cap.cfg.local.pet.duplicate(true),"battle_id":"capacity-fixture"}
	br.sys.profile=full;ck(not br.available() and br.sys.condition().contains("已满"),"cage full: no roll/turn/fee");br.sys.profile=true_profile
	var forged=true_profile.duplicate(true);forged[Catch.REC]={"v":1,"at_win":1.5,"receipt":"ordinary:bad","individual":"captured_old"}
	br.sys.profile=forged;ck(not br.available() and br.sys.condition().contains("异常"),"malformed persisted receipt fails closed without replacing");br.sys.profile=true_profile
	ui.sim.units.enemy1.source_pet_id="owner_fixture"
	ck(not "enemy1" in br.sys.choices(),"cannot catch an owned individual even with a verified wild model and name")
	ui.sim.units.enemy1.source_pet_id=""
	var original=FileAccess.get_file_as_bytes(SLOT);var token=br.sys.ticket();var hp=int(ui.sim.units.enemy1.hp)
	if not ck(click("捕捉") and hud.modes=="catch" and br.aim("hero2") and ui.sim.actor=="hero1" and click("取消") and FileAccess.get_file_as_bytes(SLOT)==original,"friendly target and cancellation do not spend time/money"):finish();return
	var rr=br.sys.rng;rr.seed=roll(br.sys.chance(ui.sim.units.enemy1),false)
	if not ck(click("捕捉"),"open real capture command for first try"):finish();return
	step_target("enemy1")
	if not ck(br.response.get("code")=="miss" and ui.sim.units.has("enemy1") and ui.sim.units.enemy1.hp==hp and not ui.profile.has(Catch.REC) and FileAccess.get_file_as_bytes(SLOT)==original,"seeded failure proceeds one real turn; no cage, fee, save or charge"):finish();return
	if not ck(await wait_for_owner() and click("捕捉"),"next real player turn"):finish();return
	rr.seed=roll(br.sys.chance(ui.sim.units.enemy1),true);var old_state=rr.state;var prev=ui.sim.snapshot();var before=ui.profile.duplicate(true)
	ui.block_save=true;step_target("enemy1");ui.block_save=false
	if not ck(br.response.get("code")=="disk" and prev==ui.sim.snapshot() and rr.state==old_state and before==ui.profile and FileAccess.get_file_as_bytes(SLOT)==original,"simulated disk rejection restores RNG and entire sim, saved profile/target unchanged"):finish();return
	step_target("enemy1")
	if not ck(br.response.get("code")=="caught" and not ui.sim.units.has("enemy1") and not ui.sim.order.has("enemy1") and not ui.stage.actors.enemy1.visible and ui.sim.units.has("enemy2") and not br.response.events.any(func(e):return e.kind in ["damage","defeat"]),"retry same on-field sea lion enters cage alive, not a kill, other enemy remains"):finish();return
	var key=br.response.pet_id;var p=disk().profile;var birth=p.capture.cages[key].pet.birth6
	ck(birth.type_id=="100110" and birth.acquired.monster_id=="10033" and birth.acquired.route=="ordinary_local" and birth.born.size()==6 and int(p.wins)==0 and int(p.gold)==0,"durable actual seal→species→real birth stats, before any victory")
	ck(not br.sys.attempt("enemy2",token).ok and p.capture.cages.size()==1,"duplicate stale selection rejected")
	if not ck(click("返回地图") and await reload_host() and ui.world_view.state().map=="southgate" and click("进入斗法") and await wait_for_owner(),"leave without battle rewards; cold-open at actual southgate"):finish();return
	hud=ui.stage.get_node("BattleHUD");br=hud.wild_capture
	ck(br!=null and br.sys.condition().contains("赢一场") and not click("捕捉") and disk().profile.wins==0 and disk().profile.capture.cages[key].pet.birth6.uid==birth.uid,"cannot farm same catch by exit/reenter; no duplicated pet")
	if not ck(click("返回地图") and click("捕兽与出征"),"enter normal pet cage menu"):finish();return
	var page=view(ui.body,"taming_requested");page.select_tab(1)
	if not ck(click_access("放出") and click("查看储备 / 出征  →") and pick_pet(page,"pet1") and click("召回到储备") and click("仍要召回") and pick_pet(page,key) and click("让它出征"),"open genuine cage, release → reserve → deploy exact sea lion"):finish();return
	var kept=disk().profile.pets[key];ck(kept.origin=="ordinary_local" and kept.deployed and kept.birth6.uid==birth.uid and kept.birth6.born==birth.born,"not relabelled as a tutorial/commission; not rerolled")
	if not ck(click("返回探索") and click("进入斗法"),"back into real regular battle with own caught pet"):finish();return
	var seat=ui.sim.units.get("pet2",{});ck(seat.get("source_pet_id")==key and seat.get("source_appearance")=="monster_400" and "6101360" in seat.get("skills",[]) and ui.stage.loaded.pet2,"same real sea lion, native stage avatar and species basic skill available")
	if not ck(await auto_win(),"legitimate ordinary fight wins with caught pet"):finish();return
	p=disk().profile;ck(int(p.wins)==1 and int(p.gold)==72 and int(p.pets[key].xp)>0 and p.pets[key].birth6.uid==birth.uid,"one ordinary payout and earned personal growth only after fought+won")
	measures={"type":"100110","monster":"10033","slot":key,"new_lv":p.pets[key].level,"earned_xp":p.pets[key].xp,"silver":p.gold,"born":birth.born}
	if not ck(click("返回地图") and choose_map("hou-pk01") and click("进入斗法") and await wait_for_owner(),"another permitted normal field after victory"):finish();return
	br=ui.stage.get_node("BattleHUD").wild_capture
	ck(br!=null and br.sys.choices()==["enemy2"] and ui.sim.units.enemy2.source_type=="200110" and ui.sim.units.enemy1.source_type=="211300","exact fire owner only; other enemy Sun Wukong excluded")
	br.sys.rng.seed=roll(br.sys.chance(ui.sim.units.enemy2),true)
	if not ck(click("捕捉"),"new earned capture; open right-hand command"):finish();return
	step_target("enemy2")
	ck(br.response.get("code")=="caught" and disk().profile.capture.cages[br.response.pet_id].pet.birth6.acquired.monster_id=="10022" and disk().profile.gold==72,"second-map fire captured without reward credit")
	var second=br.response.pet_id
	if not ck(await auto_win() and int(disk().profile.wins)==2 and int(disk().profile.gold)==144,"remaining real field foe defeated; normal reward still issued exactly once"):finish();return
	ui.refresh_battle();ck(disk().profile.gold==144 and disk().profile.capture.cages.size()==1,"replayed victory cannot double-pay or recage")
	var base=Catch.rules();var bad=base.duplicate(true);bad.allow.bamboo=["311700"];ck(not Catch.valid_cfg(bad),"cannot enable BOSS, arbitrary species, or new zones")
	bad=base.duplicate(true);bad.base_bp=1.5;ck(not Catch.valid_cfg(bad),"nonintegral chance fails closed")
	bad=base.duplicate(true);bad.enabled=false;ck(Catch.valid_cfg(bad),"explicit off switch allowed")
	if not ck(click("返回地图") and choose_map("5topure05-01") and click("进入斗法") and ui.stage.get_node("BattleHUD").wild_capture==null,"unlicensed cave regular combat unavailable for catching"):finish();return
	if not ck(click("返回地图") and await reload_host() and int(disk().profile.wins)==2 and disk().profile.capture.cages[second].pet.birth6.type_id=="200110","second catch+growth retained on fresh process of main scene"):finish();return
	if not ck(choose_map("southgate") and click("进入斗法") and await leave_seal_last(),"third battle: actually defeat only second enemy, leave living sea lion last"):finish();return
	br=ui.stage.get_node("BattleHUD").wild_capture;br.sys.rng.seed=roll(br.sys.chance(ui.sim.units.enemy1),true)
	if not ck(click("捕捉"),"normal capture against last remaining foe"):finish();return
	step_target("enemy1")
	ck(ui.sim.result=="win" and br.response.code=="caught" and not ui.sim.units.has("enemy1") and int(disk().profile.wins)==3 and int(disk().profile.gold)==216 and disk().profile.capture.cages.size()==2,"last foe captured alive after genuine earlier kill, ordinary victory settles once")
	ui.refresh_battle()
	ck(int(disk().profile.wins)==3 and int(disk().profile.gold)==216 and disk().profile.capture.cages.size()==2,"repeat final-state refresh no duplicate victory or animal")
	measures["complete_wins"]=disk().profile.wins
	finish()
