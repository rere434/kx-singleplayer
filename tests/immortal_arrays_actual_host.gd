extends "res://tests/immortal_damage_actual_host.gd"
const Source=preload("res://game/school_immortal_arrays.gd")
const ArrayRules=preload("res://game/school_shushan_arrays.gd")
const Office=preload("res://game/pet_offices.gd")
const ARR_IDS=["100022","100024","100023","100025"]
var old_uid=""
var old_hero=0
func finish():
	if failures.is_empty() and not result_log.has("final"):ck(false,"all genuine four immortal arrays and strict cold restore")
	if is_instance_valid(ui):ui.free()
	print("IMMORTAL_ARRAYS_ACTUAL ",JSON.stringify({"passed":passed,"errors":failures,"ranks":out,"proof":result_log,"home":OS.get_environment("HOME")}));quit(0 if failures.is_empty() else 1)
func save_arrays():
	var f=FileAccess.open("user://m75-action-receipts.json",FileAccess.WRITE);f.store_string(JSON.stringify(actions_actual,"",true));f.close()
func origin_win()->bool:
	# Unlike an animation/result alone, an ordinary victory must actually
	# settle this ticket before another real practice can count. Special
	# trial battles deliberately have no ordinary ticket.
	var before=disk().profile
	if not await super.origin_win():return false
	if ui.sim.battle_id=="":return true
	var ticket=ui.sim.battle_id;var until=Time.get_ticks_msec()+15000
	while not ticket in disk().profile.claimed and Time.get_ticks_msec()<until:
		await process_frame;ui.refresh_battle()
	var after=disk().profile
	if not ck(ticket in after.claimed,"actual ordinary victory was atomically settled, not just shown"):return false
	if ticket in before.claimed:return ck(after.wins==before.wins and after.gold==before.gold,"already settled actual ticket not duplicated")
	if not ck(after.wins==before.wins+1 and after.claimed.size()==before.claimed.size()+1 and after.gold>=int(before.gold)+72 and after.level==before.level and after.xp==before.xp,"one actual +1 win, silver, and old above-cap level/XP preserved"):return false
	if ui.sim.snapshot().get("yuanying",{}).get("active")=="yuan":
		var lo=Yuan.status(before).data;var hi=Yuan.status(after).data;var cap=Yuan.level_cap(before,ui.source)
		return ck((hi.level>lo.level or hi.xp>lo.xp) if lo.level<cap else hi.level==lo.level and hi.xp==lo.xp,"actual Yuan-active award advances when below cap, and preserves when capped")
	return true
func fund_all()->bool:
	for i in 12:
		var p=disk().profile;var l=Credit.ledger(p)
		if not l.is_empty() and Credit.balance(l)>=720 and gp(p)>=600:return true
		if not ck(click("进入斗法") and await yuan_turn() and await charge_to(600) and await real_finish() and click("返回地图"),"actual ordinary wins earn 4 independent 180 contribution fees"):return false
	return false
func wait_owner()->bool:
	ui.auto_t.stop();ui.automated=false
	var until=Time.get_ticks_msec()+90000
	while ui.sim.result=="" and Time.get_ticks_msec()<until:
		ui.auto_t.stop();ui.automated=false
		if ui.battle_presentation_blocked():await process_frame;continue
		var s=ui.sim
		if s.actor=="hero1":return true
		# Natural enemy AI, genuine allies choose lawful guard to observe
		# several arrays without defeating the foe before a later selection.
		var z=s.auto_step() if s.units[s.actor].side=="enemy" else s.act("defend",s.actor)
		if not z.get("ok",false):return false
		ui.handle_turn(z);ui.auto_t.stop();ui.automated=false;await process_frame
	return false
func finish_normal()->bool:
	var until=Time.get_ticks_msec()+150000
	while ui.sim.result=="" and Time.get_ticks_msec()<until:
		ui.auto_t.stop();ui.automated=false
		if ui.battle_presentation_blocked():await process_frame;continue
		var s=ui.sim;var z={}
		if s.actor=="hero1":
			var legal=s.targets("attack")
			if not legal.is_empty():z=s.act("attack",legal[0])
		else:z=s.auto_step()
		if not z.get("ok",false):return false
		ui.handle_turn(z);ui.auto_t.stop();ui.automated=false;await process_frame
	while ui.battle_presentation_blocked() and Time.get_ticks_msec()<until:await process_frame
	ui.refresh_battle()
	var t=Time.get_ticks_msec()+30000
	while not ui.sim.battle_id in disk().profile.claimed and Time.get_ticks_msec()<t:await process_frame;ui.refresh_battle()
	return ui.sim.result=="win" and ui.sim.battle_id in disk().profile.claimed
func use_arrays(grade:int)->bool:
	var before=disk().profile;var ledger=GP.ledger(before,GP.authority(before,ui.source))
	if not ck(click("进入斗法") and await wait_owner(),"actual ordinary map battle and self owner"):return false
	var s=ui.sim;var u=s.units.hero1;var officer=ArrayRules.office(u)
	if not ck(not officer.is_empty() and officer.uid==old_uid and officer.stars==21 and u.god_rank==16,"actual earlier self-earned 21-star reserve, exact held 111 UID, true rank16"):return false
	var casts_summary=[]
	for id in ARR_IDS:
		if not ck(await wait_owner(),"actual selected owner's natural turn "+id):return false
		var sk=s._skill(id);var q=Source.FACT[id];var legal=s.targets(id)
		if not ck(sk.rank==grade and int(u.mp)>=sk.cost and int(u.god_power)>=sk.gp_cost and not legal.is_empty() and legal.has("hero1"),"actual paid original rank/real GP/real live allies "+id):return false
		var pre=s.snapshot();var old_mp=int(u.mp);var old_gp=int(u.god_power);var old_state={}
		for uid in legal:old_state[uid]=s.units[uid].get("formation_state",{}).duplicate(true)
		var z=await actual_cmd(id,"hero1");ui.auto_t.stop();ui.automated=false
		record_action(pre,z,id);save_arrays()
		var c=z.get("events",[]).filter(func(e):return e.kind=="cast" and e.skill==id);var b=z.get("events",[]).filter(func(e):return e.kind=="buff" and e.skill==id)
		if not ck(z.ok and c.size()==1 and c[0].rank==grade and c[0].source_mode==sk.source_mode and c[0].learned_immortal==true and c[0].office_required==q.office and c[0].office_uid==(old_uid if q.office else "") and c[0].office_stars==(21 if q.office else 0) and c[0].gp_before==old_gp and c[0].gp_after==old_gp-int(sk.gp_cost) and c[0].mp_before==old_mp and c[0].mp_after==old_mp-int(sk.cost) and c[0].array_targets==legal and b.size()==legal.size(),"real original source costs and each ally receipt "+id):return false
		for e in b:
			var v=s.units[e.target];var sc=Source.scope(id,grade,e.target);var active=ArrayRules.active(v)
			if not ck(not active.is_empty() and active.serial==c[0].formation_serial and active.rank==grade and active.source_mode==sk.source_mode and active.target_body==v.source_appearance and sc.keys().all(func(k):return e.get(k)==sc[k] and active.get(k)==sc[k]) and e.source_status_group=="noconfirm074" and e.source_event_group=="NULL","actual different body, row, grade and stored array values "+id+"/"+e.target):return false
			if not old_state[e.target].is_empty():
				if not ck(e.previous_id==old_state[e.target].skill and active.serial!=old_state[e.target].serial,"actual replacement not layered"):return false
		if not ck(not z.events.any(func(e):return e.kind=="damage" and e.skill==id) and c[0].first_turn_remaining.is_empty(),"no invented hit, first-strike or counter effect "+id):return false
		casts_summary.append({"id":id,"rank":grade,"gp":[old_gp,old_gp-int(sk.gp_cost)],"mp":[old_mp,old_mp-int(sk.cost)],"covered":b.map(func(e):return {"seat":e.target,"out":e.out_pct,"incoming":e.in_pct,"speed":e.speed_pct,"before_speed":e.before_speed,"after_speed":e.after_speed})})
	result_log["casts_"+str(grade)]=casts_summary
	if not ck(await finish_normal() and click("返回地图"),"actual normal win with no extra immortal GP cast"):return false
	var after=disk().profile;var l=GP.ledger(after,GP.authority(after,ui.source))
	return ck(after.wins==before.wins+1 and l.spent==ledger.spent+600,"actual unique settled four original skill costs, 600GP total")
func run():
	root.size=Vector2i(1280,800);sid_=1;stage_limit=16;var h=OS.get_environment("HOME")
	if not ck(h.get_file().begins_with("kx-m75-arrays-actual-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and FileAccess.file_exists(SLOT),"independent genuine M72 earned reserve and school"):finish();return
	put("user://rules.local.json",{"initial_xp_curve":"flat","level_xp":100,"pet_level_xp":80,"reward_xp":80,"reward_gold":72})
	put("user://presentation.local.json",{"mode":"fast"})
	put(Yuan.OVERRIDE,{"level_xp":1,"hp":5000,"atk":600,"def":300})
	put(Credit.OVER,{"local_contribution_per_ordinary_win":100});put(GP.OVER,{"recovery_per_action":100})
	put(Source.OVER,{"lingxiao_mode":"actual_5670"})
	put(Higher.OVER,{"allow_local":true,"repeat_same_day":true,"collect_slots":6,"exchange_route":"historical_banner","trial_slots_base":2,"hp_base":600,"hp_step":50,"atk_base":100,"atk_step":8,"def_base":50,"def_step":6})
	if not ck(await start_host(),"cold earlier earned and actually appointed player"):finish();return
	var p=disk().profile;result_log.start_sha=FileAccess.get_sha256(SLOT);old_hero=int(p.level)
	old_uid=str(p.get(Office.KEY,{}).get("roles",{}).get("111",{}).get("uid",""))
	var resume_I="--resume-paid-I" in OS.get_cmdline_user_args();var resume_12="--resume-paid-XII" in OS.get_cmdline_user_args()
	if not ck(p.created_role.school_id==1 and p.level>=130 and p.martial_lessons.known.get("100705")==12 and not old_uid.is_empty(),"original already earned old school and actual appointment; no donated star"):finish();return
	if not (resume_I or resume_12):
		if not await prepare() or not await advance_ranks() or not await fund_all():finish();return
		if not ck(click("本门修习"),"actual original immortal formation page"):finish();return
		var page=panel_()
		for id in ARR_IDS:
			var prior=disk().profile;var existing=int(prior.martial_lessons.known.get(id,0))
			if existing==1:continue
			var credit=Credit.balance(Credit.ledger(prior))
			if not ck(existing==0 and enroll(page,id,1) and Credit.balance(Credit.ledger(disk().profile))==credit-180,"actual four independent 180 contribution lessons "+id):finish();return
		grade_save("m75-paid-I")
		if not ck(click("返回探索"),"actual return after four paid I"):finish();return
	else:
		if not ck(Authority.effective_status(p,ui.source).rank==16 and ARR_IDS.all(func(id):return p.martial_lessons.known.get(id,0)==(12 if resume_12 else 1)),"retain genuine already paid rank and all four learned grades"):finish();return
	if not resume_12:
		if not await use_arrays(1):finish();return
		if not ck(click("本门修习"),"actual original upper-grade confirmation tree"):finish();return
		var page=panel_()
		for id in ARR_IDS:
			for n in range(2,13):
				if not ck(enroll(page,id,n),"actual real upper grade "+id+":"+str(n)):finish();return
		grade_save("m75-paid-XII")
		if not ck(click("返回探索") and await reload_host(),"actual all four XII cold reload"):finish();return
	if not await use_arrays(12):finish();return
	var sha=FileAccess.get_sha256(SLOT)
	put(Source.OVER,{"lingxiao_mode":"historical_guide"})
	if not ck(await reload_host() and click("本门修习"),"actual historical missing rank19 not borrowed"):finish();return
	var m=panel_().model
	if not ck(m.read(ui.profile).known["100023"]==12 and m.rank_row("100023",12).required_god_rank==19 and m.current_row(ui.profile,"100023").is_empty() and not m.check(ui.profile,"100023").ok,"historical version requires actual 19, preserves paid XII"):finish();return
	put(Source.OVER,{})
	if not ck(await reload_host() and click("本门修习"),"restore strict source conflict on cold player"):finish();return
	m=panel_().model
	var after=disk().profile
	if not ck(m.read(ui.profile).known["100023"]==12 and m.rank_row("100023",12).is_empty() and m.current_row(ui.profile,"100023").is_empty() and ARR_IDS.filter(func(id):return id!="100023").all(func(id):return m.current_row(ui.profile,id).rank==12) and FileAccess.get_sha256(SLOT)==sha and str(after[Office.KEY].roles["111"].uid)==old_uid and int(after.level)>=old_hero,"strict only Lingxiao locked, three original arrays remain valid, actual previous level and office unchanged"):finish();return
	result_log.final={"hero":after.level,"rank":Authority.effective_status(after,ui.source).rank,"yuan":Yuan.status(after).data.level,"wins":after.wins,"gold":after.gold,"gp":gp(after),"sha":sha,"office_same_uid":true};finish()
