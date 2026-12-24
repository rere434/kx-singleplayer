extends "res://tests/journey_ui.gd"
const Model=preload("res://game/school_training.gd")
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("SCHOOL_CREATED_HOST ",JSON.stringify({"passed":passed,"failed":failures,"evidence":stations}));quit(0 if failures.is_empty() else 1)
func form(n):
	if n.has_signal("created"):return n
	for child in n.get_children():
		var z=form(child)
		if z!=null:return z
	return null
func run():
	root.size=Vector2i(1280,800)
	var home=OS.get_environment("HOME").simplify_path();var sid=0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--school="):sid=int(a.trim_prefix("--school="))
	if not ck(sid in [1,2] and home.get_file().begins_with("kx-school-new-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(home+"/") and not FileAccess.file_exists(SLOT),"fresh save, explicit school"):done();return
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui)
	var t=Time.get_ticks_msec()+45000
	while ui.scan_result.is_empty() and Time.get_ticks_msec()<t:await process_frame
	if not ck(ui.scan_result.get("ok",false) and click("创建人物 · 选择原生幻兽"),"native entry"):done();return
	var f=form(ui.body);var name_="青玄" if sid==2 else "青山"
	if not ck(f!=null and f.service.schools.has(sid),"real creation form"):done();return
	if f.chosen!=sid:f.school_buttons[sid].pressed.emit()
	f.body_buttons[1].pressed.emit();f.name_input.text=name_;f.name_input.text_changed.emit(name_)
	if not ck(click("体验养宠") and click("核对创建信息") and click("确认新建并保存") and ui.screen=="world" and disk().profile.created_role.school_id==sid,"actual saved named male role and school"):done();return
	if not ck(click("进入斗法") and ui.sim.units.hero1.name==name_ and ui.sim.units.hero1.source_appearance=="player_0003" and ui.sim.units.hero1.skills.is_empty() and not ui.sim.units.hero2.skills.is_empty() and click("自动 / 手动"),"named male actor really fights"):done();return
	ck(ui.sim.units.hero1.right_hand=="" and ui.sim.units.hero2.right_hand=="" and ui.stage.loaded.hero1 and not ui.stage.actors.hero1.info().parts.any(func(piece):return str(piece.path).begins_with("c3/weapon/")),"formal named hero and companion do not borrow demo sword")
	var turns=0;t=Time.get_ticks_msec()+45000
	while ui.sim.result=="" and Time.get_ticks_msec()<t:ui.auto_t.timeout.emit();turns+=1;await process_frame
	if not ck(ui.sim.result=="win" and disk().profile.gold==72 and click("返回地图"),"actual victory, 72 spendable silver"):done();return
	if not ck(click("幻兽与装备") and click("装备与战利品"),"actual equipment entrance"):done();return
	var can_view=click("蓬莱法术")
	if sid==2 and not ck(can_view,"Penglai teacher available"):done();return
	if sid!=2 and not can_view:
		ck(ui.screen=="equipment" and disk().profile.gold==72 and not disk().profile.has(Model.KEY),"foreign school has no Penglai entry; no unauthorized charge")
	for id in Model.IDS:
		if not can_view:continue
		if id=="200005":click("辅助系")
		if sid==2:
			if not ck(preload("res://tests/school_ui_actions.gd").pay(ui) and disk().profile[Model.KEY].kind=="penglai","Penglai studies as member: "+id):done();return
		else:
			if not ck(not preload("res://tests/school_ui_actions.gd").can_buy(ui) and not preload("res://tests/school_ui_actions.gd").risk_open(ui) and not disk().profile.has(Model.KEY) and disk().profile.gold==72,"Shushan cannot audit even with enough silver "+id):done();return
	if not ck((not can_view or click("返回背包")) and click("返回探索") and await reload_host() and ui.profile.created_role.school_id==sid and click("进入斗法"),"actual save and restart"):done();return
	var hero=ui.sim.units.hero1;var other=ui.sim.units.hero2
	ck(hero.name==name_ and ((sid==2)==("200005" in hero.skills)) and ((sid==2)==("200022" in hero.skills)) and not "200005" in other.skills and not "200022" in other.skills,"only authorized named male hero retains and can use the two spells")
	stations.append({"school":sid,"hero":hero.name,"balance":ui.profile.gold,"first_win_actions":turns,"progression":Model.KEY in ui.profile})
	click("返回地图");await process_frame;await process_frame;done()
