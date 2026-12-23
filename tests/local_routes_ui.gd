extends "res://tests/journey_ui.gd"
var observations=[]
func finish()->void:
	if is_instance_valid(ui):ui.free()
	print("LOCAL_ROUTES_UI ",JSON.stringify({"passed":passed,"failures":failures,"observations":observations}));quit(0 if failures.is_empty() else 1)
func open_routes():
	var j=ui.world_view.find_child("QuestJournalHost",true,false)
	if not j.page.visible:j.open_journal()
	if j.page.tab!="routes":j.local_routes.launch.pressed.emit()
	var deadline=Time.get_ticks_msec()+45000
	while not j.local_routes.ready_catalog and Time.get_ticks_msec()<deadline:await process_frame
	return j.local_routes
func choose(tab,id)->bool:
	var at:int=tab.shown.find(id);if at<0:return false
	tab.page.listing.select(at);tab.page.listing.item_selected.emit(at)
	return tab.selected==id
func go_f(tab,expected)->bool:
	var w=ui.world_view
	if tab.nav.disabled:return false
	tab.nav.pressed.emit()
	if not tab.act.disabled:return false
	for k in 2200:
		if w.state().steps_left==0:break
		w._process(.04)
	if w.state().cell!=expected:return false
	var e=InputEventKey.new();e.keycode=KEY_F;e.pressed=true;w._unhandled_key_input(e)
	return tab.page.visible and tab.page.tab=="routes" and not tab.act.disabled
func run()->void:
	var iso=OS.get_environment("KX_ROUTES_UI_HOME").simplify_path()
	if not ck(iso.is_absolute_path() and iso.get_file().begins_with("kx-routes-ui-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(iso+"/") and not FileAccess.file_exists(SLOT),"isolated fresh save"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	if not ck(await start_host(),"new game opens original map"):finish();return
	var tab=await open_routes()
	if not ck(tab.ready_catalog and tab.cat.metrics.get("distinct")==2995 and tab.cat.by_status.get("practice")==["3553","3600"],"both plain source catalogs; exactly two unowned two-stop patrols"):finish();return
	observations.append(tab.cat.metrics.duplicate())
	tab.group.select(1);tab.group.item_selected.emit(1);ck(not tab.shown.is_empty() and tab.nav.disabled and tab.page.goal.text.contains("本机缺"),"missing map is named, no movement")
	tab.group.select(3);tab.group.item_selected.emit(3);ck(tab.shown==["3548","3549","3550","3556","3557","3560","3603","3606","3607"] and tab.act.disabled,"nine dedicated task IDs cannot run twice")
	tab.group.select(0);tab.group.item_selected.emit(0);ck(tab.nav.disabled and tab.act.disabled and not tab.toggle.button_pressed,"explicit action opt-in, otherwise read only")
	tab.toggle.button_pressed=true;ck(tab.nav.disabled,"wrong map still cannot move")
	tab.page.hide()
	if not ck(pick_map("5topure05-01"),"same engine selects actual original cave"):finish();return
	tab=await open_routes();tab.toggle.button_pressed=true;var p0=JSON.parse_string(JSON.stringify(ui.profile));var done=[]
	for id in ["3553","3600"]:
		if not ck(choose(tab,id),"choose "+id):finish();return
		if not ck(tab.act.disabled and not tab.nav.disabled,"no remote acceptance "+id):finish();return
		if not ck(go_f(tab,[41,28]),"real path and F at HuaHua "+id):finish();return
		tab.act.pressed.emit();ck(tab.progress.phase(disk().profile,tab.row())==1 and tab.act.disabled,"accepted once and saved "+id)
		if id=="3553":
			if not ck(await reload_host(),"quit/reopen while active"):finish();return
			tab=await open_routes();tab.toggle.button_pressed=true;choose(tab,id)
			ck(tab.progress.phase(ui.profile,tab.row())==1,"route resumes but needs fresh destination F")
		var end:Array=tab.row().end.cell.duplicate()
		if not ck(go_f(tab,end),"walk and F at destination "+str(end)):finish();return
		tab.act.pressed.emit();ck(tab.progress.phase(disk().profile,tab.row())==2 and tab.act.disabled and tab.nav.disabled,"endpoint receipt, repeated click blocked")
		var saved=disk().profile;tab.act.pressed.emit();ck(saved==disk().profile,"repeated click did not change any profile data")
		done.append([id,[41,28],end])
	observations.append(done)
	if not ck(await reload_host(),"both completed reload"):finish();return
	var fresh=disk().profile
	for key in p0:ck(fresh[key]==p0[key],"ordinary economy/progression unchanged "+str(key))
	ck(fresh.npc_route_rehearsals_v1.size()==2,"only two private route receipts")
	finish()
