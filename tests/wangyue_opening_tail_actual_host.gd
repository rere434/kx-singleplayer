extends "res://tests/shura_curse_poison_ranks_host.gd"
const Op=preload("res://game/wangyue_opening.gd")
const Pr=preload("res://game/wangyue_passive_ranks.gd")
func finish():
	if is_instance_valid(ui):ui.free()
	print("WANGYUE_OPENING_TAIL_ACTUAL ",JSON.stringify({"passed":passed,"errors":failures,"proof":result_log,"home":OS.get_environment("HOME")}));quit(0 if failures.is_empty() else 1)
func check_battle(n:int,mode:String)->bool:
	var before=disk().profile
	if not ck(click("进入斗法"),"actual open native ordinary battle"):return false
	var s=ui.sim;var q=s.opening_summary
	var actual_stars=Op.starter_stars(before);var allowed=Op.target_count(Op.settings().targets,actual_stars,mode)
	if not ck(q.get("rank")==n and q.mode==mode and q.cap==Pr.CAPS[n-1] and q.stars==actual_stars and q.targets==mini(2,allowed) and s.units.hero1.mp==s.units.hero1.max_mp and not Op.ID in s.units.hero1.skills,"actual passive precisely once, same native starter, no MP or action menu"):return false
	var hits=[]
	for item in q.hits:
		var v=s.units[item.id];var lost=int(v.max_hp)-int(v.hp)
		if not ck(lost==item.hp_loss and lost>0 and lost<=q.cap,"actual native enemy HP and original per-enemy maximum"):return false
		hits.append(lost)
	var prior=s.units.enemy1.hp;var rng=s.rng.state
	s._apply_opening(before)
	if not ck(s.units.enemy1.hp==prior and s.rng.state==rng,"actual repeat invocation ignored, no second RNG"):return false
	# Real ordinary fight; visual pacing independent, no fake stats/results.
	ui.auto_t.stop();ui.automated=false
	var until=Time.get_ticks_msec()+30000
	while ui.battle_presentation_blocked() and Time.get_ticks_msec()<until:await process_frame
	if ui.battle_presentation_blocked():return false
	for i in 300:
		if s.result!="":break
		var z=s.auto_step()
		if not z.ok:return false
		if i%20==19:await process_frame
	if not ck(s.result=="win","actual ordinary victory"):return false
	ui.refresh_battle();until=Time.get_ticks_msec()+30000
	while not s.battle_id in disk().profile.claimed and Time.get_ticks_msec()<until:await process_frame;ui.refresh_battle()
	if not ck(s.battle_id in disk().profile.claimed and int(disk().profile.wins)==int(before.wins)+1 and click("返回地图"),"actual settle once and return"):return false
	result_log[str(n)+":"+mode]={"stars":actual_stars,"target_policy":allowed,"actual_targets":q.targets,"hp_loss":hits,"cap":q.cap,"wins":disk().profile.wins}
	return true
func run():
	root.size=Vector2i(1280,800);sid_=5;var h=OS.get_environment("HOME")
	if not ck(h.get_file().begins_with("kx-m71-opening-host-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and FileAccess.file_exists(SLOT),"isolated actual former paid IX archive"):finish();return
	put(Pr.LOCAL_RANK,{"target_mode":"client_star"})
	put("user://presentation.local.json",{"mode":"fast"})
	if not ck(await start_host(),"real source cold load client star mode"):finish();return
	var p=disk().profile;result_log.start_sha=FileAccess.get_sha256(SLOT)
	if not ck(p.created_role.school_id==5 and p.level>=140 and p.martial_lessons.known.get(Op.ID)==9 and p.martial_lessons.known.has("501001"),"actual old paid IX and native prerequisites"):finish();return
	for n in range(10,13):
		if not ck(click("本门修习"),"actual original school page"):finish();return
		var pg=panel_()
		if not ck(pg.model.rank_row(Op.ID,n).opening_cap==Pr.CAPS[n-1] and enroll(pg,Op.ID,n) and click("返回探索"),"actual paid original grade "+str(n)):finish();return
		if not await check_battle(n,"client_star"):finish();return
	grade_save("m71-paid-XII")
	put(Pr.LOCAL_RANK,{"target_mode":"historical_base3"})
	if not ck(await reload_host() and disk().profile.martial_lessons.known[Op.ID]==12,"same actual paid XII cold load in explicit historical interpretation, no double fee"):finish();return
	if not await check_battle(12,"historical_base3"):finish();return
	put(Pr.LOCAL_RANK,{})
	if not ck(await reload_host() and click("本门修习"),"restore default strict and read unchanged actual former grade XII"):finish();return
	var pg=panel_()
	if not ck(pg.model.read(ui.profile).known[Op.ID]==12 and pg.model.current_row(ui.profile,Op.ID).is_empty() and not pg.model.check(ui.profile,Op.ID).ok,"strict doesn't erase actual learned XII or silently grant lower rank"):finish();return
	result_log.final={"wins":disk().profile.wins,"silver":disk().profile.gold,"known":disk().profile.martial_lessons.known[Op.ID]}
	finish()
