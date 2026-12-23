extends "res://tests/school_support_host.gd"
const Office=preload("res://game/pet_offices.gd")
const Civil=preload("res://game/pet_office_civil_effects.gd")
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("NATIVE_GENERAL_HOST ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence}));quit(0 if failures.is_empty() else 1)
func office_page():
	return ui.body.find_child("PetOffices",true,false)
func true_attack(seed_:int)->int:
	if not await hero_turn():return -1
	var s=ui.sim
	if not s.units.has("enemy1") or s.units.enemy1.hp<=0:return -1
	var hp=int(s.units.enemy1.hp)
	s.rng.seed=seed_ # Controlled actual RNG only, no edited actor stats.
	if not click("普攻"):return -1
	ui.stage.target_picked.emit("enemy1")
	return hp-int(s.units.enemy1.hp)
func choose_wounded()->Dictionary:
	if not ui.sim.units.has("hero1"):return {}
	var sk=ui.sim._skill("200020")
	if sk.is_empty():return {}
	for id in ui.sim.units:
		var v=ui.sim.units[id]
		if v.side!="ally" or v.hp<=0:continue
		var raw=mini(int(sk.heal_cap),roundi(float(v.max_hp)*.01*int(sk.percent)))
		if int(v.max_hp-v.hp)>=raw+2:return {"id":id,"raw":raw,"hp":v.hp}
	return {}
func run():
	root.size=Vector2i(1280,800)
	var sid=0
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--school="):sid=int(arg.trim_prefix("--school="))
	var home=OS.get_environment("HOME").simplify_path()
	if not ck(sid in [2,4] and home.get_file().begins_with("kx-native-general-") and not FileAccess.file_exists(SLOT),"isolated genuine new character"):done();return
	var f=FileAccess.open("user://rules.local.json",FileAccess.WRITE);f.store_string('{"level_xp":2,"pet_level_xp":1}');f.close()
	f=FileAccess.open("user://pet_offices.local.json",FileAccess.WRITE);f.store_string('{"xp_rounding":"ceil"}');f.close()
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui);var t=Time.get_ticks_msec()+150000
	while ui.scan_result.is_empty() and Time.get_ticks_msec()<t:await process_frame
	if not ck(ui.scan_result.get("ok",false) and click("创建人物 · 选择原生幻兽"),"actual original source start"):done();return
	var form_=form(ui.body);form_.school_buttons[sid].pressed.emit();form_.body_buttons[0].pressed.emit();form_.name_input.text="官职真修";form_.name_input.text_changed.emit("官职真修")
	if not ck(click("冒险开局") and click("核对创建信息") and click("确认新建并保存") and ui.profile.level==13,"actual new native starter creation"):done();return
	for i in 2:
		if not ck(await earn(),"actual ordinary victory "+str(i+1)):done();return
	var p=disk().profile;var key="starter";var oid="112" if sid==2 else "114";var wrong="114" if sid==2 else "112"
	if not ck(p.level>=30 and p.pets[key].level>=25 and p.pets[key].total_stars==0 and p.pets[key].get("origin")=="local_native_starter" and p.pets[key].birth6.uid!="","genuine original starter earned level gate (test shorter threshold, not altered stats)"):done();return
	if sid==2:
		if not ck(click("本门修习"),"real source skill tree"):done();return
		var pg=support_page()
		if not ck(pg!=null and study_label(pg,"200022","治疗系") and study_label(pg,"200020","灵血心诀") and click("返回探索"),"actual learned original direct healing prerequisite and skill"):done();return
	var baseline=-1
	if sid==4:
		if not ck(click("进入斗法"),"real unappointed original battle"):done();return
		baseline=await true_attack(111)
		if not ck(baseline>0 and ui.sim.units.enemy1.hp>0 and click("返回地图"),"real baseline attack with controlled actual RNG, no normal reward"):done();return
	if not ck(click("幻兽官职") and office_page()!=null,"actual map office UI"):done();return
	var page_=office_page();page_.role_buttons[oid].pressed.emit()
	if not ck(page_.pick_buttons.has(key) and page_.role_buttons[wrong].disabled,"genuine original starter eligible, other school not allowed"):done();return
	var before=FileAccess.get_file_as_bytes(SLOT);page_.pick_buttons[key].pressed.emit();page_.cancel.pressed.emit();ck(before==FileAccess.get_file_as_bytes(SLOT),"cancel actual native appointment no write")
	page_.pick_buttons[key].pressed.emit();page_.confirm.pressed.emit()
	var paid=disk().profile
	if not ck(paid[Office.KEY].roles[oid].uid==p.pets[key].birth6.uid and paid.pets[key].birth6==p.pets[key].birth6 and paid.wins==2,"real same source starter appointment, no created duplicate"):done();return
	if not ck(click("返回地图") and await reload_host() and click("进入斗法"),"cold real appointment enters actual native fight"):done();return
	var s=ui.sim;var receipt=s.units.hero1.get("local_pet_office",{})
	if not ck(receipt.get("parts",[]).size()==1 and receipt.parts[0].role==oid and not s.units.pet1.has("local_pet_office") and not s.units.hero2.has("local_pet_office"),"owner only actual buff, no pet or companion copy"):done();return
	if sid==4:
		var damage=await true_attack(111);var expected=roundi(float(baseline)*1.005)
		if not ck(receipt.damage_out_bp==50 and damage==expected and damage>baseline,"actual same source target attack shows original 0.5% extra"):done();return
		evidence.damage_before=baseline;evidence.damage_after=damage
	else:
		if not ck(receipt.heal_flat==2 and receipt.xp_bp==20 and receipt.revive_flat==0 and not s.office_xp_receipt.is_empty(),"source 0-star healing/XP, no resurrection before genuine high stars"):done();return
		var wound={}
		for _i in range(8):
			if not await hero_turn():break
			wound=choose_wounded()
			if not wound.is_empty():break
			if not click("防御"):break
		if not ck(not wound.is_empty(),"genuine enemy wounded a real ally beyond original percentage heal +2"):done();return
		var mana=int(s.units.hero1.mp)
		if not ck(action("灵血心诀　·　18 法力","200020",wound.id) and int(s.units.hero1.mp)==mana-18 and int(s.units[wound.id].hp)-int(wound.hp)==wound.raw+2,"actual owner medical spell gives exactly two extra HP, same recipient and source mana"):done();return
		evidence.real_heal=wound.raw+2;evidence.extra_hp=2
	if not ck(click("自动 / 手动"),"actual ensuing ordinary fight"):done();return
	t=Time.get_ticks_msec()+80000
	while s.result=="" and Time.get_ticks_msec()<t:
		ui.auto_t.timeout.emit();await process_frame
	if not ck(s.result=="win" and int(ui.profile.wins)==3,"actual victory writes once"):done();return
	if sid==2:
		var xp=int(ui.profile.level-paid.level)*2+int(ui.profile.xp-paid.xp)
		if not ck(xp==46,"true XP base45 +1 from source .2% and explicit test ceil, no recipient double count"):done();return
		evidence.real_hero_xp=xp
	if not ck(click("返回地图") and click("幻兽官职"),"actual return and revoke"):done();return
	page_=office_page();page_.remove_buttons[oid].pressed.emit();page_.confirm.pressed.emit()
	ck(disk().profile[Office.KEY].roles.is_empty() and disk().profile.pets.starter.birth6.uid==p.pets.starter.birth6.uid,"actual revoke keeps original native pet")
	evidence.school=sid;evidence.source_role=oid;evidence.owner_level=paid.level;evidence.pet_level=paid.pets.starter.level;evidence.wins=ui.profile.wins
	done()
