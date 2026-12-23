extends "res://tests/ordinary_capture_host.gd"
## Private QA: start from the real isolated learned save, genuinely catch a
## locally available native 3D pet and use actual roster actions to make it main.
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-assist-render-capture-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"actual copied isolated learned save"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	if not ck(await start_host() and int(ui.profile.wins)>=1,"true prior acquired victories and learned profile cold loaded"):finish();return
	var sid=int(ui.profile.created_role.school_id);var skill="300072";var original_wins=int(ui.profile.wins)
	if not ck(sid==3,"actual already learned Shura profile"):finish();return
	if not ck(choose_map("hou-pk01") and click("进入斗法"),"actual wild source firecloud encounter"):finish();return
	var key="";var attempts=0;var contexts=0
	while key=="" and contexts<5:
		contexts+=1
		while ui.sim.result=="" and attempts<40:
			if not await wait_for_owner():break
			var bridge=ui.stage.get_node("BattleHUD").wild_capture
			if not ck(bridge!=null and bridge.available() and bridge.sys.choices()==["enemy2"] and ui.sim.units.enemy2.source_type=="200110","true licensed native Firecloud"):finish();return
			if not click("捕捉"):break
			step_target("enemy2");attempts+=1
			if bridge.response.get("code")=="caught":key=bridge.response.pet_id;break
			if bridge.response.get("code")!="miss":break
		if key!="":break
		if not click("返回地图") or not click("进入斗法"):break
	if not ck(key!="","actual ordinary capture succeeds without gifted specimen"):finish();return
	var held=disk().profile.capture.cages[key].pet;var uid=held.birth6.uid
	if not ck(held.type_id=="200110" and held.origin=="ordinary_local" and click("返回地图") and await reload_host() and click("捕兽与出征"),"true own captured cage after cold read"):finish();return
	var page=view(ui.body,"taming_requested");page.select_tab(1)
	if not ck(page.picked_cage==key and click_access("放出") and click("查看储备 / 出征  →") and pick_pet(page,"starter") and click("召回到储备") and pick_pet(page,key) and click("让它出征"),"actual cage opening, recall native starter, deploy captured individual as first main"):finish();return
	if not ck(ui.profile.pets[key].deployed and not ui.profile.pets.starter.deployed and ui.profile.pets[key].birth6.uid==uid and click("返回探索") and choose_map("bamboo") and await reload_host(),"actual stored main and same birth, no manual stat or skill edit"):finish();return
	if not ck(click("进入斗法") and ui.sim.units.pet1.source_pet_id==key and ui.sim.units.pet1.source_appearance=="monster_101" and ui.stage.loaded.pet1 and ui.sim.units.pet1.assist_stars>=0 and skill in ui.sim.units.hero1.skills and await wait_for_owner(),"actual learned caster and genuine visible captured main in ordinary battle"):finish();return
	var s=ui.sim;var ar=ui.stage;var fx=ar.sk_fx;var before=[int(s.units.enemy1.hp),int(s.units.enemy2.hp)];var mp=int(s.units.hero1.mp);var pmp=int(s.units.pet1.mp);var before_file=FileAccess.get_file_as_bytes(SLOT)
	if not ck(click("法术") and click("群魔袭　·　16 法力"),"actual learned group spell menu"):finish();return
	step_target("enemy2");ui.auto_t.stop()
	var losses=[before[0]-int(s.units.enemy1.hp),before[1]-int(s.units.enemy2.hp)]
	var state=preload("res://game/school_support.gd").state(s.units.enemy2,skill).duplicate(true)
	var q=fx._queue.filter(func(x):return str(x.id)==skill and x.ph=="hit")
	if not ck(not state.is_empty() and losses[0]==0 and losses[1]==int(state.initial_damage)+(3-int(state.turns))*int(state.power) and int(state.initial_damage)>0 and s.units.hero1.mp==mp-16 and s.units.pet1.mp==pmp and q.size()==2 and is_equal_approx(q[0].time,1.8) and is_equal_approx(q[1].time,3.3) and ar.toast.contains("主将自身攻击动作") and ar.toast.contains("缺4组原演出"),"real captured main one actual recipient, source two beats and independent real injury status"):finish();return
	var after=[int(s.units.enemy1.hp),int(s.units.enemy2.hp)]
	await create_timer(1.90).timeout
	if not ck(ar.actors.pet1.action=="source:401" and ar.actors.pet1.info().path.ends_with("monster/101/401.c3"),"actual captured same-individual original 401 motion at first raw group beat"):finish();return
	await create_timer(1.6).timeout
	if not ck([int(s.units.enemy1.hp),int(s.units.enemy2.hp)]==after and FileAccess.get_file_as_bytes(SLOT)==before_file,"second raw beat no extra HP loss; uncompleted encounter no saved progress change"):finish();return
	measures={"actual_skill":skill,"real_wins":original_wins,"capture_attempts":attempts,"actual_main":"monster_101","birth_uid":uid,"key":key,"stars":s.units.pet1.assist_stars,"actual_losses":losses,"actual_state":state,"raw_beats":[1.8,3.3],"actual_native_motion":"monster/101/401.c3","toast":ar.toast};finish()
