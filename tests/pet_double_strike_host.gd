extends "res://tests/pet_combat_manuals_host.gd"
const D=preload("res://game/pet_book_double_strike.gd")
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("PET_DOUBLE_STRIKE_HOST ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence,"slot":ProjectSettings.globalize_path(SLOT)}));quit(0 if failures.is_empty() else 1)
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME");var k="starter";var id=D.SKU
	if not ck(home.get_file().begins_with("kx-pet-double-strike-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"private clone of actual existing source slot"):done();return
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
	if not ck(not w.study.disabled and w.opts[id].icon!=null and w.info.text.contains("10%"),"original 611011.dds button, true 10% normal attack"):done();return
	bytes=FileAccess.get_file_as_bytes(SLOT);w.study.pressed.emit();if not ck(bytes==FileAccess.get_file_as_bytes(SLOT) and w.result.text.contains("不再扣灵石"),"learning confirmation independent of purchase"):done();return
	w.study.pressed.emit();var r=disk().profile
	if not ck(w.study.disabled and w.ranks.disabled and not r.inventory.has(id) and r[B.KEY].tickets[coupon].recipient==uid and r.pets[k][B.MARK][id]==coupon and Mall.ledger(r).spent==bal.spent+270,"real immutable recipient, one consumed book, no unsupported upgrade"):done();return
	w.close();await process_frame;await process_frame;pg.back_requested.emit();await process_frame;await process_frame;ui.enter_battle();ui.auto_t.stop()
	var sim=ui.sim;var u=sim.units.get("pet1",{});var fg=u.get(D.FLAG,{});var rid=sim.battle_id
	if not ck(ui.screen=="battle" and fg.get("uid")==uid and fg.learning_coupon==coupon and fg.source_pet_id==k and not sim.units.hero1.has(D.FLAG),"actual ordinary battle registered paid source only on this body"):done();return
	var rolls=[];var extra=[];var basics=0;var steps=0;var until=Time.get_ticks_msec()+240000
	while sim.result=="" and Time.get_ticks_msec()<until and steps<300:
		if not await wait_act():break
		var caller=sim.actor;var ev={};var target=""
		if caller=="pet1":
			var choices=sim.targets("attack")
			choices.sort_custom(func(x,y):return int(sim.units[x].hp)>int(sim.units[y].hp))
			if choices.is_empty():break
			target=choices[0];ev=sim.act("attack",target);basics+=1
		elif str(caller).begins_with("enemy") or int(u.hp)<=0:ev=sim.auto_step()
		else:ev=sim.act("defend",caller)
		if not ev.get("ok"):break
		var local_roll=[];var local_hit=[]
		for x in ev.events:
			if x.kind=="pet_book_followup":local_roll.append(x)
			if x.get("phase")=="pet_book_second_hit":local_hit.append(x)
		if not local_roll.is_empty():
			if not ck(caller=="pet1" and local_roll.size()==1 and local_roll[0].uid==uid and local_roll[0].target==target and local_roll[0].learning_coupon==coupon and local_roll[0].triggered==(local_roll[0].draw<=10),"one genuine natural draw on selected normal pet turn"):done();return
			rolls.append(local_roll[0].duplicate(true))
		if not local_hit.is_empty():
			if not ck(local_roll.size()==1 and local_roll[0].triggered and local_hit.size()==1 and local_hit[0].target==target and local_hit[0].skill==D.ID and local_hit[0].source_pet_uid==uid,"one actual follow-up damage to same living target, no recursive roll"):done();return
			extra.append(local_hit[0].duplicate(true))
		ui.handle_turn(ev);ui.auto_t.stop();steps+=1
	var z=disk().profile;var later=Mall.ledger(z)
	if not ck(sim.result=="win" and z.wins==a.wins+1 and z.claimed.count(rid)==1 and later.spent==bal.spent+270 and z.pets[k].birth6==a.pets[k].birth6,"unique actual victory, no proc XP/funding and no second purchase"):evidence={"rolls":rolls,"hits":extra,"result":sim.result,"actions":basics,"steps":steps};done();return
	evidence={"uid":uid,"learning_coupon":coupon,"starting_balance":bal.balance,"after_payment":pay.balance,"old_skills":old_books,"eligible_rolls":rolls,"extra_hits":extra,"pet_basic_actions":basics,"ticket":rid,"wins":[a.wins,z.wins],"natural_only":true};done()
