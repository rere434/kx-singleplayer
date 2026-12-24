extends "res://tests/pet_combat_manuals_host.gd"
const G=preload("res://game/pet_dao_reflect.gd")
const Core=preload("res://game/pet_core.gd")
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("EARNED_DAO_REFLECT_HOST ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence,"slot":ProjectSettings.globalize_path(SLOT)}));quit(0 if failures.is_empty() else 1)
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME")
	if not ck(h.get_file().begins_with("kx-dao-reflect-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and FileAccess.file_exists(SLOT),"isolated clone of actual 20 win save"):done();return
	var a=disk().profile;var pet=a.pets.starter;var uid=pet.birth6.uid
	if not ck(pet.type_id=="402600" and pet.deployed and not pet.has(Core.KEY) and a.local_pet_journal.individuals[uid].wins==20 and await start_host(),"original own cactus, actual earned wins20"):done();return
	ui.pet_page();if not ck(click("捕兽与出征"),"actual pet roster"):done();return
	var pg=pgfind(ui.body);pg.tabs[2].pressed.emit();pg._select_individual("starter")
	var before=FileAccess.get_file_as_bytes(SLOT)
	if not ck(click("内丹修为") and not pg.core_dialog.get_ok_button().disabled and pg.core_quote.after_rank==5 and pg.core_quote.gain==170000 and pg.core_quote.use==20 and before==FileAccess.get_file_as_bytes(SLOT),"explicit isolated pace8500, same 20 actual wins; actual threshold169500"):done();return
	pg.core_dialog.confirmed.emit();pg.core_dialog.hide();var trained=disk().profile;var rec=trained.pets.starter[Core.KEY]
	if not ck(rec.uid==uid and rec.points==170000 and rec.claimed_wins==20 and trained.wins==a.wins and trained.gold==a.gold,"one actual legal claim, no extra currency, room points or historical wins"):done();return
	if not ck(click("内丹修为") and pg.core_dialog.get_ok_button().disabled and pg.core_dialog.dialog_text.contains("【宝典】50%概率返还30%") and pg.core_dialog.dialog_text.contains("70%概率返还50%"),"true displayed default compendium passive values, no second claim"):done();return
	pg.core_dialog.hide();pg.back_requested.emit();await process_frame;await process_frame;ui.enter_battle();ui.auto_t.stop()
	var s=ui.sim;var seat="pet1";var v=s.units.get(seat,{});var f=v.get(G.MARK,{});var ticket=s.battle_id
	if not ck(ui.screen=="battle" and G.same(v,f) and f.rows.get("melee",{}).get("chance")==50 and f.rows.get("ranged",{}).get("chance")==70 and v.source_type=="402600","actual cactus source has both independently proven passives"):done();return
	var records=[];var hits=[];var turns=0;var cutoff=Time.get_ticks_msec()+240000
	while s.result=="" and Time.get_ticks_msec()<cutoff and turns<280:
		if not await wait_act():break
		var u=s.units[s.actor];var ev={}
		if s.round_no<=3 and u.side=="enemy" and "pet1" in s.targets("attack"):ev=s.act("attack","pet1")
		elif s.round_no<=3 and u.side=="ally":ev=s.act("defend",s.actor)
		else:ev=s.auto_step()
		if not ev.get("ok"):break
		for e in ev.events.filter(func(x):return x.kind=="dao_reflect_contact"):
			var actual=ev.events.filter(func(x):return x.kind=="damage" and x.get("phase")=="dao_reflected")
			if not ck(e.uid==uid and e.range=="melee" and e.chance==50 and e.pct==30 and e.prevented==0 and (e.draw==0 or e.triggered==(e.draw<=50)) and actual.size()==int(e.returned>0) and not ev.events.any(func(x):return x.kind in ["counter_attack","pet_counter_contact","dao_counter_contact"]),"real confirmed melee source, genuine natural draw and independent route"):done();return
			records.append(e.duplicate(true));hits.append_array(actual.duplicate(true))
		ui.handle_turn(ev);ui.auto_t.stop();turns+=1
	var end=disk().profile
	if not ck(not records.is_empty() and s.result=="win" and end.wins==a.wins+1 and end.claimed.count(ticket)==1 and end.pets.starter[Core.KEY]==rec and end.pets.starter.birth6==pet.birth6 and end.local_pet_journal.individuals[uid].wins==21,"one normal earned payout, true cultivar and amount unchanged"):evidence={"records":records,"hits":hits,"result":s.result};done();return
	evidence={"uid":uid,"wins":[a.wins,end.wins],"ticket":ticket,"rate":8500,"records":records,"hits":hits,"body_available":ui.stage.loaded.get("pet1",false) if is_instance_valid(ui.stage) else false,"note":"initial three rounds legitimate enemy targets deliberately selected; no RNG override; no actual verified far enemy in this ordinary encounter"};done()
