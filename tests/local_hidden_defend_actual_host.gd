extends "res://tests/immortal_arrays_actual_host.gd"
const Hidden=preload("res://game/local_hidden_defend.gd")
func finish():
	if failures.is_empty() and not result_log.has("final"):ck(false,"complete paid optional hidden course and real basic guard receipt")
	if is_instance_valid(ui):ui.free()
	print("HIDDEN_DEFEND_ACTUAL ",JSON.stringify({"passed":passed,"errors":failures,"proof":result_log,"home":OS.get_environment("HOME")}));quit(0 if failures.is_empty() else 1)
func guard_foe()->String:
	var until=Time.get_ticks_msec()+120000
	while ui.sim.result=="" and Time.get_ticks_msec()<until:
		ui.auto_t.stop();ui.automated=false
		if ui.battle_presentation_blocked():await process_frame;continue
		var s=ui.sim
		if s.actor=="hero1":
			var guarded=s.targets("attack").filter(func(uid):return s.units[uid].guard)
			if not guarded.is_empty():return guarded[0]
		# Explicit QA controls legal defend actions for both sides to make the
		# existing basic guard state observable. Never assign HP/actor/guard.
		var step=s.act("defend",s.actor)
		if not step.ok:return ""
		ui.handle_turn(step);ui.auto_t.stop();ui.automated=false
		await process_frame
	return ""
func run():
	root.size=Vector2i(1280,800);sid_=4;var h=OS.get_environment("HOME")
	if not ck(h.get_file().begins_with("kx-m77-hidden-actual-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and FileAccess.file_exists(SLOT),"isolated actual previous Zen player"):finish();return
	put("user://rules.local.json",{"initial_xp_curve":"flat","level_xp":80,"pet_level_xp":80,"reward_xp":80,"reward_gold":1000})
	put("user://presentation.local.json",{"mode":"fast"})
	put(Yuan.OVERRIDE,{"level_xp":1,"hp":5000,"atk":600,"def":300})
	put(Hidden.OVER,{})
	if not ck(await start_host(),"actual source cold strict Zen"):finish();return
	var initial=disk().profile;result_log.start_sha=FileAccess.get_sha256(SLOT)
	if not ck(initial.created_role.school_id==4 and initial.level>=70 and int(initial.martial_lessons.known.get(Hidden.ID,0))==0 and click("本门修习"),"genuine eligible old Zen source character, not yet learned"):finish();return
	var pg=panel_()
	if not ck(pg.model.rows[Hidden.ID].source_costs==[2000000,0,0] and not pg.model.check(initial,Hidden.ID).ok and pg.model.rank_row(Hidden.ID,1).is_empty() and click("防御破坏") and pg.btn.disabled and not pg.board_nodes.has(Hidden.ID),"actual original hidden source reference, strict default disabled no fabricated slot"):finish();return
	if not ck(click("返回探索") and click("进入斗法") and await finish_normal() and click("返回地图"),"one actual ordinary battle earns isolated local silver"):finish();return
	var earned=disk().profile
	if not ck(earned.wins==initial.wins+1 and earned.claimed.size()==initial.claimed.size()+1 and earned.gold>=initial.gold+1000,"actual unique ordinary reward local +1000 silver, not written balance"):finish();return
	result_log.funding={"before":initial.gold,"after":earned.gold,"ordinary_ticket":earned.claimed[-1],"raw_money":2000000,"local_fee":500}
	put(Hidden.OVER,{"mode":"local_basic_defend","local_learning_fee":500,"guard_bypass_pct":100})
	if not ck(click("本门修习") and panel_().model.rank_row(Hidden.ID,1).local_mode=="local_basic_defend","actual explicit optional local course and original level"):finish();return
	var page=panel_()
	if not ck(enroll(page,Hidden.ID,1) and disk().profile.gold==earned.gold-500 and disk().profile.wins==earned.wins and disk().profile.martial_lessons.known[Hidden.ID]==1 and not page.model.check(disk().profile,Hidden.ID).ok,"real one local paid fee500 (original Money2m separate), no repeated charge"):finish();return
	grade_save("m77-hidden-paid")
	if not ck(click("返回探索") and await reload_host() and click("进入斗法"),"actual paid hidden source cold ordinary battle"):finish();return
	var s=ui.sim;var u=s.units.hero1
	if not ck(u.has(Hidden.KEY) and Hidden.ID not in u.skills and s._skill(Hidden.ID).is_empty() and s.targets(Hidden.ID).is_empty(),"real only owner proof, no active skill"):finish();return
	var target=await guard_foe()
	if not ck(target!="" and s.units[target].guard and s.actor=="hero1","actual legitimate enemy defend QA scheduling, no assigned HP or guard"):finish();return
	var verified=false
	for i in 3:
		var snap=s.snapshot();var z=await actual_cmd("attack",target);ui.auto_t.stop();ui.automated=false
		var tagged=z.get("events",[]).filter(func(e):return e.has("local_guard_break"))
		if not ck(z.get("ok",false) and not z.events.any(func(e):return e.kind=="cast" and e.skill==Hidden.ID),"actual normal command, never active original residual art"):finish();return
		if tagged.size()==1:
			var evt=tagged[0];var r=evt.local_guard_break
			if not ck(evt.kind=="damage" and evt.skill=="attack" and evt.actor=="hero1" and evt.target==target and evt.amount>0 and r.id==Hidden.ID and r.source_body==u.source_appearance and r.target_body==s.units[target].source_appearance and r.original_basic_guard_factor==.5 and r.local_basic_guard_factor==1. and r.with_local_basic_guard>=r.with_original_basic_guard and r.source_school==4,"actual same-body normal attack bypasses only native basic action multiplier; real landed receipt"):finish();return
			actions_actual.append({"snapshot":snap,"events":z.events.duplicate(true),"after":s.snapshot()});verified=true;result_log.ordinary_guard=evt;break
		if not ck(z.events.any(func(e):return e.kind=="evade" and e.get("incoming_skill")=="attack"),"if actual native evasion, no mark or extra damage"):finish();return
		target=await guard_foe()
		if target=="":break
	if not ck(verified and await finish_normal() and click("返回地图") and disk().profile.wins==earned.wins+1,"actual paid owner ordinary guard attack and unique normal settlement"):finish();return
	var f=FileAccess.open("user://m77-hidden-receipts.json",FileAccess.WRITE);f.store_string(JSON.stringify(actions_actual,"",true));f.close()
	var sha=FileAccess.get_sha256(SLOT)
	put(Hidden.OVER,{})
	if not ck(await reload_host() and click("本门修习"),"actual cold strict restore"):finish();return
	pg=panel_();var after=disk().profile
	if not ck(after.martial_lessons.known[Hidden.ID]==1 and pg.model.current_row(ui.profile,Hidden.ID).is_empty() and not pg.model.check(ui.profile,Hidden.ID).ok and FileAccess.get_sha256(SLOT)==sha,"strict restore removes effect but paid record and gold unchanged"):finish();return
	result_log.final={"hero":after.level,"wins":after.wins,"gold":after.gold,"sha":sha,"receipt_sha":FileAccess.get_sha256("user://m77-hidden-receipts.json")}
	finish()
