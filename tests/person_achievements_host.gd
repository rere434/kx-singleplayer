extends "res://tests/adventure_first_pet.gd"
const Ach=preload("res://game/person_achievements.gd")
const Sim=preload("res://game/battle_sim.gd")
func finish():
	if is_instance_valid(ui):ui.free()
	print("PERSON_ACHIEVEMENTS "+JSON.stringify({"passed":passed,"errors":failures,"actual":measures}));quit(0 if failures.is_empty() else 1)
func await_records(ids:Array,seconds:float=10.)->bool:
	var t=Time.get_ticks_msec()+int(seconds*1000.)
	while Time.get_ticks_msec()<t:
		var d=Ach.ledger(ui.profile)
		if not d.is_empty() and ids.all(func(id):return d.records.has(id)) and ui._wild_slot_current():return true
		await process_frame
	return false
func pane():
	return ui.world_view.find_child("PersonAchievementsHost",true,false) if ui.screen=="world" else null
func open_awards():
	var h=pane()
	if h!=null:h.entry.pressed.emit()
	return h if h!=null and h.opened else null
func point_screen():
	if not click("幻兽与装备") or not click("装备与战利品") or not click("人物配点"):return null
	for n in ui.body.find_children("*","VBoxContainer",true,false):
		if n.has_method("_advance") and n.has_method("_bump"):return n
	return null
func leave_points()->bool:
	return click("返回") and click("返回") and click("返回探索")
func run():
	root.size=Vector2i(1280,800)
	var home=OS.get_environment("HOME")
	if not ck(home.get_file().begins_with("kx-achievement-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT),"isolated new formal role"):finish();return
	if "--source-curve" in OS.get_cmdline_user_args():
		var settings_file=FileAccess.open("user://rules.local.json",FileAccess.WRITE);settings_file.store_string('{ "initial_xp_curve":"interpreted_source","source_xp_numerator":1,"source_xp_denominator":20 }');settings_file.close()
	if not ck(await new_adventure(),"real role and native map"):finish();return
	var model=Ach.new()
	if not ck(model.prepare(ui.source) and model.rows.size()==461 and model.groups.size()==26,"actual original table 461 entries +26 headers; reward text source: "+model.why):finish();return
	if not ck(await await_records(["1","200"]),"welcome and actual local start level13 automatically complete after saved creation"):finish();return
	if not ck(disk().profile[Ach.KEY].records["1"].state=="ready" and disk().profile[Ach.KEY].records["200"].state=="ready" and Ach.points(disk().profile)==0 and not disk().profile[Ach.KEY].records.has("201") and not disk().profile[Ach.KEY].records.has("364"),"auto completion not auto reward; no future-level or unvisited-map grant"):finish();return
	# Use the genuine existing manual point mode before receiving an achievement point.
	var p=point_screen()
	if not ck(p!=null and p.live.ok,"actual character attribute allocation page"):finish();return
	p._mode_changed(1);p.advance.pressed.emit();p.advance.pressed.emit()
	if not ck(p.live.mode=="manual" and p.live.reserve==0 and p.live.achievement_points==0,"manual point mode set, no extra points before claim"):finish();return
	ui.enter_world(true);await process_frame
	var h=open_awards()
	if not ck(h!=null and h.claim_buttons.has("1") and h.claim_buttons.has("200") and not h.claim_buttons["1"].disabled,"actual world achievements entry shows the two ready original records"):finish();return
	var first=disk().duplicate(true)
	var lock=FileAccess.open(SLOT+".next",FileAccess.WRITE);lock.store_string("atomic lock");lock.close()
	h.claim_buttons["1"].pressed.emit()
	ck(Ach.points(ui.profile)==0 and disk()==first,"write failure cannot issue free point")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SLOT+".next"))
	h.claim_buttons["1"].pressed.emit();await process_frame
	if not ck(Ach.points(disk().profile)==1 and disk().profile[Ach.KEY].records["1"].state=="claimed" and ui.book.hero_training.status(ui.profile).reserve==1 and ui.book.hero_training.status(ui.profile).earned==1,"welcome original +1 freely assignable point actually vested in existing pool"):finish();return
	h.claim("1")
	ck(Ach.points(disk().profile)==1 and not h.claim_buttons.has("1"),"replay cannot grant second point")
	var startxp=int(ui.profile.xp);var lv=int(ui.profile.level)
	h.claim_buttons["200"].pressed.emit();await process_frame
	var after=disk().profile;var rec=after[Ach.KEY]
	if not ck(rec.records["200"].state=="claimed" and rec.records["200"].raw==30 and rec.records["200"].xp==2 and rec.remainder==400 and int(after.xp)==startxp+2 and after.level==lv and after.gold==0 and after.wins==0 and after.get("claimed",[]).is_empty(),"source 30 thousandths × actual local80; +2XP +0.4 banked; no battle/money/pet reward"):finish();return
	h.close()
	var before=Sim.new().setup(ui.book);before.start(ui.profile.duplicate(true),1)
	p=point_screen()
	if not ck(p!=null and p.live.reserve==1 and p.live.achievement_points==1,"manual existing point screen separately displays achievement point"):finish();return
	var rates=p.model.group[int(p.live.school)].rates[mini(int(p.live.level),int(p.model.rules.highest_verified_level))]
	var field=0
	for i in 5:
		if int(rates[i])>int(rates[field]):field=i
	p._bump(field,1);p.advance.pressed.emit();p.advance.pressed.emit()
	var stat=ui.book.hero_training.status(ui.profile)
	if not ck(stat.ok and stat.reserve==0 and stat.alloc[field]==1 and stat.achievement_points==1 and int(disk().profile.hero_training.achievement_points)==1,"exact earned point assigned through genuine existing controls and saved"):finish();return
	ui.enter_world(true);await process_frame
	if not ck(click("进入斗法") and ui.sim.units.hero1[["max_hp","max_mp","atk","def","spd"][field]]>=before.units.hero1[["max_hp","max_mp","atk","def","spd"][field]]+int(stat.bonus[field]) and stat.bonus[field]>0,"allocated point yields actual first-hero battle attribute"):finish();return
	if not ck(await auto_win() and click("返回地图"),"ordinary first victory authentic, no duplicate achievement issuance"):finish();return
	# Learn an actual school lesson with the existing earned silver, not an inserted fake known flag.
	if not ck(click("幻兽与装备") and click("装备与战利品"),"real school entry from bag"):finish();return
	ui.school_page();await process_frame
	var lesson=null
	for x in ui.body.find_children("*","VBoxContainer",true,false):
		if x.has_method("build_learning_action") and x.has_method("commit") and x.get("model")!=null:lesson=x;break
	if not ck(ui.screen=="school" and lesson!=null,"actual first-school training screen"):finish();return
	var key=""
	for id in lesson.model.rows:
		if lesson.model.check(ui.profile,id).ok:key=id;break
	if not ck(key!="" and lesson.has_method("lesson"),"real admitted and affordable original lesson"):finish();return
	lesson.lesson(key);preload("res://tests/school_ui_actions.gd").pay(ui);await process_frame;await process_frame
	if not ck(await await_records(["6"]),"real learned school lesson automatically completes original first-skill achievement"):finish();return
	ui.enter_world(true);await process_frame
	h=open_awards()
	if not ck(h!=null and h.claim_buttons.has("6"),"first-skill ready from actual learned source"):finish();return
	var gold=int(ui.profile.gold);var oldwin=int(ui.profile.wins);var oldxp=int(ui.profile.xp)
	h.claim_buttons["6"].pressed.emit();await process_frame
	after=disk().profile;rec=after[Ach.KEY]
	if not ck(rec.records["6"].xp==7 and rec.remainder==600 and after.gold==gold and after.wins==oldwin and int(after.xp)==oldxp+7,"source90 thousandths plus prior remainder, actual+7 and 0.6 retained; no extra battle rewards"):finish();return
	h.close()
	print("PERSON_ACHIEVEMENTS starting cold reload")
	var good=await reload_host()
	if not good:
		# Allow a slower real scanner, not a changed seed profile.
		var end=Time.get_ticks_msec()+95000
		while (ui.scan_result.is_empty() or ui.scanning!=null) and Time.get_ticks_msec()<end:await process_frame
		if ui.screen!="world":
			for b in ui.body.find_children("*","Button",true,false):
				if b.text.begins_with("进入地图") and not b.disabled and b.is_visible_in_tree():b.pressed.emit();break
		await process_frame;good=ui.screen=="world"
	if not ck(good and Ach.points(ui.profile)==1 and ui.book.hero_training.status(ui.profile).achievement_points==1 and ui.profile[Ach.KEY].records["6"].state=="claimed" and ui.profile[Ach.KEY].remainder==600,"cold restart exact reward receipts, no point reissue"):finish();return
	h=open_awards();h.selected("claimed")
	ck(h.claim_buttons.has("1") and h.claim_buttons["1"].disabled and h.claim_buttons["6"].disabled,"originally claimed row stays disabled in claimed category")
	# Derived totals ignore current source path for already issued receipts, but an ID changed in source cannot be claimed again.
	var changed=model.rows["1"].duplicate(true);changed.fp="0".repeat(64)
	ck(Ach.points(ui.profile)==1 and not model.can_claim(changed,Ach.ledger(ui.profile)),"vested old point retained, conflicting original row cannot issue again")
	measures={"native_curve":ui.profile.has("experience_curve_v1"),"first_level":lv,"original_rows":model.rows.size(),"groups":model.groups.size(),"points_awarded":1,"points_allocated":stat.alloc,"actual_battle_bonus":stat.bonus,"level_claim_xp":2,"skill_claim_xp":7,"fraction_remainder":600,"skill_id":key,"wins":ui.profile.wins,"silver":ui.profile.gold}
	finish()
