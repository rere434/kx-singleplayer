extends "res://tests/adventure_first_pet.gd"
const Mall=preload("res://game/local_spirit_shop.gd")
const P=Mall.Purse
func done():
	if is_instance_valid(ui):ui.free()
	print("GOLDEN_PURSE_HOST ",JSON.stringify({"ok":failures.is_empty(),"passed":passed,"failures":failures,"actual":measures}));quit(0 if failures.is_empty() else 1)
func open_mall():return click("灵石商店") and ui.body.find_child("SpiritShop",true,false)!=null
func page_():return ui.body.find_child("SpiritShop",true,false)
func go_equipment():
	if not click("幻兽与装备") or not click("装备与战利品"):return null
	for pg in ui.body.find_children("*","VBoxContainer",true,false):
		if pg.has_method("open_golden_purse"):return pg
	return null
func run():
	var h=OS.get_environment("HOME");root.size=Vector2i(1280,800)
	if not ck(h.get_file().begins_with("kx-purse-paid-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and FileAccess.file_exists(SLOT),"disposable copy only"):done();return
	var cur=disk().profile;var a=Mall.ledger(cur)
	if not ck(cur.wins==3 and int(cur.gold) in [216,50216] and int(a.balance) in [103,33] and a.earned==200,"historical real field winnings and store receipts, no new currencies"):done();return
	if not ck(await start_host(),"same previous actual role, verified source and map"):done();return
	if int(a.balance)==103:
		if not FileAccess.file_exists(P.LOCAL):
			if not ck(open_mall(),"actual native spirit mall from world toolbar"):done();return
			var pre=page_();pre.inspect(P.ID)
			if not ck(pre.native_background and pre.model.goods[P.ID].gift_forbidden and pre.modal.find_child("ConfirmSpiritBuy",true,false).disabled and int(Mall.ledger(disk().profile).balance)==103,"default genuine shelf, gift explicitly prohibited, nothing charged"):done();return
			pre.dismiss();pre.back_requested.emit();await process_frame
			var f=FileAccess.open(P.LOCAL,FileAccess.WRITE);f.store_string('{"allow_earned_spirit":true}');f.close()
		if not ck(open_mall(),"reopen isolated opt-in actual shelf"):done();return
		var pg=page_();pg.choose_group("400");pg.inspect(P.ID);var c=pg.modal.find_child("ConfirmSpiritBuy",true,false)
		if not ck(not c.disabled and pg.model.goods[P.ID].price==70 and pg.model.goods[P.ID].route=="purse" and P.config().silver_divisor==100,"70 charge and 50,000 offline silver preview"):done();return
		pg.dismiss();ck(Mall.ledger(disk().profile).balance==103 and not disk().profile.has(P.KEY),"cancel purchase leaves role unchanged")
		pg.inspect(P.ID);pg.modal.find_child("ConfirmSpiritBuy",true,false).pressed.emit()
		var b=disk().profile
		if not ck(Mall.ledger(b).balance==33 and b.inventory.get(P.ID)==1 and b.gold==216 and b[P.KEY].ticket.uid==Mall.ledger(b).purchase.uid,"real signed purchase; 70 actual debit once, no early silver"):done();return
		pg.back_requested.emit();await process_frame
	if int(disk().profile.gold)==216:
		var eq=go_equipment()
		if not ck(eq!=null and P.ID in eq.owned,"real existing bag in original equipment inventory"):done();return
		eq.show_purchase(P.ID)
		var e=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_RIGHT;e.pressed=true;var i=eq.owned.find(P.ID)%40
		eq._right_click(e,i);await process_frame
		if not ck(is_instance_valid(eq.purse_popup) and eq.purse_popup.dialog_text.contains("50000"),"right click opens amount confirmation"):done();return
		var sig=FileAccess.get_sha256(SLOT);eq.purse_popup.canceled.emit();await process_frame;await process_frame
		if not ck(sig==FileAccess.get_sha256(SLOT),"cancel redemption no item or silver changes"):done();return
		eq._right_click(e,i);await process_frame
		if not ck(is_instance_valid(eq.purse_popup),"reopen same owned item"):done();return
		eq.purse_popup.confirmed.emit();await process_frame;await process_frame
	var end=disk().profile
	ck(end.wins==3 and end.gold==50216 and Mall.ledger(end).balance==33 and not end.inventory.has(P.ID) and end[P.KEY].opened==1 and end[P.KEY].issued==1,"actual consumption once and silver credit with same owner")
	measures={"silver":end.gold,"spirit":Mall.ledger(end).balance,"wins":end.wins,"uid":end.get(P.KEY,{}).get("ticket",{}).get("uid","").left(12)};done()
