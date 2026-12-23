extends "res://tests/captured_individuals.gd"
const PatrolPlan=preload("res://game/local_patrol.gd")
var trace=[]
func ck(ok:bool,detail:String)->bool:
	if ok:print("PATROL_PASS ",detail)
	return super.ck(ok,detail)
func finish()->void:
	if is_instance_valid(ui):ui.free()
	print("LOCAL_PATROL_HOST ",JSON.stringify({"checks":passed+failures.size(),"errors":failures,"evidence":measures,"trace":trace}));quit(0 if failures.is_empty() else 1)
func patrol(w):return w.get_node_or_null("ExplorationHUD/LocalPatrol")
func ready_(p)->bool:
	var until=Time.get_ticks_msec()+45000
	while p.busy and Time.get_ticks_msec()<until:await process_frame
	return p.enabled and not p.busy and not p.row.is_empty()
func walk(w,p)->bool:
	var n=0
	while w.state().steps_left>0 and n<500:
		w._process(.12);p._process(.12);n+=1
	await process_frame
	return w.state().steps_left==0
func ui_move(w,cell:Vector2i)->bool:
	var pos:Vector2=w.size*.5+(w._xy(cell)-w._camera)*w._camera_scale()
	var e=InputEventMouseButton.new();e.pressed=true;e.button_index=MOUSE_BUTTON_LEFT;e.position=pos
	w._gui_input(e)
	return w._route_manual and w._route_end==cell
func distant(w,p,exclude:Dictionary={}) -> Vector2i:
	var start=w._cell
	var seen={start:0};var q:Array[Vector2i]=[start];var i=0
	while i<q.size():
		var c=q[i];i+=1
		for d in w.DIRS:
			var n=c+d
			if not seen.has(n) and w._can_step(c,n):seen[n]=int(seen[c])+1;q.append(n)
	var allowed=[]
	for c in seen:
		var wp:Vector2=w.size*.5+(w._xy(c)-w._camera)*w._camera_scale()
		if exclude.has(c) or not PatrolPlan.visual_site(w,c) or w._xy(c).distance_to(w._xy(w._entry))<26 or not Rect2(Vector2(330,170),Vector2(maxf(1,w.size.x-560),maxf(1,w.size.y-290))).has_point(wp):continue
		if int(seen[c])>2:allowed.append(c)
	allowed.sort_custom(func(a,b):return int(seen[a])>int(seen[b]))
	return allowed[0] if not allowed.is_empty() else Vector2i(-1,-1)
func find_track(w,p)->bool:
	for i in 12:
		if not p.marker.is_empty():return true
		var dest=distant(w,p,p.visit)
		if dest.x<0 or not ui_move(w,dest) or not await walk(w,p):return false
	p._process(.12)
	return not p.marker.is_empty()
func record(w,p)->Dictionary:return {"map":w._current_id,"at":[p.marker.cell.x,p.marker.cell.y],"origin":[p.marker.origin.x,p.marker.origin.y],"actor_at":[p.marker.actor_cell.x,p.marker.actor_cell.y],"from_steps":p.marker.found_after,"types":p.marker.types,"avatar":p.actor.unit_id}
func reach(w,p)->bool:
	p.refresh()
	if p.tag.disabled or not p.tag.is_visible_in_tree():return false
	p.tag.pressed.emit()
	if ui.screen!="world":return false
	return await walk(w,p) and p.nearby() and p.tag.text.begins_with("开战")
func win()->bool:
	if not click("自动 / 手动"):return false
	var i=0
	while ui.sim.result=="" and i<300:ui.auto_t.timeout.emit();i+=1;await process_frame
	return ui.sim.result=="win"
func lose()->bool:
	var i=0
	while ui.sim.result=="" and i<1100:
		if ui.sim.actor.begins_with("enemy"):ui.handle_turn(ui.sim.auto_step())
		else:
			# Use only the existing legal defence command. No forced result, HP edits or combat mutation.
			if ui.sim.actor not in ui.sim.targets("defend"):return false
			ui.handle_turn(ui.sim.act("defend",ui.sim.actor))
		i+=1
		if i%8==0:await process_frame
	measures.loss_commands=i
	return ui.sim.result=="lose"
func run()->void:
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED;root.size=Vector2i(1280,760)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):external=arg.trim_prefix("--asset-root=")
	var home=OS.get_environment("KX_TAMING_TMP")
	if not ck(home.get_file().begins_with("kx-taming-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT),"fresh isolated profile"):finish();return
	var cfg=PatrolPlan.new();var base=JSON.parse_string(FileAccess.get_file_as_string(PatrolPlan.CFG))
	ck(cfg.configure(base,{"maps":{"bamboo":{"walk_steps":6}}}) and cfg.rows.bamboo.walk_steps==6,"validated local rate override")
	for bad in [{"maps":{"southgate":{"walk_steps":6}}},{"maps":{"bamboo":{"walk_steps":1}}},{"maps":{"bamboo":{"walk_steps":6.5}}},{"maps":{"bamboo":{"walk_steps":10,"reward":200}}}]:
		ck(not cfg.configure(base,bad),"reject fake map, too-short, fractional or reward override")
	if not ck(await launch_new(),"actual formal source role"):finish();return
	await process_frame;await process_frame
	var w=ui.world_view;var p=patrol(w)
	if not ck(p!=null and not p.enabled and p.toggle.is_visible_in_tree() and disk().profile.get("created_role",{})!= {},"formal world initial visible opt-in, no existing save flags"):finish();return
	var good=w._loaded_dmap;var valid=PatrolPlan.visual_proof(w).ok;w._loaded_dmap="synthetic-other-version"
	ck(valid and not PatrolPlan.visual_proof(w).ok and not PatrolPlan.visual_site(w,w._cell),"original five-file bamboo signature and mismatch rejection, not filename guessing")
	w._loaded_dmap=good
	var origin=w._cell;var toward=distant(w,p)
	if not ck(toward.x>=0 and ui_move(w,toward) and await walk(w,p) and p.marker.is_empty() and not p.enabled,"default-off real map click produces no patrol marker"):finish();return
	p.toggle.pressed.emit()
	if not ck(await ready_(p) and p.row.types==["300800","412600"],"load original source enemy registry and existing ordinary bamboo configuration"):finish();return
	var old_visit=p.visit.size()
	if not ck(w.move_to_cell(origin) and await walk(w,p) and p.marker.is_empty() and p.visit.size()<=old_visit,"existing non-player auto path cannot build a patrol"):finish();return
	if not ck(await find_track(w,p),"manual original terrain clicks produce a genuine marker"):finish();return
	if not ck(w.is_reachable_cell(p.marker.cell) and p.marker.cell!=w._cell and p.marker.actor_cell!=p.marker.cell and w.is_reachable_cell(p.marker.actor_cell) and p.actor.position==w._xy(p.marker.actor_cell) and p.marker.found_after>=10 and p.marker.types==p.row.types and p.actor.unit_id=="monster_469" and p.tag.is_visible_in_tree(),"explicit distinct original walk cells then actual enemy actor, no automatic battle"):finish();return
	trace.append(record(w,p));var point=p.marker.cell
	if not ck(await reach(w,p) and w._cell==point and ui.screen=="world","actual marker click walks to exact cell, remains exploration until manual confirm"):finish();return
	p.tag.pressed.emit()
	if not ck(ui.screen=="battle" and ui.sim.units.enemy1.source_type=="300800" and ui.sim.units.enemy2.source_type=="412600","existing ordinary real battle with the shown exact pair"):finish();return
	var before=int(ui.profile.wins)
	if not ck(await win() and int(disk().profile.wins)==before+1 and ui.sim.battle_id in disk().profile.claimed,"actual battle win enters existing atomic ordinary reward once"):finish();return
	var receipt=disk().profile;ui.refresh_battle()
	ck(disk().profile==receipt,"ordinary result re-render cannot grant extra reward")
	if not ck(click("返回地图"),"normal victory exits"):finish();return
	w=ui.world_view;p=patrol(w)
	if not ck(await ready_(p) and w._cell==point and p.marker.is_empty() and p.visit.size()==1,"return to same site, opt-in retained only in session, cleared trigger"):finish();return
	for i in 150:p._process(.2)
	ck(ui.screen=="world" and p.marker.is_empty(),"standing at old enemy site never loops into new battle")
	if not ck(await find_track(w,p) and not p.marker.is_empty(),"fresh walk yields another marker"):finish();return
	trace.append(record(w,p))
	if not ck(await reach(w,p),"walk a second real route"):finish();return
	point=p.marker.cell;p.tag.pressed.emit()
	if not ck(ui.screen=="battle" and await lose(),"real defeat by legal defence actions and original enemy controller"):finish();return
	ck(disk().profile==receipt,"actual defeat gives no extra old reward")
	if not ck(click("返回地图"),"normal loss returns to exploration"):finish();return
	w=ui.world_view;p=patrol(w)
	if not ck(await ready_(p) and w._cell==point and p.marker.is_empty(),"loss returns at exact marked foot-cell; no automatic re-entry"):finish();return
	if not ck(await find_track(w,p) and await reach(w,p),"third distinct manual walk and exact site"):finish();return
	trace.append(record(w,p));point=p.marker.cell;p.tag.pressed.emit()
	if not ck(ui.screen=="battle" and click("返回地图") and disk().profile==receipt,"voluntary abandon has no extra reward"):finish();return
	w=ui.world_view;p=patrol(w);if not ck(await ready_(p),"session stays opted in but no old marker after abandonment"):finish();return
	if not ck(ui.select_world_map("5topure05-01") and await ready_(p),"same session switches to actual Qingzhu cave and reloads source pair"):finish();return
	if not ck(p.row.types==["300110","422900"] and await find_track(w,p) and p.actor.unit_id=="monster_404","second actual original map, 12 distinct feet and different raw enemy avatar"):finish();return
	trace.append(record(w,p))
	root.size=Vector2i(900,570);await process_frame;await process_frame;p.refresh()
	if not ck(p.toggle.is_visible_in_tree() and p.toggle.get_global_rect().end.x<=900.1 and p.toggle.get_global_rect().end.y<570 and p.tag.is_visible_in_tree() and p.get_global_rect().encloses(p.tag.get_global_rect()),"900×570 controls and real marker remain in usable extent"):finish();return
	if not ck(await reach(w,p),"cave marker real foot-cell approach"):finish();return
	p.tag.pressed.emit()
	if not ck(ui.screen=="battle" and ui.sim.units.enemy1.source_type=="300110" and ui.sim.units.enemy2.source_type=="422900" and click("返回地图"),"cave opens its exact ordinary pair only after explicit local prompt"):finish();return
	ck(disk().profile==receipt,"abandon second map ordinary battle without extra reward")
	root.size=Vector2i(1280,760);await process_frame;await process_frame
	w=ui.world_view;p=patrol(w);await ready_(p)
	if not ck(ui.select_world_map("southgate"),"normal South Gate selection"):finish();return
	p.refresh();ck(not p.toggle.visible and p.marker.is_empty() and w.has_local_encounter(),"unsupported South Gate does not invent local patrol; old ordinary entry maintained")
	if not ck(ui.select_world_map("bamboo") and await ready_(p),"return to ordinary bamboo after unsupported map"):finish();return
	p.toggle.pressed.emit()
	if not ck(not p.enabled and p.marker.is_empty() and ui.screen=="world","explicit off clears all marker state"):finish();return
	if not ck(click("接取四境传笺"),"ordinary quest path remains available"):finish();return
	p.toggle.pressed.emit();if not ck(await ready_(p),"opt in while ordinary quest tracker exists"):finish();return
	if not ck(click("前往委托坐标") and await walk(w,p),"ordinary quest action follows real native terrain"):finish();return
	ui._process(.20);ui.sync_journey_ui()
	if not ck(p.marker.is_empty() and ui.journey.summary().status=="ready","real quest arrival observer (0.18s) has priority, no marker interrupts: "+str([w.state().cell,ui.journey.summary()])):finish();return
	p.toggle.pressed.emit();ui.save()
	if not ck(await reload_host(),"restart does not load patrol flag from existing profile"):finish();return
	w=ui.world_view;p=patrol(w);ck(p!=null and not p.enabled and p.marker.is_empty(),"old profile has default-off mode on new app")
	measures.total_wins=int(disk().profile.wins);finish()
