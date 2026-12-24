extends "res://tests/raw_collection_host.gd"
const Interrupt=preload("res://game/gather_interruption.gd")
const Same=preload("res://quests/bamboo_trial/trial.gd")
var stage_name="boot"
func finish():
	if stage_name!="complete" and failures.is_empty():failures.append("early "+stage_name)
	if is_instance_valid(ui):ui.free();ui=null
	print("GATHER_INTERRUPTION_HOST ",JSON.stringify({"passed":passed,"errors":failures,"stage":stage_name,"actual":measures,"slot":ProjectSettings.globalize_path(SLOT)}));quit(0 if failures.is_empty() else 1)
func put_(path:String,o:Dictionary):
	var f=FileAccess.open(path,FileAccess.WRITE);f.store_string(JSON.stringify(o));f.close()
func await_gather_battle()->bool:
	var deadline=Time.get_ticks_msec()+35000
	while ui.screen!="battle" and Time.get_ticks_msec()<deadline:await process_frame
	return ui.screen=="battle" and ui.gather_session.get("state")=="battle" and ui.field_previous.get("gather_token")==ui.gather_session.get("token")
func run():
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED;root.size=Vector2i(1280,800)
	var home=OS.get_environment("HOME");var seed="";var source="";var extra=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--before="):seed=arg.trim_prefix("--before=")
		elif arg.begins_with("--source="):source=arg.trim_prefix("--source=")
		elif arg.begins_with("--supplement="):extra=arg.trim_prefix("--supplement=")
	if not ck(home.get_file().begins_with("kx-gather-fight-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT) and FileAccess.file_exists(seed),"fresh isolated copy of real paid tool profile"):finish();return
	var original=JSON.parse_string(FileAccess.get_file_as_string(seed)).profile;var sha=FileAccess.get_sha256(seed)
	var old_ui_cancel="--after-ui-cancel" in OS.get_cmdline_user_args();var next_wins=int(original.wins)+1;var next_gold=int(original.gold)+72
	if not ck(original.wins==(2 if old_ui_cancel else 1) and original.gold==(129 if old_ui_cancel else 57) and original[G.KEY].cargo.is_empty() and original.inventory.get("811010")==1 and original.inventory.get("812010")==1 and original.inventory.get("840010")==1,"real predecessor contains purchased tools, no extra material"):finish();return
	put_("user://connection.json",{"root":source,"supplement":extra})
	# Actual default full job time and batch. Only local encounter chance and progress
	# are forced for isolation; no combat result, enemy stats, HP or clock is injected.
	put_(Interrupt.LOCAL,{"enabled":true,"chance_percent":100,"trigger_progress_percent":25})
	var f=FileAccess.open(SLOT,FileAccess.WRITE);f.store_buffer(FileAccess.get_file_as_bytes(seed));f.close()
	if not ck(await start_host() and choose_map("bamboo") and ui.world_view.state().tile_present==120 and ui.world_view.state().tile_references==120,"real external original bamboo terrain, true old formal role"):finish();return
	var g=await gather_host()
	if not ck(g!=null and g.loaded and g.selected=="121" and await walk_to(g,false),"original actual reachable local yellow-brass worksite"):finish();return
	if not ck(click("开始采集") and g.task=="gather" and not g.encounter_plan.is_empty() and g.task_ms==15200,"actual full 15.2sec job under default source tools"):finish();return
	var planned=g.encounter_plan.duplicate(true)
	stage_name="fight"
	if not ck(await await_gather_battle() and ui.gather_session.battle_id==ui.sim.snapshot().battle_id and not ui.field_previous.get("custom",false) and not ui.field_previous.get("drill",false),"true ordinary fight at scheduled progress, no quest or custom substitute"):finish();return
	if not ck(ui.gather_session.elapsed_ms==3800 and ui.gather_session.total_ms==15200 and Same.same_data(ui.gather_session.where,planned.where) and Same.same_data(disk().profile[G.KEY],original[G.KEY]),"actual work frozen at 3.8sec, no new ore or cooldown has been saved"):finish();return
	var bid=ui.gather_session.battle_id
	ui.block_save=true # Isolated temporary UI lock, no slot mutation.
	if not ck(await auto_win() and ui.sim.result=="win","actual native ordinary fight victory"):finish();return
	if not ck(ui.gather_session.get("state")=="battle" and bid not in disk().profile.claimed and disk().profile.wins==original.wins and Same.same_data(disk().profile[G.KEY],original[G.KEY]),"unwritten real win cannot resume or mint ore; same saved profile"):finish();return
	ui.block_save=false
	if not ck(click("重试保存战利品") and bid in disk().profile.claimed and ui.gather_session.get("state")=="ready" and Interrupt.remaining(ui.gather_session)==11400,"successful existing ordinary settlement releases exact 11.4sec work remainder"):finish();return
	var paid=disk().profile
	if not ck(paid.wins==next_wins and paid.gold==next_gold and Same.same_data(paid[G.KEY],original[G.KEY]),"one ordinary +72silver/+1win, still no raw product or special award"):finish();return
	ui.refresh_battle()
	if not ck(Same.same_data(paid,disk().profile),"repeat result presentation cannot duplicate awards or ore"):finish();return
	stage_name="resume"
	if not ck(click("返回地图"),"real return from battle"):finish();return
	await process_frame
	if not ck(ui.screen=="world" and Interrupt.remaining(ui.gather_session)==11400 and Same.same_data(ui.world_view.state().cell,planned.where.cell),"same original physical foot after return; no auto-product"):finish();return
	g=await gather_host()
	if not ck(g!=null and g.loaded and g._at(g.worker) and g.resume_row.visible and not g.resume_btn.disabled and g.work_btn.disabled and g.chooser.disabled,"real visible resume choice, no fresh work or reselection"):finish();return
	root.size=Vector2i(900,570)
	for j in 3:await process_frame
	print("GATHER_COMPACT ",root.size," / viewport ",root.get_visible_rect()," / panel ",g.page.get_global_rect()," / resume ",g.resume_btn.get_global_rect())
	if not ck(root.get_visible_rect().encloses(g.page.get_global_rect()) and g.page.get_global_rect().encloses(g.resume_btn.get_global_rect()),"resume panel/button remain in compact viewport"):
		# Keep the same live job for remaining validation even if the UI guard
		# fails. No other transaction or synthetic reconstruction.
		pass
	root.size=Vector2i(1280,800);await process_frame
	var when=Time.get_ticks_msec()
	if not ck(click(g.resume_btn.text) and g.task=="gather" and g.encounter_plan.is_empty() and ui.gather_session.is_empty() and g.task_ms==15200,"manual exact remaining timer, consumed one battle opportunity"):finish();return
	if not ck(await wait_job(g) and ui.screen=="world" and Time.get_ticks_msec()-when>=11100,"real remaining elapsed time, no second battle within same job"):finish();return
	var done=disk().profile
	if not ck(int(done[G.KEY].cargo.get("121",0))==500 and done[G.KEY].cargo.size()==1 and done[G.KEY].until.has(planned.site) and done.gold==next_gold and done.wins==next_wins and done.inventory.get("811010")==1,"normal actual gathering receipt only 500 brass and one site cooldown"):finish();return
	stage_name="abandon"
	if not ck(select_g(g,"200") and await walk_to(g,false) and click("开始采集") and await await_gather_battle(),"second legitimate resource job enters at most one genuine battlefield"):finish();return
	if not ck(ui.sim.result=="" and click("返回地图"),"leave unfinished ordinary encounter without win"):finish();return
	await process_frame
	if not ck(ui.gather_session.is_empty() and Same.same_data(disk().profile[G.KEY],done[G.KEY]) and disk().profile.wins==next_wins and disk().profile.gold==next_gold,"unfinished job gone, previously earned 500 brass preserved, no reward"):finish();return
	stage_name="cold"
	if not ck(await reload_host() and ui.gather_session.is_empty() and Same.same_data(disk().profile[G.KEY],done[G.KEY]) and int(ui.profile[G.KEY].cargo["121"])==500 and FileAccess.get_sha256(seed)==sha,"real cold host preserves only completed product, never pending ticket or altered original seed"):finish();return
	measures={"battle_id":bid,"work_ms":planned.total_ms,"trigger_ms":planned.trigger_ms,"resume_ms":11400,"raw":done[G.KEY].cargo,"silver":done.gold,"wins":done.wins,"map":planned.where.map,"domain":planned.where.domain,"cell":planned.where.cell}
	stage_name="complete";finish()
