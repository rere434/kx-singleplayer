extends "res://tests/school_recovery_host.gd"
const Up=preload("res://game/school_coop_ranks.gd")
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("SCHOOL_COOP_RANKS_HOST ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence}));quit(0 if failures.is_empty() else 1)
func study_grade(pg,id:String,tier:int)->bool:
	if not click(str(pg.model.rows[id].name)) or pg.pick!=id:return false
	var before=int(disk().profile.gold);var fee=pg.model.cfg.fees[id] if tier==1 else pg.model.rank_for(id).fee(id,tier)
	var preview="预览修习" if tier==1 else "预览升阶";var confirmation="确认修习" if tier==1 else "确认升阶"
	if not click(preview) or not click(confirmation):return false
	var p=disk().profile
	return int(p.martial_lessons.known.get(id,0))==tier and int(p.gold)==before-int(fee)
func actual_damage(id:String,wanted:int)->Dictionary:
	if not await hero_turn():return {}
	var s=ui.sim;var u=s.units.hero1;var pet=s.units.pet1;var mp=u.mp;var pm=pet.mp;var hp={}
	for uid in ["enemy1","enemy2","enemy3"]:
		hp[uid]=s.units[uid].hp
	var row=s._skill(id)
	if row.rank!=12 or not action(str(row.name)+"　·　"+str(row.cost)+" 法力",id,"enemy3"):return {}
	var loss={}
	for uid in hp:loss[uid]=hp[uid]-s.units[uid].hp
	if mp-u.mp!=int(row.cost) or pet.mp!=pm or loss.values().filter(func(x):return x>0).size()!=wanted or loss.enemy3<=0:return {}
	return {"rank":int(row.rank),"cost":row.cost,"percent":row.percent,"damage":loss,"actual_main":pet.source_appearance,"stars":pet.assist_stars}
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME").simplify_path();var sid=0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--school="):sid=int(a.trim_prefix("--school="))
	if not ck(sid in [1,6] and h.get_file().begins_with("kx-school-coop-ranks-host-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(h+"/") and not FileAccess.file_exists(SLOT),"new isolated named role"):done();return
	var f=FileAccess.open("user://rules.local.json",FileAccess.WRITE);f.store_string('{"level_xp":1,"reward_gold":1000}');f.close()
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui);var t=Time.get_ticks_msec()+90000
	while ui.scan_result.is_empty() and Time.get_ticks_msec()<t:await process_frame
	if not ck(ui.scan_result.get("ok",false) and click("创建人物 · 选择原生幻兽"),"real source startup"):done();return
	var frm=form(ui.body);frm.school_buttons[sid].pressed.emit();frm.body_buttons[0].pressed.emit();frm.name_input.text="十二阶真修";frm.name_input.text_changed.emit("十二阶真修")
	if not ck(click("冒险开局") and click("核对创建信息") and click("确认新建并保存") and ui.profile.level==13,"new formal adventure"):done();return
	for i in 4:
		if not ck(await earn(),"natural ordinary win "+str(i+1)):done();return
	if not ck(ui.profile.level==193 and ui.profile.gold==4000 and click("本门修习"),"actual 193 level reached, original upper gates unchanged"):done();return
	var pg=support_page()
	if not ck(pg!=null and Up.SCHOOL[sid].all(func(id):return pg.tabs.has(id) and pg.tabs[id].icon!=null),"all actual original icons"):done();return
	for id in (["100001","100708"] if sid==1 else ["600008","600005"]):
		if not ck(study_grade(pg,id,1),"real base paid "+id):done();return
	for id in Up.SCHOOL[sid]:
		for tier in range(1,13):
			if not ck(study_grade(pg,id,tier),"real separate first/upper fee and committed rank "+id+"/"+str(tier)):done();return
		ck(pg.btn.disabled and pg.source_line.text.contains("12"),"actual UI XII maximum (not phantom XIII)")
	var save=disk().profile
	if not ck(click("返回探索") and await reload_host(),"cold real learned save"):done();return
	ui.home();var before=FileAccess.get_file_as_bytes(SLOT)
	if not ck(enter_three_native() and ["enemy1","enemy2","enemy3"].all(func(id):return ui.stage.loaded.get(id,false)),"real three original distinct foe bodies, no reward"):done();return
	var id="100007" if sid==1 else "600007"
	var actual=await actual_damage(id,2)
	if not ck(not actual.is_empty() and actual.rank==12 and actual.cost==180 and actual.percent==(43 if sid==1 else 47),"true source level XII two-target impact and exact mana"):done();return
	evidence[id]=actual
	await create_timer(2.4).timeout
	if not ck(click("返回资源台") and FileAccess.get_file_as_bytes(SLOT)==before,"unawarded actual casts no save mutation"):done();return
	if sid==6:
		if not ck(enter_three_native() and await drive_to("enemy1"),"second original encounter legal enemy turn"):done();return
		var s=ui.sim;var u=s.units.hero1;var target=s.units.enemy3;var start=u.hp
		var hit=s.act("attack","hero1");ui.handle_turn(hit)
		if not ck(hit.ok and u.hp<start and await drive_to("hero1"),"actual enemy injures owner without changing HP manually"):done();return
		var pre=u.hp;var hp=target.hp;var mp=u.mp
		if not ck(action("饮血之刃　·　250 法力","600003","enemy3") and u.mp==mp-250 and target.hp<hp and u.hp-pre==mini(u.max_hp-pre,roundi(float(hp-target.hp)*.15)) and u.hp>pre,"actual XII damage restores 15% real loss, not fixed I percentage"):done();return
		evidence["600003"]={"rank":s._skill("600003").rank,"cost":250,"actual_loss":hp-target.hp,"owner_healed":u.hp-pre,"wound":start-pre,"real_source":target.source_appearance}
		await create_timer(2.4).timeout;ck(click("返回资源台") and FileAccess.get_file_as_bytes(SLOT)==before,"actual XII drain did not mutate formal no-award save")
	evidence.level=save.level;evidence.wins=save.wins;evidence.silver=save.gold;evidence.isolated_rules={"level_xp":1,"reward_gold":1000}
	done()
