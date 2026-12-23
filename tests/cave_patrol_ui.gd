extends "res://tests/hunt3557_ui.gd"
## Drive the same main scene, original map, F/clicks, dedicated live battle and actual slot writer.
func finish()->void:
	if is_instance_valid(ui):ui.free()
	print("CAVE_PATROL_UI ",JSON.stringify({"passed":passed,"failures":failures,"battles":report_data}));quit(0 if failures.is_empty() else 1)
func select_stage(idx:int):
	var host=journal()
	if not host.page.visible:host.open_journal()
	if host.page.tab!="hunt":host.page.hunt_title.pressed.emit()
	if host.hunt_id!=str(3606+idx):
		for i in host.page.listing.item_count:
			if str(host.page.listing.get_item_metadata(i))==str(3606+idx):
				host.page.listing.select(i);host.page.listing.item_selected.emit(i);break
	return host
func run()->void:
	root.size=Vector2i(1280,760);var iso=OS.get_environment("KX_HUNT_UI_HOME").simplify_path()
	if not ck(iso.is_absolute_path() and iso.get_file().begins_with("kx-hunt-ui-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(iso+"/") and not FileAccess.file_exists(SLOT),"isolated fresh save"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	if not ck(DirAccess.dir_exists_absolute(external) and await start_host(),"actual fresh main entered world"):finish();return
	var j=select_stage(0)
	if not ck(j.page.hunt_action.disabled and j.page.hunt_go.disabled,"site cannot be operated from bamboo"):finish();return
	j.page.hide()
	if not ck(pick_map("5topure05-01"),"travel to actual local 5670 cave"):finish();return
	var original=JSON.parse_string(JSON.stringify(ui.profile)) # compare the same JSON numeric representation on both sides
	for i in 2:
		var id=str(3606+i);var key="native_patrol_"+id;var looked="face_468" if i==0 else "face_405"
		if i==0:
			j=select_stage(1)
			if not ck(j.hunt.status(ui.profile).blocked.contains("3606") or j.hunt.status(ui.profile).blocked.contains("第一段"),"second stage cannot bypass first even in trial"):finish();return
		j=select_stage(i)
		if not ck(j.hunt.src.data.get("quest_id")==id and j.hunt.src.data.needed==24 and j.hunt.src.data.template==str(23847+i),"actual original definition "+id+": "+j.hunt.src.error):finish();return
		var w=ui.world_view
		if not ck(walk_to_target(w,j) and w.state().cell==[52,46],"walk through actual source grid to original NPC"):finish();return
		press_f(w)
		if not ck(j.page.visible and j.page.tab=="hunt" and not j.page.hunt_action.disabled,"physical F dispatch"):finish();return
		j.page.hunt_action.pressed.emit()
		if not ck(disk().profile.get(key,{}).get("accepted")==true and int(disk().profile[key].kills)==0,"accepted phase is on disk"):finish();return
		var n=0
		for fight in 13:
			j=select_stage(i);w=ui.world_view
			if not ck(walk_to_target(w,j) and w.state().cell==[51,60] and w.state().poi_domain=="10089","real walk and on-site objective "+id):finish();return
			j=select_stage(i)
			if not ck(not j.page.hunt_action.disabled,"actual challenge enabled on target"):finish();return
			j.page.hunt_action.pressed.emit();await process_frame
			if not ck(ui.screen=="battle" and not ui.hunt_session.is_empty() and ui.stage.hunt_face_count==2 and ui.sim.units.enemy1.source_appearance==looked,"correct 64px original portraits, no borrowed model"):finish();return
			var hud=ui.stage.get_node("BattleHUD")
			if fight==0:
				hud.leave_btn.pressed.emit();await process_frame
				if not ck(ui.screen=="world" and disk().profile[key].kills==0 and ui.world_view.state().cell==[51,60],"escape awards nothing; same grid"):finish();return
				continue
			hud.auto_btn.pressed.emit()
			for tick in 300:
				if ui.sim.result!="":break
				ui.advance_auto()
			if not ck(ui.sim.result=="win" and ui.hunt_session.settlement.get("kills")==2,"actual fight logged two eligible deaths "+id):finish();return
			n+=2;ui.refresh_battle()
			if not ck(int(disk().profile[key].kills)==n and disk().profile[key].receipts.size()==fight and disk().profile.wins==original.wins,"persistent unique fight / no ordinary loot"):finish();return
			report_data.append([id,fight,n]);hud.leave_btn.pressed.emit();await process_frame
			if not ck(ui.screen=="world" and ui.world_view.state().cell==[51,60],"same grid return"):finish();return
			if fight==4 and not ck(await reload_host() and disk().profile[key].kills==8 and ui.world_view.state().cell==[51,60],"actual reload at 8/24"):finish();return
		j=select_stage(i);w=ui.world_view
		if not ck(j.page.hunt_action.disabled and walk_to_target(w,j) and w.state().cell==[52,46],"must return physically before completion"):finish();return
		press_f(w)
		if not ck(j.page.hunt_action.text=="当面复命" and not j.page.hunt_action.disabled,"real submit present"):finish();return
		# Cause a real failed slot write. Inventory/XP and the successor must not move before recovery.
		var lock=ProjectSettings.globalize_path(SLOT)+".writing"
		var raw_before=FileAccess.get_file_as_bytes(SLOT);var xp_before=ui.profile.xp;var lv_before=ui.profile.level
		if not ck(DirAccess.make_dir_absolute(lock)==OK,"inject lock in isolated slot"):finish();return
		j.page.hunt_action.pressed.emit()
		if not ck(ui.profile[key].phase=="active" and ui.profile.xp==xp_before and ui.profile.level==lv_before and FileAccess.get_file_as_bytes(SLOT)==raw_before,"failed hand-in never advances, pays or alters slot"):finish();return
		if not ck(DirAccess.remove_absolute(lock)==OK,"restore isolated slot writing"):finish();return
		j.page.hunt_action.pressed.emit();var profile=disk().profile
		if not ck(profile[key].phase=="complete" and not profile[key].accepted and profile[key].kills==24 and profile[key].last_xp==272,"unique completed receipt and local XP"):finish();return
		if not ck(await reload_host(),"actual reload after completed stage"):finish();return
		j=select_stage(i);ck(j.hunt.status(ui.profile).mode=="done" and j.page.hunt_action.disabled,"cannot repeat after reload")
	var after=disk().profile
	ck(int(after.level)*100+int(after.xp)-int(original.level)*100-int(original.xp)==544,"actual two receipts give 272+272 local XP, no extra")
	for k in original:
		if k not in ["level","xp"]:ck(after[k]==original[k],"unchanged other field "+str(k))
	finish()
