extends "res://tests/golden_purse_host.gd"
const A=Mall.State
const Box="2010037"
const Item="110013"
func done():
	if is_instance_valid(ui):ui.free()
	print("SPIRIT_PLUS8_PAID ",JSON.stringify({"passed":passed,"errors":failures,"actual":measures}));quit(0 if failures.is_empty() else 1)
func run():
	var h=OS.get_environment("HOME");root.size=Vector2i(1280,800)
	if not ck(h.get_file().begins_with("kx-plus8-paid-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/"),"private isolated copy only"):done();return
	var s=disk().profile;var w=Mall.ledger(s)
	if not ck(int(s.wins) in [3,4] and int(w.balance) in [5,5505,105] and A.record(s,Item).get("uid")==1 and s.equipped==Item,"actual 3-win M100 pendant with its old paid receipt / exact restart point"):done();return
	if not ck(await start_host(),"real offline adventure and world loaded"):done();return
	if int(s.wins)==3:
		if not ck(open_mall(),"actual spirit shop low-funds visit"):done();return
		var low=page_();low.inspect(Box)
		if not ck(low.model.goods.get(Box,{}).get("price")==5400 and low.modal.find_child("ConfirmSpiritBuy",true,false).disabled and Mall.ledger(disk().profile).balance==5,"default real price rejects 5 balance"):done();return
		low.dismiss();low.back_requested.emit();await process_frame
		if not ck(click("进入斗法") and await auto_win(),"ordinary real fight through normal victory/reward path"):done();return
		if not ck(disk().profile.wins==4 and Mall.ledger(disk().profile).balance==5505 and click("返回地图"),"old 5+isolated actual 5500 award, only one real field win"):done();return
	s=disk().profile;w=Mall.ledger(s)
	if int(w.balance)==5505:
		if not ck(open_mall(),"reopen real shop after earning enough"):done();return
		var pg=page_();pg.choose_group("500");pg.choose_sub("501");pg.inspect(Box)
		var okbtn=pg.modal.find_child("ConfirmSpiritBuy",true,false)
		if not ck(pg.item_ids().has(Box) and not okbtn.disabled and pg.model.addition_grade(pg.model.goods[Box])==8,"original 501 item and exact 5400 confirmation"):done();return
		pg.dismiss();ck(Mall.ledger(disk().profile).balance==5505 and not disk().profile.inventory.has(Box),"cancel no spending or goods")
		pg.inspect(Box);pg.modal.find_child("ConfirmSpiritBuy",true,false).pressed.emit();await process_frame
		var paid=disk().profile;var a=A.inspect(paid)
		if not ck(Mall.ledger(paid).balance==105 and Mall.ledger(paid).purchase.id==Box and Mall.ledger(paid).purchase.price==5400 and paid.inventory.get(Box)==1 and A.material_quantity(a,"packs",8)==1 and A.material_quantity(a,"stones",8)==0,"5400 real debit; exactly one sealed +8 pack, no instant rank"):done();return
		pg.back_requested.emit();await process_frame
	if not ck(go_equipment()!=null and click("装备追加 · 补天石"),"actual equipment→existing smith UI"):done();return
	var page=ui.body.find_child("AdditionSmith",true,false);var i8=-1
	for i in page.material_picker.item_count:
		if int(page.material_picker.get_item_metadata(i))==8:i8=i
	if not ck(i8>=0,"real material tier in picker"):done();return
	page.material_picker.select(i8);page.material_picker.item_selected.emit(i8)
	if disk().profile.inventory.has(Box):
		page.open_button.pressed.emit()
		if not ck(page.confirm.visible and page.token!=0,"real confirmation to unpack, not another payment"):done();return
		page.confirm.pressed.emit();await process_frame
		var op=disk().profile;var a=A.inspect(op)
		if not ck(not op.inventory.has(Box) and A.material_quantity(a,"stones",8)==1 and A.material_quantity(a,"stones",1)==1 and op.inventory[A.STONE]==2 and Mall.ledger(op).balance==105,"new +8 separate from existing +1 with same original base ID"):done();return
	var mark=A.record(disk().profile,Item)
	if int(mark.rank)==0:
		var ix=page.ids.find(Item);if not ck(ix>=0,"same exact genuinely owned pendant is selectable"):done();return
		page.page=int(ix/40);page.refresh();page.cells[ix%40].pressed.emit()
		if not ck(not page.add_button.disabled,"eligible to apply selected original tier"):done();return
		page.add_button.pressed.emit();var q=page.system.pending.get("quote",{})
		if not ck(q.get("points_added")==9000 and q.piece.uid==1 and q.piece.rank==8 and q.piece.points==0 and page.confirm.visible,"true preview +0→+8 / 9000, same UID, unchanged grade"):done();return
		var sig=FileAccess.get_sha256(SLOT);page.cancel.pressed.emit();ck(FileAccess.get_sha256(SLOT)==sig,"cancel no material/mark writes")
		page.add_button.pressed.emit();page.confirm.pressed.emit();await process_frame
	var end=disk().profile;var a=A.inspect(end);var last=A.record(end,Item)
	if not ck(last.uid==1 and last.rank==8 and last.points==0 and A.material_quantity(a,"stones",8)==0 and A.material_quantity(a,"stones",1)==1 and end.inventory[A.STONE]==1 and not end.inventory.has(Box),"one +8 stone consumed only; grade and old +1 remain"):done();return
	ck(end.wins==4 and Mall.ledger(end).balance==105 and Mall.ledger(end).count==5 and end.equipped==Item and not page.system.preview(end,"add",Item,8).ok,"no repeated purchase or second application")
	measures={"wins":end.wins,"spirit":Mall.ledger(end).balance,"original_price":Mall.ledger(end).purchase.price,"grade8_points":9000,"piece":last,"remaining_plus_one":A.material_quantity(a,"stones",1)};done()
