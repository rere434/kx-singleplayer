extends "res://tests/school_healing_ranks_host.gd"
const Sword=preload("res://game/school_native_sword.gd")
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("NATIVE_SWORD_HOST ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence}));quit(0 if failures.is_empty() else 1)
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-native-sword-host-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(h+"/") and not FileAccess.file_exists(SLOT),"isolated new slot"):done();return
	var f=FileAccess.open("user://rules.local.json",FileAccess.WRITE);f.store_string('{"level_xp":1,"reward_gold":2000}');f.close()
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui);var t=Time.get_ticks_msec()+150000
	while ui.scan_result.is_empty() and Time.get_ticks_msec()<t:await process_frame
	if not ck(ui.scan_result.get("ok",false) and click("创建人物 · 选择原生幻兽"),"actual source startup"):done();return
	var frm=form(ui.body);frm.school_buttons[1].pressed.emit();frm.body_buttons[0].pressed.emit();frm.name_input.text="御剑精修";frm.name_input.text_changed.emit("御剑精修")
	if not ck(click("冒险开局") and click("核对创建信息") and click("确认新建并保存") and ui.profile.level==13,"actual named formal Shushan no borrowed ability"):done();return
	for i in 4:
		if not ck(await earn(),"actual normal earned win "+str(i+1)):done();return
	if not ck(ui.profile.level==193 and ui.profile.gold==8000 and click("本门修习"),"earned source grade gates and tuition"):done();return
	await learn_and_verify()
func learn_and_verify():
	var pg=support_page()
	# Original SkillTree Pos34 on this local 1-1 page maps to (238,954),
	# outside the actual 423x484 background. Use the source icon list,
	# do not invent a clickable overlay inside that board.
	if not ck(pg!=null and pg.tabs.has(Sword.ID) and pg.tabs[Sword.ID].icon!=null and click("御剑术") and pg.btn.disabled and pg.model.rows[Sword.ID].pos==34 and not pg.board_nodes.has(Sword.ID),"true source icon and outside-board original slot deliberately not overlaid, prerequisite locked"):done();return
	for id in ["100001","100701",Sword.ID]:
		if not ck(study_label(pg,id,str(pg.model.rows[id].name)),"paid required original grade "+id):done();return
	# Cold start actual I before individually upgrading; no skill injection.
	if not ck(click("返回探索") and await reload_host(),"cold real first learned grade"):done();return
	if not await cast_sword(1,true):done();return
	# Return from actual no-award trial to the real learned role's exploration.
	var entered=false
	for bt in ui.body.find_children("*","Button",true,false):
		if bt.text.begins_with("进入地图") and not bt.disabled and bt.is_visible_in_tree():bt.pressed.emit();await process_frame;await process_frame;entered=ui.screen=="world";break
	if not ck(entered and click("本门修习"),"actual map after no-award, return real training"):done();return
	pg=support_page()
	for tier in range(2,13):
		if not ck(click("御剑术") and pg.pick==Sword.ID,"select original upgrade tab each tier"):done();return
		var start_gold=int(disk().profile.gold);var expected=pg.model.rank_for(Sword.ID).fee(Sword.ID,tier)
		if not ck(preload("res://tests/school_ui_actions.gd").pay(ui) and int(disk().profile.martial_lessons.known[Sword.ID])==tier and int(disk().profile.gold)==start_gold-expected,"actual paid individual grade "+str(tier)):done();return
	if not ck(pg.btn.disabled and pg.source_line.text.contains("12"),"real learned rank cap"):done();return
	var p=disk().profile
	if not ck(click("返回探索") and await reload_host(),"cold same true XII learned file"):done();return
	if not await cast_sword(12,false):done();return
	evidence.level=p.level;evidence.wins=p.wins;evidence.silver=p.gold;evidence.isolated={"level_xp":1,"reward_gold":2000};done()
func cast_sword(rank_:int,use_ui:bool)->bool:
	ui.home();var before=FileAccess.get_file_as_bytes(SLOT)
	if not ck(await fresh_arena(),"actual three original bodies and battle"):return false
	var s=ui.sim;var u=s.units.hero1;var v=s.units.enemy2
	var row=s._skill(Sword.ID);var mp=u.mp
	if not ck(row.rank==rank_ and row.cost==Sword.MP[rank_-1] and u.formation==0 and s.targets(Sword.ID).is_empty() and s.actions().any(func(x):return x.id==Sword.ID and not x.enabled) and not s.act(Sword.ID,v.id).ok and u.mp==mp,"real formal no formation action unavailable and no resource loss"):return false
	if not ck(action("飞仙剑阵　·　1 法力","100001","hero1") and u.formation>0 and u.mp==mp-1,"actual source sword formation UI cast"):return false
	if not ck(await drive_to("hero1") and u.formation>0 and v.hp>0,"actual next owner action inside formation"):return false
	var start_hp=v.hp;var other_hp=s.units.enemy1.hp;mp=u.mp;var actual=[]
	if use_ui:
		if not ck(action("御剑术　·　"+str(row.cost)+" 法力",Sword.ID,v.id),"actual first-grade sword action button + selected enemy"):return false
	else:
		if not ck(await wait_act(),"actual actor ready with correct skill"):return false
		var result=s.act(Sword.ID,v.id)
		actual=result.events.filter(func(e):return e.kind=="damage" and e.skill==Sword.ID)
		if not ck(result.ok and result.events[0].rank==rank_ and result.events[0].source_route==row.route_proof and result.events[0].source_camera==row.source_camera and actual.size()==1 and int(actual[0].amount)==start_hp-v.hp and actual[0].target==v.id and actual[0].rank==rank_,"actual high grade one real damage receipt, exact raw 3-presentation route"):return false
		ui.handle_turn(result)
	if not ck(u.mp==mp-row.cost and v.hp<start_hp and s.units.enemy1.hp==other_hp,"exact original MP and only selected living original enemy damaged"):return false
	evidence[str(rank_)]={"actual_loss":start_hp-v.hp,"before":start_hp,"after":v.hp,"actual_body":v.source_appearance,"mp":row.cost,"native_beats":row.route_proof.actions.uHitCount,"single_packet_events":actual}
	return ck(await return_noaward(before),"no award actual arena leaves formal save unchanged")
