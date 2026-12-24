extends "res://tests/penglai_ranks_host.gd"
func after_second_grade():
	if not ck(close_course(),"back to actual map with two rank2 courses"):done();return
	var actual_wins=0
	while int(ui.profile.level)<25 and actual_wins<35:
		if not await fight_win():done();return
		actual_wins+=1
	if not ck(actual_wins>0 and ui.profile.level>=25 and lessons(),"regular 45XP/win raises actual role to level25; no profile edits"):done();return
	for pair in [["治疗系","200022",36],["辅助系","200005",52]]:
		var old=int(ui.profile.gold)
		if not ck(click(pair[0]) and preload("res://tests/school_ui_actions.gd").pay(ui) and int(disk().profile[M.KEY].known[pair[1]])==3 and ui.profile.gold==old-pair[2],"third tuition receipt: "+pair[1]):done();return
		if not ck(not preload("res://tests/school_ui_actions.gd").can_buy(ui),"level25 cannot skip directly to IV"):done();return
	var oldgold=ui.profile.gold
	if not ck(await fresh_home() and await world_from_home() and ui.profile.gold==oldgold and int(ui.profile[M.KEY].known["200022"])==3 and is_named(ui.profile),"true cold reload into same character and rank3"):done();return
	if not ck(click("进入斗法") and ui.screen=="battle","regular arena from original map"):done();return
	var buff=false;var heal=false;var turns=0
	while turns<130 and not (buff and heal) and ui.sim.result=="":
		turns+=1
		if str(ui.sim.actor).begins_with("enemy"):ui.auto_t.timeout.emit();await process_frame;continue
		if str(ui.sim.actor)!="hero1":ui.pick_battle_command("defend");await process_frame;continue
		if not await active():continue
		var u=ui.sim.units.hero1;var mp=int(u.mp)
		if not buff:
			if not ck(click("法术") and click("神兵护法　·　17 法力"),"rank3 label and selector"):done();return
			ui.stage.target_picked.emit("hero2")
			buff=(u.mp==mp-17 and ui.sim.units.hero2.penglai_guardians_pct==12 and ui.sim.units.hero2.penglai_guardians==2)
			if not ck(buff and ui.stage.toast.contains("3阶"),"12% for two turns in real fight with visible rank"):done();return
		elif not heal:
			var target="";var gap=0
			for uid in ["hero1","hero2","pet1","pet2"]:
				if not ui.sim.units.has(uid):continue
				var w=ui.sim.units[uid]
				if w.hp>0 and int(w.max_hp-w.hp)>gap:gap=int(w.max_hp-w.hp);target=uid
			if target=="":ui.pick_battle_command("defend");continue
			var patient=ui.sim.units[target];var hp=int(patient.hp);var mx=int(patient.max_hp)
			if not ck(click("法术") and click("先天愈伤术　·　30 法力"),"rank3 heal selector real 30MP"):done();return
			ui.stage.target_picked.emit(target)
			heal=(int(u.mp)==mp-30 and patient.hp==mini(mx,hp+roundi(mx*.16)))
			if not ck(heal,"rank3 heals 16% (capped) after enemy injury"):done();return
			proof.heal={"target":target,"max":mx,"before":hp,"after":patient.hp,"mp":30}
			proof.presentation=ui.stage.toast
		await process_frame
	if not ck(buff and heal and click("返回地图") and ui.profile.gold==oldgold,"unfinished rematch does not pay or charge, grades stay"):done();return
	proof.wins=ui.profile.wins;proof.level=ui.profile.level;proof.gold=ui.profile.gold
	done()
