extends "res://tests/disaster_trial_host.gd"
const Rise=preload("res://game/local_ascension.gd")
var qualified={}
var qualified_bytes=PackedByteArray()
var qualified_sha=""
func finish():
	if is_instance_valid(ui):ui.free()
	print("LOCAL_ASCENSION_HOST ",JSON.stringify({"passed":passed,"errors":failures,"actual":audit,"home":OS.get_environment("HOME")}));quit(0 if failures.is_empty() else 1)
func form_():
	return ui.body.find_child("FormalLocalAscensionPage",true,false)
func origin_win()->bool:
	if ui.sim.result=="win":return true
	if ui.sim.result!="" or not click("自动 / 手动"):return false
	var until=Time.get_ticks_msec()+130000
	while ui.sim.result=="" and Time.get_ticks_msec()<until:
		ui.auto_t.timeout.emit();await process_frame
	while ui.battle_presentation_blocked() and Time.get_ticks_msec()<until:await process_frame
	return ui.sim.result=="win"
func yuan_turn()->bool:
	# Actual round controller chooses guards, not assigning a turn or RNG.
	var until=Time.get_ticks_msec()+50000
	while ui.sim.result=="" and Time.get_ticks_msec()<until:
		if ui.battle_presentation_blocked():await process_frame;continue
		if ui.sim.actor=="hero1":return true
		if ui.sim.actor.begins_with("enemy"):ui.auto_t.timeout.emit()
		elif not click("防御"):return false
		await process_frame
	return false
func stable_qualified()->bool:
	return qualified_bytes==FileAccess.get_file_as_bytes(SLOT) and qualified_sha==ui.slot_revision and Compare.same_data(qualified,ui.profile) and Compare.same_data(qualified,disk().profile)
func open_formal(cfg_:Dictionary):
	put(NineTrial.LOCAL,cfg_)
	if ui.screen!="home" or not click("飞升 · 本机九阵晋升"):return null
	var f=form_()
	if not is_instance_valid(f):return null
	if not ck(not f.find_child("FormalReplacementAscension",true,false).disabled and f.find_child("FormalOriginalAscension",true,false).disabled and f.find_child("ConfirmLocalAscension",true,false).disabled,"actual eligible fallback separate from missing original and no prior flight"):return null
	if not press(f.find_child("FormalReplacementAscension",true,false)):return null
	await process_frame
	if not press(f.confirmation.get_ok_button()) or ui.screen!="battle" or not ui.sparring_backup.get("formal_ascension",false):return null
	return ui.sparring_backup.disaster_plan
func next_wave(w:int)->bool:
	await process_frame
	var deadline=Time.get_ticks_msec()+20000
	while ui.battle_presentation_blocked() and Time.get_ticks_msec()<deadline:await process_frame
	ui.refresh_battle()
	return click("确认进入第%d战"%(w+2))
func current_wave(plan,w:int)->bool:
	var s=ui.sim
	if not ck(plan.sim==s and plan.index==w and s.battle_id=="" and plan.wave.rows.size()==NineTrial.slot_count(w),"actual distinct formal wave "+str(w+1)):return false
	for u in s.units.values():
		if u.side=="enemy" and not ck(ui.stage.loaded.get(u.id,false),"real enemy body "+str(u.id)):return false
	var hud=ui.stage.get_node("BattleHUD")
	return ck(not hud.medicine.authorized() and not hud.wild_capture and stable_qualified(),"ordinary item/reward paths closed, qualified file exactly unchanged")
func run():
	root.size=Vector2i(1100,700);var h=OS.get_environment("HOME").simplify_path();var resume="--resume-qualified" in OS.get_cmdline_user_args()
	if not ck(h.get_file().begins_with("kx-formal-ascension-host-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and FileAccess.file_exists(SLOT)==resume,"independent real single-player save"):finish();return
	# Exact official rank requires both true levels >=130. These isolated
	# experience thresholds shorten real earned battles, not the gate.
	put("user://rules.local.json",{"initial_xp_curve":"flat","level_xp":1,"reward_xp":45})
	put(Yuan.OVERRIDE,{"level_xp":1,"hp":5000,"atk":600,"def":300})
	if resume:
		if not ck(await start_host(),"cold genuine previously qualified save"):finish();return
	else:
		if not ck(await new_adventure() and ui.profile.level==13 and not ui.profile.has(Rise.KEY) and not ui.profile.has(Yuan.KEY),"actual formal new owner"):finish();return
		# Early honest guard. Lower the local preflight display only; actual
		# promotion always requires original double130.
		var read=Rise.eligibility(ui.profile,ui.source)
		if not ck(read.ok and not read.eligible and read.source.rank==11 and read.source.gp_limit==1000 and read.source.raw_recovery==10,"raw actual first immortal rank and strict original levels"):finish();return
		for i in 3:
			if not ck(click("进入斗法") and await origin_win() and click("返回地图"),"actual ordinary owner progression "+str(i+1)):finish();return
			print("ASCEND_OWNER_LEVEL ",ui.profile.level)
		if not ck(int(ui.profile.level)>=130 and not ui.profile.has(Yuan.KEY),"actual earned owner130 before Yuan"):finish();return
		if not ck(click("幻兽与装备") and click("装备与战利品") and click("元婴") and click("凝结元婴"),"real owner level qualifies original Yuan70 gate"):finish();return
		var yp=null
		for n in ui.body.get_children():
			if "confirm" in n and "awaken" in n:yp=n;break
		if not ck(yp!=null and yp.confirm.visible and press(yp.confirm.get_ok_button()),"actual confirmation condensation"):finish();return
		await process_frame
		if not ck(Yuan.status(ui.profile).data.level==1 and click("返回人物") and click("返回探索"),"actual Yuan begins level1, no injected level"):finish();return
		for i in 3:
			if not ck(click("进入斗法") and await yuan_turn() and click("辅助") and click("元婴参战") and await origin_win() and ui.sim.snapshot().yuanying.active=="yuan" and click("返回地图"),"actual Yuan-active ordinary progression "+str(i+1)):finish();return
			print("ASCEND_YUAN_LEVEL ",Yuan.status(ui.profile).data.level," practice=",DisasterReady.status(ui.profile).practice_count)
		if not ck(int(ui.profile.level)>=130 and Yuan.status(ui.profile).data.level==130 and DisasterReady.status(ui.profile).practice_count>=3,"actual earned double130 plus three unique ordinary Yuan wins"):finish();return
		await process_frame;await process_frame
		var f=FileAccess.open("user://m52-earned-qualified.json",FileAccess.WRITE);f.store_buffer(FileAccess.get_file_as_bytes(SLOT));f.close()
	if not ck(ui.screen=="world" and click("资源台"),"actual world to resource desk"):finish();return
	await process_frame;await process_frame
	qualified=ui.profile.duplicate(true);qualified_bytes=FileAccess.get_file_as_bytes(SLOT);qualified_sha=ui.slot_revision
	var elig=Rise.eligibility(ui.profile,ui.source)
	if not ck(elig.ok and elig.eligible and elig.phase=="mortal" and stable_qualified(),"genuine cold source eligibility after actual battles"):finish();return
	audit.eligible={"hero":elig.hero_level,"yuan":elig.yuan_level,"practice":elig.practice_count,"wins":qualified.wins,"gold":qualified.gold}
	# Lowered readiness display cannot substitute real original levels.
	var fake=qualified.duplicate(true);fake.level=129
	ck(not Rise.eligibility(fake,ui.source).eligible and not Rise.ascend(qualified,ui.source).ok,"strict original eligibility and no pending/no rank")
	if "--strict-only" in OS.get_cmdline_user_args():
		await strict_optional()
		return
	# First actual battle and exit leaves save exactly the same.
	var plan=await open_formal(test_cfg("refill"))
	if plan==null or not await current_wave(plan,0):finish();return
	if not ck(not plan.candidate(qualified).ok and not ui._store_slot(qualified,ui.world_record).ok and await origin_win() and plan.completed==1 and stable_qualified(),"real first battle cannot grant or write readiness"):finish();return
	if not ck(click("退出本机九阵") and stable_qualified() and ui.screen=="home","exit one victory, zero qualification"):finish();return
	# Actual carry mode default-like defeat: all losses from real rounds.
	plan=await open_formal(test_cfg("carry"))
	if plan==null:finish();return
	var failures_real=[]
	for w in 9:
		if not await current_wave(plan,w):finish();return
		if ui.sim.result=="":
			await origin_win()
		var rec=plan.history[-1] if not plan.history.is_empty() else {}
		if not ck(not rec.is_empty() and rec.wave==w+1 and stable_qualified(),"real carry result "+str(w+1)):finish();return
		failures_real.append(rec.result)
		if plan.state=="failed":
			if not ck(rec.result=="lose" and not plan.candidate(qualified).ok and click("返回资源台") and stable_qualified(),"default real defeat remains mortal and retryable"):finish();return
			break
		if not await next_wave(w):finish();return
	if not ck(not failures_real.is_empty() and failures_real[-1]=="lose","actual carried lightning eventually defeats party"):finish();return
	audit.defeat=failures_real
	# Explicit independent balance for full acceptance, real fights
	# including ten distinct slots. No assignment of simulated results.
	plan=await open_formal(test_cfg("refill"))
	if plan==null:finish();return
	var counts=[]
	for w in 9:
		if not await current_wave(plan,w) or not await origin_win():finish();return
		if not ck(plan.completed==w+1 and stable_qualified(),"real actual formal win "+str(w+1)):finish();return
		counts.append(NineTrial.slot_count(w))
		if w<8:
			if not await next_wave(w):finish();return
	if not ck(counts==[1,2,3,4,6,7,8,9,10] and plan.state=="complete" and plan.history.size()==9 and plan.candidate(qualified).ok and not plan.advance().ok,"actual all nine complete and no tenth"):finish();return
	ui.refresh_battle()
	var b=ui.stage.get_node("BattleHUD").ftr.get_node_or_null("SaveFormalAscension")
	var lock=ProjectSettings.globalize_path(SLOT)+".writing"
	if not ck(is_instance_valid(b) and not b.disabled and DirAccess.make_dir_absolute(lock)==OK,"actual CAS simulated write lock"):finish();return
	var attempted=press(b);DirAccess.remove_absolute(lock)
	if not ck(attempted and stable_qualified() and not plan.settled,"failed exact save retry, no partial qualification"):finish();return
	if not ck(press(b) and plan.settled and Rise.status(disk().profile).phase=="pending" and Rise.status(disk().profile).rank==0 and plan.candidate(qualified).ok==false,"only one actual nine-wave qualification saved"):finish();return
	var saved=disk().profile;var st=Rise.status(saved)
	var without=saved.duplicate(true);without.erase(Rise.KEY)
	if not ck(Compare.same_data(without,qualified) and st.record.waves.size()==9 and st.record.mode=="practice","only pending field changes, no ordinary reward or fake original claim"):finish();return
	audit.pending=st.record
	if not ck(click("返回资源台") and await reload_host() and Rise.status(ui.profile).phase=="pending" and click("资源台") and click("飞升 · 本机九阵晋升"),"genuine pending cold reload, separate promotion"):finish();return
	var f=form_()
	if not ck(is_instance_valid(f) and f.find_child("FormalReplacementAscension",true,false).disabled and press(f.find_child("ConfirmLocalAscension",true,false)),"actual separate confirm after pending, no replay"):finish();return
	await process_frame
	if not ck(press(f.confirmation.get_ok_button()) and Rise.status(disk().profile).phase=="ascended" and Rise.status(disk().profile).rank==11,"actual rank11 CAS confirmation, no fake GP"):finish();return
	var end=disk().profile
	if not ck(not Rise.ascend(end,ui.source).ok and not Rise.eligibility(end,ui.source).eligible and end.gold==qualified.gold and end.wins==qualified.wins and end.level==qualified.level,"actual promotion no duplicate rewards/GP, original state intact"):finish();return
	if not ck(await reload_host() and Rise.status(ui.profile).rank==11,"cold actual selected local ascension durable"):finish();return
	audit.final=Rise.status(ui.profile);finish()

func strict_optional():
	# Genuine prior earned double130 bytes, not a mocked result.
	put(Rise.ASCEND_OVERRIDE,{"allow_substitute":false,"retry_on_defeat":false})
	if not ck(click("飞升 · 本机九阵晋升"),"actual strict original-required page"):finish();return
	var f=form_()
	if not ck(is_instance_valid(f) and f.find_child("FormalReplacementAscension",true,false).disabled and f.find_child("FormalOriginalAscension",true,false).disabled and stable_qualified(),"no original full source means actual strict mode disables both"):finish();return
	if not ck(click("返回资源台"),"return strict preflight"):finish();return
	put(Rise.ASCEND_OVERRIDE,{"allow_substitute":true,"retry_on_defeat":false})
	var plan=await open_formal(test_cfg("carry"))
	if plan==null:finish();return
	for w in 9:
		if not await current_wave(plan,w):finish();return
		if ui.sim.result=="":await origin_win()
		if plan.state=="failed":
			var until=Time.get_ticks_msec()+20000
			while ui.battle_presentation_blocked() and Time.get_ticks_msec()<until:await process_frame
			ui.refresh_battle()
			var btn=ui.stage.get_node("BattleHUD").ftr.get_node_or_null("SaveFormalAscension")
			print("STRICT_FAIL_BUTTON ",JSON.stringify({"present":is_instance_valid(btn),"text":btn.text if is_instance_valid(btn) else "","disabled":btn.disabled if is_instance_valid(btn) else true,"unlocked":not ui.battle_presentation_blocked(),"stable":stable_qualified(),"state":plan.state,"cfg":plan.asc_cfg}))
			if not ck(is_instance_valid(btn) and btn.text.contains("失败记录") and not btn.disabled and stable_qualified(),"actual defeat strict branch before save"):finish();return
			if not ck(press(btn) and plan.settled and Rise.status(disk().profile).phase=="failed" and Rise.status(disk().profile).rank==0,"actual failure record only, no qualification"):finish();return
			var raw=disk().profile;var old=raw.duplicate(true);old.erase(Rise.KEY)
			if not ck(Compare.same_data(old,qualified) and not Rise.ascend(raw,ui.source).ok and not Rise.eligibility(raw,ui.source).eligible,"no ordinary rewards, no ascension on true defeat"):finish();return
			if not ck(click("返回资源台") and await reload_host() and Rise.status(ui.profile).phase=="failed" and not Rise.eligibility(ui.profile,ui.source).eligible,"actual failed cold reload prevents retry"):finish();return
			audit.failed=Rise.status(ui.profile).record;finish();return
		if not ck(stable_qualified() and await next_wave(w),"strict success continues no write"):finish();return
	ck(false,"expected real carry defeat");finish()
