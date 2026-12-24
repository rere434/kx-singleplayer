extends "res://tests/school_family_wind_host.gd"
const DR=preload("res://game/shura_curse_poison_ranks.gd")
const BS=preload("res://game/school_support.gd")
func finish():
	if is_instance_valid(ui):ui.free()
	print("SHURA_DOT_GRADES_ACTUAL ",JSON.stringify({"passed":passed,"errors":failures,"proof":result_log,"home":OS.get_environment("HOME")}));quit(0 if failures.is_empty() else 1)
func use_rank(id:String)->bool:
	if not ck(click("进入斗法") and await yuan_turn(),"actual ordinary source encounter and owner turn "+id):return false
	var s=ui.sim;ui.auto_t.stop();var u=s.units.hero1;var sk=s._skill(id);var legal=s.targets(id)
	if not ck(sk.rank==12 and sk.cost==DR.COST[id][11] and not legal.is_empty(),"cold actual XII source "+id):return false
	var target=legal.back();var mp=u.mp;var pet_mp=int(s.units.pet1.mp)
	var r=await actual_cmd(id,target);ui.auto_t.stop()
	var cast=r.get("events",[]).filter(func(e):return e.kind=="cast" and e.skill==id);var accepted=r.get("events",[]).filter(func(e):return e.kind=="debuff" and e.skill==id)
	if not ck(r.ok and cast.size()==1 and cast[0].rank==12 and mp-u.mp==sk.cost and not accepted.is_empty() and accepted.all(func(e):return e.rank==12 and e.attempt_rank==12 and e.target_body==s.units[e.target].source_appearance),"actual XII-tier active success receipts and exact original fee "+id):return false
	var data={"cast":cast[0],"accepted":accepted,"actual_count":accepted.size()}
	if id==DR.CURSE:
		if not ck(accepted.size()==mini(5,legal.size()) and accepted.all(func(e):return e.target in cast[0].curse_targets and e.percent==25 and e.amount==5),"actual 140 MP, +25% curse and default guide time five"):return false
	else:
		var initial=r.events.filter(func(e):return e.kind=="damage" and e.skill==id and e.phase=="initial")
		if not ck(initial.size()==cast[0].target_count and initial.all(func(e):return e.rank==12 and e.target in cast[0].poison_targets and e.target_body==s.units[e.target].source_appearance and e.actor==("pet1" if id==DR.SWARM else "hero1")) and pet_mp==int(s.units.pet1.mp),"actual one first loss per actual actor/target"):return false
		var tick_events=r.events.filter(func(e):return e.kind=="damage" and e.skill==id and e.phase=="tick")
		var deadline=Time.get_ticks_msec()+90000
		while tick_events.is_empty() and s.result=="" and Time.get_ticks_msec()<deadline:
			ui.auto_t.stop()
			if ui.battle_presentation_blocked():await process_frame;continue
			var cmd=s.act("defend",s.actor)
			if not cmd.ok:break
			tick_events.append_array(cmd.events.filter(func(e):return e.kind=="damage" and e.skill==id and e.phase=="tick"))
			ui.handle_turn(cmd);ui.auto_t.stop();await process_frame
		if not ck(not tick_events.is_empty() and tick_events.all(func(e):return e.rank==12 and e.target in cast[0].poison_targets and e.source_event_group=="NULL" and e.target_body==s.units[e.target].source_appearance),"actual original-source tagged victim-turn poison damage, no invented event"):return false
		data.initial=initial;data.actual_ticks=tick_events
	result_log[id]=data
	return ck(await real_finish() and click("返回地图"),"actual victory and once-only settlement "+id)
func start_host()->bool:
	# Source scanning can be slower under concurrent cloud load. This test
	# still observes the actual UI and never assigns scan success.
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui)
	var until=Time.get_ticks_msec()+300000
	while ui.scan_result.is_empty() and Time.get_ticks_msec()<until:await process_frame
	if not ui.scan_result.get("ok",false) or ui.sim==null or ui.block_save:return false
	for btn_ in ui.body.find_children("*","Button",true,false):
		if (btn_.text.begins_with("进入地图") or btn_.text.begins_with("以示范队进图")) and not btn_.disabled and btn_.is_visible_in_tree():
			btn_.pressed.emit();await process_frame;await process_frame
			return ui.screen=="world" and is_instance_valid(ui.map_picker)
	return false
func run():
	root.size=Vector2i(1280,800);sid_=3;var h=OS.get_environment("HOME")
	if not ck(h.get_file().begins_with("kx-m61-shura-dot-host-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and FileAccess.file_exists(SLOT),"isolated genuine same-school previous learned slot"):finish();return
	put("user://rules.local.json",{"initial_xp_curve":"flat","level_xp":1,"pet_level_xp":1})
	if not ck(await start_host(),"true source cold host"):finish();return
	var p=disk().profile;result_log.start_sha=FileAccess.get_sha256(SLOT)
	if not ck(p.created_role.school_id==3 and p.level>=180 and p.wins>=12 and DR.IDS.all(func(id):return p.martial_lessons.known.get(id)==1) and click("本门修习"),"all three already genuinely learned I in earlier actual field; no repeated purchase"):finish();return
	var pg=panel_();var before=disk().profile.gold
	for id in DR.IDS:
		for n in range(2,13):
			if not ck(enroll(pg,id,n),"actual bought and saved "+id+":"+str(n)):finish();return
	if not ck(pg.btn.disabled and click("返回探索") and await reload_host() and DR.IDS.all(func(id):return disk().profile.martial_lessons.known[id]==12),"actual paid all XII and cold source read"):finish();return
	result_log.spent=before-disk().profile.gold
	grade_save("m61-shura-actual-paid-XII")
	for id in DR.IDS:
		if not await use_rank(id):finish();return
	result_log.final={"wins":ui.profile.wins,"level":ui.profile.level,"silver":ui.profile.gold};finish()
