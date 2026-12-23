extends "res://tests/adventure_firecloud.gd"
const Core=preload("res://game/pet_core.gd")
const Battle=preload("res://game/battle_sim.gd")
const Compare=preload("res://quests/bamboo_trial/trial.gd")
var first_journey=true
var receipts={}
func finish():
	if first_journey:return
	if is_instance_valid(ui):ui.free();ui=null
	print("PET_CORE_HOST ",JSON.stringify({"checks":passed+failures.size(),"errors":failures,"receipts":receipts}));quit(0 if failures.is_empty() else 1)
func picked(key:String):
	if not click("捕兽与出征"):return null
	var pg=page();pg.select_tab(2)
	for i in pg.pet_picker.item_count:
		if pg.pet_picker.get_item_metadata(i)==key:
			pg.pet_picker.select(i);pg.pet_picker.item_selected.emit(i);return pg
	return null
func run():
	await super.run();first_journey=false
	if not failures.is_empty():finish();return
	if not ck(await reload_host(),"continue genuinely captured individual in cold save"):finish();return
	var k=str(measures.individual);var uid=ui.profile.pets[k].birth6.uid
	var policy=Core.policy()
	if not ck(policy.points_per_win==5000 and ui.book.pet_core.plans.size()>=100,"real original Dao domain and default config"):finish();return
	var start=ui.profile[Journal.KEY].individuals[uid].wins
	while int(ui.profile[Journal.KEY].individuals[uid].wins)<6:
		if not ck(click("进入斗法") and await auto_win() and click("返回地图"),"actual ordinary earned Dao training fight"):finish();return
	var born=ui.profile.pets[k].birth6.duplicate(true)
	var attrs=ui.profile.pets[k].attrs.duplicate(true)
	var stars=ui.profile.pets[k].total_stars;var money=int(ui.profile.gold)
	var pg=picked(k)
	if not ck(pg!=null and pg.core_btn.visible and not pg.core_btn.disabled and click("内丹修为") and pg.core_dialog.visible,"true pet selection and original-style core details"):finish();return
	var raw=FileAccess.get_file_as_bytes(SLOT)
	if not ck(pg.core_quote.gain==30000 and pg.core_quote.after_rank==1 and pg.core_dialog.dialog_text.contains("不是总星级") and pg.core_dialog.dialog_text.contains("本人未领取胜场 6"),"UI preview independent native rank and actual six distinct wins"):finish();return
	pg.core_dialog.get_cancel_button().pressed.emit();await process_frame
	if not ck(FileAccess.get_file_as_bytes(SLOT)==raw and click("内丹修为"),"cancel leaves disk untouched"):finish();return
	var q=pg.core_quote.duplicate(true);ui.block_save=true
	pg.core_dialog.get_ok_button().pressed.emit();await process_frame
	if not ck(FileAccess.get_file_as_bytes(SLOT)==raw and not ui.profile.pets[k].has(Core.KEY),"actual host save failure leaves credit unclaimed"):finish();return
	ui.block_save=false
	if not ck(click("内丹修为"),"retry same real transaction"):finish();return
	pg.core_dialog.get_ok_button().pressed.emit();await process_frame
	var saved=disk().profile
	if not ck(saved.pets[k][Core.KEY].points==30000 and saved.pets[k][Core.KEY].claimed_wins==6 and saved.pets[k].birth6==born and saved.pets[k].attrs==attrs and saved.pets[k].total_stars==stars and int(saved.gold)==money and not saved.pets.starter.has(Core.KEY),"atomic credit to one individual, unchanged other pet, stars, birth, attrs and silver"):finish();return
	ck(not ui.book.pet_core.commit(ui.profile,q,func(_d):return {"ok":true}).ok,"stale quote does not duplicate")
	if not ck(click("内丹修为") and pg.core_dialog.get_ok_button().disabled and pg.core_dialog.dialog_text.contains("已实装：可以增加生命上限3000") and pg.core_dialog.dialog_text.contains("30%"),"exact source effect now shown and no re-claim"):finish();return
	pg.core_dialog.get_cancel_button().pressed.emit();await process_frame
	if not ck(click("返回探索") and await reload_host() and click("进入斗法"),"cold actual battle with trained individual"):finish();return
	var actual=ui.sim.units.pet2
	var bare=ui.profile.duplicate(true);bare.pets[k].erase(Core.KEY)
	var control=Battle.new().setup(ui.sim.book);control.start(bare,17)
	ck(actual.source_pet_id==k and ui.stage.loaded.pet2 and actual.source_appearance=="monster_101" and actual.max_hp-control.units.pet2.max_hp==3000 and actual.hp==actual.max_hp and actual.core_sleep_resist==30 and actual.core_rank==1 and not ui.sim.units.pet1.has("core_rank"),"actual ownership native rendered body HP3000, sleep30; unrelated starter unaffected")
	# Controlled direct application of a real enemy spell, independent of
	# whether this ordinary map's current encounter AI chooses to cast it.
	var resisted=0;var attempts=0
	for i in 80:
		var probe=Battle.new().setup(ui.sim.book);probe.start(ui.profile,1000+i)
		probe.actor="enemy1";probe.pos=probe.order.find("enemy1")
		probe.units.enemy1.skills.append("6101173")
		var r=probe.act("6101173","pet2")
		if r.ok:
			attempts+=1
			if r.events.any(func(e):return e.kind=="resist" and e.get("reason")=="内丹抗昏睡"):resisted+=1
	ck(attempts==80 and resisted>0,"actual spell pipeline includes independent source sleep resistance (controlled seeds)")
	var pre_exit=int(ui.profile.wins)
	if not ck(click("返回地图") and int(ui.profile.wins)==pre_exit and int(disk().profile.pets[k][Core.KEY].points)==30000,"leave partial fight without another reward"):finish();return
	receipts={"source":"200110","first_natural_wins":start,"earned_wins":6,"points":30000,"rank":1,"hp_added":actual.max_hp-control.units.pet2.max_hp,"sleep_percent":30,"controlled_attempts":attempts,"controlled_resists":resisted,"source_species":ui.book.pet_core.plans.size()}
	finish()
