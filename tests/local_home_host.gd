extends "res://tests/raw_collection_host.gd"
const House=preload("res://game/local_home.gd")
func finish():
	if is_instance_valid(ui):ui.free()
	print("LOCAL_HOME_HOST "+JSON.stringify({"passed":passed,"errors":failures,"actual":measures}));quit(0 if failures.is_empty() else 1)
func home_opts(v:Dictionary):
	var f=FileAccess.open(House.LOCAL,FileAccess.WRITE);f.store_string(JSON.stringify(v));f.close()
func home_host():
	if not ui.world_view.get_node("ExplorationHUD").drawer.visible:click("地图")
	if not click("本机房屋管理"):return null
	await process_frame
	return ui.world_view.get_node_or_null("ExplorationHUD/LocalHomeHost")
func construction(k,id:String)->bool:
	k.tabs.current_tab=0;await process_frame
	var b=k.build_rows[id][1]
	if b.disabled:return false
	b.pressed.emit()
	var d=k.model.ledger(ui.profile)
	if d.pending.is_empty() or d.pending.id!=id:return false
	var t=Time.get_ticks_msec()+120000
	while k.finish_btn.disabled and Time.get_ticks_msec()<t:await process_frame
	if k.finish_btn.disabled:return false
	k.finish_btn.pressed.emit();await process_frame
	return k.model.ledger(ui.profile).buildings.has(id) and k.model.ledger(ui.profile).pending.is_empty()
func option(where:OptionButton,key:String)->bool:
	for i in where.item_count:
		if str(where.get_item_metadata(i))==key:where.select(i);where.item_selected.emit(i);return true
	return false
func captured_pet()->String:
	# Actual ordinary source enemy and ordinary capture random action, not an injected individual.
	if not choose_map("southgate") or not click("进入斗法"):return ""
	var got=""
	for attempt in range(12):
		if ui.sim.result!="" or not await wait_for_owner():break
		var hud=ui.stage.get_node("BattleHUD");var bridge=hud.wild_capture
		if bridge==null or not bridge.available():break
		if "enemy1" not in bridge.sys.choices() or not click("捕捉"):break
		step_target("enemy1")
		if bridge.response.get("code")=="caught":got=bridge.response.pet_id;break
	if got=="" or not click("返回地图") or not click("捕兽与出征"):return ""
	var page_=view(ui.body,"taming_requested")
	if page_==null:return ""
	page_.select_tab(1);page_.pick_cage_card(got)
	if page_.btn_open.disabled:return ""
	page_.btn_open.pressed.emit()
	if not ui.profile.pets.has(got) or ui.profile.pets[got].deployed or not click("返回探索"):return ""
	return got
func run():
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED;root.size=Vector2i(1280,760)
	var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-home-host-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(home+"/") and not FileAccess.file_exists(SLOT),"isolated new profile"):finish();return
	# Keep real exact permit material cost; faster batch/time and early registration only for test.
	opts({"work_scale":100,"batch_units":2000,"respawn_seconds":10,"process_seconds":1,"permit_level":1})
	home_opts({"registration_level":1,"gold_divisor":100000,"build_time_divisor":144000})
	if not ck(await new_adventure() and not ui.profile.has(House.KEY) and ui.profile.gold==0,"fresh formal role, no house/cash"):finish();return
	if not ck(click("进入斗法") and await auto_win() and click("返回地图") and ui.profile.gold==72,"real fight funds gathering"):finish();return
	if not ck(choose_map("5topure05-01"),"actual cave"):finish();return
	var g=await gather_host()
	if not ck(g!=null and g.loaded and await walk_to(g,true),"actual gathering processor"):finish();return
	if not ck(click(g.buy_pick.text) and click(g.buy_axe.text) and click(g.buy_cart.text) and ui.profile.gold==57,"real tool purchases"):finish();return
	for key in ["121","200"]:
		if not ck(select_g(g,key) and await walk_to(g,false) and click("开始采集") and await wait_job(g),"actual work "+key):finish();return
	if not ck(await walk_to(g,true) and click("加工车载原料") and await wait_job(g) and ui.profile.inventory.get(House.WOOD,0)==2000 and ui.profile.inventory.get(House.ORE,0)==2000,"two original processed products each2000"):finish();return
	if not ck(click("兑换小居建造令") and ui.profile.inventory.get(House.PERMIT,0)==1 and ui.profile.inventory[House.WOOD]==1000 and ui.profile.inventory[House.ORE]==1000,"actual permit purchased with 1000+1000, left materials"):finish();return
	g.close();await process_frame
	var k=await home_host()
	if not ck(k!=null and k.model.facilities.size()==12 and k.model.storage.size()==13 and k.model.upgrades["2"].need=={"200":1,"100":1},"source-verified 4 buildings x3, original upgrade prerequisites"):finish();return
	for sz in [Vector2i(1280,760),Vector2i(900,570)]:
		root.size=sz
		for i in 6:await process_frame
		print("HOME_LAYOUT ",sz," / ",k.panel.get_global_rect()," / ",k.status.get_global_rect())
		if not ck(Rect2(Vector2.ZERO,Vector2(sz)).encloses(k.panel.get_global_rect()) and k.panel.get_global_rect().encloses(k.status.get_global_rect()),"complete actual window "+str(sz)):finish();return
	root.size=Vector2i(1280,760);await process_frame
	var before=disk();var loc=ui.world_view.state().map
	if not ck(not k.register_btn.disabled and k.house_upgrade.disabled and k.deposit_btn.disabled,"only registration starts, no free storage"):finish();return
	k.register_btn.pressed.emit();await process_frame
	var conf=k.panel.get_node_or_null("HomeRegistrationConfirm")
	if not ck(conf!=null and disk().profile.inventory.get(House.PERMIT,0)==1 and not disk().profile.has(House.KEY),"confirmation is read-only before commit"):finish();return
	conf.confirmed.emit();await process_frame
	if not ck(disk().profile[House.KEY].level==1 and not disk().profile.inventory.has(House.PERMIT) and ui.world_view.state().map==loc and k.register_btn.disabled,"real permit consumed once, no fake scene transfer"):finish();return
	if not ck(k.house_upgrade.disabled and k.model.house_quote(ui.profile).original_gold==600000,"cannot upgrade until source prerequisites completed"):finish();return
	# Start the true warehouse job; it survives cold restart without recharging.
	var b=k.build_rows["300"][1];var fee=k.model.building_quote(ui.profile,"300",int(Time.get_unix_time_from_system()))
	b.pressed.emit();await process_frame
	if not ck(ui.profile[House.KEY].pending.id=="300" and ui.profile.gold==57-fee.cost and ui.profile.inventory[House.WOOD]==1000-fee.mats and k.deposit_btn.disabled and b.disabled,"paid once; no storage until construction completion"):finish();return
	k.close();await process_frame
	if not ck(await reload_host(),"cold restart during a paid job"):finish();return
	k=await home_host()
	if not ck(k!=null and ui.profile[House.KEY].pending.id=="300","exact pending order persists"):finish();return
	while k.finish_btn.disabled:await process_frame
	k.finish_btn.pressed.emit();await process_frame
	if not ck(ui.profile[House.KEY].buildings["300"]==1 and k.finish_btn.disabled and not k.model.ledger(ui.profile).pending.has("id"),"one warehouse after real elapsed time"):finish();return
	k.tabs.current_tab=1;await process_frame
	if not ck(option(k.item_select,House.ORE),"actual material visible in warehouse selector"):finish();return
	k.item_qty.value=123;await process_frame
	var initial=int(ui.profile.inventory[House.ORE]);k.deposit_btn.pressed.emit()
	if not ck(ui.profile[House.KEY].items[House.ORE]==123 and ui.profile.inventory[House.ORE]==initial-123,"deposit actual material, not copy"):finish();return
	k.item_qty.value=23;await process_frame;k.withdraw_btn.pressed.emit()
	if not ck(ui.profile[House.KEY].items[House.ORE]==100 and ui.profile.inventory[House.ORE]==initial-100,"withdraw exact partial quantity"):finish();return
	k.gold_qty.value=10;await process_frame;var silver=int(ui.profile.gold);k.gold_deposit.pressed.emit()
	if not ck(ui.profile.gold==silver-10 and ui.profile[House.KEY].bank==10,"real silver escrow"):finish();return
	k.gold_qty.value=4;await process_frame;k.gold_withdraw.pressed.emit()
	if not ck(ui.profile.gold==silver-6 and ui.profile[House.KEY].bank==6,"partial silver withdrawal"):finish();return
	var old=disk().profile
	var lock=FileAccess.open(SLOT+".writing",FileAccess.WRITE);lock.store_string("test guard");lock.close()
	k.gold_withdraw.pressed.emit()
	var unchanged=Trial.same_data(ui.profile,old)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SLOT+".writing"))
	if not ck(unchanged,"writer lock refuses transaction; no escrow side effect"):finish();return
	# Explicit synthetic over-cap probe only; no such material granted into real profile.
	var fixture=old.duplicate(true);fixture.inventory[House.ORE]=20000;fixture[House.KEY].items={House.ORE:20000}
	if not ck(not k.model.transfer_item(fixture,House.ORE,1,true,int(Time.get_unix_time_from_system())).ok and k.model.transfer_item(fixture,House.ORE,1,false,int(Time.get_unix_time_from_system())).ok,"20 stack capacity enforced; withdrawal restores space"):finish();return
	if not ck(not k.model.transfer_item(old,"811010",1,true,int(Time.get_unix_time_from_system())).ok,"protected production tool not storable"):finish();return
	for id in ["100","200","400"]:
		if not ck(await construction(k,id),"original family building "+id+" paid and completed"):finish();return
	var warehouse_state=disk().profile
	if not ck(warehouse_state[House.KEY].buildings.size()==4 and not k.house_upgrade.disabled,"all four actual original building identities, original house prerequisites"):finish();return
	var prev_gold=int(ui.profile.gold);var quote=k.model.house_quote(ui.profile)
	k.house_upgrade.pressed.emit()
	if not ck(ui.profile[House.KEY].level==2 and ui.profile.gold==prev_gold-quote.cost,"exact original house level2 requirements and local coin scaling"):finish();return
	if not ck(await construction(k,"300") and k.model.ledger(ui.profile).buildings["300"]==2 and k.model.ledger(ui.profile).items[House.ORE]==100 and k.model.ledger(ui.profile).bank==6,"warehouse upgrade retains escrow"):finish();return
	var d=k.model.ledger(ui.profile)
	if not ck(House.STORAGE_SLOTS[int(d.buildings["300"])]==30,"level2 slot cap 30"):finish();return
	if not ck(not k.refine_btn.disabled and not k.xp_btn.disabled,"daily source facility actions available"):finish();return
	var xp0=int(ui.profile.xp)+int(ui.profile.level)*int(ui.book.values.level_xp);k.xp_btn.pressed.emit();var xp1=int(ui.profile.xp)+int(ui.profile.level)*int(ui.book.values.level_xp)
	if not ck(xp1-xp0==50 and k.xp_btn.disabled,"original half-ball fraction, local 50 XP; daily once"):finish();return
	k.refine_btn.pressed.emit()
	var pending=k.model.ledger(ui.profile).refine.values()
	if not ck(pending==[10] and k.refine_btn.disabled,"original +10 refinement pending for actual verified deployed UID, once daily"):finish();return
	k.close();await process_frame
	if not ck(await reload_host(),"cold reload after upgrades/claims"):finish();return
	k=await home_host()
	if not ck(k.model.ledger(ui.profile).level==2 and k.model.ledger(ui.profile).items[House.ORE]==100 and k.xp_btn.disabled and k.refine_btn.disabled,"escrow and daily flags durable"):finish();return
	k.close();await process_frame
	var caught=await captured_pet()
	if not ck(caught!="","actual unseeded wild capture and manual cage release"):finish();return
	var pet=ui.profile.pets[caught].duplicate(true)
	k=await home_host();k.tabs.current_tab=2;await process_frame
	if not ck(option(k.pet_in_select,caught) and not k.pet_in.disabled,"only independent verified reserve offered"):finish();return
	k.pet_in.pressed.emit()
	if not ck(not ui.profile.pets.has(caught) and Trial.same_data(ui.profile[House.KEY].pets[caught],pet),"full individual escrow without duplication"):finish();return
	var journal=preload("res://game/pet_journal.gd").project(ui.profile,ui.growth.initials)
	if not ck(journal.individuals.any(func(x):return x.key==caught and x.location=="home" and x.verified),"journal shows stored verified individual in house"):finish();return
	k.close();await process_frame
	if not ck(await reload_host(),"cold reload stored pet"):finish();return
	k=await home_host();k.tabs.current_tab=2;await process_frame
	if not ck(option(k.pet_out_select,caught) and not k.pet_out.disabled,"same pet available after full restart"):finish();return
	k.pet_out.pressed.emit()
	if not ck(Trial.same_data(ui.profile.pets[caught],pet) and not ui.profile[House.KEY].pets.has(caught),"withdraw exact same individual, not auto-deployed"):finish();return
	measures={"house":ui.profile[House.KEY].level,"buildings":ui.profile[House.KEY].buildings,"material_bank":ui.profile[House.KEY].items,"silver_bank":ui.profile[House.KEY].bank,"pet_uid":pet.birth6.uid,"wins":ui.profile.wins}
	finish()
