extends "res://tests/school_healing_ranks_host.gd"
const B=preload("res://game/pet_book_study.gd")
const Mall=preload("res://game/local_spirit_shop.gd")
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("PET_BOOK_LEARN_HOST ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence,"slot":ProjectSettings.globalize_path(SLOT)}));quit(0 if failures.is_empty() else 1)
func pgfind(node):
	if node.has_method("_rename_individual"):return node
	for child in node.get_children():
		var v=pgfind(child);if v!=null:return v
	return null
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME");var k="starter";var ids=["2000017","2000019"]
	if not ck(home.get_file().begins_with("kx-pet-book-learn-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"isolated clone of actual earned spirit save"):done();return
	var seed=disk().profile;var money=Mall.ledger(seed);var uid=seed.pets[k].birth6.uid
	if not ck(money.balance==60 and seed.wins==13 and seed.pets[k].name=="飞天" and seed.pets[k].deployed and not seed.has(B.KEY) and await start_host(),"established active Feitian, no injected items or currency"):done();return
	if not ck(click("灵石商店"),"actual field opens original mall"):done();return
	var mall=ui.body.find_child("SpiritShop",true,false)
	if not ck(is_instance_valid(mall) and mall.native_background,"actual original mall DDS loaded"):done();return
	mall.choose_group("300");mall.choose_sub("305");var remain=60;var bought=[]
	for bid in ids:
		var btn=mall.cards.find_child("SpiritItem"+bid,true,false)
		while btn==null and not mall.next.disabled:
			mall.next.pressed.emit();btn=mall.cards.find_child("SpiritItem"+bid,true,false)
		if not ck(is_instance_valid(btn) and mall.model.goods[bid].route=="pet_book","actual tab 305 card "+bid):done();return
		var before=FileAccess.get_file_as_bytes(SLOT);btn.pressed.emit();var confirm=mall.modal.find_child("ConfirmSpiritBuy",true,false)
		if not ck(is_instance_valid(confirm) and not confirm.disabled and FileAccess.get_file_as_bytes(SLOT)==before,"explicit price-bearing preview does not pay"):done();return
		confirm.pressed.emit();remain-=25;var paid=disk().profile;var w=Mall.ledger(paid)
		if not ck(mall.last_bought==bid and w.balance==remain and w.purchase.id==bid and w.purchase.price==25 and int(paid.inventory.get(bid,0))==1 and B.wallet(paid).tickets.has(w.purchase.uid),"real currency debited once and matching book in ordinary inventory"):done();return
		bought.append(w.purchase.uid)
	if not ck(bought[0]!=bought[1] and remain==10,"two separate actual purchase tickets, final balance 10"):done();return
	mall.back_requested.emit();await process_frame;await process_frame
	if not ck(ui.screen=="world","legitimate mall close restores the field"):done();return
	ui.pet_page();if not ck(click("捕兽与出征"),"actual individual roster"):done();return
	var pg=pgfind(ui.body);if not ck(is_instance_valid(pg) and pg.attached,"registered roster bound to actual headed controls"):done();return
	pg.tabs[2].pressed.emit();pg._select_individual(k)
	if not ck(pg.picked_pet==k and click("兽诀技能"),"birth selected, learning window opened"):done();return
	var w=pg.book_window
	for bid in ids:
		w.opts[bid].pressed.emit()
		if not ck(is_instance_valid(w) and w.opts[bid].icon!=null and not w.study.disabled,"exact original skill icon and real owned book "+bid):done();return
		var before=FileAccess.get_file_as_bytes(SLOT);w.study.pressed.emit()
		if not ck(w.study.text=="确认消耗并学习" and FileAccess.get_file_as_bytes(SLOT)==before and w.result.text.contains("不再扣灵石"),"learning preview explicitly separate from purchase"):done();return
		w.study.pressed.emit();var saved=disk().profile
		if not ck(w.study.disabled and not saved.inventory.has(bid) and Mall.ledger(saved).balance==10 and B.learned(saved,saved.pets[k],w.source).rows.has(bid) and saved.pets[k].birth6==seed.pets[k].birth6,"confirmed single book consumed in actual slot; never alters birth stats"):done();return
	w.close();await process_frame;await process_frame;pg.back_requested.emit();await process_frame;await process_frame
	if not ck(ui.screen=="world" and is_instance_valid(ui.world_view),"return through the actual roster to the legal field"):done();return
	ui.enter_battle();ui.auto_t.stop()
	var s=ui.sim;var pet=s.units.get("pet1",{});var proof=pet.get("book_passives",{});var rid=s.battle_id
	if not ck(ui.screen=="battle" and proof.size()==2 and pet.get("source_pet_id")==k and proof["6100083"].uid==uid and proof["6100087"].uid==uid and proof["6100083"].after==roundi(proof["6100083"].before*1.10) and proof["6100087"].after==roundi(proof["6100087"].before*1.05) and s.order.has("pet1") and pet.max_hp==proof["6100083"].after and pet.spd==proof["6100087"].after,"actual ordinary battle real individual entry HP+10%, SPD+5%"):evidence={"pet":pet,"screen":ui.screen};done();return
	var steps=0;var seen_turn=false;var until=Time.get_ticks_msec()+240000
	while s.result=="" and Time.get_ticks_msec()<until and steps<300:
		if not await wait_act():break
		if s.actor=="pet1":seen_turn=true
		var ev=s.auto_step();if not ev.ok:break
		ui.handle_turn(ev);ui.auto_t.stop();steps+=1
	var end=disk().profile;var wallet=Mall.ledger(end)
	if not ck(s.result=="win" and end.wins==seed.wins+1 and end.claimed.count(rid)==1 and wallet.spent==money.spent+50 and B.wallet(end).tickets.size()==2 and end.pets[k].birth6==seed.pets[k].birth6,"real ordinary one victory/one ticket; source learning cost not repeated on settlement"):done();return
	evidence={"uid":uid,"pet":end.pets[k].name,"book_uids":bought,"spirit_at_purchase":[60,35,10],"ordinary_win_spirit":wallet.balance-10,"proof":proof,"ticket":rid,"wins":[seed.wins,end.wins],"natural_pet_turn":seen_turn,"present_in_real_turn_order":s.order.has("pet1"),"birth_untouched":end.pets[k].birth6==seed.pets[k].birth6};done()
