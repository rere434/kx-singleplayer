extends "res://tests/shura_curse_poison_ranks_host.gd"
const Higher=preload("res://game/local_immortal_progression.gd")
const Authority=preload("res://game/ascension_authority.gd")
const ImmortalPoints=preload("res://game/immortal_points.gd")
const Record=preload("res://game/immortal_progress_record.gd")
var out=[]
func finish():
	if is_instance_valid(ui):ui.free()
	print("ADVANCED_IMMORTAL_ACTUAL ",JSON.stringify({"passed":passed,"errors":failures,"stages":out,"home":OS.get_environment("HOME")}));quit(0 if failures.is_empty() else 1)
func view_():return ui.body.find_child("AdvancedImmortalPage",true,false)
func wait_page()->bool:
	await process_frame;await process_frame
	return ui.screen=="advanced_immortal" and is_instance_valid(view_())
func choose(label:String)->bool:
	var page=view_()
	if not is_instance_valid(page) or not click(label):return false
	if page.confirm.visible:page.confirm.get_ok_button().pressed.emit()
	await process_frame;await process_frame
	var success=ui.screen=="advanced_immortal" and is_instance_valid(view_())
	if not success:print("ADV_UI_RETURN ",ui.screen," ",label)
	return success
func play_engine(trial_tactic:bool=false)->bool:
	# No artificial HP, target, actor, RNG or result assignment. Drive the real
	# deterministic simulator's normal auto commands; headless acceleration
	# skips intermediate visualization for repeated collection trials.
	ui.auto_t.stop();ui.automated=false
	for i in 1800:
		if ui.sim.result!="":break
		var q={}
		if trial_tactic and ui.sim.actor=="hero1":
			var s=ui.sim
			var desired=[]
			# Actual legal commands, no fake mana, actor, or outcome.
			if s.round_no<=2:desired=["300028","300027","300526","300072","300054"]
			else:desired=["300072","300054","300042","attack"]
			var available=s.actions()
			for id in desired:
				if not available.any(func(z):return z.id==id and z.enabled):continue
				var legal=s.targets(id)
				if legal.is_empty():continue
				legal.sort_custom(func(a,b):return int(s.units[a].hp)<int(s.units[b].hp))
				q=s.act(id,legal[0]);break
		if q.is_empty():q=ui.sim.auto_step()
		if not q.ok:print("ADV_AUTO_REFUSAL ",ui.sim.actor," ",q);return false
		if i%32==31:await process_frame
	ui.refresh_battle();await process_frame
	return ui.sim.result=="win"
func ordinary_training(wanted:int)->bool:
	var before=disk().profile
	if not ck(ui.screen=="world" and click("进入斗法") and ui.sim.battle_id!="","actual ordinary encounter before higher Yuan cap"):return false
	if not ck(await play_engine(),"real ordinary battle won through actual auto actions"):return false
	await process_frame;await process_frame
	var after=disk().profile
	if not ck(int(after.wins)==int(before.wins)+1 and int(Yuan.status(after).data.level)==wanted and Authority.effective_status(after).rank==Authority.effective_status(before).rank,"actual ordinary victory earns next Yuan target, not a rank"):return false
	return ck(click("返回地图"),"actual ordinary battle return")
func enter_higher()->bool:
	if ui.screen=="world" and not click("资源台"):return false
	await process_frame
	if ui.screen=="home" and not click("飞升 · 本机九阵晋升"):return false
	if ui.screen=="formal_ascension" and not click("更高地仙晋升"):return false
	return await wait_page()
func fight(label:String,kind:String,accept_loss:bool=false)->bool:
	var before=disk().profile;var page=view_();var current=page.model
	if not ck(click(label),"current actual phase action"):return false
	if kind=="trial":
		if not ck(page.confirm.visible and ui.screen=="advanced_immortal" and Compare.same_data(disk().profile,before),"actual dangerous trial waits for one explicit confirmation"):return false
		page.confirm.get_ok_button().pressed.emit()
	if not ck(ui.screen=="battle" and ui.sim.battle_id=="" and not ui.sim.units.is_empty(),"actual local battle opened without ordinary ticket"):return false
	var original_hp={}
	for id in ui.sim.units:
		var u=ui.sim.units[id]
		if u.side=="enemy":
			original_hp[id]=u.hp
			if not ck(ui.stage.loaded.get(id,false),"actual original enemy body drawn"):return false
	if not ck(not ui._store_slot(before,ui.world_record).ok and not current.settle(before).ok,"midfight save/claim blocked"):return false
	var won=await play_engine(kind=="trial")
	if not won and kind=="trial" and accept_loss and ui.sim.result=="lose":
		var ends={}
		for id in ui.sim.units:
			var u=ui.sim.units[id];ends[id]={"hp":u.hp,"mp":u.mp,"atk":u.atk,"def":u.def}
		print("ADV_TRUE_TRIAL_LOSS ",JSON.stringify({"result":ui.sim.result,"round":ui.sim.round_no,"units":ends}))
		if not ck(Compare.same_data(disk().profile,before) and before[Higher.KEY].phase=="ready","real trial loss preserves one token consumption and forty-stone receipts"):return false
		if not ck(click("返回地仙进阶") and await wait_page(),"actual loss returns for retry"):return false
		return false
	if not ck(won,"actual local "+kind+" battle won, enemies="+str(original_hp.size())):print("ADV_END ",ui.sim.result);return false
	# The actual result may precede retirement of an original opening visual.
	# Wait for the real host button to become available; never bypass the
	# presentation gate or mint a receipt from a detached sim result.
	var until=Time.get_ticks_msec()+120000
	while ui.battle_presentation_blocked() and Time.get_ticks_msec()<until:
		await process_frame
	ui.refresh_battle();await process_frame
	if not ck(click("保存本机真实战绩"),"actual special settlement button"):
		print("ADV_SETTLE_GATE ",JSON.stringify({"result":ui.sim.result,"blocked":ui.battle_presentation_blocked(),"screen":ui.screen,"settled":current.settled,"plan_kind":current.live.kind}));return false
	await process_frame;await process_frame
	var after=disk().profile
	if not ck(current.settled and after.has(Higher.KEY) and ((kind=="collect" and after[Higher.KEY].collections.size()==before[Higher.KEY].collections.size()+1) or (kind=="trial" and after[Higher.KEY].phase=="pending")),"actual distinct persisted special receipt, not button only"):return false
	if not ck(int(after.wins)==int(before.wins) and after.gold==before.gold and after.get(GP.KEY)==before.get(GP.KEY) and not current.settle(after).ok,"actual alternate settlement gives no normal rewards or duplicate claim"):return false
	return ck(click("返回地仙进阶") and await wait_page(),"actual return after special battle")
func run():
	root.size=Vector2i(1280,800);sid_=2 if "--penglai-six" in OS.get_cmdline_user_args() else 3;var end_rank=16 if sid_==2 else Record.MAX_RANK;var h=OS.get_environment("HOME")
	if not ck(h.get_file().begins_with("kx-m68-advanced-host-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and FileAccess.file_exists(SLOT),"isolated real previous ascended cold archive"):finish();return
	# Test-only ordinary XP acceleration. The stage materials, levels, points
	# and original costs remain strict. Test permits repeated same-day hunts
	# rather than editing clock or inventing stones.
	put("user://rules.local.json",{"initial_xp_curve":"flat","level_xp":1,"pet_level_xp":1,"reward_xp":500})
	var opts={"allow_local":true,"repeat_same_day":true,"collect_slots":6,"exchange_route":"historical_banner"}
	if sid_==2:
		# Independent real Penglai journey; explicitly chosen easier local
		# substitute combat and ordinary contribution test acceleration.
		opts.merge({"trial_slots_base":2,"hp_base":600,"hp_step":50,"atk_base":100,"atk_step":8,"def_base":50,"def_step":6},true)
		put(Credit.OVER,{"local_contribution_per_ordinary_win":20})
	var prior=disk().profile
	if prior.has(Higher.KEY):
		# Genuine prior stage's own saved configuration, not a newly edited
		# player-state fixture. Resume the exact earned materials.
		var orig=prior[Higher.KEY].policy.duplicate();orig.erase("schema");opts=orig
	put(Higher.OVER,opts)
	if not ck(await start_host(),"true source cold app"):finish();return
	var initial=disk().profile
	var initial_rank=Authority.effective_status(initial).rank
	if not ck(initial.created_role.school_id==sid_ and initial_rank>=11 and initial_rank<=end_rank and Yuan.status(initial).data.level>=130 and (("--resume" in OS.get_cmdline_user_args()) or (initial_rank==11 and Yuan.status(initial).data.level==130 and not initial.has(Record.KEY))),"genuine prior earned initial or explicit continued stage file"):finish();return
	for target in range(initial_rank+1,end_rank+1):
		var before=disk().profile;var cap=Authority.training_cap(before,ui.source)
		if not ck(cap==Record.need_level(target) and Authority.effective_status(before).rank==target-1,"current original step cap"):finish();return
		if Yuan.status(before).data.level<cap:
			if not await ordinary_training(cap):finish();return
		if not ck(await enter_higher(),"real page after ordinary growth"):finish();return
		var page=view_();var points=ImmortalPoints.status(ui.profile,ui.source)
		if points.remaining>0:
			page.controls.atk.value=points.remaining
			var previous_yuan=disk().profile.local_yuanying.duplicate(true)
			var chose=await choose("确认分配仙阶属性")
			var paid_points=ImmortalPoints.status(disk().profile,ui.source)
			if not ck(chose and paid_points.ok and paid_points.remaining==0 and Compare.same_data(disk().profile.local_yuanying,previous_yuan),"actual independent points committed through UI"):finish();return
		if not ck(view_().model.eligibility(ui.profile).qualified and not view_().model.open(ui.profile,"green","original").ok,"strict original mode locked"):finish();return
		if not disk().profile.has(Higher.KEY):
			if not ck(await choose("选择绿兽（本机替代）"),"choose actual local collection instead"):finish();return
		var st=view_().model.state(ui.profile,view_().model.eligibility(ui.profile))
		if not ck(st.ok and st.exists,"read actual current stored local stage"):print("ADV_STATE ",JSON.stringify(st));finish();return
		var start_wins=int(ui.profile.wins);var original_gold=ui.profile.gold;var battles=st.data.collections.size()
		while st.collected<st.cost:
			if not await fight("开始收石斗法","collect"):finish();return
			battles+=1;st=view_().model.state(ui.profile,view_().model.eligibility(ui.profile))
		var found=st.collected
		if not ck(found==Record.stone_cost(target),"real material receipts reached exact original cost"):finish();return
		if st.data.phase=="collect":
			if not ck(not view_().model.exchange(ui.profile,"use").ok and await choose("兑换妖魂材料"),"actual stone exchange"):finish();return
		if disk().profile[Higher.KEY].phase=="material":
			if not ck(await choose("师门换渡劫信物"),"actual material for token"):finish();return
		if disk().profile[Higher.KEY].phase=="token":
			if not ck(await choose("使用渡劫信物"),"actual one token consumption"):finish();return
		if not ck(not view_().model.exchange(ui.profile,"use").ok,"token cannot repeat"):finish();return
		if disk().profile[Higher.KEY].phase=="ready":
			var won=await fight("开始高级本机渡劫","trial",true)
			if not won:
				if not failures.is_empty():finish();return
				var frozen=disk().profile.duplicate(true);var opts2=Higher.config().duplicate();opts2.erase("schema")
				# Explicit local retry difficulty, never reduce actual original
				# levels, 40 stones, earned material or previously paid token.
				if int(opts2.trial_slots_base)==2 and int(opts2.hp_step)<=80 and int(opts2.atk_step)<=8 and int(opts2.def_step)<=6:
					opts2.hp_step=0;opts2.atk_step=0;opts2.def_step=0
				else:
					opts2.trial_slots_base=2;opts2.hp_step=80;opts2.atk_step=8;opts2.def_step=6
				put(Higher.OVER,opts2)
				ui.advanced_immortal_page();await process_frame;await process_frame
				if not ck(await choose("确认仅调整未胜渡劫难度"),"explicit actual future trial-only retuning"):finish();return
				var altered=disk().profile
				if not ck(Compare.same_data(frozen[Higher.KEY].collections,altered[Higher.KEY].collections) and Compare.same_data(frozen.inventory,altered.inventory) and altered[Higher.KEY].phase=="ready","retuning preserves all earned materials, spent banner and original qualifiers"):finish();return
				if not await fight("开始高级本机渡劫","trial"):finish();return
		before=disk().profile;var a=GP.authority(before,ui.source);var gp0=GP.ledger(before,a);var pending=before[Higher.KEY]
		if not ck(pending.phase=="pending" and Compare.same_data(pending.trial.difficulty,Record.trial_difficulty(pending.policy,target)) and Authority.effective_status(before).rank==target-1 and before.wins==start_wins and before.gold==original_gold,"actual harder local trial won; pending not rank, no ordinary awards"):finish();return
		if not ck(await choose("确认高级本机飞升"),"explicit actual promotion confirmation"):finish();return
		var result=disk().profile;var rank=Authority.effective_status(result,ui.source);var new_auth=GP.authority(result,ui.source);var gp1=GP.ledger(result,new_auth)
		if not ck(rank.ok and rank.rank==target and rank.history.size()==target-11 and not result.has(Higher.KEY) and new_auth.cap==Authority.CAPS[target-11] and gp1.gp==gp0.gp and gp1.spent==gp0.spent and gp1.earned==gp0.earned and Compare.same_data(rank.history.back().trial.difficulty,pending.trial.difficulty) and not view_().model.exchange(result,"ascend").ok,"actual receipt-derived rank and GP conservation/no duplicate"):finish();return
		out.append({"rank":target,"hero":result.level,"yuan":Yuan.status(result).data.level,"stones":found,"collect_battles":battles,"trial_foes":pending.trial.foes.size(),"trial_policy":pending.policy,"gp":gp1.gp,"new_cap":new_auth.cap,"wins":result.wins,"slot_sha":FileAccess.get_sha256(SLOT)})
		grade_save("m68-rank-"+str(target));print("ADVANCED_CHECKPOINT ",JSON.stringify(out.back()))
		if target==end_rank:
			# The ninth rank adds the final five source-count allocations.
			var final_points=ImmortalPoints.status(ui.profile,ui.source)
			if final_points.remaining>0:
				view_().controls.atk.value=final_points.remaining
				if not ck(await choose("确认分配仙阶属性") and ImmortalPoints.status(disk().profile,ui.source).remaining==0,"actual final qualified-grade point allowance is usable"):finish();return
				grade_save("m70-penglai-final-rank-points" if sid_==2 else "m68-final-rank-points")
			break
		# Return to ordinary world through actual UI. No profile rewrite.
		if not ck(click("返回飞升") and click("返回资源台"),"actual advanced return to resource desk"):finish();return
		var entered=false
		for b in ui.body.find_children("*","Button",true,false):
			if b.text.begins_with("进入地图") and not b.disabled and b.is_visible_in_tree():b.pressed.emit();entered=true;break
		await process_frame;await process_frame
		if not ck(entered and ui.screen=="world","ordinary world re-entry"):finish();return
	if not ck(Authority.effective_status(disk().profile).rank==end_rank and await reload_host() and Authority.effective_status(disk().profile,ui.source).rank==end_rank and GP.authority(disk().profile,ui.source).cap==Authority.CAPS[end_rank-11] and ImmortalPoints.status(disk().profile,ui.source).remaining==0,"cold actual final rank and original GP cap"):finish();return
	finish()
