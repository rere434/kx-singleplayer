extends "res://tests/adventure_first_pet.gd"
const Hall=preload("res://game/cooking_hall.gd")
func finish():
	if is_instance_valid(ui):ui.free()
	print("PROF_HALL ",JSON.stringify({"passed":passed,"errors":failures,"actual":measures}));quit(0 if failures.is_empty() else 1)
func profession():
	if not click("幻兽与装备") or not click("装备与战利品"):return null
	await process_frame;await process_frame
	var equip=ui.find_child("CharacterEquipment",true,false)
	if equip==null:print("PROF no equip ",ui.screen);return null
	var tab=equip.find_child("ProfessionTab",true,false)
	if tab==null:print("PROF no tab ",ui.screen);return null
	print("PROF_TAB ",tab.is_visible_in_tree()," ",equip.get_global_rect()," ",tab.get_global_rect())
	if not tab.is_visible_in_tree() or not equip.get_global_rect().encloses(tab.get_global_rect()):return null
	if not click("副职业"):print("PROF click failed ",tab.text);return null
	await process_frame
	return ui.find_child("ProfessionPage",true,false)
func gate():
	var root_=ui.world_view.get_node("ExplorationHUD")
	var k=root_.get_node("CookingHallHost")
	k.show_hall()
	var deadline=Time.get_ticks_msec()+50000
	while k.plan.phase not in ["ready","failed"] and Time.get_ticks_msec()<deadline:await process_frame
	k._refresh();return k
func walk(g)->bool:
	if g.walk.disabled:return false
	g.walk.pressed.emit()
	for i in 700:
		if ui.world_view.state().steps_left==0:break
		ui.world_view._process(.08)
	await process_frame
	return not g.enter.disabled
func run():
	var home=OS.get_environment("HOME").simplify_path()
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED;root.size=Vector2i(1280,760)
	var fixture=OS.get_cmdline_user_args().has("--fixture")
	if not ck(home.get_file().begins_with("kx-prof-host-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(home+"/") and not FileAccess.file_exists(SLOT),"new private slot"):finish();return
	if not ck(await new_adventure(),"actual local role creation"):finish();return
	var before=FileAccess.get_file_as_bytes(SLOT)
	var pg=await profession()
	if pg!=null:print("PROF_SOURCE ",pg.model.recipes.size()," ",pg.catalog.size()," ",pg.cuisine_buttons.size()," ",pg.grade_buttons.size())
	if not ck(pg!=null and ui.screen=="profession" and pg.model.recipes.size()==747 and pg.cuisine_buttons.size()==8 and pg.grade_buttons.size()==10 and pg.catalog.size()==10,"actual equipment tab opens 8-cuisine source list"):finish();return
	pg.grade_buttons[10].pressed.emit()
	if not ck(pg.required==10 and pg.cooking.disabled and not pg.catalog.is_empty(),"高阶源菜方可查但不得越阶制作"):finish();return
	pg.grade_buttons[1].pressed.emit()
	var dish=pg.cards.find_child("ProfessionRecipe_2007",true,false)
	if not ck(dish!=null,"exact source 黄埔炒蛋 selected"):finish();return
	dish.pressed.emit()
	if not ck(click("烹饪制作") and ui.screen=="world","real creation button opens common world kitchen"):finish();return
	var kitchen=ui.world_view.get_node("ExplorationHUD/CookingHost")
	var deadline=Time.get_ticks_msec()+50000
	while not kitchen.loaded and Time.get_ticks_msec()<deadline:await process_frame
	if not ck(kitchen.loaded and kitchen.selected=="2007" and kitchen.logic.current_recipe(ui.profile,kitchen.selected).product=="4256060" and FileAccess.get_file_as_bytes(SLOT)==before,"exact recipe routed to same economy; opening did not learn/pay/teleport"):finish();return
	if not ck(click("原厨师大厅"),"same recipe window offers real hall enquiry"):finish();return
	var g=ui.world_view.get_node("ExplorationHUD/CookingHallHost")
	if not fixture:
		if not ck(g.plan.phase=="failed" and g.plan.anchor==Vector2i(370,228) and g.plan.npc=="8439" and g.desc.text.contains("c-training.dmap") and not g.enter.visible and FileAccess.get_file_as_bytes(SLOT)==before,"current sample missing both real DMAPs; only practice; no counterfeit hall"):finish();return
		finish();return
	var until=Time.get_ticks_msec()+50000
	while g.plan.phase not in ["ready","failed"] and Time.get_ticks_msec()<until:await process_frame
	if not ck(g.plan.phase=="ready" and g.plan.anchor==Vector2i(6,4) and not g.go_city.disabled and g.go_city.visible,"fixture two real-decoded synthetic terrains & adjusted explicit anchor, not historical"):finish();return
	g.go_city.pressed.emit()
	g=await gate()
	if not ck(ui.world_view.state().map=="centercity03" and g.plan.phase=="ready" and g.confirm_domain.visible and g.walk.disabled and g.enter.disabled and ui.world_view.map_caption("centercity03","1000")=="仙隐城","physical source chooser preserves explicit shared-domain selection"):finish();return
	# A genuinely arrived alternate logical domain cannot use the other role's anchor.
	var pos=ui.world_view.save_state();pos.logical_arrival="9000"
	if not ck(ui.world_view.restore_state(pos),"explicit alternate fixture domain can be displayed"):finish();return
	g=await gate()
	if not ck(not g.confirm_domain.visible and g.walk.disabled and g.enter.disabled,"arrived 9000 cannot impersonate 1000"):finish();return
	g.close()
	if not ck(ui.select_world_map("centercity03"),"explicit free physical selection returns unknown domain"):finish();return
	g=await gate()
	if not ck(g.confirm_domain.visible and g.walk.disabled,"free map selection still requires opt-in"):finish();return
	g.confirm_domain.button_pressed=true;g._refresh()
	if not ck(await walk(g) and g.enter.text.contains("进入厨师大厅"),"walk exact original-shaped anchor before local hall transfer"):finish();return
	var slot_before=FileAccess.get_file_as_bytes(SLOT);var pos_before=ui.world_view.save_state();var role=ui.profile.duplicate(true)
	var lock=ProjectSettings.globalize_path(SLOT)+".writing"
	if not ck(DirAccess.make_dir_absolute(lock)==OK,"private simulated failed write"):finish();return
	g.enter.pressed.emit()
	var retained=ui.world_view.save_state()==pos_before and FileAccess.get_file_as_bytes(SLOT)==slot_before
	DirAccess.remove_absolute(lock)
	if not ck(retained,"failed slot write cannot move character"):finish();return
	g.enter.pressed.emit()
	if not ck(ui.world_view.state().map=="c-training" and ui.world_view.state().known_travel_domain=="610" and disk().world.map=="c-training" and disk().world.logical_arrival=="610" and Trial.same_data(ui.profile,role),"actual atomic transfer onto fixture hall, no economic side-effects"):finish();return
	if not ck(await reload_host() and ui.world_view.state().map=="c-training" and ui.world_view.map_caption("c-training","610")=="厨师大厅" and ui.world_view.state().known_travel_domain=="610","cold restart exact hall domain"):finish();return
	g=await gate()
	if not ck(g.plan.phase=="ready" and not g.enter.disabled,"return through explicit safe hall anchor, no guessed original NPC"):finish();return
	g.enter.pressed.emit()
	if not ck(ui.world_view.state().map=="centercity03" and ui.world_view.state().known_travel_domain=="1000" and disk().world.logical_arrival=="1000" and disk().world.cell==[6.0,4.0] and Trial.same_data(ui.profile,role),"actual return to source anchor + persisted correct city domain"):finish();return
	if not ck(await reload_host() and ui.world_view.state().known_travel_domain=="1000","cold reload actual city identity instead of 9000"):finish();return
	measures={"map":ui.world_view.state().map,"domain":ui.world_view.state().known_travel_domain,"cell":ui.world_view.state().cell,"fixture":true}
	finish()
