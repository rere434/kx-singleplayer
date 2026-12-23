extends "res://tests/adventure_first_pet.gd"
const WD=preload("res://game/wild_drill.gd")
func finish():
	if is_instance_valid(ui):ui.free()
	print("WILD_DRILL ",JSON.stringify({"passed":passed,"errors":failures,"result":measures}));quit(0 if failures.is_empty() else 1)
func gate():
	if not ui.map_picker.is_visible_in_tree():click("地图")
	if not click("本图练功"):return null
	var g=ui.world_view.get_node_or_null("WildDrillGate")
	if g==null:return null
	var t=Time.get_ticks_msec()+40000
	while g.plan.phase not in ["ready","failed"] and Time.get_ticks_msec()<t:await process_frame
	await process_frame
	return g
func walk_to(g):
	if not click("走到练功点"):return false
	if ui.world_view.state().steps_left>0 and not g.fight.disabled:return false
	for i in 512:
		if ui.world_view.state().steps_left==0:break
		ui.world_view._process(.08)
	await process_frame
	return ui.screen=="world" and g.can_start() and not g.fight.disabled
func opts(v):
	var f=FileAccess.open(WD.OVERRIDE,FileAccess.WRITE);f.store_string(JSON.stringify(v));f=null
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-wild-drill-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(home+"/") and not FileAccess.file_exists(SLOT),"unique empty slot"):finish();return
	if not ck(await new_adventure() and ui.world_view.state().external and choose_map("southgate"),"create named adventure and visit original Southgate"):finish();return
	var g=await gate()
	if not ck(g!=null and g.plan.phase=="failed" and g.status.text.contains("117/207") and g.walk.disabled and int(ui.profile.wins)==0,"partial original map refused including its missing tiles"):finish();return
	g.close();await process_frame
	if not ck(choose_map("5topure05-01"),"open original cave"):finish();return
	opts({"allow_local_point":false});g=await gate()
	if not ck(g!=null and g.plan.phase=="failed" and g.status.text.contains("禁用替代"),"opting out denies an unproven extra point"):finish();return
	g.close();await process_frame;opts({"allow_local_point":true})
	g=await gate()
	if not ck(g!=null and g.plan.phase=="ready" and g.plan.site.name=="本机切磋点" and g.plan.probe.decoded==103 and g.plan.looks.size()==2 and g.plan.looks[0]!=g.plan.looks[1] and g.fight.disabled and not ui.start_wild_drill(g.plan),"real full original cave verifies; cannot start at a distance"):finish();return
	var p=g.plan;var before=FileAccess.get_file_as_bytes(SLOT)
	for id in p.ids:
		var t=p.pool.rows[id]
		if not ck(t.actions.size()==7 and p.verified_monsters[id].has(t.name),"genuine two-table exact species and seven motions: "+id):finish();return
	if not ck(await walk_to(g) and FileAccess.get_file_as_bytes(SLOT)==before,"physical movement, no automatic fight or rewards"):finish();return
	opts({"enabled":false})
	if not ck(click("开始本图斗法") and ui.screen=="world" and g.status.text.contains("变化") and FileAccess.get_file_as_bytes(SLOT)==before,"invalidated local policy cannot release"):finish();return
	g.close();await process_frame;opts({"enabled":true});g=await gate()
	if not ck(g!=null and g.plan.phase=="ready" and await walk_to(g) and click("开始本图斗法") and ui.screen=="battle" and ui.stage.loaded.enemy1 and ui.stage.loaded.enemy2 and ui.stage.get_meta("source_entry")==false and ui.header_tag.text.contains("本机练功"),"actual native actors in ordinary fight, not source hunt/capture"):finish();return
	measures.cave={"ids":g.plan.ids.duplicate(),"looks":g.plan.looks.duplicate(),"native_practice":g.plan.site.has("low")}
	if not ck(click("返回地图") and int(ui.profile.wins)==0 and int(ui.profile.gold)==0 and click("进入斗法") and ui.sim.units.enemy1.source_type=="300110" and ui.sim.units.enemy2.source_type=="422900" and click("返回地图"),"escape unpaid and original cave configured fight intact"):finish();return
	if not ck(choose_map("fifth") and not ui.world_view.has_local_encounter(),"unseen fixture discovered from directory, no legacy encounter"):finish();return
	g=await gate()
	if not ck(g!=null and g.plan.phase=="ready" and g.plan.probe.decoded==2 and g.plan.site.domain=="910001" and g.plan.site.name=="10~14练功点" and g.plan.site.cell==Vector2i(7,4) and g.plan.sites.places["910001"].size()==1 and g.fight.disabled,"new DMAP + exact original-format domain/level/coord, herb row excluded"):finish();return
	measures.fifth={"site":g.plan.site.name,"ids":g.plan.ids.duplicate(),"looks":g.plan.looks.duplicate()}
	if not ck(g.plan.sites.here("fifth","4000",ui.world_view,Vector2i(5,4),13).is_empty(),"a practice point from a different logical domain cannot appear here"):finish();return
	var path=ui.source.path_join("ini/MapDestination.ini");var orig=FileAccess.get_file_as_bytes(path)
	var write=FileAccess.open(path,FileAccess.WRITE);write.store_buffer(orig);write.store_string("\r\n;different private version");write.close()
	if not ck(await walk_to(g) and click("开始本图斗法") and ui.screen=="world" and g.plan.why.contains("变化"),"changing even one original map table invalidates the prepared drill"):finish();return
	write=FileAccess.open(path,FileAccess.WRITE);write.store_buffer(orig);write.close();g.close();await process_frame
	g=await gate()
	if not ck(g!=null and g.plan.phase=="ready" and await walk_to(g) and click("开始本图斗法") and ui.screen=="battle","fresh source permits verified combat again"):finish();return
	var lock=FileAccess.open(SLOT+".next",FileAccess.WRITE);lock.store_string("test isolate concurrent save");lock.close()
	if not ck(await auto_win() and int(disk().profile.wins)==0 and int(ui.profile.wins)==0 and int(ui.profile.gold)==0,"blocked write after earn never advances local ledger or disk"):finish();return
	if not ck(DirAccess.remove_absolute(ProjectSettings.globalize_path(SLOT+".next"))==OK and click("重试保存战利品") and int(disk().profile.wins)==1 and int(disk().profile.gold)==72,"successful retry credits ordinary reward once"):finish();return
	var claimed=disk().profile.duplicate(true);ui.refresh_battle()
	if not ck(Trial.same_data(disk().profile,claimed) and click("返回地图") and await reload_host() and ui.world_view.state().map=="fifth" and ui.world_view.state().cell==[7,4] and int(ui.profile.gold)==72,"repeat no credit, ordinary return then cold resume on the same cell"):finish();return
	finish()
