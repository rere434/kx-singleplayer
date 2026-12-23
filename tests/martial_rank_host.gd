extends "res://tests/penglai_ranks_host.gd"
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("MARTIAL_RANK_HOST ",JSON.stringify({"passed":passed,"failed":failures,"observed":proof,"scope":"Godot4.6 Linux headless UI buttons, ordinary battles. Not a Windows render."}));quit(0 if failures.is_empty() else 1)
func school(name_:String)->bool:return click("幻兽与装备") and click("装备与战利品") and click(name_+"法术")
func buy(name_:String,upgrade:bool)->bool:
	return click(name_) and click("预览升阶" if upgrade else "预览修习") and click("确认升阶" if upgrade else "确认修习")
func run():
	var sid=0;for a in OS.get_cmdline_user_args():
		if a.begins_with("--school="):sid=int(a.trim_prefix("--school="))
	var home=OS.get_environment("HOME").simplify_path()
	if not ck(sid in [1,6] and home.get_file().begins_with("kx-martial-rank-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(home+"/") and not D.slot_artifacts(SLOT),"empty isolated formal slot"):done();return
	var sect="蜀山" if sid==1 else "罗刹";var role_name=sect+"试侠"
	var ids=["100001","100701"] if sid==1 else ["600008","600005"];var names=["飞仙剑阵","万剑诀"] if sid==1 else ["绝命之刃","幻雷之刃"];var costs=[6,5] if sid==1 else [20,20]
	root.size=Vector2i(1280,800)
	if not ck(await fresh_home() and click("创建人物 · 选择原生幻兽") and (sid==1 or click(sect)) and click("男修 · 0003"),"source-backed creation buttons"):done();return
	var f=scan_view(ui.body,"creation_page");f.name_input.text=role_name;f.name_input.text_changed.emit(role_name)
	if not ck(click("体验养宠") and click("核对创建信息") and click("确认新建并保存") and ui.profile.created_role.school_id==sid and ui.profile.gold==0,"actual chosen school and no initial silver"):done();return
	if not await fight_win():done();return
	if not ck(school(sect) and buy(names[0],false) and buy(names[1],false) and close_course(),"first real victory funds different base spells"):done();return
	var goal=13 if sid==1 else 23;var loops=0
	while (int(ui.profile.level)<goal or ui.profile.gold<60) and loops<35:
		if not await fight_win():done();return
		loops+=1
	if not ck(loops>0 and ui.profile.level>=goal and school(sect),"ordinary play earns next grade and enough silver"):done();return
	var silver=int(ui.profile.gold)
	for i in 2:
		if not ck(buy(names[i],true) and int(disk().profile.martial_lessons.known[ids[i]])==2,"genuine purchase and save: "+ids[i]):done();return
	if not ck(int(ui.profile.gold)==silver-(43 if sid==1 else 52) and close_course() and await fresh_home() and await world_from_home() and click("进入斗法"),"cold host restores both ranks, exact tuition"):done();return
	var index=0;var steps=0;var observed=[]
	while index<2 and ui.sim.result=="" and steps<180:
		steps+=1
		if str(ui.sim.actor).begins_with("enemy"):ui.auto_t.timeout.emit();await process_frame;continue
		if ui.sim.actor!="hero1":ui.pick_battle_command("defend");await process_frame;continue
		if not await active():continue
		var u=ui.sim.units.hero1;var mp=int(u.mp);var hp=int(u.hp);var a=int(ui.sim.units.enemy1.hp);var b=int(ui.sim.units.enemy2.hp)
		if not ck(ui.sim._skill(ids[index]).rank==2 and click("法术") and click(names[index]+"　·　"+str(costs[index])+" 法力"),"actual grade2 available in battle "+ids[index]):done();return
		ui.stage.target_picked.emit("hero1" if ids[index]=="100001" else "enemy1")
		if not ck(mp-u.mp==costs[index] and ui.stage.toast.contains("2阶"),"actual debit and visual grade"):done();return
		if ids[index]=="100001":
			for target in ui.sim.units.values():
				if target.side=="ally" and target.hp>0:ck(is_equal_approx(float(target.formation_rate),.03),"living party gains source grade 3%, not 2%")
		elif ids[index]=="600008":
			ck(u.hp==hp-maxi(1,roundi(hp*.10)) and u.fatigue_phase==2 and ui.sim.units.enemy1.hp<a and ui.sim.units.enemy2.hp==b,"self-cost, single focus, real fatigue")
		else:ck(ui.sim.units.enemy1.hp<a and ui.sim.units.enemy2.hp<b,"second spell changed both enemies")
		observed.append({"id":ids[index],"mp":mp-u.mp,"self_hp_cost":hp-int(u.hp),"enemy_hp_loss":[a-int(ui.sim.units.enemy1.hp),b-int(ui.sim.units.enemy2.hp)],"presentation":ui.stage.toast})
		index+=1;await process_frame
	if not ck(index==2 and click("返回地图"),"both cast after cold save and returned to world"):done();return
	proof={"school":sect,"wins":int(ui.profile.wins),"level":int(ui.profile.level),"silver":int(ui.profile.gold),"casts":observed};done()
