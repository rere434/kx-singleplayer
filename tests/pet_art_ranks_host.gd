extends "res://tests/adventure_firecloud.gd"
## Reuse the normal, unseeded first-capture journey and learned-I check, then continue its same save.
const Ranks=preload("res://game/pet_art_ranks.gd")
var first_journey=true
var history=[]
func finish():
	if first_journey:return
	if is_instance_valid(ui):ui.free();ui=null
	print("PET_ART_RANKS ",JSON.stringify({"passed":passed,"failures":failures,"ranks":history}))
	quit(0 if failures.is_empty() else 1)
func pick_recent(key):
	if not click("捕兽与出征"):return null
	var pg=page()
	pg.select_tab(2)
	for i in pg.pet_picker.item_count:
		if str(pg.pet_picker.get_item_metadata(i))==key:
			pg.pet_picker.select(i);pg.pet_picker.item_selected.emit(i)
			return pg
	return null
func still_same(before,profile):
	return before.get("birth6",{})==profile.pets.starter.get("birth6",{}) and before.get("type_id")==profile.pets.starter.get("type_id") and before.deployed==profile.pets.starter.deployed and not profile.pets.starter.has(Art.KEY) and not profile.pets.starter.has(Ranks.KEY)
func run():
	await super.run();first_journey=false
	if not failures.is_empty():finish();return
	if not ck(await reload_host(),"resume actual captured and first-trained pet from stored adventure"):finish();return
	var key=str(measures.individual);var first=ui.profile.pets.starter.duplicate(true)
	var proof=ui.profile.pets[key].birth6.duplicate(true)
	for n in range(2,10):
		var pg=pick_recent(key)
		if not ck(pg!=null and pg.picked_pet==key,"selected own natural pet for rank "+str(n)):finish();return
		var learned=ui.book.pet_arts;var required=(n-1);var fee=30+(n-2)*12
		var current_wins=int(ui.profile[Journal.KEY].individuals[proof.uid].wins)
		while current_wins<required or int(ui.profile.gold)<fee:
			if not ck(pg.art_button.disabled and click("返回探索") and click("进入斗法") and await auto_win() and click("返回地图"),"extra required fight earned normally, not awarded by test"):finish();return
			pg=pick_recent(key);current_wins=int(ui.profile[Journal.KEY].individuals[proof.uid].wins)
		var wallet=int(ui.profile.gold);var before=FileAccess.get_file_as_bytes(SLOT)
		print("RANK_READY ",n," wins=",current_wins," wallet=",wallet," fee=",fee)
		if not ck(click("进修化骨伤筋") and pg.art_confirm.visible and int(pg.art_quote.rank)==n and pg.art_confirm.dialog_text.contains("不赋予飞升") and pg.art_confirm.dialog_text.contains("法力"),"grade-specific preview/source limit"):finish();return
		var quote=pg.art_quote.duplicate(true);var ledger=pg.birth_ledger
		if n==2:
			pg.art_confirm.get_cancel_button().pressed.emit();await process_frame
			if not ck(FileAccess.get_file_as_bytes(SLOT)==before and click("进修化骨伤筋"),"cancel does not change disk"):finish();return
			if not ck(not learned.commit_rank(ui.profile,quote,func(_d):return {"ok":false},ledger).ok and FileAccess.get_file_as_bytes(SLOT)==before and int(ui.profile.gold)==wallet,"failed atomic save makes no change"):finish();return
			# A source-locked different wallet or a different UID cannot use this quote even in a clone.
			var altered=ui.profile.duplicate(true);altered.gold+=1
			ck(not learned.commit_rank(altered,quote,func(_d):return {"ok":true},ledger).ok,"stale wallet rejected")
			altered=ui.profile.duplicate(true);altered.pets[key].birth6.uid+="-other"
			ck(not learned.commit_rank(altered,quote,func(_d):return {"ok":true},ledger).ok,"receipt cannot transfer between individuals")
		pg.art_confirm.get_ok_button().pressed.emit();await process_frame
		var saved=disk().profile
		if not ck(saved.pets[key][Ranks.KEY].rank==n and saved.pets[key][Ranks.KEY].uid==proof.uid and int(saved.gold)==wallet-fee and saved.pets[key].birth6==proof and still_same(first,saved) and int(saved.pets[key].get("total_stars",0))==0,"persisted actual grade and original UID, no star/party mutation"):finish();return
		ck(not learned.commit_rank(ui.profile,quote,func(_d):return {"ok":true},ledger).ok,"duplicate confirmation cannot charge again")
		if not ck(click("返回探索") and await reload_host() and click("进入斗法") and await until_pet("pet2"),"cold re-entry with same acquired individual"):finish();return
		var s=ui.sim;var actor=s.units.pet2;var ref=Ranks.EXPECTED[n-1];var mp=int(actor.mp)
		if not ck(actor.source_pet_id==key and actor.source_appearance=="monster_101" and s._skill("6101374").rank==n and s._skill("6101374").targets==ref[1] and ui.stage.loaded.pet2 and click("法术") and click("化骨伤筋　·　%d 法力"%ref[0]),"actual grade in compatible original avatar, real command and MP"):finish();return
		var hp=[s.units.enemy1.hp,s.units.enemy2.hp];step_target("enemy2")
		if not ck(actor.mp==mp-ref[0] and hp==[s.units.enemy1.hp,s.units.enemy2.hp] and int(s.units.enemy1.hg_pct)==ref[2] and int(s.units.enemy2.hg_pct)==ref[2] and int(s.units.enemy2.hg_turns)==2,"ordinary battle applied indicated ranks to actual two opponents without fake third or direct damage"):finish();return
		var loss=Art.incoming(s.units.enemy2,1000)
		ck(loss==1000+10*int(ref[2]),"source multiplier actually alters incoming damage pool")
		history.append([n,current_wins,wallet,fee,int(saved.gold),mp-int(actor.mp),ref[2],ref[1]])
		if n==5:
			# Isolated dynamics probe, not an observed original three-enemy encounter.
			var third=s.units.enemy2.duplicate(true);third.id="extra";third.erase("hg_pct");third.erase("hg_turns")
			var probe=s.get_script().new().setup(s.book);probe.start(ui.profile,17);probe.units.extra=third;probe.actor="pet2";probe.pos=probe.order.find("pet2")
			var r=probe.act("6101374","extra")
			ck(r.ok and r.events.filter(func(e):return e.kind=="debuff").size()==3 and probe.units.extra.hg_pct==16,"synthetic third target gets rank-V effect once")
		if not ck(click("返回地图"),"quit partial battle without win or reward"):finish();return
	# Highest grade is stable after restart. Tuning, official ascension and other records remain distinct.
	var pg=pick_recent(key)
	ck(pg!=null and pg.art_button.disabled and pg.art_button.tooltip_text.contains("九阶"),"advertises terminal grade without further debit")
	finish()
