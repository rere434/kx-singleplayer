extends "res://tests/captured_individuals.gd"
func finish()->void:
	if is_instance_valid(ui):ui.free()
	print("CAMERA_HOST ",JSON.stringify({"passed":passed,"failures":failures}));quit(0 if failures.is_empty() else 1)
func run()->void:
	root.size=Vector2i(1280,760)
	var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-camera-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(h+"/") and not FileAccess.file_exists(SLOT),"new isolated profile"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	if not ck(await launch_new() and click("进入斗法"),"normal combat from actual created character"):finish();return
	var hud=ui.stage.get_node("BattleHUD");var before=ui.sim.snapshot().duplicate(true);var slot=FileAccess.get_file_as_bytes(SLOT)
	if not ck(click("辅助") and click("回看原场镜头") and is_instance_valid(hud.camera_replay),"visible camera action on actual HUD"):finish();return
	var w=hud.camera_replay
	if not ck(w.visible and w.ready_source and w.tmp_scene_count==2,"two terrain meshes copied into isolated viewport"):finish();return
	for i in 4:
		w.start(i)
		if not ck(w.state.ok and w.state.ms>0,"loaded real track "+str(i)):finish();return
		w.pose(0);var eye=w.cam.position;w.pose(w.state.ms)
		ck(eye.distance_to(w.cam.position)>1,"native moving eye "+str(i))
	ck(before==ui.sim.snapshot() and slot==FileAccess.get_file_as_bytes(SLOT),"no cost, no target mutation, no save")
	w._close();ck(not w.visible and w.pane.render_target_update_mode==SubViewport.UPDATE_DISABLED,"replay no longer renders after closing")
	w.inspect(h+"/absent",ui.stage);ck(not w.ready_source and not w.spatial.visible and w.clock_line.text=="未播放","missing data hides old image without substitute")
	w._close();ck(click("返回地图") and ui.screen=="world" and int(disk().profile.wins)==0,"actual leave/reopen world without replay reward")
	finish()
