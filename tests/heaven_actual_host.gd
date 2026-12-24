extends "res://tests/immortal_arrays_actual_host.gd"
const Heaven=preload("res://game/heaven_ascension.gd")
const HeavenRec=preload("res://game/heaven_ascension_record.gd")
const NewPoints=preload("res://game/heaven_points.gd")
const Cut=preload("res://game/school_heaven_cut.gd")
const Mall=preload("res://game/local_spirit_shop.gd")
var original_level=0
var original_xp=0
var actual_waves=[]
func finish():
	if failures.is_empty() and not result_log.has("final"):ck(false,"complete original raw21 actual qualification, source payment, and both paid endpoints")
	if is_instance_valid(ui):ui.free()
	print("HEAVEN_ACTUAL ",JSON.stringify({"passed":passed,"errors":failures,"ranks":out,"proof":result_log,"home":OS.get_environment("HOME")}));quit(0 if failures.is_empty() else 1)
func save_receipts():
	var f=FileAccess.open("user://m76-action-receipts.json",FileAccess.WRITE);f.store_string(JSON.stringify(actions_actual,"",true));f.close()
func enter_heaven()->bool:
	if ui.screen=="world" and not click("资源台"):return false
	await process_frame
	if ui.screen=="home" and not click("天仙 · 本机晋升"):return false
	await process_frame;await process_frame
	return ui.screen=="heaven_ascension" and is_instance_valid(heaven_view())
func heaven_view():return ui.body.find_child("HeavenAscensionPage",true,false)
func choose_heaven(label:String,expect:String="heaven_ascension")->bool:
	var page=heaven_view()
	if not is_instance_valid(page) or not click(label):return false
	if page.confirm.visible:page.confirm.get_ok_button().pressed.emit()
	await process_frame;await process_frame
	return ui.screen==expect
func heaven_world()->bool:
	if ui.screen=="world":return true
	if ui.screen=="heaven_ascension" and not click("返回资源台"):return false
	for b in ui.body.find_children("*","Button",true,false):
		if b.text.begins_with("进入地图") and b.is_visible_in_tree() and not b.disabled:
			b.pressed.emit();await process_frame;await process_frame
			return ui.screen=="world"
	return false
func ordinary_training(wanted:int)->bool:
	var before=disk().profile
	if not ck(ui.screen=="world" and click("进入斗法") and ui.sim.battle_id!="","actual ordinary source ticket for next Yuan target"):return false
	if not ck(await origin_win(),"actual ordinary reward, no direct XP edits"):return false
	var after=disk().profile
	if not ck(after.wins==before.wins+1 and Yuan.status(after).data.level==wanted and Authority.effective_status(after).rank==Authority.effective_status(before).rank and after.level==original_level and after.xp==original_xp,"ordinary paid true XP cap, no title/legacy above-cap changes"):return false
	result_log["yuan_"+str(wanted)]={"ticket":ui.sim.battle_id,"before":Yuan.status(before).data.level,"after":wanted,"wallet_before":Mall.ledger(before).balance,"wallet_after":Mall.ledger(after).balance}
	return ck(click("返回地图"),"ordinary return")
func fund_wallet(need_spirit:int,need_credit:int,need_gp:int)->bool:
	for i in 20:
		var p=disk().profile;var w=Mall.ledger(p);var c=Credit.ledger(p)
		if not w.is_empty() and not c.is_empty() and w.balance>=need_spirit and Credit.balance(c)>=need_credit and gp(p)>=need_gp:return true
		if not ck(click("进入斗法") and await wait_owner(),"real ordinary battle to earn spirit/contribution/GP"):return false
		var before_gp=gp(p)
		if before_gp<need_gp and not await charge_to(need_gp):return false
		if not ck(await finish_normal() and click("返回地图"),"real legal battle settled earned resources"):return false
		var after=disk().profile
		if not ck(after.wins==p.wins+1 and after.level==original_level and after.xp==original_xp and (Mall.ledger(after).balance>int(w.balance) if int(w.balance)<need_spirit else true),"genuine paid ordinary receipt and required spirit award"):return false
	return false
func buy_from_actual_mall()->bool:
	var before=disk().profile;var wallet=Mall.ledger(before);var credit0=before.get(Credit.KEY)
	if not ck(ui.screen=="world" and wallet.balance>=980 and not before.has(HeavenRec.KEY) and not before.get("inventory",{}).has(HeavenRec.TOKEN),"before actual source purchase, earned balance and no gifted token"):return false
	# Invoke the real world mall callback; card, modal, purchase and save are
	# the same actual user-facing controls. No direct balance/profile changes.
	ui.spirit_page();await process_frame
	var pg=ui.body.find_child("SpiritShop",true,false)
	if not ck(ui.screen=="spirit" and is_instance_valid(pg) and pg.model.goods.get(HeavenRec.TOKEN,{}).get("route")=="heaven_token" and pg.model.goods[HeavenRec.TOKEN].price==980,"real original goods consumer at Spirit Shop 980"):
		if is_instance_valid(pg):print("M76_SHOP ",JSON.stringify({"why":pg.model.why,"item":pg.model.goods.get(HeavenRec.TOKEN,{})}))
		return false
	pg.choose_group("400");pg.choose_sub("401")
	var idx=pg.item_ids().find(HeavenRec.TOKEN)
	if not ck(idx>=0,"actual original category 401 item card"):return false
	pg.page=int(idx/15.);pg.refresh();await process_frame
	var tile=pg.cards.find_child("SpiritItem"+HeavenRec.TOKEN,true,false)
	if not ck(is_instance_valid(tile) and tile.is_visible_in_tree() and not tile.disabled,"real original card visible"):return false
	tile.pressed.emit();await process_frame
	var confirm=pg.modal.find_child("ConfirmSpiritBuy",true,false) if is_instance_valid(pg.modal) else null
	if not ck(is_instance_valid(confirm) and not confirm.disabled and pg.token>0,"actual precise price confirmation"):return false
	confirm.pressed.emit();await process_frame;await process_frame
	var after=disk().profile;var w=Mall.ledger(after)
	if not ck(pg.last_bought==HeavenRec.TOKEN and after.has(HeavenRec.KEY) and w.balance==wallet.balance-980 and w.spent==wallet.spent+980 and w.earned==wallet.earned and w.count==wallet.count+1 and w.purchase.id==HeavenRec.TOKEN and after[HeavenRec.KEY].purchase.uid==w.purchase.uid and after[HeavenRec.KEY].phase=="token" and HeavenRec.amount(after)==HeavenRec.amount(before)+1 and after.get(Credit.KEY)==credit0 and Authority.effective_status(after).rank==19,"atomic genuine original 980 payment, unique real item/receipt, no rank or contribution"):return false
	result_log.purchase={"before":wallet.balance,"after":w.balance,"earned":w.earned,"serial":w.count,"actual_item":HeavenRec.TOKEN,"receipt_uid":w.purchase.uid,"source_price":980,"currency":"source_spirit"}
	grade_save("m76-token-paid")
	var b=pg.sheet.find_child("CloseSpiritMall",true,false)
	if not ck(is_instance_valid(b),"actual mall exit"):return false
	b.pressed.emit();await process_frame;await process_frame
	return ui.screen=="world"
func fight_nine()->bool:
	var before=disk().profile;var page=heaven_view();var model=page.model
	if not ck(before[HeavenRec.KEY].phase=="ready" and before[HeavenRec.KEY].consumed and not model.ascend(before).ok and not model.use_token(before).ok,"actual used exactly once, no early title"):return false
	if not ck(await choose_heaven("开始独立天仙九战","battle") and ui.sim.battle_id=="","actual independent no ordinary-ticket battle opened"):return false
	for w in 9:
		var plan=ui.sparring_backup.disaster_plan
		if not ck(plan==model and plan.index==w and ui.sim.battle_id=="" and plan.wave.percent==0 and plan.wave.rows.size()==int(model.cfg.counts[w]) and plan.wave.losses.all(func(a):return a.loss==0),"real correct local distinct wave and source-less original lightning not invented"):return false
		for uid in ui.sim.units:
			if ui.sim.units[uid].side=="enemy":
				if not ck(ui.stage.loaded.get(uid,false) and str(ui.sim.units[uid].source_appearance).begins_with("monster_"),"actual original native enemy rendered "+uid):return false
		if not ck(not ui._store_slot(before,ui.world_record).ok and Compare.same_data(disk().profile,before),"no mid-wave normal save or forged reward"):return false
		if not ck(await play_engine(true),"actual local independent wave win "+str(w+1)):return false
		var until=Time.get_ticks_msec()+120000
		while ui.battle_presentation_blocked() and Time.get_ticks_msec()<until:await process_frame
		plan.update_result();ui.refresh_battle();await process_frame
		if not ck(plan.proofs.size()==w+1 and plan.proofs.back().result=="win" and plan.proofs.back().foes.all(func(e):return e.final_hp==0) and plan.proofs.back().rounds>=1 and Compare.same_data(disk().profile,before),"genuine original-body distinct wave receipt, no ordinary rewards"):return false
		actual_waves.append(plan.proofs.back().duplicate(true));print("M76_HEAVEN_WAVE ",JSON.stringify(actual_waves.back()))
		if w<8:
			if not ck(click("确认进入第%d战"%(w+2)),"actual next-wave button "+str(w+2)):return false
			await process_frame
	var prev_rank=GP.authority(before,ui.source);var prev_gp=GP.ledger(before,prev_rank)
	if not ck(model.state=="complete" and model.completed==9 and click("保存待天仙"),"real ninth defeat of all enemies permits pending save"):return false
	await process_frame;await process_frame
	var after=disk().profile
	if not ck(model.settled and after[HeavenRec.KEY].phase=="pending" and after[HeavenRec.KEY].waves.size()==9 and Authority.effective_status(after,ui.source).rank==19 and after.wins==before.wins and after.claimed==before.claimed and after.gold==before.gold and after.get(Credit.KEY)==before.get(Credit.KEY) and after.get(Mall.KEY)==before.get(Mall.KEY) and GP.ledger(after,prev_rank)==prev_gp and HeavenRec.amount(after)==HeavenRec.amount(before) and not model.candidate(after).ok,"actual nine wins save once; no normal victory, XP, currency or GP awards"):return false
	result_log.nine={"waves":actual_waves,"win_counter":after.wins,"same_spirit":true,"same_gp":true,"pending_sha":FileAccess.get_sha256(SLOT)}
	grade_save("m76-pending")
	return ck(click("返回天仙") and ui.screen=="heaven_ascension","return actual pending page")
func confirm_ascension()->bool:
	var before=disk().profile;var old_rank=GP.authority(before,ui.source);var old=GP.ledger(before,old_rank)
	if not ck(before[HeavenRec.KEY].phase=="pending" and old_rank.rank==19 and HeavenRec.amount(before)==0 and not NewPoints.status(before,ui.source).ok,"cold real pending, no unearned heaven rights"):return false
	if not ck(await choose_heaven("确认真实本机天仙晋升"),"actual UI promotion only after nine legal wins"):return false
	var after=disk().profile;var au=GP.authority(after,ui.source);var gp1=GP.ledger(after,au);var earth0=ImmortalPoints.status(before,ui.source);var earth1=ImmortalPoints.status(after,ui.source);var hp=NewPoints.status(after,ui.source)
	if not ck(Authority.effective_status(after,ui.source).rank==21 and au.rank==21 and au.cap==2358 and au.raw_recovery==19 and gp1.gp==old.gp and gp1.earned==old.earned and gp1.spent==old.spent and after[HeavenRec.KEY].phase=="ascended" and after[HeavenRec.KEY].waves==before[HeavenRec.KEY].waves and after.gold==before.gold and after.wins==before.wins and after.claimed==before.claimed and after.get(ImmortalPoints.KEY)==before.get(ImmortalPoints.KEY) and earth1.limit==20 and earth1.spent==earth0.spent and after.local_yuanying==before.local_yuanying and hp.remaining==5 and not heaven_view().model.ascend(after).ok,"actual raw21 with original cap, preserved earned GP and Earth record; new independent five"):return false
	result_log.ascended={"rank":au.rank,"hero":after.level,"yuan":Yuan.status(after).data.level,"gp":gp1.gp,"earned":gp1.earned,"spent":gp1.spent,"source_cap":au.cap,"source_recovery_column":au.raw_recovery,"earth_limit":20,"heaven_limit":5}
	grade_save("m76-raw21")
	var page=heaven_view();page.controls.atk.value=5
	if not ck(await choose_heaven("确认天仙独立属性分配"),"actual independent 5 point UI confirmation"):return false
	var allocated=disk().profile;var pt=NewPoints.status(allocated,ui.source)
	if not ck(pt.remaining==0 and pt.spent==5 and allocated.get(ImmortalPoints.KEY)==after.get(ImmortalPoints.KEY) and allocated.local_yuanying==after.local_yuanying and NewPoints.bonus(allocated,ui.source).atk==20 and allocated.gold==after.gold and not NewPoints.preview(allocated,ui.source,{"hp":1,"mp":0,"atk":0,"def":0,"spd":0}).ok,"actual unique new five, no previous ledger changes or overspend"):return false
	grade_save("m76-raw21-points")
	return ck(await heaven_world(),"actual return after confirmed raw21")
func use_cut(grade:int)->bool:
	for attempt in 3:
		var before=disk().profile;var gp0=GP.ledger(before,GP.authority(before,ui.source))
		if not ck(click("进入斗法") and await wait_owner() and await charge_to(500),"real ordinary owner and actual earned 500GP"):return false
		var s=ui.sim;var u=s.units.hero1;var sk=s._skill(Cut.ID);var legal=s.targets(Cut.ID)
		if not ck(sk.rank==grade and u.god_rank==21 and legal.size()>0 and sk.damage_mode=="literal_current_hp" and sk.respect_native_evade and not legal.has("hero1"),"actual learned paid original rank and raw21 enemy only"):return false
		legal.sort_custom(func(a,b):return s.units[a].hp>s.units[b].hp)
		var target=legal[0];var v=s.units[target];var hp=int(v.hp);var expected=Cut.request(hp,sk);var mana=int(u.mp);var power=int(u.god_power)
		var pre=s.snapshot();var z=await actual_cmd(Cut.ID,target);ui.auto_t.stop();ui.automated=false
		if not ck(z.get("ok",false) and not z.events.is_empty(),"actual selected original skill"):return false
		actions_actual.append({"snapshot":pre,"events":z.events.duplicate(true),"after":s.snapshot()});save_receipts()
		var c=z.events.filter(func(e):return e.kind=="cast" and e.skill==Cut.ID)
		var d=z.events.filter(func(e):return e.get("kind")=="damage" and e.get("skill")==Cut.ID)
		var e=z.events.filter(func(ev):return ev.get("kind")=="evade" and ev.get("incoming_skill")==Cut.ID)
		if not ck(c.size()==1 and c[0].rank==grade and c[0].hp_cut_pct==Cut.PCT[grade-1] and c[0].hp_cut_cap==Cut.CAP[grade-1] and c[0].current_hp_basis==hp and c[0].requested_hp_cut==expected and c[0].source_body==u.source_appearance and c[0].target_body==v.source_appearance and c[0].gp_before==power and c[0].gp_after==power-500 and c[0].mp_before==mana and c[0].mp_after==mana-121 and c[0].required_god_rank==21,"actual original current HP basis, cap, correct original bodies and one MP/GP debit"):return false
		var hit=d.size()==1 and d[0].amount==expected and d[0].hp_after==hp-expected and d[0].rank==grade and d[0].phase=="current_hp_cut"
		if not ck((hit and e.is_empty()) or (e.size()==1 and d.is_empty() and e[0].hp_after==hp),"one actual current-health loss or native genuine evasion; no extra damage"):return false
		if not ck(await finish_normal() and click("返回地图"),"actual normal win after one cut, no other skill GP spend"):return false
		var after=disk().profile;var g1=GP.ledger(after,GP.authority(after,ui.source))
		if not ck(after.wins==before.wins+1 and g1.spent==gp0.spent+500,"real unique settled spell spend only"):return false
		result_log["grade_"+str(grade)+"_attempt_"+str(attempt+1)]={"before_hp":hp,"requested":expected,"actual":int(d[0].amount) if hit else 0,"evaded":not hit,"gp_before":power,"mp_before":mana,"ticket":g1.last_ticket}
		grade_save("m76-cast-"+str(grade)+"-"+str(attempt+1))
		if hit:return true
		if not await fund_wallet(0,0,500):return false
	return false
func run():
	root.size=Vector2i(1280,800);sid_=1;stage_limit=19;var h=OS.get_environment("HOME")
	if not ck(h.get_file().begins_with("kx-m76-heaven-actual-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and FileAccess.file_exists(SLOT),"isolated genuine earlier M75 actual profile copy"):finish();return
	put("user://rules.local.json",{"initial_xp_curve":"flat","level_xp":100,"pet_level_xp":80,"reward_xp":80,"reward_gold":72})
	put("user://presentation.local.json",{"mode":"fast"})
	put(Yuan.OVERRIDE,{"level_xp":1,"hp":5000,"atk":600,"def":300})
	put(Credit.OVER,{"local_contribution_per_ordinary_win":100});put(GP.OVER,{"recovery_per_action":100})
	put(Mall.LOCAL,{"chance_pct":100,"award":500,"daily_cap":5000})
	var retry_earth="--retune-earth19" in OS.get_cmdline_user_args()
	var opts={"allow_local":true,"repeat_same_day":true,"collect_slots":6,"exchange_route":"historical_banner","trial_slots_base":2,"hp_base":600,"hp_step":50,"atk_base":100,"atk_step":8,"def_base":50,"def_step":6}
	# Preserve the already earned stage exactly. Only the previously implemented
	# explicit local retry interface may update the still-unwon trial step sizes.
	if retry_earth:opts.merge({"hp_step":0,"atk_step":0,"def_step":0},true)
	put(Higher.OVER,opts)
	put(HeavenRec.OVER,{"allow_local":true,"counts":[2,2,3,3,4,4,5,5,6],"between_waves":"refill","hp_base":420,"hp_step":40,"atk_base":90,"atk_step":5,"def_base":30,"def_step":4,"spd":105,"mp":160})
	if not ck(await start_host(),"actual cold M75 earned character"):finish();return
	var p=disk().profile;var initial=Authority.effective_status(p,ui.source)
	result_log.start_sha=FileAccess.get_sha256(SLOT);original_level=int(p.level);original_xp=int(p.xp)
	var learned=int(p.get("martial_lessons",{}).get("known",{}).get(Cut.ID,0))
	if not ck(initial.ok and initial.rank in [16,17,18,19,21] and p.created_role.school_id==1 and p.level==282 and p.xp==86 and p.martial_lessons.known.get("100022")==12,"genuine same-school prior arrays and old above-cap legacy identity, no rewrite"):finish();return
	if retry_earth:
		if not ck(initial.rank==18 and p.has(Higher.KEY) and p[Higher.KEY].phase=="ready" and p[Higher.KEY].target==19 and p[Higher.KEY].collections.size()==7 and Yuan.status(p).data.level==170,"actual earlier failed 19 stage ready with real forty-stone receipts and used token"):finish();return
		if not ck(await enter_higher() and await choose("确认仅调整未胜渡劫难度"),"actual UI retune of previously still-unwon trial only"):finish();return
		var retuned=disk().profile;var old_record=p[Higher.KEY].duplicate(true);var current_record=retuned[Higher.KEY].duplicate(true)
		var old_policy=old_record.policy;var new_policy=current_record.policy;old_record.erase("policy");current_record.erase("policy")
		if not ck(Compare.same_data(old_record,current_record) and retuned.inventory==p.inventory and retuned.local_yuanying==p.local_yuanying and retuned.get(GP.KEY)==p.get(GP.KEY) and retuned.get(ImmortalPoints.KEY)==p.get(ImmortalPoints.KEY) and retuned.get(Record.KEY)==p.get(Record.KEY) and retuned.get(Mall.KEY)==p.get(Mall.KEY) and retuned.wins==p.wins and retuned.gold==p.gold and new_policy.hp_step==0 and new_policy.atk_step==0 and new_policy.def_step==0,"actual old forty stones, spent token, all awards/history and only future difficulty preserved"):finish();return
		result_log.retune={"old_policy":old_policy,"new_policy":new_policy,"actual_retained_collections":7,"stage":"ready","source_save_sha":FileAccess.get_sha256(SLOT)}
		grade_save("m76-earth19-retuned")
		if not await return_world():finish();return
	if initial.rank<19:
		if not await advance_ranks():finish();return
	p=disk().profile
	if Authority.effective_status(p,ui.source).rank==19:
		if Yuan.status(p).data.level<172 and not await ordinary_training(172):finish();return
		p=disk().profile
		if not ck(Yuan.status(p).data.level==172 and Authority.effective_status(p,ui.source).rank==19,"actual double172 after three prior real ascensions"):finish();return
		if not p.has(HeavenRec.KEY):
			if not await fund_wallet(980,180,500) or not await buy_from_actual_mall():finish();return
		if not ck(await enter_heaven(),"actual original-step page"):finish();return
		p=disk().profile
		if p[HeavenRec.KEY].phase=="token":
			var stored=HeavenRec.amount(p);var wallet=Mall.ledger(p)
			if not ck(await choose_heaven("使用实际天仙飞升令") and HeavenRec.amount(disk().profile)==stored-1 and Mall.ledger(disk().profile)==wallet,"actual UI one consumable, no double payment"):finish();return
			grade_save("m76-token-used")
		p=disk().profile
		if p[HeavenRec.KEY].phase=="ready":
			if not await fight_nine():finish();return
		var pending_sha=FileAccess.get_sha256(SLOT)
		if not ck(await reload_host() and FileAccess.get_file_as_bytes(SLOT).size()>0 and FileAccess.get_sha256(SLOT)==pending_sha and await enter_heaven() and disk().profile[HeavenRec.KEY].phase=="pending","actual nine-win pending cold read unchanged"):finish();return
		if not await confirm_ascension():finish();return
	else:
		if not ck(p[HeavenRec.KEY].phase=="ascended" and Yuan.status(p).data.level==172,"resume actual previously earned raw21 only"):finish();return
	p=disk().profile;learned=int(p.martial_lessons.known.get(Cut.ID,0))
	if learned==0:
		if not await fund_wallet(0,180,500):finish();return
		if not ck(click("本门修习"),"actual 100027 now at true original heaven gate"):finish();return
		var page=panel_();var pre_credit=Credit.balance(Credit.ledger(disk().profile))
		if not ck(page.model.rank_row(Cut.ID,1).required_god_rank==21 and enroll(page,Cut.ID,1) and Credit.balance(Credit.ledger(disk().profile))==pre_credit-180,"actual one 180 contribution for native 100027 I and silver"):finish();return
		grade_save("m76-paid-I")
		if not ck(click("返回探索"),"return after actual grade I"):finish();return
	if not ("--resume-paid-XII" in OS.get_cmdline_user_args()):
		if not await fund_wallet(0,0,500) or not await use_cut(1):finish();return
		if not ck(click("本门修习"),"actual ordinary upper-grade tree"):finish();return
		var pg=panel_()
		for n in range(2,13):
			if not ck(enroll(pg,Cut.ID,n),"actual silver paid grade "+str(n)):finish();return
		grade_save("m76-paid-XII")
		if not ck(click("返回探索") and await reload_host(),"true paid full native tree cold reload"):finish();return
	if not await fund_wallet(0,0,500) or not await use_cut(12):finish();return
	var prior_sha=FileAccess.get_sha256(SLOT)
	put(HeavenRec.OVER,{"allow_local":false})
	put(Mall.LOCAL,{})
	if not ck(await reload_host() and click("本门修习"),"cold default strict replacement closed, previously earned rights remain"):finish();return
	var final=disk().profile;var au=GP.authority(final,ui.source);var final_pg=panel_()
	if not ck(au.rank==21 and au.cap==2358 and final.martial_lessons.known[Cut.ID]==12 and final_pg.model.current_row(ui.profile,Cut.ID).rank==12 and NewPoints.status(final,ui.source).spent==5 and Authority.effective_status(final,ui.source).history.size()==8 and FileAccess.get_sha256(SLOT)==prior_sha and final.level==original_level and final.xp==original_xp,"no downgrade or repeated payment/points after strict default restore"):finish();return
	result_log.final={"rank":au.rank,"yuan":Yuan.status(final).data.level,"hero":final.level,"wins":final.wins,"silver":final.gold,"gp":gp(final),"spirit":Mall.ledger(final).balance,"sha":prior_sha,"actual_action_receipt":FileAccess.get_sha256("user://m76-action-receipts.json")}
	finish()
