extends "res://tests/pet_combat_manuals_host.gd"
const G=preload("res://game/pet_book_ranks.gd")
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("PET_FAMILY_RANK_HOST ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence,"slot":ProjectSettings.globalize_path(SLOT)}));quit(0 if failures.is_empty() else 1)
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME");var k="starter";var sku="2000072";var item=G.MAT[0]
	if not ck(home.get_file().begins_with("kx-pet-defense-rank-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"separate real-health-finish clone"):done();return
	var a=disk().profile;var bal=Mall.ledger(a);var uid=a.pets[k].birth6.uid;var learned=a.pets[k][B.MARK][sku];var old=a[G.KEY].used.duplicate(true)
	if not ck(a.wins==24 and bal.balance==1210 and a.pets[k].deployed and a.pets[k][B.MARK].size()==4 and old.size()==3 and await start_host(),"real 2 health failures + success, defense I already learned and paid; no new initial manual"):done();return
	ui.pet_page();if not ck(click("捕兽与出征"),"open actual roster"):done();return
	var pg=pgfind(ui.body);pg.tabs[2].pressed.emit();pg._select_individual(k)
	if not ck(click("兽诀技能"),"actual pet skill window"):done();return
	var w=pg.book_window;w.opts[sku].pressed.emit();if not ck(w.study.disabled and not w.ranks.disabled and w.own_slots.text.contains("强化生命（2级）"),"existing individual defense I selected, untouched health II shown"):done();return
	w.ranks.pressed.emit();var rw=w.rank_window;var n=0;var paid=[]
	if not ck(rw.view.uid==uid and rw.view.rank==1 and rw.view.fails==0 and rw.view.chance==200 and rw.view.raw_rate==500 and rw.odds.tooltip_text.contains("500") and rw.current.text.contains("+10%") and rw.next_stage.text.contains("+12%"),"native defense 500 is not 50% starting odds; local preview distinct from health"):done();return
	while rw.view.rank==1 and n<5:
		var before=FileAccess.get_file_as_bytes(SLOT);rw.buy.pressed.emit();if not ck(before==FileAccess.get_file_as_bytes(SLOT) and rw.intent=="buy","preview real normal tome, no purchase"):done();return
		rw.buy.pressed.emit();n+=1;var fresh=disk().profile;var s=Mall.ledger(fresh);paid.append(s.purchase.uid)
		if not ck(s.balance==1210-48*n and s.purchase.price==48 and s.purchase.id==item and fresh.inventory[item]==1,"original stock one item, ordinary money one deduction"):done();return
		before=FileAccess.get_file_as_bytes(SLOT);rw.use.pressed.emit()
		if not ck(before==FileAccess.get_file_as_bytes(SLOT) and rw.intent=="use" and rw.output.text.contains("强化防御"),"actual manually confirmed selected skill; does not change to health"):done();return
		rw.use.pressed.emit();var f=disk().profile;var record=f[G.KEY].used.back()
		if not ck(record.book==sku and record.uid==uid and record.learn==learned and record.coupon==paid[-1] and record.chance==mini(1000,200*n) and not f.inventory.has(item) and f[G.KEY].used.slice(0,old.size())==old,"family-only attempt, unchanged old health receipts; same unit and originally paid book"):done();return
	if not ck(rw.view.rank==2 and rw.view.pct==12 and rw.use.disabled and rw.buy.disabled,"defense II, no opening higher stages"):done();return
	rw.close();await process_frame;await process_frame;w.close();await process_frame;await process_frame;pg.back_requested.emit();await process_frame;await process_frame
	if not ck(ui.screen=="world","leave actual nested windows to field"):done();return
	ui.enter_battle();ui.auto_t.stop();var sim=ui.sim;var unit=sim.units.get("pet1",{});var tags=unit.get("book_passives",{});var hp=tags.get(G.ID,{});var def=tags.get("6100086",{});var rid=sim.battle_id
	if not ck(ui.screen=="battle" and tags.size()==4 and hp.get("rank")==2 and def.get("rank")==2 and def.uid==uid and def.percent==12 and def.after==def.before+roundi(def.before*.12) and unit.def==def.after and hp.percent==12 and tags["6100085"].rank==1 and tags["6101084"].rank==1,"original defense 12% applied once in actual fight; health II and two old level I survive"):evidence={"entry":tags};done();return
	var steps=0;var until=Time.get_ticks_msec()+240000
	while sim.result=="" and Time.get_ticks_msec()<until and steps<300:
		if not await wait_act():break
		var ev=sim.auto_step();if not ev.ok:break
		ui.handle_turn(ev);ui.auto_t.stop();steps+=1
	var end=disk().profile;var z=Mall.ledger(end)
	if not ck(sim.result=="win" and end.wins==a.wins+1 and end.claimed.count(rid)==1 and z.spent-bal.spent==48*n and end.pets[k][B.MARK]==a.pets[k][B.MARK] and end.pets[k].birth6==a.pets[k].birth6,"one actual victory; no new initial book, identity or extra funding"):done();return
	evidence={"uid":uid,"paid":paid,"attempts":end[G.KEY].used.slice(old.size()),"controls":{"native_rate_field":500,"local_base":200,"local_increment":200},"effect":def,"prior_health":hp,"ticket":rid,"wins":[a.wins,end.wins],"postbattle_award":z.balance-(1210-48*n)};done()
