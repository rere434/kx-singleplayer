extends "res://tests/ordinary_capture_host.gd"
const Kin=preload("res://game/school_family_passives.gd")
const Visual=preload("res://fx/secondary_school.gd")
func _training():
	for n in ui.body.find_children("*","Control",true,false):
		if n.has_method("tree_point") or n.has_method("tree_position"):return n
	return null
func _enemy_turn(id:String)->bool:
	var deadline=Time.get_ticks_msec()+90000
	while ui.sim.result=="" and Time.get_ticks_msec()<deadline:
		ui.auto_t.stop()
		var s=ui.sim;var hud=ui.stage.get_node("BattleHUD")
		if hud.cast_lock:await process_frame;continue
		if s.actor==id:return true
		var ev=s.act("defend",s.actor)
		if not ev.ok:return false
		ui.handle_turn(ev);ui.auto_t.stop();await process_frame
	return false
func _roster():
	if not click("捕兽与出征"):return null
	var page=view(ui.body,"taming_requested")
	if page!=null:page.select_tab(2)
	return page
func run():
	root.size=Vector2i(1280,800)
	var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-family-native-sea-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and FileAccess.file_exists(SLOT),"isolated real previously learned Penglai slot"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	if not ck(await start_host() and int(ui.profile.created_role.school_id)==2 and ui.profile.wins>=1 and click("本门修习"),"real earned profile cold start, original local study page"):finish();return
	var pg=_training()
	if not ck(pg!=null and pg.tabs.has(Kin.SEA) and pg.tabs[Kin.SEA].icon!=null and click("海纳百川") and pg.pick==Kin.SEA and not pg.btn.disabled,"actual original passive icon and legitimate prereq"):finish();return
	var gold=int(disk().profile.gold);var fee=int(pg.model.cfg.fees[Kin.SEA]);var store=pg.model.store_key()
	if not ck(preload("res://tests/school_ui_actions.gd").pay(ui) and disk().profile[store].known.has(Kin.SEA) and int(disk().profile.gold)==gold-fee and click("返回探索") and await reload_host(),"actual paid passive, cold read, no free grant"):finish();return
	if not ck(choose_map("southgate") and click("进入斗法"),"real ordinary South Gate wild encounter"):finish();return
	var key="";var attempts=0;var contexts=0
	while key=="" and contexts<5:
		contexts+=1
		while ui.sim.result=="" and attempts<40:
			if not await wait_for_owner():break
			var br=ui.stage.get_node("BattleHUD").wild_capture
			if not ck(br!=null and br.available() and "enemy1" in br.sys.choices() and ui.sim.units.enemy1.source_type=="100110","licensed real native sea lion target"):finish();return
			if not click("捕捉"):break
			step_target("enemy1");attempts+=1
			if br.response.get("code")=="caught":key=br.response.pet_id;break
			if br.response.get("code")!="miss":break
		if key!="":break
		if not click("返回地图") or not click("进入斗法"):break
	if not ck(key!="","naturally captured real sea lion without seeded success or gifts"):finish();return
	var born=disk().profile.capture.cages[key].pet;var uid=born.birth6.uid
	if not ck(born.type_id=="100110" and born.origin=="ordinary_local" and click("返回地图") and await reload_host() and click("捕兽与出征"),"genuine captured cage retained after cold read"):finish();return
	var page=view(ui.body,"taming_requested");page.select_tab(1)
	if not ck(page.picked_cage==key and click_access("放出") and click("查看储备 / 出征  →") and pick_pet(page,key) and click("让它出征"),"actual cage opening and deploy alongside original native starter"):finish();return
	if not ck(ui.profile.pets[key].deployed and ui.profile.pets.starter.deployed and ui.profile.pets[key].birth6.uid==uid and click("返回探索") and choose_map("bamboo") and await reload_host(),"actual independent pet identities saved and cold read"):finish();return
	var before_file=FileAccess.get_file_as_bytes(SLOT)
	if not ck(click("进入斗法"),"real regular encounter with both pets"):finish();return
	var s=ui.sim;ui.auto_t.stop();var sea_id="";var starter_id=""
	for id in s.units:
		if s.units[id].source_pet_id==key:sea_id=id
		if s.units[id].source_pet_id=="starter":starter_id=id
	if not ck(not sea_id.is_empty() and not starter_id.is_empty() and sea_id!=starter_id and ui.stage.loaded.get(sea_id,false) and s.units[sea_id].source_appearance=="monster_400" and s.units[sea_id].get(Kin.KEY,{}).get("key","")==key and Visual.family_label(s.units[sea_id])=="海护2%" and not s.units[starter_id].has(Kin.KEY) and Visual.family_label(s.units[starter_id]).is_empty() and not Kin.SEA in s.units.hero1.skills,"only actual captured sea lion native actor gets passive label, starter and hero none"):finish();return
	if not ck(await _enemy_turn("enemy1"),"real enemy action opportunity with no edited battle stats"):finish();return
	var sea=s.units[sea_id];var enemy=s.units.enemy1;var hp=int(sea.hp);var rng_state=s.rng.state
	var raw=s._damage(enemy,sea,1.);s.rng.state=rng_state
	var want=mini(hp,maxi(1,roundi(float(raw)*.98)))
	var ev=s.act("attack",sea_id);ui.handle_turn(ev);ui.auto_t.stop()
	var matches=ev.events.filter(func(x):return x.kind=="damage" and x.skill=="attack" and x.actor=="enemy1" and x.target==sea_id)
	if not ck(ev.ok and matches.size()==1 and int(matches[0].amount)==want and hp-int(sea.hp)==want and raw>want and sea.hp>0,"actual raw native direct enemy attack HP loss applies exact 2% once"):finish();return
	var result={"raw":raw,"actual":hp-int(sea.hp),"native_body":ui.stage.actors[sea_id].info().path,"key":key,"birth_uid":uid,"capture_attempts":attempts,"source_type":sea.source_type,"native_starter":s.units[starter_id].source_appearance,"paid":fee,"before_hp":hp,"after_hp":sea.hp}
	if not ck(FileAccess.get_file_as_bytes(SLOT)==before_file and click("返回地图"),"no uncompleted encounter progress mutation"):finish();return
	page=_roster()
	if not ck(page!=null and pick_pet(page,key) and click("召回到储备") and not ui.profile.pets[key].deployed and ui.profile.pets.starter.deployed and click("返回探索") and await reload_host() and click("进入斗法"),"actual recall and cold start; starter remains on field"):finish();return
	if not ck(ui.sim.units.values().all(func(u):return u.get("source_pet_id")!=key and Visual.family_label(u).is_empty()) and click("返回地图"),"reserve cannot project fake sea passive into battle"):finish();return
	page=_roster()
	if not ck(page!=null and pick_pet(page,key) and click("让它出征") and ui.profile.pets[key].deployed and ui.profile.pets[key].birth6.uid==uid and click("返回探索") and await reload_host() and click("进入斗法"),"actual redeploy original same-born sea pet and cold read"):finish();return
	var same=ui.sim.units.values().filter(func(u):return u.get("source_pet_id")==key)
	if not ck(same.size()==1 and Visual.family_label(same[0])=="海护2%" and ui.stage.loaded.get(same[0].id,false),"same genuine sea body regains only its own real passive status"):finish();return
	measures=result;finish()
