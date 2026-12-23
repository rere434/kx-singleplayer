extends "res://tests/adventure_first_pet.gd"
const Art=preload("res://game/pet_arts.gd")
const DemoSpells=["6102319","6100320","6101173"]
func finish():
	if is_instance_valid(ui):ui.free()
	print("ADVENTURE_FIRECLOUD ",JSON.stringify({"passed":passed,"errors":failures,"result":measures}));quit(0 if failures.is_empty() else 1)
func until_pet(id:String)->bool:
	var deadline=Time.get_ticks_msec()+60000
	while ui.sim.result=="" and Time.get_ticks_msec()<deadline:
		await process_frame
		var hud=ui.stage.get_node("BattleHUD")
		if ui.sim.actor==id and not hud.cast_lock:return true
		if ui.sim.actor.begins_with("enemy"):ui.auto_t.timeout.emit()
		elif not hud.cast_lock and not click("防御"):return false
	return false
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-adventure-fire-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT),"fresh isolated slot"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	if not ck(await new_adventure() and F.is_adventure(ui.profile) and ui.profile.pets.size()==1 and ui.profile.pets.has("starter") and ui.profile.wins==0 and ui.profile.gold==0,"new actual adventure; no gifted firecloud"):finish();return
	if not ck(choose_map("hou-pk01") and click("进入斗法"),"actual ordinary arena encounter, no borrowed trial"):finish();return
	var key="";var attempts=0;var encounters=0
	while key=="" and encounters<5:
		encounters+=1
		while ui.sim.result=="" and attempts<24:
			if not await wait_for_owner():break
			var bridge=ui.stage.get_node("BattleHUD").wild_capture
			if not ck(bridge!=null and bridge.available() and bridge.sys.choices()==["enemy2"] and ui.sim.units.enemy2.source_type=="200110","only licensed target is actual firecloud"):finish();return
			if not click("捕捉"):break
			step_target("enemy2");attempts+=1
			if bridge.response.get("code")=="caught":key=bridge.response.pet_id;break
			if not ck(bridge.response.get("code")=="miss" and ui.profile.gold==0 and not ui.profile.has(Catch.REC),"actual random failure spends turn, no fee/award"):finish();return
		if key!="":break
		if not click("返回地图") or not click("进入斗法"):break
	if not ck(key!="","real unseeded capture succeeded"):finish();return
	var held=disk().profile.capture.cages[key].pet
	if not ck(held.type_id=="200110" and held.origin=="ordinary_local" and int(held.level)==20 and Journal.proof(held).route=="ordinary_local" and not ui.sim.units.has("enemy2") and ui.profile.wins==0,"ordinary capture retains real body and individual level without win"):finish();return
	if not ck(click("返回地图") and await reload_host(),"cold start from actual sealed source pet"):finish();return
	var g=await guide()
	if not ck(g!=null and g.first_individual.key==key and g.first_individual.state=="cage","exact pet chosen from guide"):finish();return
	g.cages.pressed.emit();var pg=page()
	if not ck(pg!=null and pg.picked_cage==key and not pg.btn_open.disabled,"manual cage opening available"):finish();return
	pg.btn_open.pressed.emit()
	if not ck(click("返回探索"),"go back to real world"):finish();return
	g=await guide()
	if not ck(g!=null and g.first_individual.key==key and g.first_individual.state=="reserve","new reserve remains exact pet"):finish();return
	g.cages.pressed.emit();pg=page()
	if not ck(pg!=null and pg.picked_pet==key and not pg.btn_deploy.disabled,"owner level permits this actual Lv20 pet"):finish();return
	pg.btn_deploy.pressed.emit()
	if not ck(disk().profile.pets[key].deployed and disk().profile.pets.starter.deployed and not ui.profile.pets[key].has(Art.KEY) and click("返回探索") and choose_map("bamboo"),"manual deploy to other seat without gifting lessons"):finish();return
	if not ck(click("进入斗法"),"first actual battle with owned firecloud"):finish();return
	var u=ui.sim.units.get("pet2",{})
	if not ck(u.get("source_pet_id")==key and u.get("source_appearance")=="monster_101" and ui.stage.loaded.get("pet2",false) and u.get("skills")==[] and u.atk==int(held.attrs.atk),"original model and acquired attack; no borrowed spells before training"):finish();return
	# Compatibility: don't change old experience semantics; a private simulator is not an award path.
	var legacy=ui.profile.duplicate(true);legacy.created_role.opening_mode="experience"
	var probe=preload("res://game/battle_sim.gd").new().setup(ui.sim.book);probe.start(legacy,23)
	ck(probe.units.pet2.skills==DemoSpells and probe.units.pet2.source_pet_id==key,"same individual in explicit experience legacy fixture retains old demonstration skills")
	if not ck(await until_pet("pet2") and ui.sim.actions().map(func(a):return a.id)==["attack","defend"] and not click("6102319"),"actual action list only basic attack/defense; no M1 or unlearned skill"):finish();return
	var hp=int(ui.sim.units.enemy1.hp)
	if not ck(click("普攻"),"ordinary firecloud basic attack selectable"):finish();return
	step_target("enemy1")
	if not ck(ui.sim.units.enemy1.hp<hp,"real damage from acquired firecloud basic attack"):finish();return
	measures.basic_hit=hp-int(ui.sim.units.enemy1.hp)
	if not ck(await auto_win() and int(disk().profile.gold)==72 and int(disk().profile.wins)==1 and no_gifts(disk().profile) and click("返回地图"),"earned first genuine win and lesson money"):finish();return
	g=await guide();g.cages.pressed.emit();pg=page()
	if not ck(pg!=null and pg.picked_pet==key and click("研习本宠神技") and pg.art_confirm.visible and int(ui.profile.gold)==72,"manual paid lesson on same pet only; preview no debit"):finish();return
	pg.art_confirm.get_ok_button().pressed.emit();await process_frame
	var p=disk().profile
	if not ck(int(p.gold)==36 and p.pets[key][Art.KEY].skill_id=="6101374" and p.pets[key].birth6.uid==held.birth6.uid and not p.pets.starter.has(Art.KEY),"saved one legitimate 36-silver lesson, no duplicate ownership or gifting"):finish();return
	if not ck(click("返回探索") and await reload_host() and click("进入斗法"),"cold restart actual ordinary fight"):finish();return
	u=ui.sim.units.pet2
	if not ck(u.skills==["6101374"] and u.source_pet_id==key and u.source_appearance=="monster_101" and await until_pet("pet2"),"only learned fact-backed skill, same acquired native body"):finish();return
	var mp=int(u.mp);var both=[ui.sim.units.enemy1.hp,ui.sim.units.enemy2.hp]
	if not ck(click("法术") and click("化骨伤筋　·　500 法力"),"actual 500-MP learned skill selected"):finish();return
	step_target("enemy1")
	if not ck(u.mp==mp-500 and ui.sim.units.enemy1.hg_turns==2 and ui.sim.units.enemy2.hg_turns==2 and both==[ui.sim.units.enemy1.hp,ui.sim.units.enemy2.hp],"verified costs, two targets, two turns; no direct damage"):finish();return
	measures.merge({"type":held.type_id,"body":u.source_appearance,"individual":key,"level":held.level,"attempts":attempts,"encounters":encounters,"silver":ui.profile.gold,"mp_before":mp,"mp_after":u.mp,"learned":u.skills})
	if not ck(click("返回地图") and int(ui.profile.wins)==1 and int(ui.profile.gold)==36,"unwon follow-up combat grants no money"):finish();return
	var before=FileAccess.get_file_as_bytes(SLOT)
	if not ck(click("资源台") and click("自选演武 · 无奖励") and click("借宠试神技") and ui.screen=="battle","borrowed roster loaded through actual resource UI"):finish();return
	ck(ui.sim.battle_id=="" and ui.sim.units.pet1.skills==["6101374"] and ui.sim.units.pet1.source_appearance=="monster_101" and click("返回资源台") and FileAccess.get_file_as_bytes(SLOT)==before,"explicit borrowed firecloud has lesson demo without writing player slot")
	finish()
