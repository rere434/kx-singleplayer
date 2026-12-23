extends "res://tests/school_host.gd"
const EXPECTED={"bamboo":["300800","412600"],"southgate":["100110","401800"],"hou-pk01":["211300","200110"],"5topure05-01":["300110","422900"]}
func world_pick(map_id:String):
	if not ui.map_picker.is_visible_in_tree():click("地图")
	if not pick_map(map_id):return false
	if ui.world_view.get_node("ExplorationHUD").drawer.visible:click("×")
	return ui.world_view.state().map==map_id
func win()->bool:
	if not click("自动 / 手动"):return false
	var t=Time.get_ticks_msec()+45000;var turns=0
	while ui.sim.result=="" and turns<1000 and Time.get_ticks_msec()<t:ui.auto_t.timeout.emit();turns+=1;await process_frame
	return ui.sim.result=="win"
func roster()->Array:return [ui.sim.units.enemy1.source_type,ui.sim.units.enemy2.source_type]
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-m13-field-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(home+"/") and not FileAccess.file_exists(SLOT),"isolated fresh home"):done();return
	if not ck(await start_host() and not ui.training,"normal source map"):done();return
	evidence.fights=[]
	var wins=0
	for map_id in EXPECTED:
		if not ck(world_pick(map_id) and click("进入斗法") and roster()==EXPECTED[map_id] and ui.sparring_backup.is_empty() and ui.hunt_session.is_empty(),"actual map's own real roster: "+map_id):done();return
		var p_scene={"bamboo":"6000","southgate":"6910","hou-pk01":"6990","5topure05-01":"6010"}
		var scenery=ui.stage.diagnostics()
		if not ck(scenery.original_stage and scenery.battle_scenery.get("world")==map_id and scenery.battle_scenery.get("id")==p_scene[map_id] and scenery.battle_scenery.get("paired",false),"real host loaded this world's configured BINI/BMAP scenery: "+map_id):done();return
		var looks=[ui.sim.units.enemy1.source_appearance,ui.sim.units.enemy2.source_appearance]
		if not ck(ui.stage.loaded.enemy1 and ui.stage.loaded.enemy2 and ui.field_label.contains("本机普通遭遇") and ui.header_tag.text.contains("本机普通遭遇"),"both original scene models loaded; locale labelled local"):done();return
		if map_id=="southgate":
			var old_id=ui.sim.battle_id
			if not ck(click("返回地图") and int(disk().profile.wins)==wins and click("进入斗法") and ui.sim.battle_id!=old_id and roster()==EXPECTED[map_id],"escape leaves reward unchanged and same map re-entry new receipt"):done();return
		if not ck(await win(),"ordinary fight won "+map_id):done();return
		wins+=1;var p=disk().profile;ui.refresh_battle()
		if not ck(int(p.wins)==wins and int(p.gold)==72*wins and disk().profile==p,"ordinary reward persisted once only"):done();return
		evidence.fights.append([map_id,roster(),looks,p.gold,p.wins]);var cell=disk().world.cell
		if not ck(click("返回地图") and ui.field_previous.is_empty() and ui.world_view.save_state().map==map_id and ui.world_view.save_state().cell.map(func(x):return int(x))==cell.map(func(x):return int(x)),"return same place; source book restored"):done();return
	if not ck(await reload_host() and disk().profile.wins==4 and ui.world_view.state().map=="5topure05-01" and click("进入斗法") and roster()==EXPECTED["5topure05-01"] and click("返回地图"),"cold reopen keeps saved cave and local encounter"):done();return
	if not ck(world_pick("bamboo") and click("接取四境传笺") and click("前往委托坐标"),"accept quest separately"):done();return
	for stage_i in 2:
		var w=ui.world_view
		var n=0
		while w.state().steps_left>0 and n<1600:w._process(.06);n+=1
		ui.track_quest_position(w.save_state());ui.sync_journey_ui()
		if stage_i==0:
			if not ck(click("领取本站报酬") and click("前往委托坐标"),"earned seal and walked to second quest stage"):done();return
	if not ck(ui.journey.summary().status=="battle" and ui.world_view.state().map=="southgate" and click("进入斗法") and roster()==EXPECTED.southgate and not ui.journey.summary().battle_bound,"ordinary fight on exact quest square still does not impersonate trial"):done();return
	if not ck(await win() and click("返回地图") and ui.journey.summary().status=="battle" and not ui.journey.summary().battle_bound,"win paid ordinary loot, did not advance quest"):done();return
	if not ck(click("开始委托试炼") and roster()==EXPECTED.bamboo and ui.journey.summary().battle_bound and ui.field_label.contains("指定试炼") and await win() and click("返回地图") and ui.journey.summary().status=="ready","separate explicit quest trial is bound, beaten, and claimable"):done();return
	evidence.final_wins=int(disk().profile.wins);evidence.quest=ui.journey.summary().status
	done()
