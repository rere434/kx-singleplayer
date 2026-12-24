extends "res://tests/trio_followup_host.gd"
const Support=preload("res://game/school_support.gd")
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("SCHOOL_SUPPORT_HOST ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence}));quit(0 if failures.is_empty() else 1)
func support_page():
	for n in ui.body.find_children("*","Control",true,false):
		if n.has_method("tree_point") or n.has_method("tree_position"):return n
	return null
func study_label(pg,id:String,label_:String)->bool:
	if not click(label_) or pg.pick!=id:return false
	var gold=int(disk().profile.gold)
	if not preload("res://tests/school_ui_actions.gd").pay(ui):return false
	var k=pg.model.store_key();return disk().profile[k].known.has(id) and int(disk().profile.gold)==gold-int(pg.model.cfg.fees[id])
func damaged_ally()->String:
	var chosen="";var miss=0
	for id in ui.sim.units:
		var v=ui.sim.units[id];var n=int(v.max_hp-v.hp)
		if v.side=="ally" and v.hp>0 and n>miss:chosen=id;miss=n
	return chosen
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME").simplify_path();var sid=0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--school="):sid=int(a.trim_prefix("--school="))
	if not ck(sid in [2,3] and h.get_file().begins_with("kx-school-support-host-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(h+"/") and not FileAccess.file_exists(SLOT),"isolated real new slot"):done();return
	# Preserve source Lv27/33 and legal tuition. Only isolate XP threshold.
	var f=FileAccess.open("user://rules.local.json",FileAccess.WRITE);f.store_string('{"level_xp":10}');f.close()
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui);var t=Time.get_ticks_msec()+90000
	while ui.scan_result.is_empty() and Time.get_ticks_msec()<t:await process_frame
	if not ck(ui.scan_result.get("ok",false) and click("创建人物 · 选择原生幻兽"),"real source startup"):done();return
	var frm=form(ui.body);frm.school_buttons[sid].pressed.emit();frm.body_buttons[0].pressed.emit();frm.name_input.text="辅助真修";frm.name_input.text_changed.emit("辅助真修")
	if not ck(click("冒险开局") and click("核对创建信息") and click("确认新建并保存") and ui.profile.level==13,"actual adventure start"):done();return
	for i in 5:
		if not ck(await earn(),"actual ordinary earned victory "+str(i+1)):done();return
	if not ck(ui.profile.level>=33 and ui.profile.gold==360 and click("本门修习"),"real earned source level and silver"):done();return
	var pg=support_page()
	if not ck(pg!=null,"actual source course UI"):done();return
	if sid==2:
		if not ck(pg.tabs.has("200020") and pg.tabs["200020"].icon!=null and pg.tabs["200007"].icon!=null and click("灵血心诀") and not pg.skill_node.visible and pg.board_note.text.contains("原槽未标定") and pg.btn.disabled,"original single heal icon no invented slot + prerequisite"):done();return
		if not ck(study_label(pg,"200022","治疗系") and study_label(pg,"200020","灵血心诀"),"actual valid single heal learning transactions"):done();return
		if not ck(click("天风护体") and pg.skill_node.visible and pg.btn.disabled and pg.board.texture!=null,"actual ward original skill slot and blocked prelesson"):done();return
		if not ck(study_label(pg,"200005","辅助系") and study_label(pg,"200007","天风护体"),"actual valid protection learning"):done();return
	else:
		if not ck(pg.tabs["300067"].icon!=null and pg.board_nodes.has("300067") and click("魔血化骨") and pg.btn.disabled and pg.board_nodes["300067"].visible,"actual curse original skill slot and gate"):done();return
		if not ck(study_label(pg,"300005","化兵咒") and study_label(pg,"300067","魔血化骨"),"real prerequisite and paid curse"):done();return
	var saved=disk().profile
	if not ck(click("返回探索") and await reload_host() and click("进入斗法") and await hero_turn(),"cold real ordinary battle on original map"):done();return
	var s=ui.sim;var u=s.units.hero1
	if sid==2:
		var aim=damaged_ally();var steps=0
		while aim=="" and steps<3:
			steps+=1
			if not click("防御") or not await hero_turn():break
			aim=damaged_ally()
		if not ck(aim!="","real battle actually wounds a valid friendly, no fabricated HP"):done();return
		var v=s.units[aim];var before=int(v.hp);var wanted=mini(v.max_hp-v.hp,mini(7000,roundi(v.max_hp*.35)));var mana=u.mp
		if not ck(action("灵血心诀　·　18 法力","200020",aim) and u.mp==mana-18 and int(v.hp)-before==wanted,"real selected ally actual HP restoration and exact source MP"):done();return
		evidence={"single_actual":wanted,"target":aim}
		if not ck(await hero_turn(),"actual next owner turn"):done();return
		mana=u.mp
		if not ck(action("天风护体　·　23 法力","200007","hero1") and u.mp==mana-23 and Support.state(u,"200007").turns==2 and Support.state(s.units.hero2,"200007").turns==2,"actual two owner/companion statuses with source turns, not same outgoing buff"):done();return
		evidence["ward"]=[Support.state(u,"200007").duplicate(),Support.state(s.units.hero2,"200007").duplicate()]
	else:
		var a=s.units.enemy1;var v=s.units.enemy2;var hp=a.hp;var other=v.hp;var mana=u.mp
		if not ck(action("魔血化骨　·　15 法力","300067","enemy2") and u.mp==mana-15 and a.hp==hp and v.hp==other and Support.state(a,"300067").turns==2 and Support.state(v,"300067").turns==2,"real source curse two actual enemies with no fabricated onset damage"):done();return
		evidence={"scope":Support.state(a,"300067").scope,"first_state":[Support.state(a,"300067").duplicate(),Support.state(v,"300067").duplicate()]}
		if not ck(await hero_turn(),"actual later owner action while target curse active"):done();return
		var newt="enemy1" if a.hp>0 and not Support.state(a,"300067").is_empty() else "enemy2"
		var target=s.units[newt];var state=s.rng.state;var raw=s._damage(u,target,1.);s.rng.state=state
		var actual=mini(target.hp,roundi(float(raw)*1.1));var oldhp=target.hp
		if not ck(click("普攻"),"actual manual attack control"):done();return
		ui.stage.target_picked.emit(newt)
		ck(oldhp-target.hp==actual,"actual physical attack damage includes one 10% modifier")
		evidence["basic"]=[raw,oldhp-target.hp]
	evidence["actual_level"]=saved.level;evidence["actual_wins"]=saved.wins;evidence["silver"]=saved.gold;evidence["isolated_level_xp"]=10
	await create_timer(2.4).timeout;click("返回地图");done()
