extends "res://tests/adventure_firecloud.gd"
const Core=preload("res://game/pet_core.gd")
var first_journey=true;var receipts={}
func finish():
	if first_journey:return
	if is_instance_valid(ui):ui.free();ui=null
	print("CORE_HEAL_HOST ",JSON.stringify({"checks":passed+failures.size(),"errors":failures,"receipts":receipts}));quit(0 if failures.is_empty() else 1)
func picked(key:String):
	if not click("捕兽与出征"):return null
	var pg=page();pg.select_tab(2)
	for i in pg.pet_picker.item_count:
		if pg.pet_picker.get_item_metadata(i)==key:
			pg.pet_picker.select(i);pg.pet_picker.item_selected.emit(i);return pg
	return null
func run():
	# Compress only this isolated test's local Dao reward pace, not the
	# original 59500-point threshold, spell acquisition or mana formula.
	var file=FileAccess.open(Core.LOCAL,FileAccess.WRITE);file.store_string('{"points_per_win":30000}');file.close()
	await super.run();first_journey=false
	if not failures.is_empty():finish();return
	if not ck(await reload_host(),"actual cold captured learned Firecloud"):finish();return
	var k=str(measures.individual);var uid=ui.profile.pets[k].birth6.uid
	if not ck(int(ui.profile[Journal.KEY].individuals[uid].wins)==1 and click("进入斗法") and await auto_win() and click("返回地图"),"second actual ordinary victory (isolated local Dao rate)"):finish();return
	var pg=picked(k)
	if not ck(pg!=null and click("内丹修为") and pg.core_dialog.visible and pg.core_quote.gain==60000 and pg.core_quote.after_rank==3,"actual source 3rd threshold normal UI"):finish();return
	pg.core_dialog.get_ok_button().pressed.emit();await process_frame
	if not ck(disk().profile.pets[k][Core.KEY].points==60000 and disk().profile.pets[k][Core.KEY].claimed_wins==2 and click("返回探索") and await reload_host() and click("进入斗法"),"cold exact same acquired individual and claimed points"):finish();return
	var live=ui.sim.units.pet2
	if not ck(live.source_pet_id==k and live.source_type=="200110" and ui.stage.loaded.pet2 and live.source_appearance=="monster_101" and "6197192" in live.skills and "6101374" in live.skills and not "6197192" in ui.sim.units.pet1.skills,"own real body retains previously learned separate spell and core heal"):finish();return
	var injured=[]
	for attempt in range(5):
		if not await until_pet("pet2"):break
		for id in ui.sim.units:
			var u=ui.sim.units[id]
			if u.side=="ally" and u.hp>0 and u.hp<u.max_hp:injured.append(id)
		if not injured.is_empty():break
		if not click("防御"):break
	if not ck(not injured.is_empty(),"real ordinary enemy turns caused actual missing HP"):finish();return
	var target=injured[0];var v=ui.sim.units[target];var mp=int(live.mp);var before=int(v.hp)
	var expected=mini(6000,int(v.max_hp)-before)
	if not ck(mp>=400 and click("法术") and click("1级治疗　·　400 法力"),"actual menu source ability, 400MP"):finish();return
	step_target(target)
	ck(int(live.mp)==mp-400 and int(v.hp)==before+expected,"actual ally healed once and exactly 400MP")
	var before_exit=int(ui.profile.wins)
	ck(click("返回地图") and int(ui.profile.wins)==before_exit and int(disk().profile.pets[k][Core.KEY].points)==60000,"no extra award for partial battle")
	receipts={"source":"200110","actor":"monster_101","rank":3,"points":60000,"actual_wins":2,"isolated_points_per_win":30000,"target":target,"before":before,"after":int(v.hp),"mp_cost":400,"healed":expected}
	finish()
