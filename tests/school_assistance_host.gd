extends "res://tests/school_support_host.gd"
const Aid=preload("res://game/school_assistance.gd")
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("SCHOOL_ASSISTANCE_HOST ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence}));quit(0 if failures.is_empty() else 1)
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME").simplify_path();var sid=0;var resume=false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--school="):sid=int(a.trim_prefix("--school="))
		if a=="--resume-test-learned":resume=true
	if not ck(sid in [1,6] and h.get_file().begins_with("kx-school-assistance-host-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(h+"/") and FileAccess.file_exists(SLOT)==resume,"isolated fresh or exact learned test fixture"):done();return
	var passive=Aid.COURSES[sid][0];var skill=Aid.COURSES[sid][1];var save={}
	if resume:
		save=disk().profile
		if not ck(save.created_role.name=="协攻真修" and save.created_role.school_id==sid and save.wins==6 and save.level==40 and save.martial_lessons.known.has(passive) and save.martial_lessons.known.has(skill),"only previous legitimate isolated learning fixture"):done();return
		if not ck(await start_host() and click("进入斗法") and await hero_turn(),"resume exact cold ordinary battle"):done();return
	else:
		var f=FileAccess.open("user://rules.local.json",FileAccess.WRITE);f.store_string('{"level_xp":10}');f.close()
		ui=load("res://app/main.tscn").instantiate();root.add_child(ui);var until=Time.get_ticks_msec()+90000
		while ui.scan_result.is_empty() and Time.get_ticks_msec()<until:await process_frame
		if not ck(ui.scan_result.get("ok",false) and click("创建人物 · 选择原生幻兽"),"genuine original source startup"):done();return
		var frm=form(ui.body);frm.school_buttons[sid].pressed.emit();frm.body_buttons[0].pressed.emit();frm.name_input.text="协攻真修";frm.name_input.text_changed.emit("协攻真修")
		if not ck(click("冒险开局") and click("核对创建信息") and click("确认新建并保存") and ui.profile.level==13,"true adventure start"):done();return
		for i in 6:
			if not ck(await earn(),"real earned victory "+str(i+1)):done();return
		if not ck(ui.profile.level==40 and ui.profile.gold==432 and click("本门修习"),"actual earned source level and fee"):done();return
		var pg=support_page()
		if not ck(pg!=null and pg.tabs[passive].icon!=null and pg.tabs[skill].icon!=null and click(Aid.FACT[skill].name) and pg.btn.disabled and pg.board_caption.text.contains("原槽未标定"),"two native icons and exact missing active coordinate; prerequisite locked"):done();return
		for id in (["100001",passive,skill] if sid==1 else ["600008","600005",passive,skill]):
			if not ck(study_label(pg,id,str(pg.model.rows[id].name)),"actual charge and save "+id):done();return
		if sid==6:ck(click(Aid.FACT[passive].name) and pg.skill_node!=null and pg.skill_node.visible,"actual native 探云手 slot")
		save=disk().profile
		if not ck(click("返回探索") and await reload_host() and click("进入斗法") and await hero_turn(),"cold real ordinary battle"):done();return
	var s=ui.sim;var u=s.units.hero1;var pet=s.units.pet1
	if not ck(skill in u.skills and not passive in u.skills and not skill in s.units.hero2.skills and pet.source_pet_id=="starter" and pet.assist_stars>=0 and pet.assist_uid==save.pets.starter.birth6.uid and ui.stage.actor_sources.pet1==pet.source_appearance and (ui.stage.loaded.get("pet1",false) or ui.stage.starter_faces.has("pet1")),"only actual named caster, source pet (body or explicit native portrait fallback), passive never active"):done();return
	var mp=u.mp;var pmp=pet.mp;var before=[s.units.enemy1.hp,s.units.enemy2.hp]
	if not ck(action(Aid.FACT[skill].name+"　·　18 法力",skill,"enemy2") and u.mp==mp-18 and pet.mp==pmp and s.units.enemy1.hp<before[0] and s.units.enemy2.hp<before[1],"actual selected enemy command; both real enemies lose HP; player's MP only"):done();return
	evidence={"id":skill,"school":sid,"new_level":save.level,"main":pet.source_appearance,"main_native_3d":ui.stage.loaded.get("pet1",false),"stars":pet.assist_stars,"actual_hp_loss":[before[0]-s.units.enemy1.hp,before[1]-s.units.enemy2.hp],"mp":18,"original_source_wins":6,"isolated_level_xp":10}
	if sid==1:
		if not ck(await hero_turn() and action("飞仙剑阵　·　1 法力","100001","hero1") and s.formation_used,"actual sword cast in same ordinary fight"):done();return
	if not ck(click("自动 / 手动"),"resume through normal auto button"):done();return
	for i in 500:
		if s.result!="":break
		ui.auto_t.timeout.emit();await process_frame
	if not ck(s.result=="win","same actual fight completed"):done();return
	var got=disk().profile
	var xp=int(got.level-save.level)*10+int(got.xp-save.xp);var gold=int(got.gold-save.gold)
	if not ck(xp==(46 if sid==1 else 45) and gold==(72 if sid==1 else 76) and int(got.wins)==7,"actual ordinary saved boosted reward exactly once"):done();return
	ui.refresh_battle();ck(disk().profile==got,"repeat end refresh no duplicate award")
	evidence.settlement={"xp":xp,"gold":gold,"wins":got.wins}
	await create_timer(2).timeout
	ck(click("返回地图") and await reload_host() and disk().profile==got,"real post victory cold save intact")
	done()
