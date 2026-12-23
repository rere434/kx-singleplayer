extends "res://tests/field_encounter_host.gd"
const Plan=preload("res://game/custom_field.gd")
const A=["841100","420100"]
const B=["200110","401800"]
var example={"schema":Plan.SCHEMA,"enabled":true,"maps":{"5topure05-01":A,"southgate":A,"fifth":B}}
func write_cfg(v):
	var f=FileAccess.open(Plan.FILE,FileAccess.WRITE);f.store_string(JSON.stringify(v));f=null
func open_gate():
	if not ui.map_picker.is_visible_in_tree():click("地图")
	if not click("自编遭遇 · 核验"):return null
	var g=ui.world_view.get_node_or_null("CustomFieldGate")
	if g==null:return null
	var t=Time.get_ticks_msec()+45000
	while g.plan.phase not in ["ready","failed"] and Time.get_ticks_msec()<t:await process_frame
	return g
func close_g():
	var r=click("取消核验 / 返回探索");await process_frame;return r
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-custom-field-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(home+"/") and not FileAccess.file_exists(SLOT),"isolated home"):done();return
	if not ck(await start_host() and click("地图") and not click("自编遭遇 · 核验") and ui.world_view.state().map=="bamboo","default off, no custom entry introduced"):done();return
	write_cfg(example)
	if not ck(await reload_host() and world_pick("southgate"),"move to map with known missing floor"):done();return
	var before=ui.profile.duplicate(true);var ledger=ui.sim
	var g=await open_gate()
	if not ck(g!=null and g.plan.phase=="failed" and g.status.text.contains("117/207") and not click("开始自编斗法") and ui.profile==before and ui.screen=="world","partial original South Gate tiles cannot qualify; no other enemy or payout"):done();return
	if not ck(await close_g() and world_pick("5topure05-01"),"arrive original full cave"):done();return
	g=await open_gate()
	if not ck(g!=null and g.plan.phase=="ready" and g.plan.probe.decoded==103 and g.plan.looks==["101","400"] and g.plan.pool.rows[A[0]].actions.size()==7 and g.status.text.contains("烟魔老道") and g.status.text.contains("海狮"),"full real cave and noncanonical variants verified"):done();return
	var invalid=example.duplicate(true);invalid.enabled=false;write_cfg(invalid)
	if not ck(click("开始自编斗法") and ui.screen=="world" and ui.profile==before and g.status.text.contains("配置已变化"),"toggle off after preview cannot release a stale fight"):done();return
	write_cfg(example);await close_g();g=await open_gate()
	if not ck(g.plan.phase=="ready" and click("开始自编斗法") and ui.screen=="battle" and ui.sim==ledger and roster()==A and ui.stage.loaded.enemy1 and ui.stage.loaded.enemy2 and ui.field_label.contains("玩家自编") and ui.header_tag.text.contains("自编"),"real authored cave fight with same normal sim, originals in arena"):done();return
	if not ck(click("返回地图") and ui.profile==before and ui.world_view.state().map=="5topure05-01","escape cannot issue a win"):done();return
	g=await open_gate()
	if not ck(g.plan.phase=="ready" and click("开始自编斗法") and await win() and int(disk().profile.wins)==1 and int(disk().profile.gold)==72,"actual custom fight ordinary settlement"):done();return
	var done1=disk().profile;ui.refresh_battle()
	if not ck(disk().profile==done1 and click("返回地图") and click("进入斗法") and roster()==EXPECTED["5topure05-01"] and click("返回地图"),"repeat reward impossible and regular cave group unchanged"):done();return
	var picked=world_pick("fifth");await create_timer(.18).timeout
	evidence.fifth={"picked":picked,"map":ui.world_view.state().map,"available":ui.world_view.has_local_encounter(),"notice":ui.world_view.state().source_note}
	if not ck(picked and ui.world_view.state().map=="fifth" and not ui.world_view.has_local_encounter() and not click("进入斗法"),"independent synthetic fifth DMAP in real map picker, no default circle"):done();return
	g=await open_gate()
	if not ck(g!=null and g.plan.phase=="ready" and g.plan.probe.decoded==2 and click("开始自编斗法") and roster()==B and ui.stage.loaded.enemy1 and ui.stage.loaded.enemy2 and await win() and int(disk().profile.wins)==2 and int(disk().profile.gold)==144,"synthetic map, real pair, real battle and saved settlement"):done();return
	if not ck(click("返回地图") and await reload_host() and ui.world_view.state().map=="fifth" and int(ui.profile.gold)==144,"restart on actual extra map with same saved ledger"):done();return
	var old_state=FileAccess.get_file_as_bytes(SLOT);var saved_book=ui.sim.book
	if not ck(click("资源台") and click("本机原图游览 · 不改存档"),"independent view-only map browser"):done();return
	var pg=ui.body.get_child(0);pg.search.text="fifth";pg.search.text_changed.emit("fifth")
	if not ck(pg.selected=="fifth" and click("核验这张原图"),"find physical fifth in browser"):done();return
	var stop_at=Time.get_ticks_msec()+45000
	while pg.check.phase=="checking" and Time.get_ticks_msec()<stop_at:await process_frame
	if not ck(click("进入游览") and pg.viewer.state().tour and not pg.viewer.has_local_encounter() and not click("自编遭遇 · 核验"),"configured custom on same map cannot leak into tour"):done();return
	ui.open_custom_field();ui.enter_battle()
	if not ck(ui.screen=="map_browser" and ui.sim.book==saved_book and FileAccess.get_file_as_bytes(SLOT)==old_state,"host start from tour refuses and byte-identical save"):done();return
	# No replacement with default bamboo on cold load when saved extra physical map disappears.
	var dm=ui.source.path_join("map/map/Fifth.DMAP");var moved=dm+".fixture-missing"
	if not ck(DirAccess.rename_absolute(dm,moved)==OK,"remove owner-independent fixture only"):done();return
	ui.free();await process_frame
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui);stop_at=Time.get_ticks_msec()+45000
	while ui.scan_result.is_empty() and Time.get_ticks_msec()<stop_at:await process_frame
	if not ck(ui.screen=="home" and not click("进入地图　→") and FileAccess.get_file_as_bytes(SLOT)==old_state,"missing saved extra DMAP blocks resume, no overwrite"):done();return
	evidence={"real_map":"5topure05-01","real_pair":A,"fixture_map":"fifth","fixture_pair":B,"silver":144,"wins":2};done()
