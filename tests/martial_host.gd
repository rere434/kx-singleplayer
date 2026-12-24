extends "res://tests/school_host.gd"
func form(n):
	if n.has_signal("created"):return n
	for ch in n.get_children():
		var z=form(ch)
		if z!=null:return z
	return null
func run():
	root.size=Vector2i(1280,800)
	var home=OS.get_environment("HOME").simplify_path();var sid=0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--school="):sid=int(a.trim_prefix("--school="))
	if not ck(sid in [1,6] and home.get_file().begins_with("kx-martial-host-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(home+"/") and not FileAccess.file_exists(SLOT),"empty isolated home"):done();return
	var keys=["100001","100701"] if sid==1 else ["600008","600005"]
	var names=["飞仙剑阵","万剑诀"] if sid==1 else ["绝命之刃","幻雷之刃"]
	var mp=[1,1] if sid==1 else [10,15]
	var school="蜀山" if sid==1 else "罗刹";var name_="剑弦" if sid==1 else "霜影";var spent1=12 if sid==1 else 14;var spent2=22 if sid==1 else 24
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui);var t=Time.get_ticks_msec()+90000
	while ui.scan_result.is_empty() and Time.get_ticks_msec()<t:await process_frame
	if not ck(ui.scan_result.get("ok",false) and click("创建人物 · 选择原生幻兽"),"real new character button"):done();return
	var f=form(ui.body)
	if not ck(f!=null and f.service.schools.has(sid),"school exists in creation table"):done();return
	if f.chosen!=sid:f.school_buttons[sid].pressed.emit()
	f.body_buttons[1].pressed.emit();f.name_input.text=name_;f.name_input.text_changed.emit(name_)
	if not ck(click("体验养宠") and click("核对创建信息") and click("确认新建并保存") and ui.screen=="world" and disk().profile.created_role.school_id==sid,"created true school in empty slot"):done();return
	if not ck(click("进入斗法") and ui.sim.units.hero1.name==name_ and ui.sim.units.hero1.skills.is_empty() and click("自动 / 手动"),"pre-learning hero has only basic actions"):done();return
	var turns=0;t=Time.get_ticks_msec()+45000
	while ui.sim.result=="" and Time.get_ticks_msec()<t:ui.auto_t.timeout.emit();turns+=1;await process_frame
	if not ck(ui.sim.result=="win" and disk().profile.gold==72 and click("返回地图"),"earn first 72 silver, no edited save"):done();return
	if not ck(click("幻兽与装备") and click("装备与战利品") and not click("蓬莱法术") and click(school+"法术"),"only chosen school from actual inventory"):done();return
	if not ck(click(names[1]) and not preload("res://tests/school_ui_actions.gd").can_buy(ui) and disk().profile.gold==72,"second skill locked/no debit"):done();return
	for i in 2:
		if not ck(click(names[i]) and preload("res://tests/school_ui_actions.gd").inspect(ui) and not preload("res://tests/school_ui_actions.gd").risk_open(ui),"read-only selection "+keys[i]):done();return
		if not ck(preload("res://tests/school_ui_actions.gd").pay(ui) and not preload("res://tests/school_ui_actions.gd").risk_open(ui) and disk().profile.martial_lessons.known.has(keys[i]),"genuine confirmation + written skill "+keys[i]):done();return
	if not ck(disk().profile.gold==72-spent1-spent2 and click("返回背包") and click("返回探索") and await reload_host() and click("进入斗法"),"cold restart, fees persisted"):done();return
	if not ck(ui.sim.units.hero1.skills==keys and ui.sim.units.hero1.name==name_ and ui.sim.units.hero1.source_appearance=="player_0003","same named male with only the two bought skills"):done();return
	var casts=0;var steps=0;var got=[]
	while casts<2 and steps<90 and ui.sim.result=="":
		steps+=1
		if not await active():continue
		var uid=ui.sim.actor
		if uid.begins_with("enemy"):ui.auto_t.timeout.emit();continue
		if uid!="hero1":
			if not click("防御"):ck(false,"valid companion guard");break
			continue
		var hud=ui.stage.get_node("BattleHUD")
		if not ck(click("法术"),"open native HUD spell list"):break
		if sid==1 and casts==0 and not ck(not click(names[1]+"　·　1 法力"),"cannot cast sword before formation"):break
		var cost=mp[casts];var id=keys[casts]
		if not ck(click(names[casts]+"　·　"+str(cost)+" 法力") and hud.chosen==id,"real learned HUD spell "+id):break
		var prev=int(ui.sim.units.hero1.mp);var hp=int(ui.sim.units.hero1.hp);var a=ui.sim.units.enemy1.hp;var b=ui.sim.units.enemy2.hp
		ui.stage.target_picked.emit("hero1" if id=="100001" else "enemy1")
		if not ck(ui.sim.units.hero1.mp==prev-cost and ui.sim.actor!="hero1","mana and turn "+id):break
		if id=="100001":
			ck(ui.sim.units.hero1.formation>0 and ui.sim.units.hero2.formation>0 and ui.sim.units.pet1.formation>0,"applied real team formation")
		elif id=="600008":
			ck(ui.sim.units.hero1.hp==hp-maxi(1,roundi(hp*.1)) and ui.sim.units.enemy1.hp<a and ui.sim.units.enemy2.hp==b and ui.sim.units.hero1.fatigue_phase==2,"real health debit, hits single enemy and enters recovery")
		else:
			ck(ui.sim.units.enemy1.hp<a and ui.sim.units.enemy2.hp<b,"both target HP reduced for "+id)
		got.append({"id":id,"mp":prev-ui.sim.units.hero1.mp,"enemy1_net":a-ui.sim.units.enemy1.hp,"enemy2_net":b-ui.sim.units.enemy2.hp,"round":ui.sim.round_no});casts+=1
	ck(casts==2 and (sid!=6 or ui.sim.units.hero1.fatigue_phase==0),"learned chain used; fatigue gone before second own order")
	evidence={"school":school,"steps_first":turns,"steps_second":steps,"silver_after":ui.profile.gold,"casts":got,"hero":ui.sim.units.hero1.name}
	await create_timer(2.2).timeout;click("返回地图");await process_frame;await process_frame;done()
