extends "res://tests/task_overview_host.gd"
## Actual formal new character, actual original cave terrain and on-site F. No injected receipt/progression.
const H=preload("res://quests/handoff/contract.gd")
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("NPC_DISPATCH_HOST ",JSON.stringify({"passed":passed,"failed":failures,"evidence":stations}));quit(0 if failures.is_empty() else 1)
func boot()->bool:
	if is_instance_valid(ui):ui.free();ui=null;await process_frame
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui)
	return await wait_until(func():return ui.scanning==null and ui.scan_result.get("ok",false),180000)
func dispatch():return journal().npc_dispatch
func choose(id:String)->bool:
	var d=dispatch()
	for i in d.plans.size():
		if d.plans[i].id==id:
			d.listing.select(i);d.listing.item_selected.emit(i)
			return await wait_until(func():return d.reading=="" and d.requested=="" and d.selected==id,100000)
	return false
func open_dispatch()->bool:
	if not show_row("npc_dispatch") or not press(overview().open_btn):return false
	return await wait_until(func():return dispatch().win.visible and dispatch().reading=="" and dispatch().requested=="",100000)
func step_to(expected:Array)->bool:
	var d=dispatch();var w=ui.world_view
	if not press(d.nav) or d.win.visible:return false
	if not await wait_until(func():return w.state().steps_left==0,60000):return false
	if not ck(w.state().cell==expected and d.routing==d.selected,"actual native walk to "+str(expected)):return false
	var e=InputEventKey.new();e.pressed=true;e.keycode=KEY_F;w._unhandled_key_input(e)
	return d.win.visible and not d.act.disabled and d.contact_phase in [0,1]
func original_total()->int:
	return int(ui.profile.level)*int(ui.book.values.level_xp)+int(ui.profile.xp)
func cold_receipt()->void:
	var prior=FileAccess.get_file_as_bytes(SLOT)
	if not ck(await boot() and ui.screen=="world" and ui.world_view.state().map=="5topure05-01","cold startup genuine cave"):done();return
	var d=ui.profile.get(H.KEY,{}).get("3600",{})
	if not ck(d.get("phase")==2 and d.get("xp")==126 and d.get("owner",{}).get("name")=="花间行客","known actual fixture receipt not introduced during test"):done();return
	if not ck(await open_dispatch(),"rehydrate selected actual dispatcher"):done();return
	if not ck(dispatch()._state().get("done",false) and dispatch().act.disabled and dispatch().nav.disabled,"genuine completed receipt frozen: "+str(dispatch()._state())):done();return
	dispatch().act.pressed.emit()
	ck(FileAccess.get_file_as_bytes(SLOT)==prior,"existing cold completion, no extra receipt/reward/rewrite")
	stations.append({"cold_actual_owner":d.owner,"actual_receipt":d,"returned_level":ui.profile.level,"returned_xp":ui.profile.xp})
	done()
func run():
	root.size=Vector2i(1280,760);var home=OS.get_environment("HOME").simplify_path()
	if "--cold-proven" in OS.get_cmdline_user_args():
		if not ck(home.get_file().begins_with("kx-npc-dispatch-cold-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"explicit isolated completed copy only"):done();return
		await cold_receipt();return
	if not ck(home.get_file().begins_with("kx-npc-dispatch-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT),"fresh isolated profile"):done();return
	if not ck(await boot() and ui.screen=="creation","actual creation screen"):done();return
	var f=form(ui.body);if f.chosen!=4:f.school_buttons[4].pressed.emit()
	if f.leader!=0:f.body_buttons[0].pressed.emit()
	f.name_input.text="花间行客";f.name_input.text_changed.emit("花间行客")
	if not ck(click("核对创建信息") and click("确认新建并保存") and ui.screen=="world","formal fresh adventure"):done();return
	await process_frame;await process_frame
	if not ck(await wait_until(func():return not ui.person_achievement_pending and not ui.person_achievement_writing,10000),"existing deferred creation achievement finished"):done();return
	var start=ui.profile.duplicate(true);var raw=FileAccess.get_file_as_bytes(SLOT)
	if not ck(await open_dispatch() and dispatch().selected=="3600","HUD main task overview → actual original dispatch list"):done();return
	var d=dispatch();var q=d._loaded()
	if not ck(q.readiness().ok and q.facts.original_hero==12630 and q.facts.original_yuan==15156 and q.facts.award==126 and q.checks["5topure05-01"].summary.floor_refs==240,"original 3600 source, exact NPC facts and all 240 map refs decoded"):stations.append(q.readiness());done();return
	if not ck(d.act.disabled and FileAccess.get_file_as_bytes(SLOT)==raw and not ui.profile.has(H.KEY),"opening reads only, no grant or remote dialogue: "+str([d.act.disabled,FileAccess.get_file_as_bytes(SLOT)==raw,ui.profile.has(H.KEY)])):done();return
	if not ck(press(d.nav) and d.selector.visible and ui.world_view.state().map=="bamboo","ordinary map move requires explicit confirmation"):done();return
	d.selector.get_cancel_button().pressed.emit()
	if not ck(ui.world_view.state().map=="bamboo" and FileAccess.get_file_as_bytes(SLOT)==raw and press(d.nav),"cancel leaves map and disk"):done();return
	d.selector.get_ok_button().pressed.emit()
	if not ck(ui.world_view.state().map=="5topure05-01" and d.win.visible and d.act.disabled and not ui.profile.has(H.KEY),"explicit official terrain map installed, not accepted"):done();return
	if not ck(await step_to([41,28]),"actual F at original HuaHua contact"):done();return
	var lock=ProjectSettings.globalize_path(SLOT)+".writing";var prior=FileAccess.get_file_as_bytes(SLOT)
	if not ck(DirAccess.make_dir_absolute(lock)==OK and press(d.act) and FileAccess.get_file_as_bytes(SLOT)==prior and not ui.profile.has(H.KEY),"isolated save lock keeps quest unaccepted"):done();return
	DirAccess.remove_absolute(lock)
	if not ck(press(d.act) and disk().profile[H.KEY]["3600"].phase==1 and disk().profile[H.KEY]["3600"].bag.is_empty() and int(ui.profile.level)==int(start.level) and ui.profile.xp==start.xp and d.act.disabled,"first F confirmation creates owned accepted receipt, no XP"):done();return
	d.cancel();await process_frame;await process_frame
	var accepted=FileAccess.get_file_as_bytes(SLOT)
	if not ck(await boot() and ui.screen=="world" and ui.world_view.state().map=="5topure05-01" and FileAccess.get_file_as_bytes(SLOT)==accepted,"cold reload true accepted profile and cave"):done();return
	if not ck(await open_dispatch() and dispatch().selected=="3600" and dispatch().act.disabled and dispatch()._state().phase==1,"accepted task resumes, no auto-contact"):done();return
	d=dispatch()
	if not ck(await step_to([32,29]),"actual F at original steward"):done();return
	var before_total=original_total();prior=FileAccess.get_file_as_bytes(SLOT)
	if not ck(DirAccess.make_dir_absolute(lock)==OK and press(d.act) and FileAccess.get_file_as_bytes(SLOT)==prior and original_total()==before_total,"failed final write cannot spend or award"):done();return
	DirAccess.remove_absolute(lock)
	if not ck(press(d.act) and disk().profile[H.KEY]["3600"].phase==2 and disk().profile[H.KEY]["3600"].xp==126 and original_total()==before_total+126 and d.act.disabled and d.nav.disabled,"actual one-time 126 hero XP received by named role"):done();return
	await process_frame;await process_frame
	if not ck(await wait_until(func():return not ui.person_achievement_pending and not ui.person_achievement_writing,10000),"existing deferred achievement finished after settlement"):done();return
	var paid=FileAccess.get_file_as_bytes(SLOT)
	if not ck(ui.profile.gold==start.gold and ui.profile.wins==start.wins and Compare.same_data(ui.profile.get("inventory",{}),start.get("inventory",{})) and Compare.same_data(ui.profile.pets,start.pets) and not ui.profile.has("npc_route_rehearsals_v1") and not ui.profile.has("source_story_contract"),"no silver, pets, other paths or gratuitous rehearsal flags"):done();return
	if not ck(await choose("3601") and not d._loaded().readiness().ok and d._loaded().readiness().gaps.any(func(x):return str(x).contains("centercity03.dmap")) and d.act.disabled and FileAccess.get_file_as_bytes(SLOT)==paid,"next original boots token locked without original city map"):stations.append(d._loaded().readiness());done();return
	if not ck(await choose("3602") and not d._loaded().readiness().ok and d.act.disabled and FileAccess.get_file_as_bytes(SLOT)==paid,"magazine token also locked, no imaginary item"):done();return
	if not ck(await choose("3604") and not d._loaded().readiness().ok and d._loaded().readiness().gaps.any(func(x):return str(x).contains("newdesert.dmap")) and d.act.disabled,"cross-map official dialogue requires original desert"):done();return
	if not ck(await choose("3605") and not d._loaded().readiness().ok and d.act.disabled,"return route also stays locked"):done();return
	d.cancel()
	if not ck(await boot() and ui.screen=="world","completed cold startup on original cave"):done();return
	if not ck(FileAccess.get_file_as_bytes(SLOT)==paid,"completed cold slot bytes unchanged"):done();return
	if not ck(await open_dispatch(),"open original dispatcher after cold"):done();return
	if not ck(dispatch()._state().get("done",false) and dispatch().act.disabled and dispatch().nav.disabled,"cold completed receipt retains no re-pay "+str(dispatch()._state())):done();return
	stations.append({"task":"3600","official_person_xp":12630,"official_yuan_xp":15156,"paid_local_person_xp":126,"actual_npc_ids":["4175","4177"],"physical":"5topure05-01","next_missing":["centercity03.dmap","newdesert.dmap"],"raw_slot_sha256":FileAccess.get_sha256(SLOT)})
	done()
