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
	if not ck(sid in [3,4,5] and home.get_file().begins_with("kx-three-host-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(home+"/") and not FileAccess.file_exists(SLOT),"empty isolated home"):done();return
	var cases={3:["修罗","化兵咒","300005",3,14],4:["禅宗","横扫千军","400028",1,12],5:["望月","六合箭","501001",1,12]}
	var sample=cases[sid];var school=sample[0];var label_=sample[1];var id=sample[2];var cost=sample[3];var fee=sample[4];var name_="新生"+school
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
	var pg=null
	for n in ui.body.get_children():
		if n.has_method("tree_point"):pg=n
	if pg==null:
		for n in ui.body.find_children("*","Control",true,false):
			if n.has_method("tree_point"):pg=n;break
	if not ck(pg!=null and pg.board.texture!=null and pg.skill_node!=null and pg.skill_node.icon!=null,"source-specific original board, located original tree slot and exact DDS icon"):done();return
	if not ck(pg.skill_node.is_visible_in_tree() and not pg.skill_node.disabled,"original slot is interactive"):done();return
	pg.skill_node.pressed.emit()
	if not ck(click(label_) and preload("res://tests/school_ui_actions.gd").inspect(ui) and not preload("res://tests/school_ui_actions.gd").risk_open(ui) and disk().profile.gold==72,"read-only quote costs no silver"):done();return
	if not ck(preload("res://tests/school_ui_actions.gd").pay(ui) and not preload("res://tests/school_ui_actions.gd").risk_open(ui) and disk().profile.martial_lessons.known.has(id),"one real payment and persisted skill"):done();return
	if not ck(disk().profile.gold==72-fee and click("返回背包") and click("返回探索") and await reload_host() and click("进入斗法"),"cold restart from ordinary save"):done();return
	if not ck(ui.sim.units.hero1.skills==[id] and ui.sim.units.hero1.name==name_,"only own bought school skill survived restart"):done();return
	var used=false;var steps=0
	while not used and steps<60 and ui.sim.result=="":
		steps+=1
		if not await active():continue
		var uid=ui.sim.actor
		if uid.begins_with("enemy"):ui.auto_t.timeout.emit();continue
		if uid!="hero1":
			if not click("防御"):ck(false,"normal companion guard");break
			continue
		var hud=ui.stage.get_node("BattleHUD")
		if not ck(click("法术") and click(label_+"　·　"+str(cost)+" 法力") and hud.chosen==id,"actual combat HUD school spell enabled"):break
		var mp=ui.sim.units.hero1.mp;var a=ui.sim.units.enemy1.hp;var b=ui.sim.units.enemy2.hp
		ui.stage.target_picked.emit("enemy2")
		if not ck(ui.sim.units.hero1.mp==mp-cost and ui.sim.actor!="hero1","confirmed spell consumes real turn and MP"):break
		var d1=a-ui.sim.units.enemy1.hp;var d2=b-ui.sim.units.enemy2.hp
		if id=="300005":ck(d1==0 and d2==0 and ui.sim.units.enemy1.get("huabing")==2 and ui.sim.units.enemy2.get("huabing")==2,"both actual foes cursed without a fictitious hit")
		else:ck(d1>0 and d2>0,"both living foes actually lose HP")
		evidence={"school":school,"id":id,"first_win_actions":turns,"gold":ui.profile.gold,"cost":cost,"enemy_hp_lost":[d1,d2],"debuff":[ui.sim.units.enemy1.get("huabing",0),ui.sim.units.enemy2.get("huabing",0)]};used=true
	ck(used,"own first school skill used after cold reload")
	await create_timer(2.2).timeout;click("返回地图");await process_frame;await process_frame;done()
