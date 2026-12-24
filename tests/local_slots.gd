extends "res://tests/created_school_route.gd"
# Input-driven host checks; harness creates an isolated HOME and never points at the real user data directory.
func run():
	root.size=Vector2i(1280,800)
	var h=OS.get_environment("HOME").simplify_path()
	if not h.get_file().begins_with("kx-slots-") or not ProjectSettings.globalize_path("user://").simplify_path().begins_with(h+"/"):quit(2);return
	var phase=OS.get_environment("KX_SLOT_CASE");var old=phase=="legacy";var slot=int(OS.get_environment("KX_SLOT_NUMBER"))
	var own="user://slot-%02d.json"%slot
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui);var deadline=Time.get_ticks_msec()+90000
	while ui.scan_result.is_empty() and Time.get_ticks_msec()<deadline:await process_frame
	if not ck(ui.screen=="home" and ui.scan_result.get("ok",false),"selected external root scanned"):done();return
	if not old:
		var tag=false
		for n in ui.body.find_children("*","Label",true,false):
			if n.text.contains("单人本地档  %02d  /  06"%slot):tag=true
		if not ck(tag and ui.SLOT==own,"selected slot path and home label"):done();return
	if phase=="bad":
		if not ck(ui.block_save and not click("创建人物 · 选择原生幻兽") and not click("进入地图　→"),"unreadable selected slot blocks creation and play"):done();return
		var before=FileAccess.get_file_as_bytes(own);ui.save()
		ck(before==FileAccess.get_file_as_bytes(own),"a manual save request is refused and preserves the bad file");done();return
	if not ck(not ui.block_save,"healthy slot is not blocked by other slot artifacts"):done();return
	if phase=="empty":
		ck(not FileAccess.file_exists(own) and click("创建人物 · 选择原生幻兽") and ui.screen=="creation","unused existing number available, opening form does not make save");done();return
	var hero="暮铃" if slot==1 else "禅灯";var school="罗刹" if slot==1 else "禅宗";var sid=6 if slot==1 else 4
	if phase in ["legacy","birth"]:
		if not ck(not FileAccess.file_exists(own) and click("创建人物 · 选择原生幻兽"),"blank slot receives a new name"):done();return
		var f=scan_view(ui.body,"creation_page")
		if f==null:ck(false,"creation form");done();return
		if f.chosen!=sid:click(school)
		if not ck(f.chosen==sid and click("男修 · 0003") and f.model_ok,"source accepted selected original school and body"):done();return
		f.name_input.text=hero;f.name_input.text_changed.emit(hero);f.nickname.text=hero+"宠";f.nickname.text_changed.emit(f.nickname.text)
		if not ck(click("体验养宠") and click("核对创建信息") and click("确认新建并保存") and ui.screen=="world" and FileAccess.file_exists(own),"confirmed a real save in chosen slot"):done();return
		if slot==2:
			if not ck(click("进入斗法") and ui.sim.units.hero1.name==hero and ui.sim.units.hero1.skills.is_empty() and click("自动 / 手动"),"untrained second role starts a normal battle"):done();return
			deadline=Time.get_ticks_msec()+45000
			while ui.sim.result=="" and Time.get_ticks_msec()<deadline:ui.auto_t.timeout.emit();await process_frame
			if not ck(ui.sim.result=="win" and ui.profile.gold==72 and click("返回地图") and click("本门修习"),"ordinary win earns currency in selected slot"):done();return
			if not ck(click("横扫千军") and preload("res://tests/school_ui_actions.gd").pay(ui) and ui.profile.gold==60 and ui.profile.martial_lessons.known.has("400028"),"winner pays real silver and owns school skill"):done();return
	elif phase=="resume":
		if not ck(not click("创建人物 · 选择原生幻兽") and await world_from_home(),"existing slot resumes without creation or repair"):done();return
	else:
		ck(false,"unknown test phase");done();return
	var p=JSON.parse_string(FileAccess.get_file_as_string(own)).profile;var fresh=slot==1
	ck(p.created_role.name==hero and p.pets.starter.name==hero+"宠" and p.created_role.school_id==sid and p.gold==(0 if fresh else 60) and p.wins==(0 if fresh else 1) and p.has("martial_lessons")==not fresh,"correct saved identity, pet and independent progression")
	proof={"name":p.created_role.name,"slot":slot,"wins":p.wins,"silver":p.gold,"learned":p.get("martial_lessons",{}).get("known",{})};mode=phase;done()
