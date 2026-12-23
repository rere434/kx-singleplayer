extends "res://tests/school_support_host.gd"
const Flame=preload("res://game/school_penglai_offense.gd")
const Aid=preload("res://game/school_assistance.gd")
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("PENGLAI_SHADOW_HOST ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence}));quit(0 if failures.is_empty() else 1)
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME").simplify_path();var sid=0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--school="):sid=int(a.trim_prefix("--school="))
	if not ck(sid in [2,5] and h.get_file().begins_with("kx-penglai-shadow-host-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(h+"/") and not FileAccess.file_exists(SLOT),"fresh formal fixture"):done();return
	var f=FileAccess.open("user://rules.local.json",FileAccess.WRITE);f.store_string('{"level_xp":1}');f.close()
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui);var until=Time.get_ticks_msec()+90000
	while ui.scan_result.is_empty() and Time.get_ticks_msec()<until:await process_frame
	if not ck(ui.scan_result.get("ok",false) and click("创建人物 · 选择原生幻兽"),"genuine original source launch"):done();return
	var frm=form(ui.body);frm.school_buttons[sid].pressed.emit();frm.body_buttons[0].pressed.emit();frm.name_input.text="星月真修";frm.name_input.text_changed.emit("星月真修")
	if not ck(click("冒险开局") and click("核对创建信息") and click("确认新建并保存") and ui.profile.level==13 and await earn(),"true one ordinary victory before new learning"):done();return
	if not ck(ui.profile.level==58 and ui.profile.gold==72 and click("本门修习"),"actual original learning level and silver"):done();return
	var pg=support_page();var skill=Flame.FLAME if sid==2 else "500052";var d=Flame.FACT[skill] if sid==2 else Aid.FACT[skill]
	if not ck(pg!=null and pg.tabs[skill].icon!=null and click(d.name) and pg.btn.disabled,"actual original icon and prerequisite gate"):done();return
	if sid==2:
		if not ck(pg.tabs[Flame.XP].icon!=null and click("灵兽心诀") and pg.btn.disabled,"actual passive icon and locked predecessor"):done();return
	var courses=[["200022","治疗系"],[Flame.FLAME,"星焰焚魔"],[Flame.XP,"灵兽心诀"]] if sid==2 else [["501001","六合箭"],["500011","含沙射影"],["500052","暗影噬魂"]]
	for pair in courses:
		if not ck(study_label(pg,pair[0],pair[1]),"actual UI charged and persisted "+pair[0]):done();return
	var save=disk().profile
	if not ck(click("返回探索") and await reload_host() and click("进入斗法") and await hero_turn(),"cold actual ordinary battle"):done();return
	var s=ui.sim;var u=s.units.hero1;var pet=s.units.pet1
	var before=[s.units.enemy1.hp,s.units.enemy2.hp];var mp=u.mp;var pmp=pet.mp
	if not ck(skill in u.skills and not skill in s.units.hero2.skills and not Flame.XP in u.skills and ui.stage.loaded.enemy1 and ui.stage.loaded.enemy2,"only legitimate owner action and genuine target models"):done();return
	if not ck(action(d.name+"　·　"+str(d.mp)+" 法力",skill,"enemy2") and u.mp==mp-d.mp and pet.mp==pmp and s.units.enemy1.hp<before[0] and s.units.enemy2.hp<before[1],"actual UI selected real two foes, source costs"):done();return
	evidence={"id":skill,"level":save.level,"silver_paid_balance":save.gold,"first_actual_hp_loss":[before[0]-s.units.enemy1.hp,before[1]-s.units.enemy2.hp],"mana":d.mp,"isolated_level_xp":1}
	if sid==5:
		ck(pet.source_pet_id=="starter" and int(pet.assist_stars)==0 and pet.assist_uid==save.pets.starter.birth6.uid and ui.stage.actor_sources.pet1==pet.source_appearance and (ui.stage.loaded.get("pet1",false) or ui.stage.starter_faces.has("pet1")),"actual source main native identity, body or explicit portrait")
		evidence.main={"source":pet.source_appearance,"native_3d":ui.stage.loaded.get("pet1",false),"stars":pet.assist_stars}
	else:
		var row=s._school_rows[skill];ck(row.ghost_reviewed.size()==13 and not Flame.is_ghost(s.units.enemy1,row) and not Flame.is_ghost(s.units.enemy2,row),"sample enemy family not in reviewed list; no invented bonus")
	if not ck(click("自动 / 手动"),"ordinary actual auto continue"):done();return
	for i in 500:
		if s.result!="":break
		ui.auto_t.timeout.emit();await process_frame
	if not ck(s.result=="win","actual ordinary victory after new cast"):done();return
	var got=disk().profile;var xp=int(got.level-save.level)+int(got.xp-save.xp);var gold=int(got.gold-save.gold)
	if not ck(xp==(46 if sid==2 else 45) and gold==72 and int(got.wins)==2,"actual ordinary saved one source reward pool"):done();return
	ui.refresh_battle();ck(disk().profile==got,"same settlement not repeated")
	evidence.settlement={"xp":xp,"gold":gold,"wins":got.wins}
	await create_timer(2.4).timeout
	ck(click("返回地图") and await reload_host() and disk().profile==got,"postvitory cold actual saved record")
	done()
