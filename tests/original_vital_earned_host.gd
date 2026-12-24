extends "res://tests/god_power_host.gd"
## Two separate, genuinely earned adventures. Run once for each school. No
## stats/currency/skills/tickets are set in a profile or in an active simulator.
const LayerProof=preload("res://game/school_vital_layers.gd")
const Ranks=preload("res://game/original_vital_ranks.gd")
var sid_=0
var verify_rank=0
func finish():
	if failures.is_empty() and not result_log.has("final"):ck(false,"all requested true earned casts and atomic victories completed")
	if is_instance_valid(ui):ui.free()
	print("ORIGINAL_VITAL_HOST ",JSON.stringify({"sid":sid_,"passed":passed,"errors":failures,"proof":result_log,"home":OS.get_environment("HOME")}));quit(0 if failures.is_empty() else 1)
func panel_():
	for n in ui.body.find_children("*","Control",true,false):
		if n.has_method("tree_point") or n.has_method("tree_position"):return n
	return null
func save_copy(tag:String):
	var filename="m54-school%d-%s.json"%[sid_,tag];grade_save(filename.trim_suffix(".json"))
	print("VITAL_CHECKPOINT ",filename," ",FileAccess.get_sha256(SLOT))
func enroll(pg,id:String,grade:int)->bool:
	var row=pg.model.rank_row(id,grade)
	if row.is_empty() or not click(pg.model.rows.get(id,{}).get("name","")) or pg.pick!=id:
		printerr("VITAL_SELECT ",id," grade=",grade," exists=",not row.is_empty()," picked=",pg.pick," why=",pg.model.check(ui.profile,id));return false
	var p=disk().profile;var pre=int(p.gold)
	var expected=pg.model.tuition(id,grade) if sid_==2 else int(pg.model.cfg.fees[id]) if grade==1 else pg.model.rank_for(id).fee(id,grade)
	if not click("预览修习" if grade==1 else "预览升阶") or not click("确认修习" if grade==1 else "确认升阶"):
		printerr("VITAL_PURCHASE ",id," grade=",grade," why=",pg.status.text," preflight=",pg.model.check(ui.profile,id));return false
	var v=disk().profile
	return v.gold==pre-expected and v[pg.model.store_key()].known[id]==grade
func prepare()->bool:
	var p=ui.profile
	if not ck(p.created_role.school_id==sid_ and p.created_role.opening_mode=="adventure" and p.level>=180 and p.wins>0,"real earlier same-school ordinary adventure and level"):return false
	if not Yuan.status(p).exists:
		if not ck(click("幻兽与装备") and click("装备与战利品") and click("元婴") and click("凝结元婴"),"open actual school owner formation"):return false
		var yp=null
		for n in ui.body.get_children():
			if "confirm" in n and "awaken" in n:yp=n;break
		if not ck(yp!=null and yp.confirm.visible and press(yp.confirm.get_ok_button()),"real condensation confirmed"):return false
		await process_frame
		if not ck(Yuan.status(ui.profile).data.level==1 and click("返回人物") and click("返回探索"),"no gifted Yuan level"):return false
	for i in 6:
		var q=Rise.eligibility(ui.profile,ui.source)
		if q.ok and (q.eligible or q.phase in ["pending","ascended"]):break
		if not ck(click("进入斗法") and await yuan_turn() and click("辅助") and click("元婴参战") and await origin_win() and ui.sim.snapshot().yuanying.active=="yuan" and click("返回地图"),"true Yuan-active ordinary win "+str(i)):return false
		print("VITAL_YUAN ",Yuan.status(ui.profile).data.level," tickets=",DisasterReady.status(ui.profile).practice_count)
	var q=Rise.eligibility(ui.profile,ui.source)
	if q.phase=="ascended":return true
	if not ck(click("资源台"),"authorized actual ascension desk"):return false
	if q.phase=="mortal":
		if not ck(q.ok and q.eligible,"both true 130 and 3 practice tickets"):return false
		var work=await open_formal(test_cfg("refill"))
		if not ck(work!=null,"actual nine-wave formal session"):return false
		for j in 9:
			if not ck(await origin_win() and work.completed==j+1,"true formal wave "+str(j+1)):return false
			print("VITAL_WAVE ",j+1)
			if j<8 and not await next_wave(j):return false
		ui.refresh_battle()
		var saveb=ui.stage.get_node("BattleHUD/LocalShortcuts").get_node_or_null("SaveFormalAscension")
		if not ck(is_instance_valid(saveb) and press(saveb) and Rise.status(disk().profile).phase=="pending" and click("返回资源台"),"nine real battles earn pending without granting GP"):return false
	if not ck(click("飞升 · 本机九阵晋升"),"open actual separate promote"):return false
	var f=form_()
	if not ck(is_instance_valid(f) and press(f.find_child("ConfirmLocalAscension",true,false)),"separate confirm"):return false
	await process_frame
	if not ck(press(f.confirmation.get_ok_button()) and Rise.status(disk().profile).rank==11,"promote to actual first immortal"):return false
	save_copy("ascended")
	return await reload_host()
func funded()->bool:
	for i in 4:
		var p=disk().profile;var c=Credit.ledger(p)
		if gp(p)>=500 and Credit.balance(c)>=180:return true
		if not ck(click("进入斗法") and await yuan_turn() and await charge_to(500) and await real_finish() and click("返回地图"),"real ordinary actions for 500GP and shared contribution"):return false
	return gp(disk().profile)>=500 and Credit.balance(Credit.ledger(disk().profile))>=180
func use_(id:String,tier:int)->bool:
	if not ck(click("进入斗法") and await yuan_turn(),"real source owner turn "+id):return false
	var s=ui.sim;var u=s.units.hero1;var row=s._skill(id);var legal=s.targets(id)
	if not ck(row.get("rank")==tier and not legal.is_empty(),"true learned rank "+id):return false
	var target=str(legal.back());var initial=int(u.god_power);var m=int(u.mp)
	var e=await actual_cmd(id,target)
	var casts=e.get("events",[]).filter(func(ev):return ev.kind=="cast" and ev.skill==id)
	var effects=e.get("events",[]).filter(func(ev):return ev.kind in ["buff","debuff","resist"] and ev.skill==id)
	if not ck(e.get("ok",false) and casts.size()==1 and casts[0].rank==tier and (row.gp_cost==0 or casts[0].gp_before==initial and casts[0].gp_after==initial-int(row.gp_cost)) and m-int(u.mp)==int(row.cost) and not effects.is_empty(),"actual cost/rank/live target effect "+id):return false
	var applied=effects.filter(func(ev):return ev.kind in ["buff","debuff"])
	if not ck(not applied.is_empty() and applied.all(func(ev):return ev.rank==tier and ev.source_body==u.source_appearance and ev.target_body==s.units[ev.target].source_appearance and LayerProof.states(s.units[ev.target]).get(id,{}).get("rank")==tier),"stored source identity on live bodies with correct cast rank "+id):return false
	result_log[id+":"+str(tier)]={"mp":m-int(u.mp),"gp_cost":row.gp_cost,"gp_before":initial,"gp_after_action":u.god_power,"accepted":effects.size(),"events":effects}
	if not ck(await real_finish() and click("返回地图") and GP.ledger(disk().profile,GP.authority(disk().profile,ui.source)).spent>=int(row.gp_cost),"win and persisted real net ticket "+id):return false
	return true
func run():
	root.size=Vector2i(1150,780);var h=OS.get_environment("HOME")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--school="):sid_=int(a.trim_prefix("--school="))
		if a.begins_with("--verify-earned-rank="):verify_rank=int(a.trim_prefix("--verify-earned-rank="))
	if not ck(sid_ in [2,3] and h.get_file().begins_with("kx-m54-vital-host-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and FileAccess.file_exists(SLOT),"isolated working copy"):finish();return
	put("user://rules.local.json",{"initial_xp_curve":"flat","level_xp":1,"reward_xp":45,"reward_gold":2000})
	put(Yuan.OVERRIDE,{"level_xp":1,"hp":5000,"atk":600,"def":300})
	put(Credit.OVER,{"local_contribution_per_ordinary_win":100});put(GP.OVER,{"recovery_per_action":100})
	if not ck(await start_host(),"real cold host"):finish();return
	result_log.start_sha=FileAccess.get_sha256(SLOT)
	if verify_rank!=0:
		var ids_verified=[Ranks.SPRING] if sid_==2 else Ranks.CURSES
		var start=disk().profile;var hkey="penglai_lessons" if sid_==2 else "martial_lessons"
		if not ck(verify_rank in [1,12] and start.created_role.school_id==sid_ and Rise.status(start).rank==11 and ids_verified.all(func(id):return start.get(hkey,{}).get("known",{}).get(id)==verify_rank),"cold is actual earned requested school, grade and ascension"):finish();return
		for id in ids_verified:
			if not await use_(id,verify_rank):finish();return
		result_log.final={"gold":ui.profile.gold,"gp":gp(ui.profile),"wins":ui.profile.wins};finish();return
	if not await prepare():finish();return
	if not await funded():finish();return
	var ids=[Ranks.SPRING] if sid_==2 else Ranks.CURSES
	if not ck(click("本门修习"),"open actual school UI"):finish();return
	var pg=panel_()
	if not ck(pg!=null and pg.model.sid==sid_,"real school control"):finish();return
	if sid_==3:
		for id in ["300005","300067"]:
			if not pg.model.read(ui.profile).known.has(id) and not ck(enroll(pg,id,1),"true prerequisite "+id):finish();return
	for id in ids:
		if not pg.model.read(ui.profile).known.has(id) and not ck(enroll(pg,id,1),"true paid first grade "+id):finish();return
	if not ck(click("返回探索") and await reload_host(),"actual cold after paid I"):finish();return
	save_copy("I")
	for id in ids:
		if not await use_(id,1):finish();return
	if not ck(await funded() and click("本门修习"),"earned funding before rank chain"):finish();return
	pg=panel_()
	for id in ids:
		for t in range(2,13):
			if not ck(enroll(pg,id,t),"actual fee and prerequisite "+id+":"+str(t)):finish();return
	if not ck(click("返回探索") and await reload_host(),"cold after every original grade was paid"):finish();return
	save_copy("XII")
	for id in ids:
		if not await use_(id,12):finish();return
	result_log.final={"gold":ui.profile.gold,"gp":gp(ui.profile),"wins":ui.profile.wins};finish()
