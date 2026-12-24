extends "res://tests/equipment_convert_host.gd"
const NativeSeal=preload("res://game/equipment_seal_source.gd")
func finish():
	if is_instance_valid(ui):ui.free()
	print("SIXTH_SCHOOL_REFINE ",JSON.stringify({"checks":passed,"errors":failures,"actual":measures}));quit(0 if failures.is_empty() else 1)
func run():
	var home=OS.get_environment("HOME");root.size=Vector2i(1280,800)
	if not ck(home.get_file().begins_with("kx-sixth-refine-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"isolated copy of prior actual Luo-sha role only"):finish();return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):external=arg.trim_prefix("--asset-root=")
	var id="136000";var old=disk().profile
	if not ck(old.created_role.school_id==6 and old.wins==7 and old.gold==504 and not old.inventory.has(id) and not old.inventory.has(RefineSource.STONE),"real seven-win female sixth-school role, earned 504 silver and no item/stone injected"):finish();return
	if not ck(await start_host() and open_bag() and click("服装商 · 门派衣服"),"ordinary equipment clothing merchant"):finish();return
	var shop=merchant()
	if not ck(shop!=null and shop.school==6 and shop.shelf_ids()==["136000","136010","136020","136030"] and shop.system.items[id].name=="麻衣便装" and shop.system.price(id)==31 and buy_luo_robe(shop,id),"actual four robes, buy basic robe for original 31 silver"):finish();return
	shop.back.pressed.emit()
	if not ck(int(disk().profile.gold)==473 and select_bag(id) and not bag().wear.disabled,"real new robe owned, not implicitly equipped"):finish();return
	bag().wear.pressed.emit()
	if not ck(ui.book.armor.worn(ui.profile,"robe")==id,"actual robe worn in original slot"):finish();return
	var initial=int(model(ui.profile).units.hero1.def)
	var pg=refine_open()
	if not ck(pg!=null and pg.system.source.current(true) and pg.system.source.stat_for(id)=="def" and pg.system.source.stat_for("141000")=="" and pick_refine(pg,id),"sixth school exact native name is now recognized; unrelated ambiguous speed ring still excluded"):finish();return
	var all=0
	for eid in shop_ids():
		var row=ui.book.armor.rows.get(eid,{})
		if not row.is_empty() and row.school==6 and row.stat=="def" and row.slot=="robe" and row.reason=="" and not pg.system.item(eid).is_empty():all+=1
	if not ck(all==4,"all four real shop IDs cross-check default robe/def/school6 and per-item native evidence"):finish();return
	var seal=NativeSeal.new()
	if not ck(seal.load_local(external) and seal.allowed("135000","def") and not seal.allowed(id,"def"),"raw seal intervals stay separate: fifth-school eligible but sixth-school not covered"):finish();return
	var detached=ui.profile.duplicate(true);detached.created_role.school_id=1
	if not ck(not pg.system.eligible_item(detached,id).is_empty() and pg.system.eligible_item(ui.profile,id)=="","foreign role rejected without touching actual role or inventory"):finish();return
	var keep_bytes=FileAccess.get_file_as_bytes(SLOT)
	if not ck(purchase_refine(pg) and int(disk().profile.gold)==419 and disk().profile.inventory.get(RefineSource.STONE)==1,"actual local 54-silver procurement, original 54 spirit cost not confused with silver"):finish();return
	pg.refine.pressed.emit()
	if not ck(pg.confirm.visible and pg.system.pending.q.next.stat=="def" and pg.system.pending.q.chance_bp==6500 and pg.system.pending.q.next.value==8,"original 65% confirmation, locally mapped first defense star +8"):finish();return
	pg.cancel.pressed.emit()
	if not ck(disk().profile.inventory.get(RefineSource.STONE)==1 and disk().profile.gold==419 and keep_bytes!=FileAccess.get_file_as_bytes(SLOT),"cancel preserves the paid stone and all money"):finish();return
	if not ck(actual_refine(pg,true),"actual seeded success of original odds from actual first stone"):finish();return
	var stamped=State.record(disk().profile,id);var uid=int(stamped.get("uid",0))
	if not ck(uid>0 and stamped.refine.rank==1 and stamped.refine.stat=="def" and stamped.refine.column==4 and stamped.refine.value==8 and not ui.profile.inventory.has(RefineSource.STONE),"one stone spent once on one distinct original robe"):finish();return
	if not ck(click("返回人物背包") and select_bag(id) and int(model(ui.profile).units.hero1.def)==initial+8,"real simulator gets exactly +8 over same worn plain robe"):finish();return
	bag().clear_wear.pressed.emit()
	var off=int(model(ui.profile).units.hero1.def)
	if not ck(ui.book.armor.worn(ui.profile,"robe")=="" and off<initial and State.record(ui.profile,id).uid==uid,"removal also removes bonus while preserving exact physical piece"):finish();return
	bag().wear.pressed.emit()
	if not ck(click("返回探索") and await reload_host() and click("进入斗法") and ui.sim.units.hero1.def==initial+8 and State.record(disk().profile,id).uid==uid,"cold actual fight same UID and true defensive increment"):finish();return
	if not ck(await auto_win() and click("返回地图") and int(disk().profile.wins)==8 and int(disk().profile.gold)==491 and State.record(disk().profile,id).refine.value==8,"real eighth win grants normal72 silver and retains robe refinement"):finish();return
	measures={"robe":id,"native_robe_rows":all,"robe_price_silver":31,"local_stone_silver":54,"raw_stone_spirit":54,"native_chance_bp":6500,"uid":uid,"without_robe_def":off,"plain_worn_def":initial,"refined_worn_def":initial+8,"wins":8,"remaining_silver":491,"sealed":false};finish()
func shop_ids()->Array:return ["136000","136010","136020","136030"]

func buy_luo_robe(shop,id:String)->bool:
	var i=shop.shelf_ids().find(id)
	if i<0 or i>=shop.shelf_buttons.size():return false
	shop.shelf_buttons[i].pressed.emit()
	if shop.chosen!=id or shop.buy.disabled:return false
	shop.buy.pressed.emit()
	if not shop.confirm.visible:return false
	shop.confirm.pressed.emit();return shop.last_bought==id
