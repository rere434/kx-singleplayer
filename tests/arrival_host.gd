extends "res://tests/field_taming_host.gd"
func finish()->void:
	if is_instance_valid(ui):ui.free()
	print("ARRIVAL_HOST ",JSON.stringify({"passed":passed,"failures":failures,"evidence":measures}));quit(0 if failures.is_empty() else 1)
func run()->void:
	root.size=Vector2i(900,590)
	var tmp=OS.get_environment("KX_TAMING_TMP")
	if not ck(tmp.get_file().begins_with("kx-taming-") and ProjectSettings.globalize_path(SLOT).begins_with(tmp+"/") and not FileAccess.file_exists(SLOT),"safe fresh real save"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	if not ck(await launch_new(),"normal resource desk / character creation / starter and native bamboo map"):finish();return
	await process_frame;await process_frame
	var w=ui.world_view;var g=w.get_node_or_null("ArrivalGuide")
	var pf=ui.profile.duplicate(true);var st=w.save_state();var before=FileAccess.get_file_as_string(SLOT)
	if not ck(g!=null and g.toggle.is_visible_in_tree() and not g.win.visible and st.map=="bamboo","folded at birth; correct map and normal controls"):finish();return
	var track=w.get_node("ExplorationHUD").track
	ck(not track.get_global_rect().intersects(g.toggle.get_global_rect()) and Rect2(Vector2.ZERO,w.size).encloses(g.toggle.get_global_rect()),"compact actual button within world, outside task tracker")
	g.toggle.pressed.emit()
	var until=Time.get_ticks_msec()+45000
	while not g.journal.newplayer.loaded and Time.get_ticks_msec()<until:await process_frame
	g.refresh()
	if not ck(g.win.visible and g.go.disabled and g.source_note.text.contains("centercity03.dmap") and not g.tame.disabled and not g.fight.disabled,"original city accurately unavailable, two local actions actually available"):measures["why"]=g.source_note.text;finish();return
	g.request_city();g.travel();g.to_cage()
	ck(w.save_state()==st and not g.confirm_box.visible and ui.profile==pf and FileAccess.get_file_as_string(SLOT)==before,"no navigation, cage, change or free reward for prescreen/city denial/remote cage")
	g.close();g.travel();ck(not g.win.visible and w.save_state()==st,"closing never moves player")
	g.open();g.fight.pressed.emit()
	if not ck(not g.win.visible and ui.screen=="world" and w.state().steps_left>0 and ui.profile.wins==0,"explicit walk to green cell, no pre-arrival fight/win"):finish();return
	for i in 600:
		if ui.screen!="world":break
		w._process(.05)
	if not ck(ui.screen=="battle" and ui.sim!=null and click("自动 / 手动"),"ordinary battle starts at actual green cell"):finish();return
	var ticks=0
	while ui.sim.result=="" and ticks<350:ui.auto_t.timeout.emit();ticks+=1;await process_frame
	if not ck(ui.sim.result=="win" and int(disk().profile.wins)==1,"one ordinary victory saved once"):finish();return
	if not ck(await reload_host(),"reopen normal saved world"):finish();return
	w=ui.world_view;g=w.get_node("ArrivalGuide");g.open();g.refresh()
	ck(g.fight_note.text.begins_with("✓") and not g.tame.disabled and g.cages.disabled,"persisted win shown; starter not a captured pet")
	g.tame.pressed.emit();ck(not g.win.visible and not ui.profile.has(FieldTest.Key),"guide path only, no auto-capture")
	for i in 450:
		if w.state().steps_left==0:break
		w._process(.07)
	await process_frame
	var f=w.get_node("FieldTamingMarker")
	if not ck(w.state().cell==[25,22] and not f.box.visible and click("与火云老道相遇") and f.box.visible and click("安抚火云老道") and click("安抚火云老道"),"real two-click meeting / pacify at original terrain, local event"):finish();return
	f.logic.rng.seed=seed_for(f.logic,true)
	if not ck(click("捕捉火云老道") and f.latest.code=="caught" and click("离开委托"),"real capture saved through existing source/roll/position check"):finish();return
	var id=f.latest.pet_id;g.open();g.refresh()
	if not ck(not g.cages.disabled and g.tame.disabled and g.tame_note.text.contains("入牢笼"),"field-receipt alone unlocks cage action"):finish();return
	g.cages.pressed.emit();var cp=view(ui.body,"taming_requested")
	if not ck(ui.screen=="capture" and cp.tab_idx==1 and click_access("放出") and disk().profile.pets.has(id),"existing actual cage tab and manual release"):finish();return
	if not ck(await reload_host(),"restart after hand release"):finish();return
	g=ui.world_view.get_node("ArrivalGuide");g.open();g.refresh()
	ck(g.cages.disabled and g.tame.disabled and g.tame_note.text.contains("已从牢笼放出") and int(ui.profile.wins)==1,"honest persisted completion / no repeat grant")
	measures={"first_win":ticks,"field_cell":[25,22],"caught":id,"repeat_loot":false}
	finish()
