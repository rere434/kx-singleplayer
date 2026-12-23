extends "res://tests/journey_ui.gd"
var report_data:Array=[]
func finish()->void:
	if is_instance_valid(ui):ui.free()
	print(("HUNT_UI " if qid=="3557" else "CRYSTAL_HUNT_UI "),JSON.stringify({"passed":passed,"failures":failures,"encounters":report_data}));quit(0 if failures.is_empty() else 1)
var qid:="3557"
var target:=[51,61]
var inv:="scales"
var qkey:="native_hunt_3557"
func journal():
	return ui.world_view.find_child("QuestJournalHost",true,false)
func show_fish():
	var j=journal()
	if not j.page.visible:j.open_journal()
	if j.page.tab!="hunt":j.page.hunt_title.pressed.emit()
	if j.hunt_id!=qid:
		j.page.listing.select(1);j.page.listing.item_selected.emit(1)
	return j
func walk_to_target(w,j)->bool:
	if j.page.hunt_go.disabled:return false
	j.page.hunt_go.pressed.emit()
	for k in 2200:
		if w.state().steps_left==0:break
		w._process(.04)
	return w.state().steps_left==0
func press_f(w)->void:
	var key=InputEventKey.new();key.keycode=KEY_F;key.pressed=true;w._unhandled_key_input(key)
func run()->void:
	root.size=Vector2i(1280,760);var iso=OS.get_environment("KX_HUNT_UI_HOME").simplify_path()
	if not ck(iso.is_absolute_path() and iso.get_file().begins_with("kx-hunt-ui-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(iso+"/") and not FileAccess.file_exists(SLOT),"isolated fresh save"):finish();return
	for a in OS.get_cmdline_user_args():
		if a=="--crystal":qid="3556";target=[52,42];inv="crystals";qkey="native_hunt_3556"
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	if not ck(DirAccess.dir_exists_absolute(external) and await start_host(),"real main menu to map"):finish();return
	var j=show_fish()
	if not ck(j.page.visible and j.page.tab=="hunt" and j.page.hunt_action.disabled and j.page.hunt_go.disabled,"world elsewhere: cannot remotely claim or travel"):finish();return
	j.page.hide()
	if not ck(pick_map("5topure05-01"),"existing map selector to original cave"):finish();return
	j=show_fish();var w=ui.world_view;var before=JSON.parse_string(JSON.stringify(ui.profile))
	if not ck(walk_to_target(w,j) and w.state().cell==[54,73],"walk to quest NPC by source position"):finish();return
	press_f(w)
	if not ck(j.page.visible and j.page.tab=="hunt" and not j.page.hunt_action.disabled,"F dispatch opens actual native journal at Granny"):finish();return
	j.page.hunt_action.pressed.emit()
	if not ck(disk().profile[qkey].accepted and disk().profile[qkey][inv]==0,"accepted and written"):finish();return
	for run_idx in 6: # leave first one to check a premature exit, then fight 5 actual victories
		w=ui.world_view;j=show_fish()
		if not ck(walk_to_target(w,j) and w.state().cell==target and w.state().poi_domain=="10089","walk to source objective "+str(run_idx)):finish();return
		j=show_fish()
		if not ck(j.page.hunt_action.visible and not j.page.hunt_action.disabled,"real on-site challenge enabled"):finish();return
		j.page.hunt_action.pressed.emit();await process_frame
		if not ck(ui.screen=="battle" and not ui.hunt_session.is_empty() and ui.stage.hunt_face_count==2 and ui.stage.hunt_faces.enemy1.get_width()==64,"two verified source portraits in standard interactive battle"):finish();return
		if not ck(ui.sim.units.enemy1.source_type==("425200" if qid=="3556" else "101000") and ui.sim.units.enemy1.source_appearance==("face_468" if qid=="3556" else "face_478"),"target monster type and own appearance"):finish();return
		var hud=ui.stage.get_node("BattleHUD")
		if run_idx==0:
			hud.leave_btn.pressed.emit();await process_frame
			if not ck(ui.screen=="world" and disk().profile[qkey][inv]==0 and ui.world_view.state().cell==target,"escape with zero drop, same cell"):finish();return
			continue
		hud.auto_btn.pressed.emit();var steps=0
		for t in 300:
			if ui.sim.result!="":break
			ui.advance_auto();steps+=1
		if not ck(ui.sim.result=="win" and steps>0 and ui.hunt_session.settlement.get("ok")==true,"won via real HUD + engine actions "+str(run_idx)):finish();return
		ui.refresh_battle();ck(disk().profile[qkey][inv]==run_idx and disk().profile.wins==before.wins,"one quest item, no normal win nor duplicates")
		report_data.append([run_idx,steps,int(disk().profile[qkey][inv])])
		hud.leave_btn.pressed.emit();await process_frame
		if not ck(ui.screen=="world" and ui.world_view.state().cell==target and ui.hunt_session.is_empty(),"back from dedicated combat to original location"):finish();return
		if run_idx==2:
			if not ck(await reload_host() and ui.world_view.state().map=="5topure05-01" and disk().profile[qkey][inv]==2,"fresh host resumes at two contract items"):finish();return
	j=show_fish();w=ui.world_view
	if not ck(j.page.hunt_action.disabled and walk_to_target(w,j),"no sixth hunt, walk back to Granny"):finish();return
	press_f(w)
	if not ck(j.page.visible and j.page.hunt_action.text.contains("交付") and not j.page.hunt_action.disabled,"present five contract items in person"):finish();return
	j.page.hunt_action.pressed.emit();var snap=disk().profile
	if not ck(snap[qkey][inv]==0 and snap[qkey].completed==1 and not snap[qkey].accepted,"five spent and one saved receipt"):finish();return
	ck(int(snap.level)*100+int(snap.xp)-int(before.level)*100-int(before.xp)==56,"source experience scaled to local +56 only")
	if not ck(await reload_host(),"reload completed slot"):finish();return
	var after=disk().profile
	ck(after[qkey].completed==1 and after[qkey].last_xp==56,"reopen never claims a second reward")
	ck(not after.has("native_hunt_3557" if qid=="3556" else "native_hunt_3556"),"separate receipts, no cross-contract rewards")
	for k in before:
		if k not in ["level","xp"]:ck(after[k]==before[k],"unchanged other state "+str(k))
	finish()
