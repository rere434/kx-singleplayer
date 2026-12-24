extends "res://tests/heaven_actual_host.gd"
const Gold=preload("res://game/golden_progress_record.gd")
const GoldPoints=preload("res://game/golden_points.gd")
const Later=preload("res://game/heaven_progress_record.gd")
var stage_results=[]
var active_waves=[]
var end_rank=31
func prior_rank(target:int)->int:return 29 if target==31 else target-1
func finish():
	if failures.is_empty() and not result_log.has("final"):ck(false,"requested genuinely earned Golden stages and cold final")
	if is_instance_valid(ui):ui.free()
	print("GOLDEN_ACTUAL ",JSON.stringify({"passed":passed,"errors":failures,"proof":result_log,"stages":stage_results,"home":OS.get_environment("HOME")}));quit(0 if failures.is_empty() else 1)
func gold_view():return ui.body.find_child("GoldenAscensionPage",true,false)
func enter_gold()->bool:
	if ui.screen=="world" and not await enter_heaven():return false
	if ui.screen=="heaven_ascension" and not click("金仙 · 本机晋升"):return false
	await process_frame;await process_frame
	return ui.screen=="golden_ascension" and is_instance_valid(gold_view())
func choose_gold(label:String,expect:String="golden_ascension")->bool:
	var page=gold_view()
	if not is_instance_valid(page) or not click(label):return false
	if page.confirm.visible:page.confirm.get_ok_button().pressed.emit()
	await process_frame;await process_frame
	return ui.screen==expect
func gold_world()->bool:
	if ui.screen=="golden_ascension" and not click("返回天仙"):return false
	return await heaven_world()
func pay_gold_mall()->bool:
	var before=disk().profile;var wallet=Mall.ledger(before);var credit0=before.get(Credit.KEY)
	if not ck(ui.screen=="world" and wallet.balance>=980 and not before.has(Gold.CURRENT) and Gold.amount(before,Gold.FIRST)==0,"actual original wallet and no free Golden source token"):return false
	ui.spirit_page();await process_frame
	var pg=ui.body.find_child("SpiritShop",true,false)
	if not ck(ui.screen=="spirit" and is_instance_valid(pg) and pg.model.goods.get(Gold.FIRST,{}).get("route")=="golden_token" and pg.model.goods[Gold.FIRST].price==980 and not pg.model.goods.has(Gold.DISK),"real original first token shelf 980; no invented later shelf"):
		if is_instance_valid(pg):print("M80_SHOP ",JSON.stringify({"why":pg.model.why,"item":pg.model.goods.get(Gold.FIRST,{})}))
		return false
	pg.choose_group("400");pg.choose_sub("401")
	var idx=pg.item_ids().find(Gold.FIRST)
	if not ck(idx>=0,"original 401 shelf unique actual Golden item card"):return false
	pg.page=int(idx/15.);pg.refresh();await process_frame
	var tile=pg.cards.find_child("SpiritItem"+Gold.FIRST,true,false)
	if not ck(is_instance_valid(tile) and tile.is_visible_in_tree() and not tile.disabled,"actual 2002352 card visible"):return false
	tile.pressed.emit();await process_frame
	var confirm=pg.modal.find_child("ConfirmSpiritBuy",true,false) if is_instance_valid(pg.modal) else null
	if not ck(is_instance_valid(confirm) and not confirm.disabled and pg.token>0,"actual native price confirmation modal"):return false
	confirm.pressed.emit();await process_frame;await process_frame
	var after=disk().profile;var w=Mall.ledger(after);var r=after.get(Gold.CURRENT,{})
	if not ck(pg.last_bought==Gold.FIRST and r.get("target")==31 and r.get("phase")=="token" and w.balance==wallet.balance-980 and w.spent==wallet.spent+980 and w.earned==wallet.earned and w.count==wallet.count+1 and w.purchase.id==Gold.FIRST and r.purchase.uid==w.purchase.uid and r.purchase.currency=="source_spirit" and r.purchase.price==980 and after.get(Credit.KEY)==credit0 and Gold.amount(after,Gold.FIRST)==1 and Authority.effective_status(after,ui.source).rank==29 and after[Later.KEY]==before[Later.KEY],"atomic real original980, one true paid令, no changed Heaven or gift"):return false
	grade_save("m80-rank31-paid");result_log["payment_31"]={"currency":"source_spirit","before":wallet.balance,"after":w.balance,"paid":980,"uid":r.purchase.uid,"sha":FileAccess.get_sha256(SLOT)}
	var b=pg.sheet.find_child("CloseSpiritMall",true,false)
	if not ck(is_instance_valid(b),"actual mall exit button"):return false
	b.pressed.emit();await process_frame;await process_frame
	return ui.screen=="world"
func pay_gold_guide(target:int)->bool:
	var before=disk().profile;var credit=Credit.ledger(before);var wallet=Mall.ledger(before);var model=gold_view().model;var item=Gold.material(target)
	if not ck(model.context(before).target.rank==target and model.token.preview(before,"guide_contribution").ok and not model.token.preview(before,"source_spirit").ok and not before.has(Gold.CURRENT),"actual subsequent official200 only"):return false
	if not ck(await choose_gold("师门兑换金仙渡劫盘（官网200贡献）"),"actual official contribution price confirmation"):return false
	var after=disk().profile;var c=Credit.ledger(after);var r=after.get(Gold.CURRENT,{})
	if not ck(r.get("target")==target and r.get("phase")=="token" and r.purchase.item==item and r.purchase.price==200 and r.purchase.currency=="guide_contribution" and c.spent==credit.spent+200 and c.earned==credit.earned and Mall.ledger(after)==wallet and Gold.amount(after,item)==Gold.amount(before,item)+1 and Authority.effective_status(after,ui.source).rank==prior_rank(target) and after[Later.KEY]==before[Later.KEY],"one paid original disk and separate genuine contribution"):return false
	grade_save("m80-rank"+str(target)+"-paid");result_log["payment_"+str(target)]={"currency":"guide_contribution","before":Credit.balance(credit),"after":Credit.balance(c),"paid":200,"uid":r.purchase.uid,"sha":FileAccess.get_sha256(SLOT)}
	return true
func use_gold_token(target:int)->bool:
	var before=disk().profile
	if not ck(before[Gold.CURRENT].target==target and before[Gold.CURRENT].phase=="token" and await choose_gold("使用本轮实际金仙法宝"),"actual one source first令 or later盘 confirmation"):return false
	var after=disk().profile
	if not ck(Gold.amount(after,Gold.material(target))==Gold.amount(before,Gold.material(target))-1 and after[Gold.CURRENT].phase=="ready" and after[Gold.CURRENT].consumed and after[Credit.KEY]==before[Credit.KEY] and after.get(Mall.KEY)==before.get(Mall.KEY) and not gold_view().model.use_token(after).ok and Authority.effective_status(after,ui.source).rank==prior_rank(target),"actual single consumed original material; no funds or new Golden rank"):return false
	grade_save("m80-rank"+str(target)+"-used")
	return true
func fight_golden(target:int)->bool:
	var before=disk().profile;var page=gold_view();var model=page.model;active_waves=[]
	if not ck(before[Gold.CURRENT].phase=="ready" and before[Gold.CURRENT].target==target and before[Gold.CURRENT].consumed and not model.ascend(before).ok,"actual uniquely paid and consumed no pre-title"):return false
	if not ck(await choose_gold("开始本机金仙九战","battle") and ui.sim.battle_id=="","actual separate independent no ordinary ticket"):return false
	for w in 9:
		var plan=ui.sparring_backup.disaster_plan
		if not ck(plan==model and plan.index==w and ui.sim.battle_id=="" and plan.wave.percent==0 and plan.wave.rows.size()==int(model.cfg.counts[w]) and plan.wave.losses.all(func(a):return a.loss==0),"real local source wave "+str(target)+"/"+str(w+1)):return false
		for uid in ui.sim.units:
			if ui.sim.units[uid].side=="enemy":
				if not ck(ui.stage.loaded.get(uid,false) and str(ui.sim.units[uid].source_appearance).begins_with("monster_"),"actual source enemy appearance "+uid):return false
		if not ck(not ui._store_slot(before,ui.world_record).ok and Compare.same_data(disk().profile,before),"no ordinary save or reward during independent round"):return false
		if not ck(await play_engine(true),"actual local Golden "+str(target)+"/"+str(w+1)+" victory"):return false
		var until=Time.get_ticks_msec()+120000
		while ui.battle_presentation_blocked() and Time.get_ticks_msec()<until:await process_frame
		plan.update_result();ui.refresh_battle();await process_frame
		if not ck(plan.proofs.size()==w+1 and plan.proofs.back().foes.all(func(e):return e.final_hp==0) and plan.proofs.back().result=="win" and str(plan.proofs.back().ticket).begins_with(Gold.TICKET_PREFIX) and Compare.same_data(disk().profile,before),"true all defeated, isolated source receipts without ordinary wins"):return false
		active_waves.append(plan.proofs.back().duplicate(true))
		print("M80_WAVE ",target,"/",w+1," ",JSON.stringify({"foes":plan.proofs.back().foes.size(),"rounds":plan.proofs.back().rounds,"actual":true}))
		if w<8:
			if not ck(click("确认进入第%d战"%(w+2)),"actual next wave button"):return false
			await process_frame
	if not ck(model.state=="complete" and model.completed==9 and click("保存待金仙"),"actual nine wins permit actual pending save"):return false
	await process_frame;await process_frame
	var after=disk().profile
	if not ck(model.settled and after[Gold.CURRENT].phase=="pending" and after[Gold.CURRENT].waves.size()==9 and Authority.effective_status(after,ui.source).rank==prior_rank(target) and after.wins==before.wins and after.claimed==before.claimed and after.gold==before.gold and after.get(Credit.KEY)==before.get(Credit.KEY) and after.get(Mall.KEY)==before.get(Mall.KEY) and after.get(GP.KEY)==before.get(GP.KEY) and after.local_yuanying==before.local_yuanying and after[HeavenRec.KEY]==before[HeavenRec.KEY] and not model.candidate(after).ok,"nine real source stages once saved and no ordinary reward/progress duplicate"):return false
	grade_save("m80-rank"+str(target)+"-pending")
	return ck(click("返回金仙") and ui.screen=="golden_ascension","actual return pending same later page")
func promote_gold(target:int)->bool:
	var before=disk().profile;var old_auth=GP.authority(before,ui.source);var ledger=GP.ledger(before,old_auth);var old_pts=GoldPoints.status(before,ui.source)
	if not ck(before[Gold.CURRENT].target==target and before[Gold.CURRENT].phase=="pending" and old_auth.rank==prior_rank(target) and await choose_gold("确认本轮金仙晋升"),"actual unique UI approval only after actual persisted nine wins"):return false
	var after=disk().profile;var auth=GP.authority(after,ui.source);var gp1=GP.ledger(after,auth);var state=Authority.effective_status(after,ui.source);var points=GoldPoints.status(after,ui.source);var i=target-Gold.GRADE
	if not ck(state.ok and state.rank==target and auth.cap==Gold.CAPS[i] and auth.raw_recovery==28+i and state.golden_history.size()==i+1 and state.golden_history.back().target==target and state.golden_history.back().waves==before[Gold.CURRENT].waves and not after.has(Gold.CURRENT) and gp1.gp==ledger.gp and gp1.earned==ledger.earned and gp1.spent==ledger.spent and after[HeavenRec.KEY]==before[HeavenRec.KEY] and after[Later.KEY]==before[Later.KEY] and after[Record.KEY]==before[Record.KEY] and after.get(ImmortalPoints.KEY)==before.get(ImmortalPoints.KEY) and after.get(NewPoints.KEY)==before.get(NewPoints.KEY) and NewPoints.status(after,ui.source).spent==25 and points.limit==Gold.POINTS[i] and points.spent==int(old_pts.get("spent",0)),"actual next true source rank and new points isolated; old GP, Heaven25, Earth, and completed history do not change"):return false
	grade_save("m80-rank"+str(target)+"-ascended")
	if points.remaining>0:
		var view=gold_view();view.controls.atk.value=points.remaining
		if not ck(await choose_gold("确认金仙独立属性分配"),"actual newly unlocked independent Golden cumulative points"):return false
		var paid=disk().profile;var now=GoldPoints.status(paid,ui.source)
		if not ck(now.remaining==0 and now.spent==Gold.POINTS[i] and paid.local_yuanying==after.local_yuanying and paid.get(ImmortalPoints.KEY)==after.get(ImmortalPoints.KEY) and paid.get(NewPoints.KEY)==after.get(NewPoints.KEY) and paid[Gold.KEY]==after[Gold.KEY],"actual new cumulative Golden allocation only"):return false
		grade_save("m80-rank"+str(target)+"-points")
	var terminal=disk().profile;var row={"rank":target,"hero":terminal.level,"yuan":Yuan.status(terminal).data.level,"gp":gp(terminal),"cap":auth.cap,"points":GoldPoints.status(terminal,ui.source).spent,"sha":FileAccess.get_sha256(SLOT),"actual_waves":active_waves,"payment":state.golden_history.back().purchase.uid}
	stage_results.append(row);print("M80_RANK ",JSON.stringify({"rank":target,"yuan":row.yuan,"gp":row.gp,"cap":row.cap,"points":row.points,"sha":row.sha}))
	return ck(await gold_world(),"actual normal map return after new grade")
func run():
	root.size=Vector2i(1280,800);sid_=1;var h=OS.get_environment("HOME")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--end-rank="):end_rank=int(a.trim_prefix("--end-rank="))
	if not ck(h.get_file().begins_with("kx-m80-golden-actual-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and FileAccess.file_exists(SLOT) and end_rank in range(31,37),"isolated actual earlier Heaven29 or a genuine later Golden archive"):finish();return
	put("user://rules.local.json",{"initial_xp_curve":"flat","level_xp":100,"pet_level_xp":80,"reward_xp":80,"reward_gold":72})
	put("user://presentation.local.json",{"mode":"fast"});put(Yuan.OVERRIDE,{"level_xp":1,"hp":5000,"atk":600,"def":300});put(Credit.OVER,{"local_contribution_per_ordinary_win":100});put(GP.OVER,{"recovery_per_action":100})
	put(HeavenRec.OVER,{});put(Later.OVER,{"allow_local":false});put(Gold.OVER,{"allow_local":true,"counts":[2,2,3,3,4,4,5,5,6],"between_waves":"refill","hp_base":420,"hp_step":40,"atk_base":90,"atk_step":5,"def_base":30,"def_step":4,"spd":105,"mp":160,"payment_mode":"original_either"})
	if not ck(await start_host(),"actual cold genuine previous completed Heaven"):finish();return
	var initial=disk().profile;var st=Authority.effective_status(initial,ui.source);original_level=int(initial.level);original_xp=int(initial.xp);result_log.start_sha=FileAccess.get_sha256(SLOT)
	if not ck(st.ok and (st.rank==29 or st.rank in range(31,36)) and st.rank<end_rank and initial.created_role.school_id==1 and initial.level==282 and initial.xp==86 and initial.martial_lessons.known.get("100027")==12 and NewPoints.status(initial,ui.source).spent==25 and int(GoldPoints.status(initial,ui.source).get("spent",0))==(0 if st.rank==29 else Gold.POINTS[int(st.rank)-31]),"actual earlier full eight Heaven grades, old points, original paid XII and no new gift"):finish();return
	var first=initial[HeavenRec.KEY].duplicate(true);var earth=initial[Record.KEY].duplicate(true);var later=initial[Later.KEY].duplicate(true)
	for target in range(Gold.next_rank(int(st.rank)),end_rank+1):
		var pre=disk().profile;var r=Authority.effective_status(pre,ui.source)
		if not ck(r.ok and r.rank==prior_rank(target) and Yuan.level_cap(pre,ui.source)==Gold.need_level(target),"actual next Golden source double requirement "+str(target)):finish();return
		if Yuan.status(pre).data.level<Gold.need_level(target):
			if not await ordinary_training(Gold.need_level(target)):finish();return
		pre=disk().profile
		if not pre.has(Gold.CURRENT):
			if target==31:
				if not await fund_wallet(980,0,0) or not await pay_gold_mall():finish();return
			else:
				if not await fund_wallet(0,200,0):finish();return
		if not ck(await enter_gold(),"actual independent real Golden page"):finish();return
		pre=disk().profile
		if not pre.has(Gold.CURRENT):
			if target==31 or not await pay_gold_guide(target):finish();return
		if disk().profile[Gold.CURRENT].phase=="token":
			if not await use_gold_token(target):finish();return
		if disk().profile[Gold.CURRENT].phase=="ready":
			if not await fight_golden(target):finish();return
		else:active_waves=disk().profile[Gold.CURRENT].waves.duplicate(true)
		if target==Gold.next_rank(int(st.rank)) or target==end_rank:
			var sha=FileAccess.get_sha256(SLOT)
			if not ck(await reload_host() and FileAccess.get_sha256(SLOT)==sha and await enter_gold() and disk().profile[Gold.CURRENT].phase=="pending","actual cold pending genuine nine-wave receipt exact bytes"):finish();return
		if not await promote_gold(target):finish();return
	var sha=FileAccess.get_sha256(SLOT);put(Gold.OVER,{"allow_local":false})
	if not ck(await reload_host(),"cold strict default with all genuinely paid previous history preserved"):finish();return
	if end_rank==Gold.MAX_RANK:
		var pmax=disk().profile
		if not ck(Yuan.level_cap(pmax,ui.source)==201 and Authority.row_grade(ui.source,30).is_empty() and Authority.row_grade(ui.source,37).is_empty() and Authority.row_grade(ui.source,38).is_empty() and Authority.row_grade(ui.source,39).is_empty() and Authority.row_grade(ui.source,40).is_empty() and await enter_gold(),"actual final double201 source cap and valid locked final page"):finish();return
		var view=gold_view()
		if not ck(view.model.context(ui.profile).get("finished",false) and view.status.text.contains("严格锁") and not view.model.token.preview(ui.profile,"source_spirit").ok and not view.model.token.preview(ui.profile,"guide_contribution").ok and view.find_children("*","Button",true,false).all(func(b):return not b.is_visible_in_tree() or not (b.text.begins_with("购金仙") or b.text.begins_with("师门兑换") or b.text=="开始本机金仙九战")),"actual visible final six grades and no unauthorized 37+ or 40 purchase/battle control"):finish();return
		if not ck(await gold_world() and FileAccess.get_sha256(SLOT)==sha,"actual final UI return retains exact cold slot"):finish();return
	if not ck(click("本门修习"),"actual final skills panel with paid prior ability"):finish();return
	var after=disk().profile;var final=Authority.effective_status(after,ui.source);var auth=GP.authority(after,ui.source);var pg=panel_();var i=end_rank-Gold.GRADE
	if not ck(final.ok and final.rank==end_rank and final.golden_history.size()==i+1 and final.golden_stage.is_empty() and after[HeavenRec.KEY]==first and after[Record.KEY]==earth and after[Later.KEY]==later and Yuan.status(after).data.level==Gold.need_level(end_rank) and auth.cap==Gold.CAPS[i] and GoldPoints.status(after,ui.source).spent==Gold.POINTS[i] and NewPoints.status(after,ui.source).spent==25 and pg.model.current_row(ui.profile,"100027").rank==12 and after.level==282 and after.xp==86 and FileAccess.get_sha256(SLOT)==sha,"actual true Golden history and all prior Heaven/Earth/XII, strict cold exact bytes"):finish();return
	result_log.final={"rank":end_rank,"yuan":Yuan.status(after).data.level,"hero":after.level,"gp":gp(after),"cap":auth.cap,"points":GoldPoints.status(after,ui.source).spent,"wins":after.wins,"credit":Credit.balance(Credit.ledger(after)),"spirit":Mall.ledger(after).balance,"sha":sha}
	finish()
