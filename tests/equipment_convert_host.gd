extends "res://tests/equipment_ordinary_donor_host.gd"
const Convert=preload("res://game/equipment_convert_smith.gd")
const ConvertSrc=preload("res://game/equipment_convert_source.gd")
func finish():
	if is_instance_valid(ui):ui.free()
	print("EQUIPMENT_CONVERT_HOST ",JSON.stringify({"passed":passed,"errors":failures,"evidence":measures}));quit(0 if failures.is_empty() else 1)
func convert_open():
	if not click("装备兑换 · 鲁小班"):return null
	return ui.body.find_child("EquipmentConvert",true,false)
func pick_convert(pg,id:String)->bool:
	var i=pg.ids.find(id)
	if i<0:return false
	pg.page=i/40;pg.refresh()
	if pg.cells[i%40].disabled:return false
	pg.cells[i%40].pressed.emit();return pg.chosen==id
func marker_without_refine(m:Dictionary)->Dictionary:
	var n=m.duplicate(true);n.erase("refine");return n
func ck(ok:bool,detail:String)->bool:
	var result=super.ck(ok,detail)
	if ok:print("M56_OK ",detail)
	return result
# A complete external client scan shares this host with other live test seats.
# Keep the real prepare/entry gates; only the test watchdog is more patient.
func start_host()->bool:
	ui=load("res://app/main.tscn").instantiate()
	root.add_child(ui)
	var until:=Time.get_ticks_msec()+180000
	while ui.scan_result.is_empty() and Time.get_ticks_msec()<until:await process_frame
	if not ui.scan_result.get("ok",false) or ui.sim==null or ui.block_save:
		printerr("M56_START ",JSON.stringify({"scan":ui.scan_result.get("status","pending"),"sim":ui.sim!=null,"block":ui.block_save,"error":ui.store_error}))
		return false
	for b in ui.body.find_children("*","Button",true,false):
		if (b.text.begins_with("进入地图") or b.text.begins_with("以示范队进图")) and not b.disabled and b.is_visible_in_tree():
			b.pressed.emit();await process_frame;await process_frame
			return ui.screen=="world" and is_instance_valid(ui.map_picker)
	printerr("M56_ENTRY ",str(ui.screen)," ",str(ui.entry_hint)," ",str(ui.entry_detail))
	return false
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-convert-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"isolated exact M55 actual 26-win prior copy"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	var old=disk().profile;var charm="110023";var top="110024";var life="111024";var belt="160000";var btop="160004";var fast="161004";var wrist="121072";var weapon="431123"
	# Recovery from a genuinely interrupted run, never inject or repurchase the
	# existing paid package. Only the exact M56 sandbox state can take this path.
	if "--resume-paid-pack" in OS.get_cmdline_user_args():
		var a=State.record(old,top);var b=State.record(old,btop)
		if not ck(int(old.wins)==26 and int(old.gold)==807 and old.equipped==top and old.armor_worn_v1.belt==btop and a.uid==4 and a.rank==2 and a.points==60 and a.refine.rank==3 and a.socket.holes==2 and b.uid==9 and b.rank==0 and b.socket.holes==1 and old.inventory.get(State.pack_id(9))==1 and Ordinary.config().tier_prices["9"]==1,"exact interrupted real buy; pre-existing paid package and earned gear; no reseeding"):finish();return
		if not ck(await start_host() and open_bag(),"real cold host resumes paid purchase"):finish();return
		var ap=open_add()
		if not ck(ap!=null and select_tier(ap,9) and choose(ap,top) and action(ap,ap.open_button) and action(ap,ap.add_button) and int(ui.profile.gold)==807 and State.record(ui.profile,top).rank==9 and State.record(ui.profile,top).points==120 and stone(ap,btop,9) and int(ui.profile.gold)==806 and State.record(ui.profile,btop).rank==9,"open and use already-paid original package once; buy second only"):finish();return
		await verify_exchange();return
	if not ck(int(old.wins)==26 and int(old.gold)==1159 and old.equipped==charm and State.record(old,charm).uid==4 and State.record(old,charm).rank==2 and State.record(old,charm).points==60 and State.record(old,charm).refine.rank==3 and State.record(old,charm).socket.holes==2,"actual earned profile, original multiple independent enhancements and no new stock"):finish();return
	if not ck(await start_host() and open_bag(),"actual previous real host"):finish();return
	var pg=convert_open()
	if not ck(pg!=null and pg.system.source.current(true) and pg.system.source.rows.size()==180 and pg.system.source.skin.get("background")=="Equip_ExchangeBG" and not pg.system.source.skin.exact_control_layout_verified and pg.art.diagnostics.Equip_ExchangeBG.loaded and pg.art.diagnostics.Pack_BG.loaded,"actual native original exchange window and bag loaded, original 180 table rows/actual skin verified; hitboxes local"):finish();return
	ck(pg.system.live_pair(top)==life and pg.system.live_pair(btop)==fast and pg.system.live_pair("140034")=="141034" and pg.system.preview(ui.profile,"convert",charm).code=="route","actual closed charm/belt pair and genuine ring conversion by sourced stats, lower quality blocked")
	if not ck(click("返回人物背包"),"return toward real high quality"):finish();return
	var ori=State.record(ui.profile,charm).duplicate(true);var q=open_smith()
	if not ck(q!=null and mend(q,charm,top) and ui.profile.equipped==top and same_native(State.record(ui.profile,top),ori) and int(ui.profile.gold)==1105 and click("返回人物背包"),"actual 54 silver white stone upgrades to true top quality, UID4 independent fields preserved"):finish();return
	pg=convert_open()
	if not ck(pg!=null and pick_convert(pg,top) and pg.system.preview(ui.profile,"convert",top).code=="requirement","original +9 threshold strictly enforced despite actual 2 holes"):finish();return
	if not ck(click("返回人物背包") and click("防具商 · 鞋与腰带"),"actual normal armor shop"):finish();return
	var shop=merchant()
	if not ck(shop!=null and buy_id(shop,belt),"actual ordinary original defense belt purchased"):finish();return
	shop.back.pressed.emit()
	if not ck(select_bag(belt) and not bag().wear.disabled,"actual defense belt equippable"):finish();return
	bag().wear.pressed.emit();q=open_smith();var id=belt
	for i in 4:
		var dest=str(int(id)+1)
		if not ck(mend(q,id,dest),"real ordinary belt quality step "+str(i+1)):finish();return
		id=dest
	if not ck(ui.profile.armor_worn_v1.belt==btop and click("返回人物背包"),"actual top quality defense belt same worn slot"):finish();return
	var sockets=open_socket()
	if not ck(sockets!=null and choose(sockets,btop) and perform(sockets,sockets.drill_button) and perform(sockets,sockets.open_button) and State.record(ui.profile,btop).socket.holes==1 and click("返回人物背包"),"actual native first hole on quality4 belt, no injected marker"):finish();return
	var buid=State.record(ui.profile,btop).uid
	# Production +9 stone costs3500 per. QA deliberately discounts that one
	# native package only so this true earned save can exercise high prerequisite.
	var f=FileAccess.open(Ordinary.LOCAL,FileAccess.WRITE);f.store_string(JSON.stringify({"tier_prices":{"9":1}}));f.close()
	var ap=open_add()
	if not ck(ap!=null and stone(ap,top,9) and State.record(ui.profile,top).rank==9 and State.record(ui.profile,top).points==120 and stone(ap,btop,9) and State.record(ui.profile,btop).rank==9 and State.record(ui.profile,btop).points==0,"actual two raw grade9 packages and 18000 point receipts, QA-only price1"):finish();return
	await verify_exchange()
func verify_exchange():
	var top="110024";var life="111024";var btop="160004";var fast="161004";var wrist="121072";var buid=State.record(ui.profile,btop).uid
	var pg;var active=0
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Ordinary.LOCAL))
	if not ck(int(Ordinary.config().tier_prices["9"])==3500 and click("返回人物背包"),"restore actual default economics before exchange"):finish();return
	pg=convert_open()
	if not ck(pg!=null and pg.system.source.current(true) and pg.system.source.rows.size()==180 and pg.system.source.skin.get("background")=="Equip_ExchangeBG" and not pg.system.source.skin.exact_control_layout_verified and pg.art.diagnostics.Equip_ExchangeBG.loaded and pg.art.diagnostics.Pack_BG.loaded,"actual original exchange page and 180 source rows at transaction"):finish();return
	for id in pg.system.source.rows:
		if pg.system.live_pair(id)!="":active+=1
	if not ck(pg!=null and pick_convert(pg,top) and pg.system.preview(ui.profile,"convert",top).code=="material" and action(pg,pg.buy_btn) and ui.profile.inventory[ConvertSrc.MATERIAL]==1,"true standalone local purchase of actual YiYuan stone, default54 coins"):finish();return
	var before=State.record(ui.profile,top).duplicate(true);var oldp=ui.profile.duplicate(true);var money=int(ui.profile.gold);var stats_before=model(ui.profile).units.hero1.duplicate(true)
	var preview=pg.system.preview(ui.profile,"convert",top)
	if not ck(preview.ok and preview.dest==life and preview.piece.uid==4 and preview.piece.rank==9 and preview.piece.points==120 and preview.piece.refine.stat=="hp" and preview.piece.refine.rank==3 and preview.piece.refine.value==72 and preview.lost==0 and same_native(marker_without_refine(preview.piece),marker_without_refine(before)),"actual full UID preview preserves verified effects, explicit original source star3 value becomes HP72 not old MP24"):finish();return
	var control=before.duplicate(true);control.seal={}
	ck(pg.system.candidate_record(ui.profile,top,life,control).code=="seal","original sealed equipment forbidden before any consumption")
	control=before.duplicate(true);control.advanced_add={}
	ck(pg.system.candidate_record(ui.profile,top,life,control).code=="advanced","unknown high promotion evidence cannot quietly disappear")
	var cfg=pg.system.cfg.duplicate(true);pg.system.cfg=cfg.duplicate(true);pg.system.cfg.reset_partial=true
	var reduce=pg.system.candidate_record(ui.profile,top,life,before)
	ck(reduce.ok and reduce.lost==120 and reduce.piece.points==0,"explicit configurable partial-experience loss is previewed, default remains preserve")
	pg.system.cfg=cfg.duplicate(true);pg.system.cfg.retarget_refine=false
	ck(pg.system.candidate_record(ui.profile,top,life,before).code=="refine","disabled stat retarget guards original richer piece, no loss")
	pg.system.cfg=cfg.duplicate(true)
	var raw=FileAccess.get_file_as_bytes(SLOT);pg.convert_btn.pressed.emit();ck(pg.confirm.visible and raw==FileAccess.get_file_as_bytes(SLOT),"actual full conversion quote has no early consumption")
	pg.cancel.pressed.emit();ck(raw==FileAccess.get_file_as_bytes(SLOT),"cancel no changes")
	pg.convert_btn.pressed.emit();var writer=pg.persist_profile;var stale=pg.token;pg.persist_profile=func(_p):return {"ok":false}
	pg.confirm.pressed.emit()
	pg.persist_profile=writer
	ck(raw==FileAccess.get_file_as_bytes(SLOT) and not pg.system.commit(ui.profile,stale,writer).ok,"failed writer/replay preserve gear and material")
	if not ck(action(pg,pg.convert_btn) and not ui.profile.inventory.has(top) and ui.profile.inventory[life]==1 and not ui.profile.inventory.has(ConvertSrc.MATERIAL) and int(ui.profile.gold)==money and ui.profile.equipped==life and same_native(State.record(disk().profile,life),preview.piece),"actual same UID4 converted from original MP-type to real life-type, one stone consumed and all other enhancements survive"):finish();return
	var original_belt=State.record(ui.profile,btop).duplicate(true)
	if not ck(pick_convert(pg,btop) and action(pg,pg.buy_btn) and action(pg,pg.convert_btn) and not ui.profile.inventory.has(btop) and ui.profile.inventory[fast]==1 and ui.profile.armor_worn_v1.belt==fast and same_native(State.record(disk().profile,fast),original_belt) and original_belt.uid==buid,"actual original defense belt→agility belt keeps same real UID, rank and socket; separate second stone consumed"):finish();return
	var after_profile=ui.profile.duplicate(true);var before_stats=oldp.duplicate(true);before_stats[State.KEY].pieces[top]=before;before_stats[State.KEY].pieces[btop]=original_belt
	if not ck(click("返回人物背包") and click("返回探索") and await reload_host() and click("进入斗法"),"cold true combat after both original paired transitions"):finish();return
	var live=ui.sim.units.hero1;var calc=model(ui.profile).units.hero1;var baseline=model(before_stats).units.hero1
	print("M56_BATTLE ",JSON.stringify({"before":[baseline.max_hp,baseline.max_mp,baseline.def,baseline.spd],"after":[live.max_hp,live.max_mp,live.def,live.spd],"calc":[calc.max_hp,calc.max_mp,calc.def,calc.spd]}))
	if not ck(live.max_hp==calc.max_hp and live.max_mp==calc.max_mp and live.def==calc.def and live.spd==calc.spd and live.max_hp>baseline.max_hp and live.max_mp<baseline.max_mp and live.def<baseline.def and live.spd>baseline.spd and live.socket_weapon_damage==250 and State.record(ui.profile,wrist).dragon.rank==14,"cold actual life rises, MP falls, defense converts into speed, old gear still correct"):finish();return
	if not ck(await auto_win() and click("返回地图") and int(ui.profile.wins)==27 and open_bag(),"actual next ordinary victory after both original conversions"):finish();return
	pg=convert_open();var previous=State.record(ui.profile,life).duplicate(true)
	if not ck(pg!=null and pick_convert(pg,life) and action(pg,pg.buy_btn) and action(pg,pg.convert_btn) and ui.profile.equipped==top and not ui.profile.inventory.has(life) and State.record(disk().profile,top).uid==4 and State.record(ui.profile,top).refine.value==24 and State.record(ui.profile,top).refine.stat=="mp" and same_native(marker_without_refine(State.record(ui.profile,top)),marker_without_refine(previous)),"actual original reverse conversion, same UID and preserved other enhancements, raw MP star value returns"):finish();return
	measures={"original_rows":180,"actual_live_edges":active,"original_gui_positions":10,"charm_uid":4,"belt_uid":buid,"controlled_qa_grade9_price":1,"original_default_grade9_local_price":3500,"native_grade9_packages":2,"stone_payments":3,"actual_before":[baseline.max_hp,baseline.max_mp,baseline.def,baseline.spd],"actual_after":[live.max_hp,live.max_mp,live.def,live.spd],"wins":ui.profile.wins,"gold":ui.profile.gold}
	finish()
