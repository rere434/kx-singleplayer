extends "res://tests/ordinary_capture_host.gd"
## Private QA: start from the real isolated learned save, genuinely catch a
## locally available native 3D pet and use actual roster actions to make it main.
func start_host()->bool:
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui)
	var until=Time.get_ticks_msec()+150000
	while ui.scan_result.is_empty() and Time.get_ticks_msec()<until:await process_frame
	if not ui.scan_result.get("ok",false) or ui.sim==null or ui.block_save:return false
	for b in ui.body.find_children("*","Button",true,false):
		if (b.text.begins_with("进入地图") or b.text.begins_with("以示范队进图")) and not b.disabled and b.is_visible_in_tree():
			b.pressed.emit();await process_frame;await process_frame;return ui.screen=="world" and is_instance_valid(ui.map_picker)
	return false
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-assist-render-capture-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"actual copied isolated learned save"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	if not ck(await start_host() and int(ui.profile.wins)>=4,"true prior acquired victories and learned profile cold loaded"):finish();return
	var sid=int(ui.profile.created_role.school_id);var skill="100007";var original_wins=int(ui.profile.wins)
	if not ck(sid==1,"actual already learned Shushan profile"):finish();return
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
	var row=s._skill(skill)
	if not ck(int(row.rank)==12 and int(row.cost)==180 and int(row.percent)==43 and click("法术") and click("驭兽术　·　180 法力"),"actual earned legal grade XII menu and exact original source-row values"):finish();return
	var start=fx.issued_fx;var snd=fx.issued_sounds
	step_target("enemy2");ui.auto_t.stop()
	var losses=[before[0]-int(s.units.enemy1.hp),before[1]-int(s.units.enemy2.hp)]
	var q=fx._queue.filter(func(x):return str(x.id)==skill and x.ph=="hit")
	if not ck(losses.all(func(x):return x>0) and s.units.hero1.mp==mp-180 and s.units.pet1.mp==pmp and q.size()==2 and q.all(func(x):return int(x.level)==12) and is_equal_approx(q[0].time,1.8) and is_equal_approx(q[1].time,2.3) and ar.toast.contains("12阶") and ar.toast.contains("主将自身攻击动作") and ar.toast.contains("缺3组原演出") and fx.issued_fx==start+1,"real two source losses and exact rank XII native original screen group, two later beats"):finish();return
	var after=[int(s.units.enemy1.hp),int(s.units.enemy2.hp)]
	await create_timer(1.90).timeout
	if not ck(ar.actors.pet1.action=="source:401" and ar.actors.pet1.info().path.ends_with("monster/101/401.c3") and fx.issued_fx==start+3,"actual captured same-individual original 401 and two true original target effects at first raw beat"):finish();return
	await create_timer(.58).timeout
	if not ck(fx.issued_fx==start+5 and fx.issued_sounds==snd and [int(s.units.enemy1.hp),int(s.units.enemy2.hp)]==after and FileAccess.get_file_as_bytes(SLOT)==before_file and ar.tips.filter(func(t):return t.text in ["−%d"%losses[0],"−%d"%losses[1]]).size()==2,"both raw original target beat phases visible, no extra damage or unproved sound") :finish();return
	measures={"actual_skill":skill,"actual_rank":int(row.rank),"actual_pct":int(row.percent),"real_wins":original_wins,"capture_attempts":attempts,"actual_main":"monster_101","birth_uid":uid,"key":key,"stars":s.units.pet1.assist_stars,"actual_losses":losses,"raw_beats":[1.8,2.3],"actual_native_motion":"monster/101/401.c3","visible_original_group_calls":fx.issued_fx-start,"toast":ar.toast};finish()
