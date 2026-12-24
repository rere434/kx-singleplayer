extends "res://tests/pet_combat_manuals_host.gd"
const G=preload("res://game/pet_dao_control.gd")
const Core=preload("res://game/pet_core.gd")
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("EARNED_DAO_CONTROL_HOST ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence,"slot":ProjectSettings.globalize_path(SLOT)}));quit(0 if failures.is_empty() else 1)
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME")
	if not ck(h.get_file().begins_with("kx-dao-actives-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and FileAccess.file_exists(SLOT),"isolated actual previously caught pet history"):done();return
	var a=disk().profile;var key="captured_1";var pet=a.pets[key];var uid=pet.birth6.uid
	var trained=pet.has(Core.KEY)
	var restore="--resume-trained" in OS.get_cmdline_user_args()
	if not ck(pet.type_id=="200110" and pet.field_slot=="pet2" and pet.origin=="bamboo_field_contract" and pet.deployed and trained==restore and a.local_pet_journal.individuals[uid].wins==30 and await start_host(),"firecloud acquired by actual capture with 30 earned victories; explicit continuation only for already redeemed slot"):done();return
	ui.pet_page();if not ck(click("捕兽与出征"),"open actual owned roster"):done();return
	var pg=pgfind(ui.body);pg.tabs[2].pressed.emit();pg._select_individual(key);var before=FileAccess.get_file_as_bytes(SLOT);var rec={}
	if trained:
		if not ck(click("内丹修为") and pg.core_dialog.get_ok_button().disabled and pg.core_quote.get("use",0)==0 and pg.core_dialog.dialog_text.contains("【宝典】800法，单敌50%") and before==FileAccess.get_file_as_bytes(SLOT),"cold reopen true already-earned rank, no repeated claim"):done();return
		rec=pet[Core.KEY];pg.core_dialog.hide()
	else:
		if not ck(click("内丹修为") and not pg.core_dialog.get_ok_button().disabled and pg.core_quote.after_rank==4 and pg.core_quote.gain==150000 and pg.core_quote.use==30 and before==FileAccess.get_file_as_bytes(SLOT),"default pace, actual rank four, preview no write"):done();return
		pg.core_dialog.confirmed.emit();pg.core_dialog.hide();rec=disk().profile.pets[key][Core.KEY]
	var earned=disk().profile
	if not ck(rec.uid==uid and rec.points==150000 and rec.claimed_wins==30 and earned.pets[key].birth6==pet.birth6 and earned.wins==a.wins and earned.gold==a.gold,"actual owner-specific earned claim, no repeat or fake credits"):done();return
	pg.back_requested.emit();await process_frame;await process_frame;ui.enter_battle();ui.auto_t.stop()
	var s=ui.sim;var seat="pet2";var u=s.units.get(seat,{});var id="6197175";var ticket=s.battle_id
	if not ck(ui.screen=="battle" and G.valid(u,id,u.get(G.MARK,{}).get("rows",{}).get(id,{})) and u[G.MARK].uid==uid and ui.stage.loaded.get(seat,false) and u.source_appearance=="monster_101","native actor's actual model, newly unlocked active"):done();return
	var cast_ev={};var hits=[];var rolls=[];var skip=[];var turns=0;var cutoff=Time.get_ticks_msec()+200000
	while s.result=="" and Time.get_ticks_msec()<cutoff and turns<250:
		if not await wait_act():break
		var v=s.units[s.actor];var ev={}
		if cast_ev.is_empty():
			if s.actor==seat:
				var opts=s.actions().filter(func(x):return x.id==id)
				if not ck(opts.size()==1 and opts[0].enabled and opts[0].chance==50 and opts[0].choice.authority=="宝典" and opts[0].choice.reviewed.index==654 and int(v.mp)>=800 and s.targets(id).size()>0,"actual offered skill on current turn with 800MP and living enemy"):done();return
				var foe=str(s.targets(id)[0])
				ev=s.act(id,foe)
				if not ck(ev.ok,"one actual manual spell accepted"):done();return
				var cast=ev.events.filter(func(x):return x.kind=="cast" and x.skill==id)
				if not ck(cast.size()==1 and cast[0].mp_before-cast[0].mp_after==800 and cast[0].uid==uid and cast[0].authority=="宝典" and cast[0].reviewed_index==654,"mana charged once, actual same leaf not forged"):done();return
				cast_ev=cast[0].duplicate(true);hits=ev.events.filter(func(x):return x.kind=="damage" and x.skill==id);rolls=ev.events.filter(func(x):return x.kind=="dao_control_roll")
				if not ck(hits.size()<=1 and rolls.size()<=1 and (rolls.is_empty() or (rolls[0].chance==50 and (not rolls[0].applied or rolls[0].draw<=35))),"actual natural draw; no retries if miss or defeat"):done();return
			elif v.side=="ally":ev=s.act("defend",s.actor)
			else:ev=s.auto_step()
		elif not rolls.is_empty() and rolls[0].applied and skip.size()<2 and v.side=="ally":ev=s.act("defend",s.actor)
		else:ev=s.auto_step()
		if not ev.get("ok"):break
		skip.append_array(ev.events.filter(func(x):return x.kind=="skip" and x.skill==id))
		ui.handle_turn(ev);ui.auto_t.stop();turns+=1
	var end=disk().profile
	if not ck(not cast_ev.is_empty() and s.result=="win" and end.wins==a.wins+1 and end.claimed.count(ticket)==1 and end.pets[key][Core.KEY]==rec and end.pets[key].birth6==pet.birth6 and end.local_pet_journal.individuals[uid].wins==31,"one regular earned payout, no persistent combat debuff nor extra claim"):evidence={"cast":cast_ev,"hits":hits,"rolls":rolls,"skips":skip,"win":s.result};done();return
	evidence={"uid":uid,"key":key,"cast":cast_ev,"hits":hits,"rolls":rolls,"skips":skip,"original_body":"monster_101","version":"compendium:654","ticket":ticket,"wins":[a.wins,end.wins]};done()
