extends "res://tests/breeder_host.gd"
## Real fresh adventure through the master journal to TWO reward paths.
## Uses native controls, actual movement/battle timers and original NPCs; no injected role/XP/coins/results.
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("TASK_OVERVIEW_HOST ",JSON.stringify({"passed":passed,"failed":failures,"evidence":stations}));quit(0 if failures.is_empty() else 1)
func journal():
	return ui.world_view.find_child("QuestJournalHost",true,false) if ui.screen=="world" else null
func overview():
	var j=journal()
	return j.overview if is_instance_valid(j) else null
func open_overview()->bool:
	var h=overview()
	if not is_instance_valid(h):return false
	if h.visible:return true
	for b in ui.world_view.find_children("*","BaseButton",true,false):
		if b.tooltip_text.begins_with("打开任务手册"):
			return press(b) and h.visible
	return false
func row(h,id:String)->Dictionary:
	for r in h.collect():
		if r.id==id:return r
	return {}
func select_row(id:String)->bool:
	var h=overview()
	if not is_instance_valid(h) or not h.visible:return false
	if not h.objects.has(id):h.tabs.all.pressed.emit()
	if not h.objects.has(id):return false
	h.objects[id].select(0);h.tree.item_selected.emit()
	return h.selected==id
func show_row(id:String,cat:String="")->bool:
	if not open_overview() or not select_row(id):return false
	return cat=="" or row(overview(),id).cat==cat
func map_route(expected:String,id:String,cancel_first:bool=false)->bool:
	var h=overview()
	if not is_instance_valid(h) or not h.visible or h.selected!=id:return false
	if ui.world_view.state().map==expected:return true
	var raw=FileAccess.get_file_as_bytes(SLOT);var cell=ui.world_view.state().cell.duplicate()
	if cancel_first:
		# The optional global review keeps one veto opportunity; ordinary
		# default travel needs only the explicit destination button.
		var policy="user://interaction_policy.local.json"
		var f=FileAccess.open(policy,FileAccess.WRITE);f.store_string('{"confirm_ordinary":true}');f.close()
		if not ck(press(h.route_btn) and h.travel_confirm.visible and ui.world_view.state().map!=expected,"opt-in cross-map confirmation, no automatic travel "+expected):return false
		h.travel_confirm.get_cancel_button().pressed.emit();await process_frame
		if not ck(ui.world_view.state().cell==cell and FileAccess.get_file_as_bytes(SLOT)==raw and h.visible and press(h.route_btn),"cancel cross-map leaves exact file and cell"):return false
		h.travel_confirm.get_ok_button().pressed.emit()
		DirAccess.remove_absolute(policy)
	else:
		if not ck(press(h.route_btn) and not h.travel_confirm.visible,"default explicit map action has no repeat dialog"):return false
	if not ck(await wait_until(func():return ui.screen=="world" and ui.world_view.state().map==expected,25000) and h.visible and FileAccess.get_file_as_bytes(SLOT)==raw,"explicit original map selection alone does not receive reward "+expected):return false
	return select_row(id)
func claim_journey(index:int,amount:int)->bool:
	var h=overview()
	if not show_row("journey","ready"):return false
	h=overview()
	var old=ui.profile.duplicate(true)
	if not ck(h.prize.text.contains(str(amount)) and h.route_btn.disabled and press(h.open_btn) and not h.visible and Compare.same_data(old,ui.profile),"overview gives verified current reward but never acts for player"):return false
	return click("领取本站报酬") and ck(int(ui.profile.gold)==int(old.gold)+amount and int(disk().profile.journey.receipts.size())==index,"actual four-region original receipt pays once "+str(index))
func seek_journey(map_:String,index:int,amount:int)->bool:
	if not show_row("journey","active") or not await map_route(map_,"journey",index==1):return false
	var h=overview();var before=int(ui.profile.gold)
	if not ck(press(h.route_btn) and not h.visible,"actual master route starts existing four-region walk"):return false
	if not ck(await wait_until(func():return ui.journey.summary().status in ["battle","ready"],45000) and int(ui.profile.gold)==before,"natural walk reaches correct target, no receipt injected"):return false
	if ui.journey.summary().status=="battle":
		if not ck(show_row("journey","active") and press(overview().open_btn) and click("开始委托试炼"),"use actual existing quest battle button"):return false
		var win=false
		for attempt in 4:
			if not click("自动 / 手动") or not await wait_until(func():return ui.sim.result!="",120000):return false
			if ui.sim.result=="win":win=true;break
			if not click("返回地图") or not click("开始委托试炼"):return false
		if not ck(win and click("返回地图") and ui.journey.summary().status=="ready","real timed quest victory returns to map"):return false
	if not await claim_journey(index,amount):return false
	stations.append({"journey_station":index,"map":map_,"silver":ui.profile.gold,"ordinary_wins":ui.profile.wins})
	return true
func visit_story(phase:int)->bool:
	if not show_row("story"):return false
	var h=overview();var j=journal()
	if not ck(await wait_until(func():return j.story!=null,45000),"existing actual story tables checked"):return false
	h.refresh(true)
	var q=j.story.status(ui.profile);var cat="available" if phase==0 else "ready"
	if not ck(q.ok and q.stage==phase and row(h,"story").cat==cat and select_row("story") and h.prize.text.contains("126") and h.prize.text.contains("15156"),"overview true reward/ready state from paid story at phase "+str(phase)):return false
	if not await map_route("5topure05-01","story",false):return false
	var prior=FileAccess.get_file_as_bytes(SLOT);var d=q.destination
	if not ck(press(h.route_btn) and not h.visible,"overview calls the same source story route, not direct acceptance"):return false
	var w=ui.world_view
	if not ck(await wait_until(func():return w.state().steps_left==0 and w.can_talk_source_quest(),60000) and w.state().poi_npc_id==d.id and FileAccess.get_file_as_bytes(SLOT)==prior,"walk to correct original NPC, still unmodified slot"):return false
	var e=InputEventKey.new();e.pressed=true;e.keycode=KEY_F;w._unhandled_key_input(e)
	if not ck(j.story_page.visible and not j.story_page.act.disabled and FileAccess.get_file_as_bytes(SLOT)==prior,"only real nearby F opens existing story action"):return false
	if not ck(press(j.story_page.act) and int(disk().profile.source_story_contract.stage)==phase+1,"explicit actual story onsite confirmation"):return false
	j.story_page.hide()
	return true
func run():
	root.size=Vector2i(1280,760)
	var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-task-overview-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT),"new isolated adventure slot"):done();return
	if not ck(await boot() and ui.screen=="creation","normal --play creation"):done();return
	var f=form(ui.body)
	if not ck(f!=null and f.service.schools.has(4),"actual original school"):done();return
	if f.chosen!=4:f.school_buttons[4].pressed.emit()
	if f.leader!=0:f.body_buttons[0].pressed.emit()
	f.name_input.text="行记游侠";f.name_input.text_changed.emit("行记游侠")
	if not ck(click("核对创建信息") and click("确认新建并保存") and ui.screen=="world" and ui.profile.gold==0 and ui.profile.pets.size()==1,"genuine one-pet novice, no gifts injected"):done();return
	var prior=FileAccess.get_file_as_bytes(SLOT);var start=Time.get_ticks_msec()
	if not ck(open_overview(),"original HUD task control opens main task log"):done();return
	var h=overview()
	if not ck(h.tree.visible and h.objects.size()>=16 and h.objects.has("npc_dispatch") and row(h,"journey").cat=="available" and row(h,"trial").cat=="check" and row(h,"survey").cat=="check" and row(h,"first").cat=="guide","actual task tree includes all six families without pretending locked rows are available"):done();return
	if not ck(await wait_until(func():return not h.loading and journal().story!=null and journal()._hunts.size()==5,120000),"real ordinary quest sources checked by their existing readers"):done();return
	print("TASK_FIRST_PREP_MS ",Time.get_ticks_msec()-start)
	if not ck(FileAccess.get_file_as_bytes(SLOT)==prior and select_row("journey") and h.prize.text.contains("35") and h.route_btn.disabled and press(h.open_btn) and FileAccess.get_file_as_bytes(SLOT)==prior,"browsing and opening existing journey does not accept or reward"):done();return
	if not ck(click("接取四境传笺") and int(ui.profile.gold)==0,"explicit existing quest acceptance"):done();return
	if not await seek_journey("bamboo",1,35):ck(false,"first journey actual reward");done();return
	if not ck(show_row("survey") and await wait_until(func():return not overview().loading,45000) and row(overview(),"survey").cat=="available" and not FileAccess.get_file_as_string(SLOT).contains("local_southgate_survey"),"first receipt unlocks verified field survey, does not accept it"):done();return
	overview().hide()
	if not await seek_journey("southgate",2,60):ck(false,"second journey actual reward");done();return
	if not await seek_journey("hou-pk01",3,45):ck(false,"third journey actual reward");done();return
	var before_total=int(ui.profile.level)*int(ui.book.values.level_xp)+int(ui.profile.xp)
	if not await visit_story(0):ck(false,"actual original story first acceptance");done();return
	if not ck(disk().profile.source_story_contract.bag.has("2011200") and int(ui.profile.level)*int(ui.book.values.level_xp)+int(ui.profile.xp)==before_total,"actual ear-ring bag on acceptance, no prepayment XP"):done();return
	var bytes=FileAccess.get_file_as_bytes(SLOT)
	if not ck(await boot() and ui.screen=="world" and ui.world_view.state().map=="5topure05-01" and FileAccess.get_file_as_bytes(SLOT)==bytes,"cold start real cave and exact task state"):done();return
	if not await visit_story(1):ck(false,"actual original story reward");done();return
	var total=int(ui.profile.level)*int(ui.book.values.level_xp)+int(ui.profile.xp)
	if not ck(total==before_total+126 and disk().profile.source_story_contract.receipts.size()==1 and disk().profile.source_story_contract.bag.is_empty() and not disk().profile.has("source_clue_earring"),"one actual paid original story reward +126 hero experience, no fake legacy clue"):done();return
	stations.append({"story_reward":total-before_total,"story_stage":disk().profile.source_story_contract.stage,"map":ui.world_view.state().map,"original_year_reference":2009})
	# Old sources and no-award branches remain explicitly reachable through the same index.
	if not ck(show_row("3557") and await wait_until(func():return journal()._hunts.has("3557"),45000) and row(overview(),"3557").cat=="available" and row(overview(),"3557").origin.contains("本机有奖"),"actual fish source indexed with own eligibility"):done();return
	var paid=FileAccess.get_file_as_bytes(SLOT)
	if not ck(select_row("archive") and press(overview().open_btn) and journal().page.visible and journal().page.tab=="archive" and journal().page.go.disabled and FileAccess.get_file_as_bytes(SLOT)==paid,"old read-only original data still reachable from hub"):done();return
	var b=journal().page.find_child("BackToTaskOverview",true,false)
	if not ck(press(b) and overview().visible and select_row("clues") and press(overview().open_btn) and journal().page.visible and journal().page.tab=="available" and journal().model.phase()==0 and FileAccess.get_file_as_bytes(SLOT)==paid,"explicit old no-reward line stays separate and unchanged"):done();return
	journal().page.hide()
	if not ck(show_row("first") and press(overview().open_btn) and ui.world_view.get_node("ArrivalGuide").win.visible and FileAccess.get_file_as_bytes(SLOT)==paid,"actual first-path guide entry retained without grants"):done();return
	ui.world_view.get_node("ArrivalGuide").close()
	if not ck(show_row("trial") and row(overview(),"trial").cat=="check" and not row(overview(),"trial").note.is_empty() and overview().route_btn.disabled,"chapter lock remains honest; overview cannot start unearned boss"):done();return
	done()
