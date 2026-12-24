extends "res://tests/school_healing_ranks_host.gd"
const B=preload("res://game/pet_book_study.gd")
const Mall=preload("res://game/local_spirit_shop.gd")
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("PET_COMBAT_MANUALS_HOST ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence,"slot":ProjectSettings.globalize_path(SLOT)}));quit(0 if failures.is_empty() else 1)
func pgfind(node):
	if node.has_method("_rename_individual"):return node
	for child in node.get_children():
		var v=pgfind(child);if v!=null:return v
	return null
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME");var k="starter";var ids=["2000079","2000071","2000072"]
	if not ck(home.get_file().begins_with("kx-pet-combat-manuals-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"isolated clone of actual earned spirit save"):done();return
	var seed=disk().profile;var money=Mall.ledger(seed);var uid=seed.pets[k].birth6.uid
	if not ck(money.balance==1544 and money.earned==2524 and money.spent==980 and seed.pets[k].name=="雪猿" and seed.pets[k].level==12 and seed.pets[k].deployed and not seed.has(B.KEY) and await start_host(),"genuine M76 earned accelerated wallet, actual active snow ape; no injected items or currency"):done();return
	if not ck(click("灵石商店"),"actual field opens original mall"):done();return
	var mall=ui.body.find_child("SpiritShop",true,false)
	if not ck(is_instance_valid(mall) and mall.native_background,"actual original mall DDS loaded"):done();return
	mall.choose_group("300");mall.choose_sub("305");var remain=1544;var bought=[];var debits=[]
	for bid in ids:
		mall.choose_sub("305");var cost=25 if bid=="2000079" else 70
		var btn=mall.cards.find_child("SpiritItem"+bid,true,false)
		while btn==null and not mall.next.disabled:
			mall.next.pressed.emit();btn=mall.cards.find_child("SpiritItem"+bid,true,false)
		if not ck(is_instance_valid(btn) and mall.model.goods[bid].route=="pet_book","actual tab 305 card "+bid):done();return
		var before=FileAccess.get_file_as_bytes(SLOT);btn.pressed.emit();var confirm=mall.modal.find_child("ConfirmSpiritBuy",true,false)
		if not ck(is_instance_valid(confirm) and not confirm.disabled and FileAccess.get_file_as_bytes(SLOT)==before,"explicit price-bearing preview does not pay"):done();return
		confirm.pressed.emit();remain-=cost;debits.append(remain);var paid=disk().profile;var w=Mall.ledger(paid)
		if not ck(mall.last_bought==bid and w.balance==remain and w.purchase.id==bid and w.purchase.price==cost and int(paid.inventory.get(bid,0))==1 and B.wallet(paid).tickets.has(w.purchase.uid),"real currency debited once and matching book in ordinary inventory"):done();return
		bought.append(w.purchase.uid)
	if not ck(bought.size()==3 and bought[0]!=bought[1] and bought[0]!=bought[2] and bought[1]!=bought[2] and remain==1379,"three independent actual purchases (25/70/70), ending balance 1379"):done();return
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
		if not ck(w.study.disabled and not saved.inventory.has(bid) and Mall.ledger(saved).balance==1379 and B.learned(saved,saved.pets[k],w.source).rows.has(bid) and saved.pets[k].birth6==seed.pets[k].birth6,"confirmed single book consumed in actual slot; never alters birth stats"):done();return
	w.close();await process_frame;await process_frame
	if not ck(click("幻兽成就"),"open original pet achievement control for actual level 12"):done();return
	var aw=pg.achieve_win
	for a in ["68","69"]:
		aw.select(a);var v=aw.api.inspect(aw.p,k,a,aw.l)
		if not ck(v.ok and v.learned and not v.ready and v.pet_level==12 and aw.go.disabled and not disk().profile.pets[k].has(aw.api.FIELD),"real trained pet still cannot claim 100-level "+a):done();return
	aw.close();await process_frame;await process_frame;pg.back_requested.emit();await process_frame;await process_frame
	if not ck(ui.screen=="world" and is_instance_valid(ui.world_view),"return through the actual roster to the legal field"):done();return
	ui.enter_battle();ui.auto_t.stop()
	var s=ui.sim;var pet=s.units.get("pet1",{});var proof=pet.get("book_passives",{});var rid=s.battle_id
	var mana=proof.get("6101084",{});var attack=proof.get("6100085",{});var defense=proof.get("6100086",{})
	if not ck(ui.screen=="battle" and proof.size()==3 and pet.get("source_pet_id")==k and s.order.has("pet1") and [mana.get("uid"),attack.get("uid"),defense.get("uid")]==[uid,uid,uid],"genuine paid trio all from actual pet1 birth UID"):evidence={"proof":proof,"screen":ui.screen};done();return
	if not ck(mana.after==mana.before+roundi(mana.before*.05) and mana.before>0 and mana.policy=="keep_current" and mana.current_mp<=mana.before and pet.max_mp==mana.after and pet.mp<=mana.before,"actual +5% max MP, no free refill or current MP growth"):evidence={"proof":proof,"mp":pet.mp};done();return
	if not ck(attack.after==attack.before+roundi(attack.before*.10) and defense.after==defense.before+roundi(defense.before*.10) and pet.atk==attack.after and pet.def==defense.after,"actual +10% attack / +10% defense by original spell on real pet"):evidence={"proof":proof,"atk":pet.atk,"def":pet.def};done();return
	var steps=0;var seen_turn=false;var until=Time.get_ticks_msec()+240000
	while s.result=="" and Time.get_ticks_msec()<until and steps<300:
		if not await wait_act():break
		if s.actor=="pet1":seen_turn=true
		var ev=s.auto_step();if not ev.ok:break
		ui.handle_turn(ev);ui.auto_t.stop();steps+=1
	var end=disk().profile;var wallet=Mall.ledger(end)
	if not ck(s.result=="win" and end.wins==seed.wins+1 and end.claimed.count(rid)==1 and wallet.spent==money.spent+165 and B.wallet(end).tickets.size()==3 and end.pets[k].birth6==seed.pets[k].birth6,"real ordinary one victory/one ticket; source learning cost not repeated on settlement"):done();return
	evidence={"uid":uid,"pet":end.pets[k].name,"book_uids":bought,"spirit_at_purchase":debits,"ordinary_win_spirit":wallet.balance-1379,"proof":proof,"ticket":rid,"wins":[seed.wins,end.wins],"natural_pet_turn":seen_turn,"present_in_real_turn_order":s.order.has("pet1"),"birth_untouched":end.pets[k].birth6==seed.pets[k].birth6};done()
