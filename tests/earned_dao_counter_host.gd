extends "res://tests/pet_combat_manuals_host.gd"
const P=preload("res://game/pet_core_counter_proof.gd")
const D=preload("res://game/pet_core_counter.gd")
const C=preload("res://game/pet_book_counter.gd")
const Core=preload("res://game/pet_core.gd")
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("EARNED_DAO_COUNTER_HOST ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence,"slot":ProjectSettings.globalize_path(SLOT)}));quit(0 if failures.is_empty() else 1)
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME");var k="starter"
	if not ck(home.get_file().begins_with("kx-dao-counter-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"isolated genuine M106 six-book snowy ape slot"):done();return
	var a=disk().profile;var uid=a.pets[k].birth6.uid;var rec=a.pets[k][B.MARK];var paid=Mall.ledger(a)
	if not ck(rec.size()==6 and rec.has(C.SKU) and a.pets[k].type_id=="402700" and a.local_pet_journal.individuals[uid].wins==27 and not a.pets[k].has(Core.KEY) and await start_host(),"real 27 victories on same own pet, no prior grant or injected gift"):done();return
	ui.pet_page();if not ck(click("捕兽与出征"),"enter normal owned roster"):done();return
	var pg=pgfind(ui.body);pg.tabs[2].pressed.emit();pg._select_individual(k)
	var before=FileAccess.get_file_as_bytes(SLOT);if not ck(click("内丹修为") and pg.core_dialog.visible and not pg.core_dialog.get_ok_button().disabled and pg.core_quote.use==27 and pg.core_quote.gain==175500 and pg.core_quote.after_rank==5 and before==FileAccess.get_file_as_bytes(SLOT),"actual source thresholds, opt-in test pace6500 per real prior win; preview read only"):done();return
	pg.core_dialog.confirmed.emit();pg.core_dialog.hide();var got=disk().profile;var r=got.pets[k].get(Core.KEY,{})
	if not ck(r.get("uid")==uid and r.points==175500 and r.claimed_wins==27 and r.house_points==0 and got.pets[k][B.MARK]==rec and Mall.ledger(got)==paid and got.wins==27,"one normal redemption using 27 existing wins, independent of six original books and currencies"):done();return
	pg.back_requested.emit();await process_frame;await process_frame;ui.enter_battle();ui.auto_t.stop();var sim=ui.sim;var v=sim.units.get("pet1",{});var rid=sim.battle_id
	if not ck(ui.screen=="battle" and P.has_skill(v,P.RESPONSE) and P.has_skill(v,P.IMMUNE) and v.get(C.FLAG,{}).get("book_proof")==rec[C.SKU] and v.get("core_rank")==5,"three genuine distinct learned skill sources on same real body"):done();return
	var receipts=[];var hits=[];var turns=0;var stop=Time.get_ticks_msec()+230000
	while sim.result=="" and Time.get_ticks_msec()<stop and turns<280:
		if not await wait_act():break
		var actor=sim.actor;var ev={}
		if sim.round_no<=3 and str(actor).begins_with("enemy") and "pet1" in sim.targets("attack"):ev=sim.act("attack","pet1")
		elif sim.round_no<=3 and sim.units[actor].side=="ally":ev=sim.act("defend",actor)
		else:ev=sim.auto_step()
		if not ev.get("ok"):break
		for t in ev.events.filter(func(x):return x.kind=="dao_counter_contact"):
			var damage=ev.events.filter(func(x):return x.kind=="damage" and x.get("phase")=="dao_counter" and x.actor=="pet1")
			var other=ev.events.filter(func(x):return x.actor=="pet1" and (x.kind=="pet_counter_contact" or (x.kind=="counter_attack" and x.get("skill")!=P.RESPONSE)))
			if not ck(t.uid==uid and t.actor=="pet1" and t.target==actor and t.dao_rank==5 and other.is_empty() and ((t.sequence==1 and t.chance==100 and t.draw==0 and t.triggered) or (t.sequence>1 and t.chance==30 and t.draw in range(1,101) and t.triggered==(t.draw<=30))) and ev.events.filter(func(x):return x.kind=="counter_attack" and x.skill==P.RESPONSE).size()==int(t.triggered),"actual life lost primary, exactly one draw and one real source; no 20% book or generic add-on"):done();return
			receipts.append(t.duplicate(true));hits.append_array(damage.duplicate(true))
		ui.handle_turn(ev);ui.auto_t.stop();turns+=1
	var end=disk().profile;var after=Mall.ledger(end)
	if not ck(receipts.any(func(x):return x.sequence==1 and x.triggered) and hits.any(func(x):return x.amount>0) and sim.result=="win" and end.wins==28 and end.claimed.count(rid)==1 and after.spent==paid.spent and end.pets[k][Core.KEY]==r and end.pets[k][B.MARK]==rec and end.pets[k].birth6==a.pets[k].birth6,"one actual native counter dealt damage and only the normal ordinary payout once"):evidence={"seen":receipts,"hits":hits,"won":sim.result,"turns":turns};done();return
	evidence={"uid":uid,"credits":[27,175500],"pace":6500,"ordinary_default":5000,"wins":[27,28],"rank":5,"ticket":rid,"source_book":rec[C.SKU],"records":receipts,"hits":hits,"targeting":"first 3 rounds controlled legal opponents choose actual attacks on pet1; no RNG override"};done()
