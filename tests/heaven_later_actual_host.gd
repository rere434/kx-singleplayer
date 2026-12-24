extends "res://tests/heaven_actual_host.gd"
const Later=preload("res://game/heaven_progress_record.gd")
var stage_results=[]
var active_waves=[]
var end_rank=24
func finish():
	if failures.is_empty() and not result_log.has("final"):ck(false,"all requested genuinely earned later heaven stages and cold final")
	if is_instance_valid(ui):ui.free()
	print("HEAVEN_LATER_ACTUAL ",JSON.stringify({"passed":passed,"errors":failures,"proof":result_log,"stages":stage_results,"home":OS.get_environment("HOME")}));quit(0 if failures.is_empty() else 1)
func later_view():return ui.body.find_child("HeavenLaterPage",true,false)
func enter_later()->bool:
	if ui.screen=="world" and not await enter_heaven():return false
	if ui.screen=="heaven_ascension" and not click("下一阶天仙晋升"):return false
	await process_frame;await process_frame
	return ui.screen=="heaven_later" and is_instance_valid(later_view())
func choose_later(label:String,expect:String="heaven_later")->bool:
	var page=later_view()
	if not is_instance_valid(page) or not click(label):return false
	if page.confirm.visible:page.confirm.get_ok_button().pressed.emit()
	await process_frame;await process_frame
	return ui.screen==expect
func pay_later(target:int)->bool:
	var before=disk().profile;var prior=Credit.ledger(before);var wallet=Mall.ledger(before);var model=later_view().model
	if not ck(model.context(before).target.rank==target and model.token.preview(before,"guide_contribution").ok and not model.token.preview(before,"source_spirit").ok and not before.has(Later.CURRENT),"actual next source guide200 only and no prior current disk"):return false
	if not ck(await choose_later("师门兑换天仙渡劫盘（官网200贡献）"),"actual explicit NPC price 200 and real confirmation"):return false
	var after=disk().profile;var cost=Credit.ledger(after);var record=after.get(Later.CURRENT,{})
	if not ck(record.get("target")==target and record.get("phase")=="token" and record.purchase.item==Later.TOKEN and record.purchase.price==200 and record.purchase.currency=="guide_contribution" and cost.spent==prior.spent+200 and cost.earned==prior.earned and Mall.ledger(after)==wallet and Later.amount(after)==Later.amount(before)+1 and Authority.effective_status(after,ui.source).rank==target-1 and after.wins==before.wins and after.gold==before.gold and after[HeavenRec.KEY]==before[HeavenRec.KEY] and not later_view().model.token.preview(ui.profile,"guide_contribution").ok,"actual one unique same-owner guide200 next item, no Spirit, rank or repeat"):return false
	grade_save("m79-rank"+str(target)+"-paid")
	result_log["payment_"+str(target)]={"before":Credit.balance(prior),"after":Credit.balance(cost),"paid":200,"uid":record.purchase.uid,"sha":FileAccess.get_sha256(SLOT)}
	return true
func use_later_token(target:int)->bool:
	var before=disk().profile
	if not ck(before[Later.CURRENT].target==target and before[Later.CURRENT].phase=="token" and await choose_later("使用本轮实际天仙渡劫盘"),"actual one source 2001995 confirmation"):return false
	var after=disk().profile
	if not ck(Later.amount(after)==Later.amount(before)-1 and after[Later.CURRENT].phase=="ready" and after[Later.CURRENT].consumed and after[Credit.KEY]==before[Credit.KEY] and after.get(Mall.KEY)==before.get(Mall.KEY) and not later_view().model.use_token(after).ok and Authority.effective_status(after,ui.source).rank==target-1,"actual one consumed disk; no funds or new heaven rank"):return false
	grade_save("m79-rank"+str(target)+"-used")
	return true
func fight_later(target:int)->bool:
	var before=disk().profile;var page=later_view();var model=page.model;active_waves=[]
	if not ck(before[Later.CURRENT].phase=="ready" and before[Later.CURRENT].target==target and before[Later.CURRENT].consumed and not model.ascend(before).ok,"actual uniquely paid and consumed no pre-title"):return false
	if not ck(await choose_later("开始本机天仙后阶九战","battle") and ui.sim.battle_id=="","actual separate independent no ordinary ticket"):return false
	for w in 9:
		var plan=ui.sparring_backup.disaster_plan
		if not ck(plan==model and plan.index==w and ui.sim.battle_id=="" and plan.wave.percent==0 and plan.wave.rows.size()==int(model.cfg.counts[w]) and plan.wave.losses.all(func(a):return a.loss==0),"real local source wave "+str(target)+"/"+str(w+1)):return false
		for uid in ui.sim.units:
			if ui.sim.units[uid].side=="enemy":
				if not ck(ui.stage.loaded.get(uid,false) and str(ui.sim.units[uid].source_appearance).begins_with("monster_"),"actual source enemy appearance "+uid):return false
		if not ck(not ui._store_slot(before,ui.world_record).ok and Compare.same_data(disk().profile,before),"no ordinary save or reward during independent round"):return false
		if not ck(await play_engine(true),"actual local heaven "+str(target)+"/"+str(w+1)+" victory"):return false
		var until=Time.get_ticks_msec()+120000
		while ui.battle_presentation_blocked() and Time.get_ticks_msec()<until:await process_frame
		plan.update_result();ui.refresh_battle();await process_frame
		if not ck(plan.proofs.size()==w+1 and plan.proofs.back().foes.all(func(e):return e.final_hp==0) and plan.proofs.back().result=="win" and Compare.same_data(disk().profile,before),"true all defeated, isolated source receipts without ordinary wins"):return false
		active_waves.append(plan.proofs.back().duplicate(true))
		print("M79_WAVE ",target,"/",w+1," ",JSON.stringify({"foes":plan.proofs.back().foes.size(),"rounds":plan.proofs.back().rounds,"actual":true}))
		if w<8:
			if not ck(click("确认进入第%d战"%(w+2)),"actual next wave button"):return false
			await process_frame
	if not ck(model.state=="complete" and model.completed==9 and click("保存待天仙"),"actual nine wins permit actual pending save"):return false
	await process_frame;await process_frame
	var after=disk().profile
	if not ck(model.settled and after[Later.CURRENT].phase=="pending" and after[Later.CURRENT].waves.size()==9 and Authority.effective_status(after,ui.source).rank==target-1 and after.wins==before.wins and after.claimed==before.claimed and after.gold==before.gold and after.get(Credit.KEY)==before.get(Credit.KEY) and after.get(Mall.KEY)==before.get(Mall.KEY) and after.get(GP.KEY)==before.get(GP.KEY) and after.local_yuanying==before.local_yuanying and after[HeavenRec.KEY]==before[HeavenRec.KEY] and not model.candidate(after).ok,"nine real source stages once saved and no ordinary reward/progress duplicate"):return false
	grade_save("m79-rank"+str(target)+"-pending")
	return ck(click("返回天仙") and ui.screen=="heaven_later","actual return pending same later page")
func promote_later(target:int)->bool:
	var before=disk().profile;var old_auth=GP.authority(before,ui.source);var ledger=GP.ledger(before,old_auth);var earth=ImmortalPoints.status(before,ui.source);var old_points=NewPoints.status(before,ui.source)
	if not ck(before[Later.CURRENT].target==target and before[Later.CURRENT].phase=="pending" and old_auth.rank==target-1 and await choose_later("确认本轮天仙晋升"),"actual UI confirms saved truthful nine wins"):return false
	var after=disk().profile;var auth=GP.authority(after,ui.source);var gp1=GP.ledger(after,auth);var state=Authority.effective_status(after,ui.source);var points=NewPoints.status(after,ui.source)
	if not ck(state.ok and state.rank==target and auth.cap==Later.CAPS[target-21] and auth.raw_recovery==19+target-21 and state.heaven_history.size()==target-21 and state.heaven_history.back().target==target and state.heaven_history.back().waves==before[Later.CURRENT].waves and not after.has(Later.CURRENT) and gp1.gp==ledger.gp and gp1.earned==ledger.earned and gp1.spent==ledger.spent and after[HeavenRec.KEY]==before[HeavenRec.KEY] and after.get(Record.KEY)==before.get(Record.KEY) and after.get(ImmortalPoints.KEY)==before.get(ImmortalPoints.KEY) and points.limit==Later.POINTS[target-21] and points.spent==old_points.spent and ImmortalPoints.status(after,ui.source).limit==earth.limit,"actual sequential source grade cap and true history, same old GP/first-heaven/Earth/points"):return false
	grade_save("m79-rank"+str(target)+"-ascended")
	if not ck(click("返回天仙") and ui.screen=="heaven_ascension","actual return to independent heaven point page"):return false
	if points.remaining>0:
		var view=heaven_view();view.controls.atk.value=points.remaining
		if not ck(await choose_heaven("确认天仙独立属性分配"),"actual newly unlocked cumulative points only"):return false
		var paid=disk().profile;var now=NewPoints.status(paid,ui.source)
		if not ck(now.remaining==0 and now.spent==Later.POINTS[target-21] and paid.local_yuanying==after.local_yuanying and paid.get(ImmortalPoints.KEY)==after.get(ImmortalPoints.KEY) and paid[Later.KEY]==after[Later.KEY],"exact new cumulative heaven allocation, old Yuan/Earth/paid histories unchanged"):return false
		grade_save("m79-rank"+str(target)+"-points")
	var terminal=disk().profile;var row={"rank":target,"hero":terminal.level,"yuan":Yuan.status(terminal).data.level,"gp":gp(terminal),"cap":auth.cap,"points":NewPoints.status(terminal,ui.source).spent,"sha":FileAccess.get_sha256(SLOT),"actual_waves":active_waves,"payment":state.heaven_history.back().purchase.uid}
	stage_results.append(row);print("M79_RANK ",JSON.stringify({"rank":target,"yuan":row.yuan,"gp":row.gp,"cap":row.cap,"points":row.points,"sha":row.sha}))
	return ck(await heaven_world(),"actual normal map return after grade")
func run():
	root.size=Vector2i(1280,800);sid_=1;var h=OS.get_environment("HOME")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--end-rank="):end_rank=int(a.trim_prefix("--end-rank="))
	if not ck(h.get_file().begins_with("kx-m79-heaven-later-actual-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and FileAccess.file_exists(SLOT) and end_rank in range(22,30),"isolated genuine previously earned first or continued later heaven, target bounded"):finish();return
	put("user://rules.local.json",{"initial_xp_curve":"flat","level_xp":100,"pet_level_xp":80,"reward_xp":80,"reward_gold":72})
	put("user://presentation.local.json",{"mode":"fast"})
	put(Yuan.OVERRIDE,{"level_xp":1,"hp":5000,"atk":600,"def":300})
	put(Credit.OVER,{"local_contribution_per_ordinary_win":100});put(GP.OVER,{"recovery_per_action":100})
	put(HeavenRec.OVER,{})
	put(Later.OVER,{"allow_local":true,"counts":[2,2,3,3,4,4,5,5,6],"between_waves":"refill","hp_base":420,"hp_step":40,"atk_base":90,"atk_step":5,"def_base":30,"def_step":4,"spd":105,"mp":160})
	if not ck(await start_host(),"actual cold genuine previous earned heaven record"):finish();return
	var initial=disk().profile;var st=Authority.effective_status(initial,ui.source);original_level=int(initial.level);original_xp=int(initial.xp);result_log.start_sha=FileAccess.get_sha256(SLOT)
	if not ck(st.ok and st.rank>=21 and st.rank<end_rank and initial.created_role.school_id==1 and initial.level==282 and initial.xp==86 and initial.martial_lessons.known.get("100027")==12 and NewPoints.status(initial,ui.source).spent==Later.POINTS[int(st.rank)-21],"actual earlier original first Heaven/current points and same old hero, true paid 100027"):finish();return
	var first_record=initial[HeavenRec.KEY].duplicate(true);var earth_record=initial[Record.KEY].duplicate(true)
	for target in range(int(st.rank)+1,end_rank+1):
		var pre=disk().profile;var r=Authority.effective_status(pre,ui.source)
		if not ck(r.ok and r.rank==target-1 and Yuan.level_cap(pre,ui.source)==Later.need_level(target),"actual next source +2 cap "+str(target)):finish();return
		if Yuan.status(pre).data.level<Later.need_level(target):
			if not await ordinary_training(Later.need_level(target)):finish();return
		pre=disk().profile
		if not pre.has(Later.CURRENT) and not await fund_wallet(0,200,0):finish();return
		if not ck(await enter_later(),"actual original-step later heaven page"):finish();return
		pre=disk().profile
		if not pre.has(Later.CURRENT):
			if not await pay_later(target):finish();return
		var phase=disk().profile[Later.CURRENT].phase
		if phase=="token":
			if not await use_later_token(target):finish();return
		if disk().profile[Later.CURRENT].phase=="ready":
			if not await fight_later(target):finish();return
		else:active_waves=disk().profile[Later.CURRENT].waves.duplicate(true)
		# The first and final requested pending stage are explicitly cold-opened;
		# every stage reads the actual persisted pending file before confirm.
		if target==int(st.rank)+1 or target==end_rank:
			var sha=FileAccess.get_sha256(SLOT)
			if not ck(await reload_host() and FileAccess.get_sha256(SLOT)==sha and await enter_later() and disk().profile[Later.CURRENT].phase=="pending","actual cold pending nine-wave receipt unchanged"):finish();return
		if not await promote_later(target):finish();return
	var sha=FileAccess.get_sha256(SLOT)
	put(Later.OVER,{"allow_local":false})
	if not ck(await reload_host() and click("本门修习"),"cold strict default later route closed but real history held"):finish();return
	var after=disk().profile;var final=Authority.effective_status(after,ui.source);var auth=GP.authority(after,ui.source);var pg=panel_()
	if not ck(final.ok and final.rank==end_rank and final.heaven_history.size()==end_rank-21 and final.heaven_stage.is_empty() and after[HeavenRec.KEY]==first_record and after[Record.KEY]==earth_record and Yuan.status(after).data.level==Later.need_level(end_rank) and auth.cap==Later.CAPS[end_rank-21] and NewPoints.status(after,ui.source).spent==Later.POINTS[end_rank-21] and pg.model.current_row(ui.profile,"100027").rank==12 and after.level==282 and after.xp==86 and FileAccess.get_sha256(SLOT)==sha,"actual original sequential history, amounts and first heaven unchanged, previously learned true XII stays"):finish();return
	result_log.final={"rank":end_rank,"yuan":Yuan.status(after).data.level,"hero":after.level,"gp":gp(after),"cap":auth.cap,"points":NewPoints.status(after,ui.source).spent,"wins":after.wins,"credit":Credit.balance(Credit.ledger(after)),"sha":sha}
	finish()
