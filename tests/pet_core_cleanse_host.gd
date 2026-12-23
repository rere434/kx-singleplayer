extends "res://tests/adventure_firecloud.gd"
const Core=preload("res://game/pet_core.gd")
const Recover=preload("res://game/school_recovery.gd")
var first_journey=true;var receipts={}
func finish():
	if first_journey:return
	if is_instance_valid(ui):ui.free();ui=null
	print("CORE_CLEANSE_HOST ",JSON.stringify({"checks":passed+failures.size(),"errors":failures,"receipts":receipts}));quit(0 if failures.is_empty() else 1)
func picked(key:String):
	if not click("捕兽与出征"):return null
	var pg=page();pg.select_tab(2)
	for i in pg.pet_picker.item_count:
		if pg.pet_picker.get_item_metadata(i)==key:
			pg.pet_picker.select(i);pg.pet_picker.item_selected.emit(i);return pg
	return null
func wait_act()->bool:
	var deadline=Time.get_ticks_msec()+10000
	while ui.screen=="battle" and ui.sim.result=="" and Time.get_ticks_msec()<deadline:
		ui.auto_t.stop()
		if not ui.stage.get_node("BattleHUD").cast_lock:return true
		await process_frame
	return false
func drive_to(who:String)->bool:
	for i in 100:
		if not await wait_act():return false
		if ui.sim.actor==who:return true
		var ev=ui.sim.act("defend",ui.sim.actor)
		if not ev.ok:return false
		ui.handle_turn(ev)
	return false
func run():
	# This changes neither captured species nor the original rank threshold.
	# Only the local reward pace of this disposable test is compressed.
	var f=FileAccess.open(Core.LOCAL,FileAccess.WRITE);f.store_string('{"points_per_win":100000}');f.close()
	await super.run();first_journey=false
	if not failures.is_empty():finish();return
	if not ck(await reload_host(),"actual cold captured learned Firecloud"):finish();return
	var k=str(measures.individual);var uid=ui.profile.pets[k].birth6.uid
	if not ck(int(ui.profile[Journal.KEY].individuals[uid].wins)==1 and click("进入斗法") and await auto_win() and click("返回地图"),"second actual ordinary victory"):finish();return
	var pg=picked(k)
	if not ck(pg!=null and click("内丹修为") and pg.core_dialog.visible and pg.core_quote.gain==200000 and pg.core_quote.after_rank==5,"original 169500 threshold normal UI"):finish();return
	pg.core_dialog.get_ok_button().pressed.emit();await process_frame
	if not ck(disk().profile.pets[k][Core.KEY].points==200000 and disk().profile.pets[k][Core.KEY].claimed_wins==2 and click("返回探索") and await reload_host() and choose_map("southgate") and click("进入斗法"),"cold exact same acquired individual on original other map"):finish();return
	var s=ui.sim;var live=s.units.pet2;var v=s.units.hero2
	if not ck(live.source_pet_id==k and live.source_type=="200110" and ui.stage.loaded.pet2 and live.source_appearance=="monster_101" and live.core_evade==30 and live.core_revive.chance==70 and "6197196" in live.skills and "6197192" in live.skills and "6101374" in live.skills and not "6197196" in s.units.pet1.skills,"real grade5 body with actual extra dodge, auto revive and own learned source skills"):finish();return
	var who=""
	for id in ["enemy1","enemy2"]:
		if "6101360" in s.units[id].skills:who=id;break
	if not ck(who!="" and await drive_to(who),"actual licensed original enemy with real damaging bite"):finish();return
	# Controlled adversary chooses a legal existing friendly target instead
	# of the usual auto policy (no injected damage/status or modified save).
	var bite=s.act("6101360","hero2");ui.handle_turn(bite)
	if not ck(bite.ok and v.hp>0 and v.bleed>0 and await drive_to("pet2") and v.bleed>0,"actual enemy hit produced still-live target with real bleed"):finish();return
	var mp=int(live.mp);var before=int(v.bleed)
	if not ck(mp>=1000 and click("法术") and click("解除不良　·　1000 法力"),"actual skill menu and native 1000MP cost"):finish();return
	step_target("hero2")
	if not ck(int(live.mp)==mp-1000 and v.bleed==0,"actual target cleanse removed real bleed once"):finish();return
	var dodges=0;var hits=0
	for i in 8:
		if not await drive_to(who):break
		if live.hp<=0:break
		var hit=s.act("attack","pet2");if_hit(hit)
		for e in hit.events:
			if e.kind=="evade" and e.target=="pet2" and e.skill=="6197200":dodges+=1
			if e.kind=="damage" and e.target=="pet2" and e.amount>0:hits+=1
		if dodges>0 and hits>0:break
	ck(dodges+hits>0,"actual enemy controlled legal direct attacks on same original body")
	var old_wins=int(ui.profile.wins)
	ck(click("返回地图") and int(ui.profile.wins)==old_wins and int(disk().profile.pets[k][Core.KEY].points)==200000,"partial ordinary battle grants no extra reward")
	receipts={"source":"200110","actor":"monster_101","rank":5,"points":200000,"actual_wins":2,"isolated_points_per_win":100000,"target":"hero2","bleed_before":before,"bleed_after":int(v.bleed),"mp_cost":1000,"actual_dodges":dodges,"actual_hits":hits}
	finish()
func if_hit(hit:Dictionary):
	if hit.ok:ui.handle_turn(hit)
