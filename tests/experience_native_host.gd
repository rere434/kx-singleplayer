extends "res://tests/adventure_first_pet.gd"
const CurveProgress=preload("res://game/experience_progression.gd")
func finish():
	if is_instance_valid(ui):ui.free();ui=null
	print("EXPERIENCE_NATIVE_HOST "+JSON.stringify({"passed":passed,"errors":failures,"actual":measures}));quit(0 if failures.is_empty() else 1)
func wait_scan()->bool:
	var deadline=Time.get_ticks_msec()+150000
	while (ui.scan_result.is_empty() or ui.scanning!=null) and Time.get_ticks_msec()<deadline:await process_frame
	return ui.scanning==null and not ui.scan_result.is_empty()
func start_host()->bool:
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui)
	if not await wait_scan() or not ui.scan_result.get("ok",false):return false
	for b in ui.body.find_children("*","Button",true,false):
		if b.text.begins_with("进入地图") and not b.disabled:
			b.pressed.emit();await process_frame;return ui.screen=="world"
	return false
func write_rules(divisor:int):
	var f=FileAccess.open("user://rules.local.json",FileAccess.WRITE);f.store_string(JSON.stringify({"initial_xp_curve":"interpreted_source","source_xp_numerator":1,"source_xp_denominator":divisor}));f.close()
func run():
	root.size=Vector2i(1280,800)
	if not ck(OS.get_environment("HOME").get_file().begins_with("kx-experience-native-") and not FileAccess.file_exists(SLOT),"isolated formal adventure save"):finish();return
	write_rules(20)
	if not ck(await new_adventure() and ui.profile.has(CurveProgress.KEY) and ui.profile.level==13 and CurveProgress.threshold(ui.profile,"hero",13,100)==45,"actual new character created by choosing source-scaled mode explicitly"):finish();return
	var old=ui.profile.duplicate(true);var pet=old.pets.starter;var pet_plan=CurveProgress.preview(old,"pet",int(pet.level),int(pet.xp),40,80,250)
	if not ck(click("进入斗法") and await auto_win() and click("返回地图"),"true first ordinary source fight and reward"):finish();return
	var p=disk().profile
	if not ck(p.wins==1 and p.gold==72 and p.level==14 and p.xp==0 and p.pets.starter.level==pet_plan.level and p.pets.starter.xp==pet_plan.xp and p.pets.starter.attrs.hp==pet.attrs.hp+pet_plan.levels*18,"actual owner and pet different non-linear curves, same ordinary reward and stats growth"):finish();return
	var hud=ui.world_view.find_child("ExplorationHUD",true,false)
	ck(hud.meter_labels[0].text.contains("/ 57") and hud.meter_labels[1].text.contains("/ "+str(pet_plan.need)),"real persistent HUD reads current threshold not flat default")
	if not ck(click("幻兽与装备") and click("装备与战利品") and click("经验值球 · 本机补给"),"actual ordinary backpack XP-ball entry"):finish();return
	var w=ui.find_child("BodyExpBallWindow",true,false)
	if not ck(w!=null and not w.buy.disabled and w.model.target(ui.profile,"person").step==57,"original actual item and new threshold in existing UI"):finish();return
	w.buy.pressed.emit();w.approve.pressed.emit();w.use.pressed.emit();w.approve.pressed.emit()
	p=disk().profile
	if not ck(p.level==15 and p.xp==23 and p.gold==54 and not p.inventory.has("8003030") and p.body_expball_daily.human==1 and p.pets.starter.level==pet_plan.level,"actual 80 XP ball across next 57 threshold, no extra pet XP/ball duplicate"):finish();return
	w.close();await process_frame;write_rules(10)
	if not ck(click("返回探索"),"return to real world prior to cold restart"):finish();return
	if not ck(await reload_host(),"real source and saved character cold restart"):finish();return
	if not ck(ui.profile[CurveProgress.KEY].denominator==20 and ui.book.values.source_xp_denominator==10 and ui.profile.level==15 and ui.profile.xp==23 and CurveProgress.threshold(ui.profile,"hero",15,100)==71,"cold reload config change cannot reinterpret already bound XP"):finish();return
	var raw=FileAccess.get_file_as_bytes(SLOT);var ori=ui.source;var empty=OS.get_environment("HOME").path_join("missing-source");DirAccess.make_dir_recursive_absolute(empty)
	ui.start_scan(empty);if not ck(await wait_scan() and ui.xp_source_mismatch,"actual different incomplete source rejected for existing bound character"):finish();return
	ui.enter_world();ck(ui.screen=="home" and raw==FileAccess.get_file_as_bytes(SLOT),"wrong-source enter and write refused, earned profile preserved")
	ui.start_scan(ori);if not ck(await wait_scan() and not ui.xp_source_mismatch and CurveProgress.source_matches(ui.profile,ui.book.experience_source) and raw==FileAccess.get_file_as_bytes(SLOT),"real original source recovery reopens same untouched profile"):finish();return
	measures={"wins":p.wins,"silver":p.gold,"hero":[p.level,p.xp],"pet":[p.pets.starter.level,p.pets.starter.xp],"normalized_denominator":p[CurveProgress.KEY].denominator,"body_ball_used":p.body_expball_daily.human}
	finish()
