extends "res://tests/local_ascension_host.gd"
## Two real formal waves from an independently earned, pre-challenge save.
## No fabricated slots, no direct assignment of HP or victory, no rewards.
func finish():
	if is_instance_valid(ui):ui.free()
	print("FORMAL_DISASTER_VISUAL_HOST ",JSON.stringify({"passed":passed,"errors":failures,"evidence":audit}));quit(0 if failures.is_empty() else 1)
func source_wave(plan,w:int)->bool:
	var s=ui.sim;var stage=ui.stage;var count=NineTrial.slot_count(w)
	var expected=NineFormation.disaster_ids(count)
	var actual:Array=[]
	var bodies:Array=[]
	var nodes:Array=[]
	var receipts:Array=[]
	var total=0
	for id in s.units:
		var u=s.units[id]
		if u.side=="enemy":
			actual.append(id)
			var row=plan.wave.rows[bodies.size()]
			var avatar=stage.actors.get(id)
			if not is_instance_valid(avatar) or not stage.loaded.get(id,false) or avatar.unit_id!=u.source_appearance or stage.actor_sources.get(id)!=row.avatar or str(u.source_type)!=str(row.type_id):return false
			var node_id=avatar.get_instance_id()
			if node_id in nodes:return false
			nodes.append(node_id);bodies.append([id,str(u.source_appearance),str(u.source_type)])
	for loss in plan.wave.losses:
		var id=str(loss.seat);var amount=int(loss.loss);var current=s.units[id];total+=amount
		if current.hp!=loss.hp or loss.from-loss.hp!=amount:return false
		var tips=stage.tips.filter(func(t):return t.id==id and t.text=="雷击 −%d"%amount)
		if amount>0 and tips.size()!=1:return false
		if amount==0 and not tips.is_empty():return false
		receipts.append([id,int(loss.from),int(loss.hp),amount,tips.size()])
	if not ck(actual==expected and not s.units.has("enemy%d"%(count+1)) and stage.actors.size()==s.units.size() and s.battle_id=="" and stable_qualified(),"distinct actual source bodies and one-only/two-only game slots"):return false
	var hud=stage.get_node("BattleHUD")
	if not ck(plan.mode=="practice" and plan.wave.percent==NineTrial.Source.LIGHTNING[w] and stage.sk_fx.issued_fx==0 and stage.sk_fx.issued_sounds==0 and ui.header_tag.text.contains("本机晋升") and not hud.medicine.authorized() and not hud.wild_capture,"real lightning numerals with no invented original source group, sound or prize"):return false
	if not ck(receipts.size()>0 and total>0 and stage.tips.filter(func(t):return str(t.text).begins_with("雷击 −")).size()==receipts.filter(func(t):return t[3]>0).size(),"one immediate visual receipt per actual positive loss"):return false
	audit["wave_%s"%str(w+1)]={"bodies":bodies,"losses":receipts,"lightning_percent":plan.wave.percent,"actual_loss":total,"original_fx_issued":int(stage.sk_fx.issued_fx),"original_audio_issued":int(stage.sk_fx.issued_sounds),"gate":stage.last_presentation.duplicate(true)}
	return true
func owner_control()->bool:
	var deadline=Time.get_ticks_msec()+60000
	while Time.get_ticks_msec()<deadline and ui.sim.result=="":
		ui.auto_t.stop()
		if ui.battle_presentation_blocked():await process_frame;continue
		if ui.sim.actor=="hero1":return true
		if ui.sim.actor.begins_with("enemy"):ui.auto_t.timeout.emit()
		elif not click("防御"):return false
		await process_frame
	return false
func explicit_first_target()->bool:
	var stage=ui.stage
	var deadline=Time.get_ticks_msec()+10000
	while stage.size.x<160 and Time.get_ticks_msec()<deadline:ui.auto_t.stop();await process_frame
	if not await owner_control():return false
	if not click("普攻") or stage.legal!=["enemy1"]:return false
	var p=stage._chest("enemy1");var pos=stage._foot("enemy1")
	if stage._target_at(p)!="enemy1" or stage._target_at(pos)!="enemy1":return false
	var s=ui.sim;var before=int(s.units.enemy1.hp)
	step_target("enemy1");await process_frame
	if int(s.units.enemy1.hp)>=before:return false
	audit.first_target={"original_body":s.units.enemy1.source_appearance,"arena_size":str(stage.size),"actual_click":[p.x,p.y],"hp":[before,int(s.units.enemy1.hp)]}
	return true
func run():
	root.size=Vector2i(1280,800)
	var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-formal-ascension-host-fx-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(h+"/") and FileAccess.file_exists(SLOT),"genuine qualified test slot copied privately"):finish();return
	# Same explicit independent accelerators used while actually earning the
	# qualified source test profile. The levels/three victories are saved proof.
	put("user://rules.local.json",{"initial_xp_curve":"flat","level_xp":1,"reward_xp":45})
	put(Yuan.OVERRIDE,{"level_xp":1,"hp":5000,"atk":600,"def":300})
	OS.set_environment("KX_PRESENTATION_MODE","native")
	if not ck(await start_host() and ui.screen=="world" and click("资源台"),"true previously qualified cold load and real resource desk"):finish();return
	await process_frame;await process_frame
	qualified=ui.profile.duplicate(true);qualified_bytes=FileAccess.get_file_as_bytes(SLOT);qualified_sha=ui.slot_revision
	var eligibility=Rise.eligibility(qualified,ui.source)
	if not ck(eligibility.ok and eligibility.eligible and eligibility.phase=="mortal" and eligibility.hero_level>=130 and eligibility.yuan_level>=130 and eligibility.practice_count>=3 and stable_qualified(),"actual legitimate original eligibility, no preexisting flight"):finish();return
	var plan=await open_formal(test_cfg("refill"))
	if plan==null or not source_wave(plan,0):finish();return
	if not ck(ui.battle_presentation_blocked(),"actual opening receipt shares presentation gate"):finish();return
	if not ck(await explicit_first_target(),"real solo enemy original position and manual mouse hit"):finish();return
	OS.set_environment("KX_PRESENTATION_MODE","fast")
	var until=Time.get_ticks_msec()+20000
	while ui.battle_presentation_blocked() and Time.get_ticks_msec()<until:await process_frame
	if not ck(await origin_win() and plan.completed==1 and stable_qualified(),"real first win no premature save or rank"):finish();return
	# New scene opens synchronously on an explicit next-wave confirmation.
	OS.set_environment("KX_PRESENTATION_MODE","native")
	if not ck(await next_wave(0),"actual next wave control"):finish();return
	if not source_wave(plan,1):finish();return
	if not ck(not plan.candidate(qualified).ok and stable_qualified(),"two true opening scenes cannot establish nine-victory qualification"):finish();return
	OS.set_environment("KX_PRESENTATION_MODE","fast")
	until=Time.get_ticks_msec()+20000
	while ui.battle_presentation_blocked() and Time.get_ticks_msec()<until:await process_frame
	if not ck(click("退出本机九阵") and ui.screen=="home" and stable_qualified(),"actual abort returns previous profile without rank, reward, or file edits"):finish();return
	finish()
