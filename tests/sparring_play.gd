extends "res://tests/journey_ui.gd"
## Live host no-reward fight, not a replacement for renderer frame inspection. Disposable profile only.
func finish()->void:
	if is_instance_valid(ui):ui.free()
	print("SPARRING_HOST ",JSON.stringify({"passed":passed,"failures":failures,"stations":stations}));quit(0 if failures.is_empty() else 1)
func auto_fight()->bool:
	if not ck(click("自动 / 手动"),"actual auto control"):return false
	var steps=0
	while ui.sim.result=="" and steps<512:
		ui.auto_t.timeout.emit();steps+=1;await process_frame
	stations.append({"result":ui.sim.result,"actions":steps})
	return ck(ui.sim.result in ["win","lose","draw"],"fight settles")
func find_form(n):
	if n.has_signal("start_requested"):return n
	for c in n.get_children():
		var ret=find_form(c)
		if ret!=null:return ret
	return null
func run()->void:
	root.size=Vector2i(1280,760)
	var isolated=OS.get_environment("KX_SPARRING_TEST_ROOT").simplify_path()
	if not ck(isolated.is_absolute_path() and isolated.get_file().begins_with("kx-sparring-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(isolated+"/") and OS.get_environment("HOME").simplify_path()==isolated and not FileAccess.file_exists(SLOT),"isolated new profile"):finish();return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):external=arg.trim_prefix("--asset-root=")
	if not ck(external.is_absolute_path() and DirAccess.dir_exists_absolute(external) and await start_host(),"launch from true files"):finish();return
	ui.save();var before=FileAccess.get_file_as_bytes(SLOT)
	if not ck(not before.is_empty(),"existing safe baseline"):finish();return
	ui.home()
	var normal=ui.sim;var initial_avatars:Dictionary=ui.avatar_ids.duplicate(true);var pp:Dictionary=ui.profile.duplicate(true)
	if not ck(click("自选演武 · 无奖励") and ui.screen=="sparring","resource-desk practice entry"):finish();return
	var opts:Array=ui.sparring_catalog.options();var f=find_form(ui.body)
	if not ck(opts.size()>=2 and f!=null,"local validated original candidates and form"):finish();return
	var first:Dictionary=opts[0];var second:Dictionary={}
	for o in opts:
		if o.avatar!=first.avatar:second=o;break
	if not ck(not second.is_empty(),"distinct native appearances"):finish();return
	f.start_requested.emit([first.type_id,first.type_id])
	ck(ui.screen=="sparring" and ui.sim==normal and ui.sparring_backup.is_empty(),"duplicate selection cannot switch host")
	var selector:OptionButton=f.cards[1].select;var at=opts.find(second)
	selector.select(at);selector.item_selected.emit(at)
	if not ck(click("开始演武"),"chosen through visible start button"):finish();return
	if not ck(ui.screen=="battle" and ui.sim!=normal and ui.sim.units.enemy1.name==first.name and ui.sim.units.enemy2.name==second.name,"true selected species in actual arena"):finish();return
	for pair in [["enemy1",first],["enemy2",second]]:
		var slot:String=pair[0];var row=pair[1]
		ck(ui.avatar_ids[slot]==row.avatar and ui.stage.loaded.get(slot,false) and ui.stage.actors[slot].info().get("id","")==row.avatar,"actual original native actor "+slot)
	if not await auto_fight():finish();return
	ui.save();ui.refresh_battle()
	ck(ui.profile==pp and FileAccess.get_file_as_bytes(SLOT)==before,"repeat settlement / manual save cannot change profile or bytes")
	if not ck(click("返回资源台") and ui.screen=="home" and ui.sim==normal and ui.sparring_backup.is_empty() and ui.avatar_ids==initial_avatars,"return restores ordinary simulator and avatar mapping"):finish();return
	if not ck(click("自选演武 · 无奖励") and ui.screen=="sparring","reenter after settlement"):finish();return
	f=find_form(ui.body);f.start_requested.emit([second.type_id,first.type_id])
	if not ck(ui.screen=="battle" and click("返回资源台") and ui.screen=="home" and ui.sim==normal and FileAccess.get_file_as_bytes(SLOT)==before,"midfight leave cannot alter slot"):finish();return
	if not ck(click("进入地图 · 示范队（无本门修习）" if not FileAccess.file_exists(SLOT) else "进入地图　→") and ui.screen=="world" and click("进入斗法") and ui.screen=="battle" and ui.sim==normal,"normal game resumed"):finish();return
	if not await auto_fight():finish();return
	ck(ui.sim.result=="win" and int(disk().profile.wins)==int(pp.wins)+1 and int(disk().profile.gold)>int(pp.gold),"ordinary victory still grants precisely one win and real silver")
	stations.append({"local_validated":opts.size(),"opponents":[first.name,second.name],"models":[first.avatar,second.avatar],"normal_wins":int(disk().profile.wins)})
	finish()
