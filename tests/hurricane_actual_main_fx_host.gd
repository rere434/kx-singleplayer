extends "res://tests/ordinary_capture_host.gd"
## True captured original Firecloud, not the source-limited portrait starter.
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-assist-render-capture-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"actual copied private learned profile"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	var save=disk().profile
	if not ck(save.created_role.school_id==4 and int(save.level)>=180 and int(save.wins)>=4 and save.martial_lessons.known.get("400032",0)==12 and await start_host(),"actual paid grade XII Zen and prior real wins"):finish();return
	if not ck(choose_map("hou-pk01") and click("进入斗法"),"actual authorized wild original Firecloud"):finish();return
	var key="";var attempts=0;var encounters=0
	while key=="" and encounters<6:
		encounters+=1
		while ui.sim.result=="" and attempts<45:
			if not await wait_for_owner():break
			var bridge=ui.stage.get_node("BattleHUD").wild_capture
			if not ck(bridge!=null and bridge.available() and bridge.sys.choices()==["enemy2"] and ui.sim.units.enemy2.source_type=="200110","original permitted wild animal"):finish();return
			if not click("捕捉"):break
			step_target("enemy2");attempts+=1
			if bridge.response.get("code")=="caught":key=bridge.response.pet_id;break
			if bridge.response.get("code")!="miss":break
		if key!="":break
		if not click("返回地图") or not click("进入斗法"):break
	if not ck(key!="","actual ordinary catch success, no seeded roll/gift"):finish();return
	var held=disk().profile.capture.cages[key].pet;var uid=held.birth6.uid
	if not ck(held.type_id=="200110" and held.origin=="ordinary_local" and click("返回地图") and await reload_host() and click("捕兽与出征"),"true original captured individual survives cold read"):finish();return
	var page=view(ui.body,"taming_requested");page.select_tab(1)
	if not ck(page.picked_cage==key and click_access("放出") and click("查看储备 / 出征  →") and pick_pet(page,"starter") and click("召回到储备"),"actual original cage release and recall old starter"):finish();return
	click("仍要召回")
	if not ck(pick_pet(page,key) and click("让它出征") and ui.profile.pets[key].deployed and not ui.profile.pets.starter.deployed and ui.profile.pets[key].birth6.uid==uid,"deploy same actual captured body as main"):finish();return
	if not ck(click("返回探索") and choose_map("bamboo") and await reload_host(),"actual cold captured profile in original Bamboo"):finish();return
	OS.set_environment("KX_PRESENTATION_MODE","native")
	if not ck(click("进入斗法") and await wait_for_owner() and ui.sim.units.pet1.source_pet_id==key and ui.sim.units.pet1.source_appearance=="monster_101" and ui.stage.loaded.pet1 and ui.stage.actor_sources.pet1=="monster_101","true visible original captured main in native-paced arena"):finish();return
	var s=ui.sim;var stage=ui.stage;var fx=stage.sk_fx;var id="400032";var row=s._skill(id)
	var old_hp={};for d in s.targets(id):old_hp[d]=int(s.units[d].hp)
	var hp_before=FileAccess.get_file_as_bytes(SLOT);var mp=int(s.units.hero1.mp);var pmp=int(s.units.pet1.mp)
	var old_sounds=int(fx.issued_sounds);var cues=[];var tips_prior=stage.tips.duplicate()
	fx.action_cue.connect(func(x,ph,code):
		if x==id:cues.append([ph,code]))
	if not ck(int(row.rank)==12 and click("法术") and click(str(row.name)+"　·　"+str(row.cost)+" 法力"),"actual learned original skill UI grade XII"):finish();return
	step_target("enemy1");ui.auto_t.stop()
	var losses={};for k in old_hp:
		var d=int(old_hp[k])-int(s.units[k].hp)
		if d>0:losses[k]=d
	var q=fx._queue.filter(func(e):return str(e.id)==id and e.ph=="hit")
	var scale=float(stage.last_presentation.get("scale",1.))
	if not ck(not losses.is_empty() and losses.size()<=2 and int(s.units.hero1.mp)==mp-int(row.cost) and int(s.units.pet1.mp)==pmp and q.size()==3 and q.all(func(t):return t.impact.contacts.size()==losses.size() and t.impact.contacts.all(func(x):return losses.has(x.id))) and is_equal_approx(q[0].time,1.5*scale) and is_equal_approx(q[1].time,4.*scale) and is_equal_approx(q[2].time,6.5*scale) and stage.toast.contains("主将自身攻击动作") and stage.last_presentation.get("mode")=="native","true main pet loss and exact native three-beat schedule"):finish();return
	var actual_pet=false;var hero_cast=false;var hero_back=false;var observed=[];var seen=[];var end=Time.get_ticks_msec()+21000
	while stage.present_gate.active and Time.get_ticks_msec()<end:
		ui.auto_t.stop()
		if stage.actors.pet1.action=="source:401" and stage.actors.pet1.info().path.ends_with("monster/101/401.c3"):actual_pet=true
		if stage.actors.hero1.action=="source:686":hero_cast=true
		if stage.actors.hero1.action=="source:381":hero_back=true
		for t in stage.tips:
			if tips_prior.any(func(v):return is_same(v,t)) or seen.any(func(v):return is_same(v,t)):continue
			seen.append(t);observed.append([t.id,t.text])
		await process_frame
	if not ck(actual_pet and (hero_cast or not stage.actors.hero1.has_source_action(686)) and (hero_back or not stage.actors.hero1.has_source_action(381)) and cues.filter(func(e):return e[0]=="hit").size()==3 and fx.issued_sounds==old_sounds+1,"actual visible original captured pet own401; actual hero source motions/true one original sound, three raw cues"):finish();return
	if not ck(losses.keys().all(func(k):return observed.count([k,"−%d"%losses[k]])==1 and int(old_hp[k])-int(s.units[k].hp)==int(losses[k])) and FileAccess.get_file_as_bytes(SLOT)==hp_before,"every actual original recipient HP once, uncompleted ordinary encounter no reward/save change"):finish();return
	measures={"skill":id,"rank":12,"actual_ordinary_capture_attempts":attempts,"main_body":"monster_101","real_main_body_action":"monster/101/401.c3","native_action_cues":cues,"actual_damage":losses,"actual_tips":observed,"hero_own686":hero_cast,"hero_own381":hero_back,"original_sound_issued":1,"native_gate":stage.last_presentation}
	finish()
