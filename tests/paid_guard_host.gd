extends "res://tests/pet_combat_manuals_host.gd"
const D=preload("res://game/paid_pet_guard.gd")
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("PAID_GUARD_HOST ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence,"slot":ProjectSettings.globalize_path(SLOT)}));quit(0 if failures.is_empty() else 1)
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME");var k="starter";var id=D.SKU
	if not ck(home.get_file().begins_with("kx-paid-guardian-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"private clone of actual existing source slot"):done();return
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
	if not ck(not w.study.disabled and w.opts[id].icon!=null and w.info.text.contains("承担全部伤害"),"original 200111.dds button, original owner takes no share while pet survives"):done();return
	bytes=FileAccess.get_file_as_bytes(SLOT);w.study.pressed.emit();if not ck(bytes==FileAccess.get_file_as_bytes(SLOT) and w.result.text.contains("不再扣灵石"),"learning confirmation independent of purchase"):done();return
	w.study.pressed.emit();var r=disk().profile
	if not ck(w.study.disabled and w.ranks.disabled and not r.inventory.has(id) and r[B.KEY].tickets[coupon].recipient==uid and r.pets[k][B.MARK][id]==coupon and Mall.ledger(r).spent==bal.spent+270,"real immutable recipient, one consumed book, no unsupported upgrade"):done();return
	w.close();await process_frame;await process_frame;pg.back_requested.emit();await process_frame;await process_frame;ui.enter_battle();ui.auto_t.stop()
	var sim=ui.sim;var rid=sim.battle_id;var pet=sim.units.get("pet1",{});var hero=sim.units.get("hero1",{});var hud=ui.stage.get_node("BattleHUD")
	if not ck(ui.screen=="battle" and not pet.is_empty() and pet.get(D.FLAG,{}).get("coupon")==coupon and pet[D.FLAG].uid==uid and not pet[D.FLAG].active and not hero.has(D.FLAG),"paid skill enters real battle inactive and only on source individual"):done();return
	var stop=Time.get_ticks_msec()+180000;var armed=false;var seen=[];var acts=0
	while sim.result=="" and Time.get_ticks_msec()<stop and acts<250:
		if not await wait_act():break
		var e={};var who=sim.actor
		if who=="pet1" and not armed:
			hud.open_mode("magic");var btn=null
			for x in hud.menu.find_children("*","Button",true,false):
				if x.get_meta("skill_id","")==D.ID:btn=x;break
			if not ck(btn!=null and not btn.disabled and btn.icon!=null,"real spell menu with native original icon 200111.dds"):done();return
			var before_mp=int(pet.mp);var hp=int(pet.hp);btn.pressed.emit()
			if not ck(hud.chosen==D.ID and hud.modes=="aim" and sim.actor=="pet1" and sim.targets(D.ID)==["pet1"],"selection is not a cast, only actual owning pet selectable"):done();return
			ui.on_arena_target("pet1");ui.auto_t.stop();armed=pet[D.FLAG].active
			if not ck(armed and sim.actor!="pet1" and pet.mp==before_mp and hp==int(pet.hp),"manual confirm consumed one ordinary action at zero mana, no free heal or damage"):done();return
			acts+=1;continue
		if armed and seen.is_empty() and str(who).begins_with("enemy") and "hero1" in sim.targets("attack"):
			var ph=int(pet.hp);var hh=int(hero.hp);e=sim.act("attack","hero1")
			var transfers=e.events.filter(func(x):return x.kind=="book_guard_transfer")
			if not transfers.is_empty():
				var tr=transfers[0]
				var taken=e.events.filter(func(x):return x.kind=="damage" and x.get("phase")=="paid_book_guard")
				if not ck(transfers.size()==1 and tr.uid==uid and tr.coupon==coupon and tr.amount>0 and taken.size()==1 and taken[0].target=="pet1" and ph-int(pet.hp)==int(tr.amount) and hh-int(hero.hp)==int(tr.owner_overflow),"one real direct strike charges the correct pet once, owner receives only real overflow"):done();return
				if not ck(not e.events.any(func(x):return x.kind in ["native_cover","active_interpose"]),"no simultaneous AltT or innate duplicate redirect"):done();return
				seen.append({"attacker":who,"raw":tr.amount+tr.owner_overflow,"loss":tr.amount,"overflow":tr.owner_overflow,"pet_hp":[ph,pet.hp],"owner_hp":[hh,hero.hp]})
		elif not armed and str(who).begins_with("enemy"):e=sim.auto_step()
		elif not armed:e=sim.act("defend",who)
		else:e=sim.auto_step()
		if not e.get("ok"):break
		ui.handle_turn(e);ui.auto_t.stop();acts+=1
	var end=disk().profile
	if not ck(armed and not seen.is_empty() and sim.result=="win" and end.wins==a.wins+1 and end.claimed.count(rid)==1,"actual protected strike and one final normal victory"):done();return
	if not ck(end.pets[k].birth6==a.pets[k].birth6 and not end.pets[k].has(D.FLAG) and end.pets[k][B.MARK][id]==coupon and Mall.ledger(end).spent==bal.spent+270,"only permanent learning and normal settlement, no stored stance or extra claim"):done();return
	evidence={"uid":uid,"coupon":coupon,"old_balance":bal.balance,"paid_balance":pay.balance,"wins":[a.wins,end.wins],"seen":seen,"battle_id":rid,"targeting":"first eligible enemy basic against active pet owner was deliberately selected, thereafter normal automatic combat"};done()
