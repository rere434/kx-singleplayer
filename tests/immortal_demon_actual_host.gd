extends "res://tests/immortal_damage_actual_host.gd"
const Demon=preload("res://game/school_immortal_demon.gd")
var lifetimes=[]
func finish():
	if failures.is_empty() and not result_log.has("final"):ck(false,"all requested true paid endpoints and strict cold restore")
	if is_instance_valid(ui):ui.free()
	print("IMMORTAL_DEMON_ACTUAL ",JSON.stringify({"passed":passed,"errors":failures,"ranks":out,"proof":result_log,"home":OS.get_environment("HOME")}));quit(0 if failures.is_empty() else 1)
func prereqs()->bool:
	if not ck(click("本门修习"),"actual original prerequisite school page"):return false
	var page=panel_()
	if not ck(page!=null,"actual school panel"):return false
	for id in ["600008","600005","600007"]:
		var learned=page.model.read(ui.profile).known
		if learned.has(id):continue
		if not ck(enroll(page,id,1),"actual paid original prerequisite "+id):return false
	var p=disk().profile
	if not ck(p.martial_lessons.known["600007"]==1 and page.model.rank_row(Demon.ID,12).level==200 and (not page.model.check(p,Demon.ID).ok if Authority.effective_status(p).get("rank",0)<18 else true),"authentic prior study and exact gate; no early ascent"):return false
	return ck(click("返回探索"),"actual return after prerequisite tuition")
func save_demon_receipts():
	var f=FileAccess.open("user://m74-action-receipts.json",FileAccess.WRITE);f.store_string(JSON.stringify(actions_actual,"",true));f.close()
	var y=FileAccess.open("user://m74-lifetimes.json",FileAccess.WRITE);y.store_string(JSON.stringify(lifetimes,"",true));y.close()
func win_exact()->bool:
	# After observing the actual state, allow ordinary attacks rather than
	# re-casting an additional god-power spell in the endpoint test.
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
	var claim_deadline=Time.get_ticks_msec()+30000
	while not ui.sim.battle_id in disk().profile.claimed and Time.get_ticks_msec()<claim_deadline:
		await process_frame;ui.refresh_battle()
	return ui.sim.result=="win" and ui.sim.battle_id in disk().profile.claimed
func use_demon(grade:int)->bool:
	var prior=disk().profile;var previous=GP.ledger(prior,GP.authority(prior,ui.source))
	if not ck(click("进入斗法") and await yuan_turn(),"real ordinary battle and actual owner turn"):return false
	ui.auto_t.stop();ui.automated=false
	if not ck(await charge_to(500),"actual earned GP balance"):return false
	var s=ui.sim;var u=s.units.hero1;var sk=s._skill(Demon.ID)
	if not ck(sk.rank==grade and sk.source_mode=="actual_5670" and s.targets(Demon.ID)==["hero1"],"actual paid original version and self only"):return false
	var pre=s.snapshot();var atk=int(u.atk);var spd=int(u.spd);var def=int(u.def);var mana=int(u.mp);var gp0=int(u.god_power)
	var z=await actual_cmd(Demon.ID,"hero1");ui.auto_t.stop();ui.automated=false
	record_action(pre,z,Demon.ID);save_demon_receipts()
	var casts=z.events.filter(func(e):return e.kind=="cast" and e.skill==Demon.ID);var buffs=z.events.filter(func(e):return e.kind=="buff" and e.skill==Demon.ID);var st=Demon.state(u)
	var ds=Demon.stats_for(grade)
	if not ck(z.ok and casts.size()==1 and buffs.size()==1 and casts[0].mp_before==mana and casts[0].mp_after==mana-200 and casts[0].gp_before==gp0 and casts[0].gp_after==gp0-500 and buffs[0].rank==grade and buffs[0].source_body==u.source_appearance and buffs[0].target_body==u.source_appearance and buffs[0].compound_stats==ds and buffs[0].source_status_group=="demon_continue2" and buffs[0].source_event_group=="NULL" and not z.events.any(func(e):return e.kind=="damage" and e.skill==Demon.ID),"actual original exact 200MP/500GP and same-owner compound status, no fake hurt"):return false
	if not ck(st.turns==4 and int(u.atk)==atk+roundi(atk*ds.atk_pct*.01) and int(u.spd)==spd+roundi(spd*ds.spd_pct*.01) and int(u.def)==def,"actual source fixed4, same-body attack and speed increase only"):return false
	var turns=0;var until=Time.get_ticks_msec()+150000
	while not Demon.state(u).is_empty() and s.result=="" and Time.get_ticks_msec()<until:
		ui.auto_t.stop();ui.automated=false
		if ui.battle_presentation_blocked():await process_frame;continue
		# Explicit QA scheduling of legal DEFEND commands on both sides. No
		# damage, HP, initiative, actor, stat or duration assignments.
		var before=s.snapshot();var actor=s.actor;var age_before=int(Demon.state(u).get("turns",0))
		var step=s.act("defend",actor)
		if not step.ok:return false
		ui.handle_turn(step);ui.auto_t.stop();ui.automated=false
		var age_after=int(Demon.state(u).get("turns",0))
		var action={ "rank":grade,"snapshot":before,"events":step.events.duplicate(true),"after":s.snapshot(),"actor":actor,"turns_before":age_before,"turns_after":age_after}
		lifetimes.append(action);save_demon_receipts()
		if actor=="hero1":
			turns+=1
			if not ck(age_after==age_before-1,"one real owner action ages original state once"):return false
		else:
			if not ck(age_after==age_before,"other true recipient's action does not age owner's compound state"):return false
		await process_frame
	if not ck(turns==4 and Demon.state(u).is_empty() and int(u.atk)==atk and int(u.def)==def and int(u.spd)==spd,"four actual owner actions expire and restore both bases"):return false
	result_log["cast_"+str(grade)]={"gp_before":gp0,"gp_after":gp0-500,"mp":200,"atk":atk,"after_atk":buffs[0].after_atk,"spd":spd,"after_spd":buffs[0].after_spd,"turns":turns,"QA_legal_defends_both_sides":true}
	if not ck(await win_exact() and click("返回地图") and int(disk().profile.wins)==int(prior.wins)+1,"actual unique normal win persists"):return false
	var p=disk().profile;var gp1=GP.ledger(p,GP.authority(p,ui.source))
	return ck(gp1.spent==previous.spent+500,"only actual one 500GP endpoint spent in normal settled battle")
func run():
	root.size=Vector2i(1280,800);sid_=6;stage_limit=18;var h=OS.get_environment("HOME")
	if not ck(h.get_file().begins_with("kx-m74-demon-actual-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and FileAccess.file_exists(SLOT),"isolated genuine new growth profile"):finish();return
	put("user://rules.local.json",{"initial_xp_curve":"flat","level_xp":1,"pet_level_xp":80,"reward_xp":80,"reward_gold":72})
	put("user://presentation.local.json",{"mode":"fast"})
	put(Yuan.OVERRIDE,{"level_xp":1,"hp":5000,"atk":600,"def":300})
	put(Credit.OVER,{"local_contribution_per_ordinary_win":100});put(GP.OVER,{"recovery_per_action":100})
	put(Demon.OVER,{"source_mode":"actual_5670"})
	put(Higher.OVER,{"allow_local":true,"repeat_same_day":true,"collect_slots":6,"exchange_route":"historical_banner","trial_slots_base":2,"hp_base":600,"hp_step":50,"atk_base":100,"atk_step":8,"def_base":50,"def_step":6})
	if not ck(await start_host(),"cold genuine independent-cap player"):finish();return
	var p=disk().profile;result_log.start_sha=FileAccess.get_sha256(SLOT)
	var resume="--resume" in OS.get_cmdline_user_args();var resume_I="--resume-paid-I" in OS.get_cmdline_user_args();var resume_12="--resume-paid-XII" in OS.get_cmdline_user_args()
	if not ck(p.created_role.school_id==6 and p.level==250 and int(p.wins)>=6 and Yuan.status(p).data.level>=130,"genuine prior new ordinary growth with exact level250"):finish();return
	if not (resume_I or resume_12):
		if not resume and not ck(int(p.wins)==6 and Yuan.status(p).data.level==130 and not Authority.effective_status(p).ok and not p.has("martial_lessons"),"genuine fresh level-cap seed, no donated ascent or known skills"):finish();return
		if not await prereqs():finish();return
		if not await prepare() or not await advance_ranks():finish();return
		if not await funded():finish();return
		if not ck(click("本门修习"),"actual source Demon tuition tree"):finish();return
		var pg=panel_();var old=disk().profile;var credit=Credit.balance(Credit.ledger(old))
		if not ck(pg.model.rank_row(Demon.ID,1).required_god_rank==18 and enroll(pg,Demon.ID,1) and Credit.balance(Credit.ledger(disk().profile))==credit-180,"actual rank18 and 180 earned original contribution, no bestowed skill"):finish();return
		grade_save("m74-paid-I")
		if not ck(click("返回探索"),"actual tuition return"):finish();return
	else:
		if not ck(Authority.effective_status(p,ui.source).rank==18 and p.martial_lessons.known[Demon.ID]==(12 if resume_12 else 1),"retain actual already paid endpoint"):finish();return
	if not resume_12:
		if not await use_demon(1):finish();return
		if gp(disk().profile)<500 and not await funded():finish();return
		if not ck(click("本门修习"),"actual upper-grade purchase tree"):finish();return
		var pg=panel_()
		for n in range(2,13):
			if not ck(enroll(pg,Demon.ID,n),"actual paid original upper grade "+str(n)):finish();return
		grade_save("m74-paid-XII")
		if not ck(click("返回探索") and await reload_host(),"actual paid rank XII cold reload"):finish();return
	if not await use_demon(12):finish();return
	var sha=FileAccess.get_sha256(SLOT);put(Demon.OVER,{})
	if not ck(await reload_host() and click("本门修习"),"cold restore original strict lock"):finish();return
	var pg=panel_()
	if not ck(pg.model.read(ui.profile).known[Demon.ID]==12 and pg.model.current_row(ui.profile,Demon.ID).is_empty() and pg.model.rank_row(Demon.ID,12).is_empty() and not pg.model.check(ui.profile,Demon.ID).ok and FileAccess.get_sha256(SLOT)==sha,"actual paid original XII preserved byte-for-byte but strict not playable"):finish();return
	result_log.final={"rank":Authority.effective_status(disk().profile).rank,"hero":disk().profile.level,"yuan":Yuan.status(disk().profile).data.level,"wins":disk().profile.wins,"gold":disk().profile.gold,"gp":gp(disk().profile),"sha":sha};finish()
