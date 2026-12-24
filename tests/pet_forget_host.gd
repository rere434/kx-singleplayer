extends "res://tests/pet_combat_manuals_host.gd"
const A=preload("res://game/pet_book_archive.gd")
const G=preload("res://game/pet_book_ranks.gd")
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("PET_FORGET_HOST ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence,"slot":ProjectSettings.globalize_path(SLOT)}));quit(0 if failures.is_empty() else 1)
func enter_books():
	ui.pet_page();if not click("捕兽与出征"):return null
	var pg=pgfind(ui.body);if pg==null:return null
	pg.tabs[2].pressed.emit();pg._select_individual("starter")
	if not click("兽诀技能"):return null
	return pg
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME");var k="starter";var bid="2000079"
	if not ck(home.get_file().begins_with("kx-pet-forget-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"isolated clone of saved normal field"):done();return
	var a=disk().profile;var paid=Mall.ledger(a);var uid=a.pets[k].birth6.uid;var old=a.pets[k][B.MARK].duplicate(true);var old_id=old[bid];var born=a.pets[k].birth6
	if not ck(old.size()==6 and paid.balance>=25 and not a.has(A.KEY) and await start_host(),"six actual skills, legal balance, no injected learning/forgetting"):done();return
	var pg=enter_books();if not ck(pg!=null,"field pet view to real individual skills"):done();return
	var w=pg.book_window
	if not ck(w.strip.get_child_count()==6 and w.forget_buttons.size()==6 and w.forget_buttons[bid].get_parent().get_node("Learned"+bid).icon!=null,"six occupied original-skill slots; actual mana icon"):done();return
	var bs=FileAccess.get_file_as_bytes(SLOT);w.forget_buttons["2000017"].pressed.emit()
	if not ck(not w.fdialog.visible and w.result.text.contains("高阶") and FileAccess.get_file_as_bytes(SLOT)==bs,"real rank-II health protected, no mutation"):done();return
	w.forget_buttons[bid].pressed.emit()
	if not ck(w.fdialog.visible and w.fdialog.dialog_text.contains("不退书") and w.fdialog.dialog_text.contains("0 银两") and FileAccess.get_file_as_bytes(SLOT)==bs,"explicit source slot and separate confirm not a deletion yet"):done();return
	w.fdialog.get_cancel_button().pressed.emit();await process_frame
	if not ck(not w.fdialog.visible and FileAccess.get_file_as_bytes(SLOT)==bs,"actual cancel preserved original bytes"):done();return
	w.forget_buttons[bid].pressed.emit();w.fdialog.get_ok_button().pressed.emit();await process_frame
	var off=disk().profile
	if not ck(off.has(A.KEY) and off[A.KEY].rows.size()==1 and w.forget_buttons.size()==5 and not w.forget_buttons.has(bid) and not off.inventory.has(bid),"one empty skill slot; old physical book not returned"):done();return
	var kept=old.duplicate();kept.erase(bid)
	if not ck(off.pets[k][B.MARK]==kept and off.pets[k].birth6==born and off[G.KEY]==a[G.KEY] and off[B.KEY]==a[B.KEY] and off.gold==a.gold and Mall.ledger(off).balance==paid.balance,"all five retained, two original rank-II and old cash preserved"):done();return
	w.opts[bid].pressed.emit();if not ck(w.study.disabled and w.result.text.contains("背包"),"can't relearn from archived proof"):done();return
	w.close();await process_frame;await process_frame;pg.back_requested.emit();await process_frame;await process_frame
	if not ck(click("灵石商店"),"back to field and visit actual merchant"):done();return
	var mall=ui.body.find_child("SpiritShop",true,false);mall.choose_group("300");mall.choose_sub("305");var card=mall.cards.find_child("SpiritItem"+bid,true,false)
	while card==null and not mall.next.disabled:mall.next.pressed.emit();card=mall.cards.find_child("SpiritItem"+bid,true,false)
	if not ck(card!=null and mall.model.goods[bid].price==25,"original mana book costs 25 normal spirit"):done();return
	bs=FileAccess.get_file_as_bytes(SLOT);card.pressed.emit();var confirm=mall.modal.find_child("ConfirmSpiritBuy",true,false)
	if not ck(is_instance_valid(confirm) and not confirm.disabled and FileAccess.get_file_as_bytes(SLOT)==bs,"purchase confirmation is separate"):done();return
	confirm.pressed.emit();var got=disk().profile;var money=Mall.ledger(got);var fresh=money.purchase.uid
	if not ck(money.balance==paid.balance-25 and fresh!=old_id and got.inventory[bid]==1 and got[B.KEY].tickets[fresh].recipient=="","new paid item, different purchase identity"):done();return
	mall.back_requested.emit();await process_frame;await process_frame;pg=enter_books();if not ck(pg!=null,"return to same pet"):done();return
	w=pg.book_window;w.opts[bid].pressed.emit();bs=FileAccess.get_file_as_bytes(SLOT);w.study.pressed.emit()
	if not ck(w.result.text.contains("不再扣灵石") and bs==FileAccess.get_file_as_bytes(SLOT),"separate skill-study confirmation"):done();return
	w.study.pressed.emit();var end=disk().profile;var final_wallet=Mall.ledger(end);kept[bid]=fresh
	if not ck(w.forget_buttons.size()==6 and end.pets[k][B.MARK]==kept and end[B.KEY].tickets[fresh].recipient==uid and end[B.KEY].tickets[old_id].recipient==uid and end[A.KEY].rows[0].coupon==old_id and not end.inventory.has(bid),"restored six slots using second actual book, old receipt archived"):done();return
	if not ck(end.pets[k].birth6==born and end[G.KEY]==a[G.KEY] and end.wins==a.wins and end.gold==a.gold and final_wallet.spent==paid.spent+25,"no extra rank, money refund, victory, or birth stats"):done();return
	evidence={"uid":uid,"old":old_id,"fresh":fresh,"before":paid.balance,"after":final_wallet.balance,"slots":[6,5,6],"forget_fee":end[A.KEY].rows[0].gold_fee,"native_remove_button":w.forget_buttons[bid].icon!=null,"mana_icon":w.forget_buttons[bid].get_parent().get_node("Learned"+bid).icon!=null};done()
