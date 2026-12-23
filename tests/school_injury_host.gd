extends "res://tests/school_recovery_host.gd"
const Wound=preload("res://game/school_injury.gd")
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("SCHOOL_INJURY_HOST ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence}));quit(0 if failures.is_empty() else 1)
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME").simplify_path();var sid=0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--school="):sid=int(a.trim_prefix("--school="))
	if not ck(sid in [4,6] and h.get_file().begins_with("kx-school-injury-host-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(h+"/") and not FileAccess.file_exists(SLOT),"new isolated formal slot"):done();return
	var file=FileAccess.open("user://rules.local.json",FileAccess.WRITE);file.store_string('{"level_xp":1}');file.close()
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui);var until=Time.get_ticks_msec()+90000
	while ui.scan_result.is_empty() and Time.get_ticks_msec()<until:await process_frame
	if not ck(ui.scan_result.get("ok",false) and click("创建人物 · 选择原生幻兽"),"actual native startup"):done();return
	var frm=form(ui.body);frm.school_buttons[sid].pressed.emit();frm.body_buttons[0].pressed.emit();frm.name_input.text="虎刃真修";frm.name_input.text_changed.emit("虎刃真修")
	if not ck(click("冒险开局") and click("核对创建信息") and click("确认新建并保存") and ui.profile.level==13,"actual legitimate adventure"):done();return
	for i in 2:
		if not ck(await earn(),"true earned ordinary victory "+str(i+1)):done();return
	if not ck(ui.profile.level==103 and ui.profile.gold==144 and click("本门修习"),"real experience/fees at original required level"):done();return
	var pg=support_page();var id=Wound.COURSES[sid][0];var d=Wound.FACT[id]
	if not ck(pg!=null and pg.tabs[id].icon!=null and click(d.name) and pg.btn.disabled,"original icon and blocked forelesson"):done();return
	if sid==4:ck(pg.skill_node!=null and pg.skill_node.visible,"native confirmed original tiger slot")
	else:ck(pg.skill_node==null and pg.board_caption.text.contains("原槽未标定"),"drink blade original outside current visible tree; no false overlay")
	var lessons=["400028","400027",id] if sid==4 else ["600008","600005","600007",id]
	for k in lessons:
		if not ck(study_label(pg,k,str(pg.model.rows[k].name)),"actual paid lesson "+k):done();return
	var save=disk().profile
	if not ck(click("返回探索") and await reload_host() and click("进入斗法") and await hero_turn(),"cold actual source encounter"):done();return
	var s=ui.sim;var u=s.units.hero1;var v=s.units.enemy2;var alt=s.units.enemy1
	if not ck(id in u.skills and not id in s.units.hero2.skills and ui.stage.loaded.get("enemy2",false),"correct owner and native target"):done();return
	if sid==4:
		var hp=v.hp;var other=alt.hp;var mp=u.mp
		if not ck(action("虎煞袭　·　43 法力",id,"enemy2") and u.mp==mp-43 and hp>v.hp and alt.hp==other,"actual primary hit and source cost"):done();return
		var st=Support.state(v,id).duplicate(true)
		if not ck(not st.is_empty() and st.initial_damage>0 and st.power==mini(50,roundi(st.initial_damage*.05)),"actual first loss held in source status"):done();return
		var prior=v.hp;var got=3-int(st.turns);var deadline=Time.get_ticks_msec()+150000
		while not Support.state(v,id).is_empty() and s.result=="" and Time.get_ticks_msec()<deadline:
			if not await wait_act():break
			var ev=s.act("defend",s.actor);if not ev.ok:break
			got+=ev.events.filter(func(x):return x.skill==id and x.kind=="damage" and x.get("phase","")=="tick").size()
			ui.handle_turn(ev)
		if not ck(got==3 and Support.state(v,id).is_empty() and prior-v.hp==int(st.turns)*int(st.power),"actual three independent target turns including any immediate tick, no extra damage"):done();return
		evidence={"initial_loss":st.initial_damage,"per_tick":st.power,"ticks":got}
	else:
		if not ck(await drive_to("enemy1"),"real opponent action opportunity"):done();return
		var before=u.hp;var attack=s.act("attack","hero1");ui.handle_turn(attack)
		if not ck(attack.ok and u.hp<before and await drive_to("hero1"),"real enemy wounds owner without editing state"):done();return
		var hp=v.hp;var start_hp=u.hp;var mp=u.mp
		if not ck(action("饮血之刃　·　85 法力",id,"enemy2") and u.mp==mp-85 and v.hp<hp and u.hp-start_hp==mini(u.max_hp-start_hp,roundi((hp-v.hp)*.05)) and u.hp>start_hp,"real target damage heals lost own HP only"):done();return
		evidence={"first_damage":hp-v.hp,"owner_hp_restored":u.hp-start_hp,"wounded_before":before-start_hp}
	await create_timer(2.5).timeout
	ck(click("返回地图") and await reload_host() and disk().profile==save,"unsettled battle no original save mutation")
	evidence.level=save.level;evidence.wins=save.wins;evidence.silver=save.gold;evidence.isolated_level_xp=1
	done()
