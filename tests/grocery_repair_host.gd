extends "res://tests/paired_wear_compare_host.gd"
func finish():
	if is_instance_valid(ui):ui.free()
	print("GROCERY_REPAIR_HOST ",JSON.stringify({"checks":passed,"errors":failures,"actual":measures}));quit(0 if failures.is_empty() else 1)
func pick_worn(pg,id:String)->bool:
	var i=pg.ids.find(id)
	if i<0:return false
	pg.page=int(i/40);pg.refresh()
	if pg.cells[i%40].disabled:return false
	pg.cells[i%40].pressed.emit();return pg.chosen==id
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME")
	if not ck(home.get_file().begins_with("kx-grocery-mend-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"isolated original earned 32-win slot only"):finish();return
	if not ck(preload("res://tests/vendor_review_fixture.gd").enable(),"explicit ordinary-review compatibility test"):finish();return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):external=arg.trim_prefix("--asset-root=")
	var id="150030";var p=disk().profile;var first=State.record(p,id);var paired=p.get("local_paired_jewelry_v1",{}).duplicate(true);var silver=int(p.gold)
	if not ck(p.wins==32 and silver==8972 and first.uid==14 and first.rank==13 and first.wear==20 and paired.slots.ear=="12" and paired.pieces["12"].id=="150033" and paired.pieces["12"].wear==40,"same native family, unlike native quality IDs: +13 ordinary UID14 wear20 and +14 secondary UID12 wear40"):finish();return
	if not ck(await start_host() and open_bag() and click("杂货商 · 战斗补给"),"real portable grocery with original shop and valid writer"):finish();return
	var page=ui.body.find_child("GroceryShop",true,false);var raw=FileAccess.get_file_as_bytes(SLOT)
	if not ck(page!=null and not page.is_queued_for_deletion() and page.art_text!="" and click("修理") and ui.screen=="grocery","original grocery left repair button, same store and original writer retained"):finish();return
	var fix=page.repair_view
	if not ck(is_instance_valid(fix) and fix.ordinary_shop and not fix.special_button.visible and not fix.ore_button.visible and pick_worn(fix,id),"repair view lists actual worn item and does not offer ore sale or special repair"):finish();return
	fix.request("special");fix.request("buy")
	if not ck(fix.token==0 and raw==FileAccess.get_file_as_bytes(SLOT),"even alternate action calls cannot spend gold/ore at ordinary merchant"):finish();return
	fix.normal_button.pressed.emit()
	if not ck(fix.confirm.visible and fix.system.pending.quote.cost==2 and raw==FileAccess.get_file_as_bytes(SLOT),"current policy: 2 wear points costs exactly 2 silver; quote only"):finish();return
	var abandoned=fix.token;fix.cancel.pressed.emit()
	if not ck(raw==FileAccess.get_file_as_bytes(SLOT) and not fix.system.commit(ui.profile,abandoned,fix.persist_profile).ok,"cancel/stale replay has no fee"):finish();return
	fix.normal_button.pressed.emit();var backup=page.persist_profile;page.persist_profile=func(_c):return {"ok":false}
	fix.confirm.pressed.emit();page.persist_profile=backup
	if not ck(raw==FileAccess.get_file_as_bytes(SLOT) and State.record(ui.profile,id).wear==20,"original store writer rejection leaves both physical items and money alone"):finish();return
	fix.normal_button.pressed.emit();fix.confirm.pressed.emit()
	var expected=first.duplicate(true);expected.wear=0;var now=disk().profile
	if not ck(same_native(State.record(now,id),expected) and now.gold==silver-2 and same_native(now.get("local_paired_jewelry_v1"),paired) and same_native(now.inventory,p.inventory),"one repair changes only selected #14 wear and two silver, same-family grade-3 #12 and inventory intact"):finish();return
	var retired=fix.persist_profile
	if not ck(click("返回杂货商") and ui.screen=="grocery" and page.repair_view==null and page.back.is_visible_in_tree() and int(page.gold.text)==silver-2,"returns to SAME shop instance with actual balance; no re-entry at a different NPC"):finish();return
	if not ck(not retired.call(ui.profile).ok,"stale child writer cannot affect the reopened store"):finish();return
	if not ck(click("修理") and pick_worn(page.repair_view,id) and page.repair_view.normal_button.disabled and click("返回杂货商"),"already repaired scar-free piece cannot be charged twice"):finish();return
	page.back.pressed.emit()
	if not ck(click("返回探索") and await reload_host() and click("进入斗法") and State.record(ui.profile,id).wear==0 and State.record(ui.profile,id).uid==14,"post-repair cold actual battle retained exact UID and set"):finish();return
	if not ck(await auto_win() and click("返回地图") and int(disk().profile.wins)==33 and int(disk().profile.gold)==silver-2+72 and int(State.record(disk().profile,id).wear)==10,"ordinary 33rd win applies expected fresh wear10 and normal reward72"):finish();return
	measures={"worn_uid":14,"second_same_type_uid":12,"ordinary_item":"150030","secondary_item":"150033","old_loss":20,"after_loss":0,"next_win_loss":10,"normal_repair_silver":2,"initial_silver":silver,"final_silver":int(disk().profile.gold),"real_wins":33,"original_floorplan_assumed":false};finish()
