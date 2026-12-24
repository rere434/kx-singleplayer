extends "res://tests/pet_combat_manuals_host.gd"
const Ranks=preload("res://game/pet_book_ranks.gd")
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("PET_BOOK_RANKS_HOST ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence,"slot":ProjectSettings.globalize_path(SLOT)}));quit(0 if failures.is_empty() else 1)
func run():
	root.size=Vector2i(1280,800);var k="starter";var home=OS.get_environment("HOME")
	if not ck(home.get_file().begins_with("kx-pet-health-rank-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"isolated clone of genuine M102 finish"):done();return
	var seed=disk().profile;var bal=Mall.ledger(seed);var uid=seed.pets[k].birth6.uid;var id=Ranks.SKU;var material=Ranks.MAT[0]
	if not ck(bal.balance==1379 and seed.wins==23 and seed.pets[k].name=="雪猿" and seed.pets[k].deployed and seed.pets[k][B.MARK].size()==3 and not seed.pets[k][B.MARK].has(id) and await start_host(),"same three genuinely learned manuals; health book not previously bought"):done();return
	if not ck(click("灵石商店"),"open real field mall"):done();return
	var sshop=ui.body.find_child("SpiritShop",true,false);sshop.choose_group("300");sshop.choose_sub("305")
	var card=sshop.cards.find_child("SpiritItem"+id,true,false)
	while card==null and not sshop.next.disabled:sshop.next.pressed.emit();card=sshop.cards.find_child("SpiritItem"+id,true,false)
	if not ck(card!=null and not card.disabled,"exact level-one health tome distinct from rank materials"):done();return
	card.pressed.emit();sshop.modal.find_child("ConfirmSpiritBuy",true,false).pressed.emit()
	if not ck(Mall.ledger(disk().profile).balance==1354 and disk().profile.inventory.get(id)==1,"debit actual 25 and issue one original health book"):done();return
	sshop.back_requested.emit();await process_frame;await process_frame;ui.pet_page();if not ck(click("捕兽与出征"),"roster via field"):done();return
	var pg=pgfind(ui.body);pg.tabs[2].pressed.emit();pg._select_individual(k)
	if not ck(click("兽诀技能"),"individual normal skill menu"):done();return
	var w=pg.book_window;w.opts[id].pressed.emit();w.study.pressed.emit();w.study.pressed.emit()
	if not ck(w.study.disabled and not w.ranks.disabled and not disk().profile.inventory.has(id) and Mall.ledger(disk().profile).balance==1354,"true learned rank 1 bound to actual pet with original payment, no upgrade currency yet"):done();return
	w.ranks.pressed.emit();var rw=w.rank_window;var ok=is_instance_valid(rw) and rw.view.get("rank")==1
	if not ck(ok and rw.view.uid==uid and rw.current.text.contains("+10%") and rw.next_stage.text.contains("+12%") and rw.use.disabled and not rw.buy.disabled,"original style comparison; no free material; explicit purchase needed"):done();return
	var costs=[];var attempts=[];var learn=disk().profile.pets[k][B.MARK][id];var files=[];var n=0
	while rw.view.get("rank")==1 and n<5:
		var before=FileAccess.get_file_as_bytes(SLOT);rw.buy.pressed.emit()
		if not ck(rw.intent=="buy" and rw.output.text.contains("48") and before==FileAccess.get_file_as_bytes(SLOT),"separate preview for one actual ordinary-spirit purchase"):done();return
		rw.buy.pressed.emit();n+=1;var now=disk().profile;var wallet=Mall.ledger(now);costs.append(wallet.balance)
		if not ck(wallet.balance==1354-48*n and wallet.purchase.id==material and wallet.purchase.price==48 and now.inventory[material]==1 and rw.view.fails==n-1 and not rw.use.disabled,"real coupon+one material; accrued failure count, no unsolicited attempt"):done();return
		before=FileAccess.get_file_as_bytes(SLOT);rw.use.pressed.emit()
		if not ck(rw.intent=="use" and rw.output.text.contains("失败也消耗") and before==FileAccess.get_file_as_bytes(SLOT),"selection and explicit cost warning do not roll or consume"):done();return
		rw.use.pressed.emit();var d=disk().profile;var a=d.get(Ranks.KEY,{}).get("used",[])
		if not ck(a.size()==n and not d.inventory.has(material) and a.back().coupon==wallet.purchase.uid and a.back().uid==uid and a.back().learn==learn and a.back().chance==mini(1000,300+(n-1)*200),"paid item spent exactly once, evidenced chance per same individual"):done();return
		attempts.append(a.back())
	if not ck(rw.view.get("rank")==2 and rw.view.pct==12 and rw.use.disabled and rw.buy.disabled and disk().profile.pets[k].birth6==seed.pets[k].birth6,"learned 12 percent; default rank ceiling declines new payment/use"):evidence={"attempts":attempts,"ui":rw.view};done();return
	rw.close();await process_frame;await process_frame;w.close();await process_frame;await process_frame;pg.back_requested.emit();await process_frame;await process_frame
	if not ck(ui.screen=="world","close actual nested skill and roster panels"):done();return
	ui.enter_battle();ui.auto_t.stop();var sim=ui.sim;var pet=sim.units.get("pet1",{});var fx=pet.get("book_passives",{});var hp=fx.get(Ranks.ID,{});var ticket=sim.battle_id
	if not ck(ui.screen=="battle" and fx.size()==4 and hp.get("uid")==uid and hp.rank==2 and hp.percent==12 and hp.after==int(hp.before)+roundi(float(hp.before)*.12) and pet.max_hp==hp.after,"actual battle max HP applies rank two once, other three original manuals survive"):evidence={"passives":fx};done();return
	var turns=0;var endt=Time.get_ticks_msec()+240000
	while sim.result=="" and Time.get_ticks_msec()<endt and turns<300:
		if not await wait_act():break
		var event=sim.auto_step();if not event.ok:break
		ui.handle_turn(event);ui.auto_t.stop();turns+=1
	var finish=disk().profile;var total=Mall.ledger(finish)
	if not ck(sim.result=="win" and finish.wins==seed.wins+1 and finish.claimed.count(ticket)==1 and total.spent==bal.spent+25+48*n and finish.pets[k].birth6==seed.pets[k].birth6,"real win/unique ticket; settlement never bills the book again"):evidence={"actual":finish.wins,"ticket":ticket};done();return
	evidence={"uid":uid,"paid_learning":learn,"balances":costs,"attempts":attempts,"effect":hp,"ticket":ticket,"wins":[seed.wins,finish.wins],"postbattle_award":total.balance-(1354-48*n)};done()
