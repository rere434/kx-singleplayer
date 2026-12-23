extends "res://tests/local_home_host.gd"
const Core=preload("res://game/pet_core.gd")
var first_journey=true
func finish():
	if first_journey:return
	if is_instance_valid(ui):ui.free();ui=null
	print("HOME_PET_CORE_HOST ",JSON.stringify({"checks":passed+failures.size(),"errors":failures,"receipts":measures}));quit(0 if failures.is_empty() else 1)
func run():
	await super.run();first_journey=false
	if not failures.is_empty():finish();return
	var original=ui.profile.duplicate(true);var pending=original[House.KEY].refine
	if not ck(pending.size()==1 and int(pending.values()[0])==10,"real previously claimed house point receipt"):finish();return
	var uid=str(pending.keys()[0]);var k=""
	for key in original.pets:
		if original.pets[key].get("birth6",{}).get("uid")==uid:k=key;break
	if not ck(k!="" and ui.book.pet_core.view(original,k).house_available==10,"only selected real main UID gets source points"):finish();return
	for key in original.pets:
		if key!=k and ui.book.pet_core.view(original,key).ok:ck(ui.book.pet_core.view(original,key).house_available==0,"other actual individual cannot take main pending")
	var panel=ui.world_view.get_node_or_null("ExplorationHUD/LocalHomeHost")
	if panel!=null:panel.close()
	await process_frame
	if not ck(click("捕兽与出征"),"actual pet roster from exploration"):finish();return
	var pg=page();pg.select_tab(2)
	for i in pg.pet_picker.item_count:
		if pg.pet_picker.get_item_metadata(i)==k:pg.pet_picker.select(i);pg.pet_picker.item_selected.emit(i);break
	if not ck(pg.picked_pet==k and click("内丹修为") and pg.core_dialog.visible and pg.core_quote.house_use==10 and pg.core_dialog.dialog_text.contains("同一内丹"),"actual same core dialog shows house daily source"):finish();return
	var q=pg.core_quote.duplicate(true);var before=FileAccess.get_file_as_bytes(SLOT)
	ui.block_save=true;pg.core_dialog.get_ok_button().pressed.emit();await process_frame
	if not ck(FileAccess.get_file_as_bytes(SLOT)==before and Trial.same_data(ui.profile,original),"failed actual slot write keeps house and core ledgers"):finish();return
	ui.block_save=false
	if not ck(click("内丹修为"),"retry without consuming receipt"):finish();return
	pg.core_dialog.get_ok_button().pressed.emit();await process_frame
	var saved=disk().profile;var current=saved.pets[k][Core.KEY]
	var expect_house=original[House.KEY].duplicate(true);expect_house.refine.erase(uid);expect_house.last=saved[House.KEY].last
	if not ck(current.house_points==10 and current.points==q.gain and current.claimed_wins==q.use and Trial.same_data(saved[House.KEY],expect_house) and saved.pets[k].birth6==original.pets[k].birth6,"both receipts atomic, original daily claims and other house escrow unchanged"):finish();return
	ck(not ui.book.pet_core.commit(ui.profile,q,func(_p):return {"ok":true}).ok,"duplicate exact quote rejected")
	if not ck(click("返回探索") and await reload_host() and ui.book.pet_core.view(ui.profile,k).record.house_points==10 and ui.book.pet_core.view(ui.profile,k).house_available==0 and ui.profile[House.KEY].claims.has("100"),"cold read credited balance, daily source still used"):finish();return
	measures["core_house_points"]=10;measures["core_points"]=current.points;measures["core_uid"]=uid
	finish()
