extends "res://tests/pet_combat_manuals_host.gd"
const D=preload("res://game/pet_book_counter.gd")
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("PET_COUNTER_HOST ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence,"slot":ProjectSettings.globalize_path(SLOT)}));quit(0 if failures.is_empty() else 1)
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME");var k="starter";var id=D.SKU
	if not ck(home.get_file().begins_with("kx-pet-counter-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"private clone of actual existing source slot"):done();return
	var a=disk().profile;var bal=Mall.ledger(a);var uid=a.pets[k].birth6.uid;var old_books=a.pets[k][B.MARK].duplicate(true)
	if not ck(bal.balance>=270 and not old_books.has(id) and old_books.size()<6 and a.pets[k].deployed and a.pets[k].name=="雪猿" and await start_host(),"already earned funds, active pet, available slot, no injected book"):done();return
	if not ck(click("灵石商店"),"real shop via field"):done();return
	var mall=ui.body.find_child("SpiritShop",true,false);mall.choose_group("300");mall.choose_sub("305")
	var card=mall.cards.find_child("SpiritItem"+id,true,false)
	while card==null and not mall.next.disabled:mall.next.pressed.emit();card=mall.cards.find_child("SpiritItem"+id,true,false)
	if not ck(is_instance_valid(card) and mall.model.goods[id].price==270 and mall.model.goods[id].route=="pet_book","real native skill shelf 305, 270 regular spirit"):done();return
	var bytes=FileAccess.get_file_as_bytes(SLOT);card.pressed.emit();var confirm=mall.modal.find_child("ConfirmSpiritBuy",true,false)
	if not ck(is_instance_valid(confirm) and not confirm.disabled and bytes==FileAccess.get_file_as_bytes(SLOT),"preview no deduction"):done();return
	confirm.pressed.emit();var got=disk().profile;var pay=Mall.ledger(got);var coupon=pay.purchase.uid
	if not ck(pay.purchase.id==id and pay.balance==bal.balance-270 and got.inventory[id]==1 and got[B.KEY].tickets[coupon].recipient=="","one real purchase, individual book in inventory"):done();return
	mall.back_requested.emit();await process_frame;await process_frame;ui.pet_page();if not ck(click("捕兽与出征"),"field returns to own roster"):done();return
	var pg=pgfind(ui.body);pg.tabs[2].pressed.emit();pg._select_individual(k);if not ck(click("兽诀技能"),"open book window of exact pet"):done();return
	var w=pg.book_window;w.opts[id].pressed.emit()
	if not ck(not w.study.disabled and w.opts[id].icon!=null and w.info.text.contains("20%"),"original 400307.dds button, actual second contact/20%"):done();return
	bytes=FileAccess.get_file_as_bytes(SLOT);w.study.pressed.emit();if not ck(bytes==FileAccess.get_file_as_bytes(SLOT) and w.result.text.contains("不再扣灵石"),"learning confirmation independent of purchase"):done();return
	w.study.pressed.emit();var r=disk().profile
	if not ck(w.study.disabled and w.ranks.disabled and not r.inventory.has(id) and r[B.KEY].tickets[coupon].recipient==uid and r.pets[k][B.MARK][id]==coupon and Mall.ledger(r).spent==bal.spent+270,"real immutable recipient, one consumed book, no unsupported upgrade"):done();return
	w.close();await process_frame;await process_frame;pg.back_requested.emit();await process_frame;await process_frame;ui.enter_battle();ui.auto_t.stop()
	var sim=ui.sim;var u=sim.units.get("pet1",{});var fg=u.get(D.FLAG,{});var rid=sim.battle_id
	if not ck(ui.screen=="battle" and fg.get("uid")==uid and fg.book_proof==coupon and fg.source_pet_id==k and not sim.units.hero1.has(D.FLAG),"actual ordinary battle registered paid source only on this body"):done();return
	var records=[];var replies=[];var turns=0;var cutoff=Time.get_ticks_msec()+240000;var saved_health=int(u.hp)
	while sim.result=="" and Time.get_ticks_msec()<cutoff and turns<300:
		if not await wait_act():break
		var akey=str(sim.actor);var ev={}
		# Initial enemy target decisions are intentionally controlled, through their normal legal command.
		# No fabricated HP, source body, winning draw, duplicated turn, raw damage or scripted second hit.
		if akey.begins_with("enemy") and sim.round_no<=3 and sim.targets("attack").has("pet1"):ev=sim.act("attack","pet1")
		elif not akey.begins_with("enemy") and sim.round_no<=3:ev=sim.act("defend",akey)
		else:ev=sim.auto_step()
		if not ev.get("ok"):break
		var tags=ev.events.filter(func(x):return x.kind=="pet_counter_contact")
		if not tags.is_empty():
			if not ck(tags.size()==1 and tags[0].uid==uid and tags[0].learning_coupon==coupon and tags[0].target==akey and tags[0].actor=="pet1","actual source UID and one incoming per action"):done();return
			var t=tags[0];var extra=ev.events.filter(func(x):return x.kind=="damage" and x.get("phase")=="pet_book_counter")
			var old=ev.events.filter(func(x):return x.kind=="counter_attack" and x.get("skill")=="900003")
			if not ck((t.draw==0 and not t.triggered) or (t.contact==2 and t.draw in range(1,101) and t.triggered==(t.draw<=20)),"only second positive melee hit draws, actual 20 percent"):done();return
			if t.triggered and not ck(old.is_empty() and ev.events.filter(func(x):return x.kind=="counter_attack" and x.skill==D.ID).size()==1,"source skill and generic cannot both react on same hit"):done();return
			records.append(t.duplicate(true));replies.append_array(extra.duplicate(true))
		ui.handle_turn(ev);ui.auto_t.stop();turns+=1
	var end=disk().profile;var later=Mall.ledger(end)
	if not ck(sim.result=="win" and end.wins==a.wins+1 and end.claimed.count(rid)==1 and later.spent==bal.spent+270 and end.pets[k].birth6==a.pets[k].birth6,"one true ordinary win; initial identity and other mastery preserved"):evidence={"records":records,"replies":replies,"turns":turns,"result":sim.result};done();return
	evidence={"uid":uid,"coupon":coupon,"before":bal.balance,"after":pay.balance,"prior_hp":saved_health,"receipts":records,"hits":replies,"ticket":rid,"wins":[a.wins,end.wins],"initial_enemy_targeting":"first three rounds explicitly choose the legal ordinary attack against pet1, then auto","random_override":false};done()
