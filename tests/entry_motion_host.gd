extends "res://tests/captured_individuals.gd"
func finish()->void:
	if is_instance_valid(ui):
		if ui.screen=="battle":ui.exit_battle()
		ui.free()
	print("ENTRY_MOTION ",JSON.stringify({"passed":passed,"failures":failures,"evidence":measures}));quit(0 if failures.is_empty() else 1)
func skipped_source_guards(s,h:String):
	var before=s.stage_camera.transform
	var seats={}
	for id in s.actors:seats[id]={"foot":s._foot(id),"height":s._height(id)}
	var candidate=preload("res://fx/entry_motion.gd").new()
	ck(not candidate.prepare(h.path_join("missing"),s.stage_camera,s.FINAL_FOCUS,s.size,seats) and s.stage_camera.transform==before,"missing local EC root never changes camera")
	ck(not candidate.prepare(external,s.stage_camera,s.FINAL_FOCUS,Vector2(100,90),seats) and s.stage_camera.transform==before,"unsafe compact viewport skips, no empty view")
func run():
	root.size=Vector2i(1280,760)
	var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-entry-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(h+"/") and not FileAccess.file_exists(SLOT),"isolated fresh profile"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	if not ck(await launch_new(),"create actual profile"):finish();return
	await process_frame
	if not ui.map_picker.is_visible_in_tree():click("地图")
	if not ck(pick_map("southgate"),"actual southgate map"):finish();return
	if ui.world_view.get_node("ExplorationHUD").drawer.visible:click("×")
	var initial_map=ui.world_view.save_state().duplicate(true)
	if not ck(click("进入斗法"),"native ordinary fight"):finish();return
	var before=ui.sim.snapshot().duplicate(true);ui.auto_t.stop()
	var slot=FileAccess.get_file_as_bytes(SLOT)
	if not ck(ui.stage.entry_pending,"ordinary entry scheduled, controls remain live"):finish();return
	await process_frame;await process_frame
	var s=ui.stage;ui.auto_t.stop()
	if not ck(s.entry_motion.route=="ec/Camera_EnterBattle.ec" and not s.entry_motion.frames.is_empty(),"exact original route selected"):finish();return
	measures["viewport"]=str(s.size);measures["entry_active"]=s.entry_motion.active;measures["range"]=[s.entry_motion.start_ms,s.entry_motion.end_ms]
	ck(s.entry_motion.active,"safety accepted stage geometry with existing party")
	var ep=s.entry_motion.endpoint;var pose=s.entry_motion.pose(s.entry_motion.start_ms)
	ck(pose.transform.origin.distance_to(ep.origin)>10,"actual source-relative moving camera")
	for u in before.units:
		ck(pose.seats[u.id].foot.is_finite() and pose.seats[u.id].height>12.,u.id+" projected on same local field")
	ck(ui.sim.snapshot()==before and FileAccess.get_file_as_bytes(SLOT)==slot,"entry does not consume combat, HP, MP, reward, save or turn")
	var finish_pose=s.entry_motion.pose(s.entry_motion.end_ms)
	s.finish_entry()
	var eq=s.stage_camera.transform.is_equal_approx(ep)
	for id in s.actors:
		eq=eq and s.actors[id].position.is_equal_approx(s._foot(id)) and s._foot(id).is_equal_approx(finish_pose.seats[id].foot)
	ck(eq and s.entry_seats.is_empty() and not s.entry_motion.active,"exact stable terminal camera, actor coordinates, no active viewport render")
	ck(s.arena_vp.render_target_update_mode==SubViewport.UPDATE_ONCE,"returns engine to normal single terrain refresh")
	# Force a deterministic presentation restart; the same prepare method is used on each new battle.
	s.entry_pending=true;s._begin_entry()
	var key=InputEventKey.new();key.keycode=KEY_SPACE;key.pressed=true;s._input(key)
	ck(not s.entry_motion.active and s.entry_seats.is_empty() and ui.sim.snapshot()==before,"key skip has no gameplay effect")
	s.entry_pending=true;s._begin_entry()
	var mouse=InputEventMouseButton.new();mouse.button_index=MOUSE_BUTTON_LEFT;mouse.pressed=true;s._input(mouse)
	ck(not s.entry_motion.active and ui.sim.snapshot()==before,"mouse skip leaves input handling to normal HUD")
	# The ordinary sim action is genuinely resolved and presented, not a mock damage event.
	s.entry_pending=true;s._begin_entry()
	var actual=ui.sim.auto_step()
	if not ck(actual.ok and not actual.get("events",[]).is_empty(),"native turn returns real combat events"):finish();return
	ui.handle_turn(actual);ui.auto_t.stop()
	ck(not s.entry_motion.active and s.entry_seats.is_empty() and ui.sim.snapshot()!=before and FileAccess.get_file_as_bytes(SLOT)==slot,"a resolved turn immediately restores exact normal screen without writing profile")
	skipped_source_guards(s,h)
	ck(click("返回地图") and ui.screen=="world" and ui.world_view.save_state().map==initial_map.map and ui.world_view.save_state().cell==initial_map.cell and int(disk().profile.wins)==0,"leave with original cell and no reward")
	ck(click("进入斗法"),"re-enter new ordinary battle")
	ui.auto_t.stop();await process_frame;await process_frame
	s=ui.stage;ck(s.entry_motion.active,"new independent entry after old arena disposed")
	s._process(.5)
	ck(not s.entry_motion.active and s.entry_seats.is_empty(),"natural tail completion under .5 sec")
	s.entry_pending=true;s._begin_entry()
	ck(click("返回地图") and ui.screen=="world" and int(disk().profile.wins)==0,"exit mid-entry still returns to map")
	finish()
