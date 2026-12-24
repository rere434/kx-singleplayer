extends "res://tests/penglai_ranks_host.gd"
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("TRIO_RANK_HOST ",JSON.stringify({"passed":passed,"failed":failures,"observed":proof,"scope":"Godot4.6 Linux headless using actual controls and game timer; no Windows GPU test."}));quit(0 if failures.is_empty() else 1)
func run():
	var sid=0;for x in OS.get_cmdline_user_args():
		if x.begins_with("--school="):sid=int(x.trim_prefix("--school="))
	var home=OS.get_environment("HOME").simplify_path()
	if not ck(sid in [3,4] and home.get_file().begins_with("kx-trio-rank-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(home+"/") and not D.slot_artifacts(SLOT),"isolated empty real-character slot"):done();return
	var curse=sid==3;var sect="修罗" if curse else "禅宗";var name_=sect+"行者";var id="300005" if curse else "400028";var skill="化兵咒" if curse else "横扫千军";var goal=25 if curse else 21
	var strict=FileAccess.open("user://trio_ranks.local.json",FileAccess.WRITE);strict.store_string('{"disarm_duration_mode":"strict"}');strict.close()
	root.size=Vector2i(1280,800)
	if not ck(await fresh_home() and click("创建人物 · 选择原生幻兽") and click(sect) and click("男修 · 0003"),"actual creation route for "+sect):done();return
	var form=scan_view(ui.body,"creation_page");form.name_input.text=name_;form.name_input.text_changed.emit(name_)
	if not ck(click("体验养宠") and click("核对创建信息") and click("确认新建并保存") and int(ui.profile.created_role.school_id)==sid and ui.profile.gold==0,"real native school and no old skill"):done();return
	if not await fight_win():done();return
	if not ck(click("本门修习") and click(skill) and preload("res://tests/school_ui_actions.gd").pay(ui) and int(disk().profile.martial_lessons.known[id])==1,"first victory funds existing foundational skill"):done();return
	for rk in [2,3]:
		var need=(15 if curse else 11) if rk==2 else goal
		if not ck(click("返回探索"),"close genuine school shortcut"):done();return
		while int(ui.profile.level)<need and int(ui.profile.wins)<48:
			if not await fight_win():done();return
		if not ck(int(ui.profile.level)>=need and click("本门修习"),"ordinary fights earn required level for rank"+str(rk)):done();return
		var page=scan_view(ui.body,"martial_training_page");var purse=int(ui.profile.gold);var fee=(22 if curse else 20)+(rk-2)*10
		if not ck(page!=null and page.skill_node!=null and page.skill_node.icon!=null and page.board.texture!=null,"original board, actual mapped node and icon"):done();return
		page.skill_node.pressed.emit()
		if not ck(preload("res://tests/school_ui_actions.gd").inspect(ui) and ui.profile.gold==purse and preload("res://tests/school_ui_actions.gd").pay(ui) and int(disk().profile.martial_lessons.known[id])==rk and int(ui.profile.gold)==purse-fee,"single atomic payment rank"+str(rk)):done();return
		if rk==3 and curse:ck(page.status.text.contains("技能说明写2回合") and page.status.text.contains("状态表写3回合") or (not preload("res://tests/school_ui_actions.gd").can_buy(ui) and page.model.check(ui.profile,id).message.contains("状态表写3回合")),"conflict shown without debit")
	if not ck(click("返回探索") and await fresh_home() and await world_from_home() and int(ui.profile.martial_lessons.known[id])==3 and click("进入斗法"),"whole app cold reload then ordinary map battle"):done();return
	var cost=17 if curse else 13;var fired=false;var steps=0
	while steps<130 and not fired and ui.sim.result=="":
		steps+=1
		if str(ui.sim.actor).begins_with("enemy"):ui.auto_t.timeout.emit();await process_frame;continue
		if ui.sim.actor!="hero1":ui.pick_battle_command("defend");await process_frame;continue
		if not await active():continue
		var mp=int(ui.sim.units.hero1.mp);var hp=[int(ui.sim.units.enemy1.hp),int(ui.sim.units.enemy2.hp)]
		var row=ui.sim._skill(id)
		if not ck(row.rank==3 and click("法术") and click(skill+"　·　"+str(cost)+" 法力"),"own real HUD rank3 selector"):done();return
		ui.stage.target_picked.emit("enemy2")
		if not ck(mp-int(ui.sim.units.hero1.mp)==cost and ui.stage.toast.contains("3阶"),"real action cost and grade disclosed"):done();return
		var loss=[hp[0]-int(ui.sim.units.enemy1.hp),hp[1]-int(ui.sim.units.enemy2.hp)]
		if curse:ck(loss==[0,0] and ui.sim.units.enemy1.huabing==2 and ui.sim.units.enemy2.huabing_pct==12,"debuff both, no made up cast damage")
		else:ck(loss[0]>0 and loss[1]>0 and row.percent==57,"sweep deals 57%-scaled hits and damages actual pair")
		proof={"school":sect,"wins":ui.profile.wins,"level":ui.profile.level,"silver":ui.profile.gold,"rank":row.rank,"mp":cost,"hp_lost":loss,"presentation":ui.stage.toast,"p":row.percent}
		fired=true
	if not ck(fired and click("返回地图"),"return after live cast"):done();return
	done()
