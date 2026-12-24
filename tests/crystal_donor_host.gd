extends "res://tests/golden_purse_host.gd"
const Eggs=preload("res://game/egg_package.gd")
const C=Eggs.Crystal
const Incubation=preload("res://game/egg_hatch.gd")
func done():
	if is_instance_valid(ui):ui.free()
	print("CRYSTAL_BIRTH_HOST ",JSON.stringify({"ok":failures.is_empty(),"passed":passed,"failures":failures,"actual":measures}));quit(0 if failures.is_empty() else 1)
func run():
	var h=OS.get_environment("HOME");root.size=Vector2i(1280,800)
	if not ck(h.get_file().begins_with("kx-crystal-paid-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and FileAccess.file_exists(SLOT),"only paid disposable copy"):done();return
	var old=disk().profile
	if not ck(old.wins==3 and old.gold==50216 and int(Mall.ledger(old).balance) in [33,6] and old.local_golden_purse_v1.opened==1,"continuing same owner already paid prior golden purse"):done();return
	var f=FileAccess.open(Incubation.OVER,FileAccess.WRITE);f.store_string('{"seconds":1}');f.close()
	if not ck(await start_host(),"same actual world, original pet source"):done();return
	if not old.has(C.KEY):
		if not ck(open_mall(),"original spirit shop"):done();return
		var pg=page_();pg.choose_group("300");pg.inspect(C.BOX);var c=pg.modal.find_child("ConfirmSpiritBuy",true,false)
		if not ck(not c.disabled and pg.model.goods[C.BOX].price==27 and C.shelf(pg.model),"unmodified original exact 27, not advanced or bonus box"):done();return
		var sha=FileAccess.get_sha256(SLOT);pg.dismiss();ck(sha==FileAccess.get_sha256(SLOT),"cancel no purchase")
		pg.inspect(C.BOX);pg.modal.find_child("ConfirmSpiritBuy",true,false).pressed.emit()
		if not ck(Mall.ledger(disk().profile).balance==6 and disk().profile.gold==50216 and disk().profile.inventory.get(C.BOX)==1,"actual real spirit paid 33→6, single actual parcel"):done();return
		pg.back_requested.emit();await process_frame
	if int(disk().profile.inventory.get(C.BOX,0))==1:
		var eq=go_equipment();if not ck(eq!=null and C.BOX in eq.owned,"actual parcel appears in inventory"):done();return
		eq.show_purchase(C.BOX);var ev=InputEventMouseButton.new();ev.button_index=MOUSE_BUTTON_RIGHT;ev.pressed=true;eq._right_click(ev,eq.owned.find(C.BOX)%40);await process_frame
		var dlg=eq.egg_popup
		if not ck(is_instance_valid(dlg) and dlg.selection.item_count==1 and dlg.selection.get_item_metadata(0)==C.EGG and dlg.selection.get_item_icon(0)!=null,"actual DDS 418 + only precise reviewed item"):done();return
		dlg.preview.pressed.emit()
		if not ck(dlg.quote.get("qty")==1 and dlg.quote.get("egg")==C.EGG,"confirmed one ordinary Water Crystal egg only"):done();return
		dlg.confirm.pressed.emit();await process_frame
		if not ck(disk().profile.inventory.get(C.EGG)==1 and not disk().profile.inventory.has(C.BOX) and Mall.ledger(disk().profile).balance==6,"real parcel consumed for one egg, no extra charge"):done();return
		# The actual existing back-to-world path; does not create travel proof or change domain.
		ui.enter_world();await process_frame
	if not ck(click("捕兽与出征") and click("孵化所"),"open original hatch panel from world"):done();return
	var panel=null;for pg in ui.body.find_children("*","Control",true,false):
		if pg.has_method("preview_purchase") and pg.has_method("open_family"):panel=pg;break
	if not ck(is_instance_valid(panel),"real hatch UI"):done();return
	var stop=Time.get_ticks_msec()+110000
	while (panel.service.panel_loading or (panel.service.index!=null and panel.service.index.pool.phase=="verify")) and Time.get_ticks_msec()<stop:await process_frame
	if disk().profile.inventory.get(C.EGG)==1:
		var ix=-1
		for i in panel.species_picker.item_count:
			if panel.species_picker.get_item_metadata(i).type_id==C.SPEC:ix=i;break
		if not ck(ix>=0,"actual paid egg resolves in classic held-egg list"):done();return
		panel.species_picker.select(ix);panel.species_picker.item_selected.emit(ix)
		if not ck(panel.service.evidence.get("item")==C.EGG and panel.face.texture!=null and not panel.buy_btn.disabled,"actual stored egg ordinary 418, source image and q enabled: "+panel.feedback.text):done();return
		panel.buy_btn.pressed.emit();if not ck(panel.quote_data.get("payment")=="held_egg" and panel.quote_data.price==0,"not a second purchase"):done();return
		panel.confirm_btn.pressed.emit();await process_frame
		var j=panel.service.job()
		if not ck(j.get("pet",{}).get("type_id")==C.SPEC and j.paid==0 and j.pet.birth6.acquired.ordinary_crystal_receipt==disk().profile[C.KEY].receipts[0].uid and not disk().profile.inventory.has(C.EGG),"actual hold→consumed job linked to original purchaser"):printerr(panel.feedback.text);done();return
	if not panel.service.job().is_empty():
		var limit=Time.get_ticks_msec()+12000
		while panel.service.remaining()>0 and Time.get_ticks_msec()<limit:await process_frame
		panel.refresh();if not ck(not panel.claim_btn.disabled,"actual elapsed isolated 1s, original identity accepted: "+panel.feedback.text):done();return
		panel.claim_btn.pressed.emit();await process_frame
	var end=disk().profile;var pets=end.pets.values().filter(func(z):return z.get("type_id")==C.SPEC)
	if not ck(pets.size()==1 and pets[0].name==C.NAME and pets[0].avatar=="monster_418" and pets[0].birth6.uid.begins_with("egg-") and not pets[0].deployed and pets[0].total_stars==0,"one actual fresh reserve UID, zero fabricated stars, no body substitution"):done();return
	ck(end.gold==50216 and Mall.ledger(end).balance==6 and end.wins==3 and not end.inventory.has(C.EGG) and not end.inventory.has(C.BOX) and panel.service.job().is_empty(),"one final payout and no repeated claim")
	measures={"balance":6,"silver":end.gold,"uid":pets[0].birth6.uid.left(16),"look":418,"wins":end.wins};done()
