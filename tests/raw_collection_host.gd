extends "res://tests/adventure_first_pet.gd"
const G=preload("res://game/raw_collection.gd")
func finish():
	if is_instance_valid(ui):ui.free()
	print("RAW_COLLECTION_HOST "+JSON.stringify({"passed":passed,"errors":failures,"actual":measures}));quit(0 if failures.is_empty() else 1)
func opts(v:Dictionary):
	var f=FileAccess.open(G.LOCAL,FileAccess.WRITE);f.store_string(JSON.stringify(v));f.close()
func gather_host():
	if not ui.world_view.get_node("ExplorationHUD").drawer.visible:click("地图")
	if not click("挖矿与伐木"):return null
	var g=ui.world_view.get_node_or_null("ExplorationHUD/RawCollectionHost")
	if g==null:return null
	var deadline=Time.get_ticks_msec()+50000
	while not g.loaded and Time.get_ticks_msec()<deadline:
		await process_frame
		if g.audit!=null and g.audit.phase=="failed":break
	return g
func walk_to(g,processor:bool)->bool:
	var pt=g.shop if processor else g.worker
	if not g._at(pt):
		if not click("走到加工点" if processor else "走到资源点"):return false
		for t in 2048:
			if ui.world_view.state().steps_left==0:break
			ui.world_view._process(.08);await process_frame
		if not g._at(pt):return false
		(g.processor_sign if processor else g.sign).pressed.emit();await process_frame
	return g.page.visible and g._at(pt)
func select_g(g,id:String)->bool:
	for i in g.chooser.item_count:
		if g.chooser.get_item_metadata(i)==id:g.chooser.select(i);g.chooser.item_selected.emit(i);return g.selected==id
	return false
func wait_job(g)->bool:
	var t=Time.get_ticks_msec()+60000
	while g.task!="" and Time.get_ticks_msec()<t:await process_frame
	return g.task==""
func run():
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED;root.size=Vector2i(1280,760)
	var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-raw-host-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(home+"/") and not FileAccess.file_exists(SLOT),"new isolated formal slot"):finish();return
	var fast=OS.get_cmdline_user_args().has("--accelerated")
	# Test-only permit level lowering keeps exact 1000+1000 material cost.
	opts({"work_scale":100,"batch_units":1000,"respawn_seconds":45,"process_seconds":1,"permit_level":1} if fast else {"permit_level":1})
	if not ck(await new_adventure() and ui.profile.gold==0 and not ui.profile.has(G.KEY),"new character has no tool or materials"):finish();return
	if not ck(click("进入斗法") and await auto_win() and click("返回地图") and ui.profile.gold==72 and ui.profile.wins==1,"actual victory funds three tools"):finish();return
	if not ck(choose_map("5topure05-01"),"actual cave full terrain"):finish();return
	var g=await gather_host()
	if not ck(g!=null and g.loaded and g.model.raw.size()==7 and g.model.items.size()==8 and g.model.cooldown==800 and g.model.domain=="10481" and g.model.zone=="pet021" and g.note.text.contains("本机练习"),"authentic source catalog and explicit practice layout"):finish();return
	for sz in [Vector2i(1280,760),Vector2i(900,570)]:
		root.size=sz
		for j in 6:await process_frame
		var r=g.page.get_global_rect();print("RAW_LAYOUT ",sz," / ",r," / permit ",g.permit_btn.get_global_rect())
		if not ck(Rect2(Vector2.ZERO,Vector2(sz)).encloses(r) and r.encloses(g.permit_btn.get_global_rect()),"whole window/permit inside viewport "+str(sz)):finish();return
	root.size=Vector2i(1280,760);await process_frame
	if not ck(g.work_btn.disabled and g.buy_pick.disabled and g.permit_btn.disabled,"no remote purchase/gather/exchange"):finish();return
	if not ck(await walk_to(g,true) and not g.buy_pick.disabled,"physical local processor reached"):finish();return
	if not ck(click(g.buy_pick.text) and disk().profile.inventory.get("811010",0)==1 and disk().profile.gold==67,"buy authentic iron pick exactly once"):finish();return
	var probe=g.model.eligibility(ui.profile,"121","probe/1,1/121",int(Time.get_unix_time_from_system()))
	if not ck(probe.ok and probe.units==1,"without cart limit one unit"):finish();return
	if not ck(click(g.buy_axe.text) and click(g.buy_cart.text) and disk().profile.gold==57 and disk().profile.inventory.get("812010",0)==1 and disk().profile.inventory.get("840010",0)==1,"buy axe and cart from original item prices"):finish();return
	if not ck(not click(g.buy_cart.text) and g.model.capacity(ui.profile)==10000,"duplicate cart refused; original base capacity"):finish();return
	if not ck(select_g(g,"121") and await walk_to(g,false) and not g.work_btn.disabled,"walk to selected ore site"):finish();return
	if not ck(click("开始采集") and g.task=="gather" and not ui.profile.has("4112100") and g.task_ms==ceili(g.model.duration("121")*1000),"start a real-time actual on-map work job"):finish();return
	# Cancellation by real movement cannot deliver raw stock.
	ui.world_view.move_to_cell(g.shop,false,false);await process_frame
	if not ck(g.task=="" and g.model.ledger(disk().profile).cargo.is_empty(),"movement cancels job before receipt"):finish();return
	for t in 2048:
		if ui.world_view.state().steps_left==0:break
		ui.world_view._process(.08);await process_frame
	g.processor_sign.pressed.emit();await process_frame
	if not ck(await walk_to(g,false) and click("开始采集") and await wait_job(g),"first ore job completes in engine time"):finish();return
	var batch=int(g.model.settings.batch_units)
	if not ck(disk().profile[G.KEY].cargo.get("121",0)==batch and not disk().profile.inventory.has("4112100") and g.work_btn.disabled,"raw goes in cart, not finished inventory; site cooldown"):finish();return
	var first=g.model.ledger(disk().profile);var clock=int(first.last)
	if not ck(not g.model.eligibility(disk().profile,"121",g._site(),clock).ok and not g.model.eligibility(disk().profile,"200","later",clock-1).ok,"duplicate same timestamp and clock rollback refused"):finish();return
	g.close();await process_frame
	if not ck(await reload_host(),"cold reload with cargo"):finish();return
	g=await gather_host()
	if not ck(g.loaded and g.model.ledger(disk().profile).cargo.get("121",0)==batch,"exact raw cargo persists cold"):finish();return
	if not ck(select_g(g,"200") and await walk_to(g,false) and click("开始采集") and await wait_job(g),"actual lumber job distinct reachable point"):finish();return
	if not ck(disk().profile[G.KEY].cargo.get("200",0)==batch and disk().profile[G.KEY].cargo.get("121",0)==batch,"two independent cargo materials"):finish();return
	if not fast:
		# Default 500-unit batch, 20-second recovery: other 15.2-second job covered most elapsed time.
		for id in ["121","200"]:
			if not ck(select_g(g,id) and await walk_to(g,false),"walk to second batch "+id):finish();return
			var until=Time.get_ticks_msec()+25000
			while g.work_btn.disabled and Time.get_ticks_msec()<until:await process_frame
			if not ck(click("开始采集") and await wait_job(g),"second default batch "+id):finish();return
	if not ck(await walk_to(g,true) and click("加工车载原料") and await wait_job(g),"walk to separate processor and wait for completion"):finish();return
	if not ck(disk().profile[G.KEY].cargo.is_empty() and disk().profile.inventory.get("4112100",0)==1000 and disk().profile.inventory.get("4120000",0)==1000,"quality1 exact source products both issued once, raw cleared"):finish();return
	if not ck(not click("加工车载原料"),"empty cargo cannot reprocess"):finish();return
	var before=disk().profile
	if not ck(click("兑换小居建造令") and disk().profile.inventory.get(G.PERMIT,0)==1 and not disk().profile.inventory.has("4112100") and not disk().profile.inventory.has("4120000"),"exact official 1000+1000 consumed for real permit"):finish();return
	if not ck(not click("兑换小居建造令") and disk().profile.gold==57 and disk().profile.wins==1 and disk().profile.xp==before.xp,"no duplicate token, no extra battle XP/silver"):finish();return
	g.close();await process_frame
	if not ck(await reload_host(),"cold reload after permit"):finish();return
	g=await gather_host()
	if not ck(g.loaded and ui.profile.inventory.get(G.PERMIT,0)==1 and ui.profile[G.KEY].permit and g.permit_btn.disabled,"permit persists without falsely creating house"):finish();return
	var tested_model=g.model;g.close()
	if not ck(click("幻兽与装备") and click("装备与战利品"),"open true worn equipment and inventory"):finish();return
	var equip=null
	for n in ui.body.find_children("*","VBoxContainer",true,false):
		if n.get_script()!=null and n.get_script().resource_path=="res://app/equipment_page.gd":equip=n;break
	if not ck(equip!=null and equip._name(G.PERMIT)=="闲庭小居建造令" and equip._name("811010")=="铁镐" and equip._name("840010")=="简易运输车","actual item names in the inventory page, not unknown IDs"):finish();return
	equip.show_purchase(G.PERMIT)
	if not ck(equip.detail.text.contains("不冒称已建房") and equip.detail.text.contains("闲庭小居建造令"),"permit detail retains missing original house boundary"):finish();return
	if not ck(click("返回探索"),"return to original map"):finish();return
	opts({"allow_local_sites":false})
	var official=G.new()
	if not ck(official.prepare(ui.source) and not official.settings.allow_local_sites,"strict original-zone only can be configured"):finish();return
	opts({"work_scale":0})
	if not ck(G.config().is_empty(),"invalid work scale refused"):finish();return
	measures={"tools":["811010","812010","840010"],"ore":"4112100","wood":"4120000","permit":G.PERMIT,"map":ui.world_view.state().map,"silver":ui.profile.gold,"defaults":not fast,"seconds_each":tested_model.duration("121"),"batch":batch,"wins":ui.profile.wins}
	finish()
