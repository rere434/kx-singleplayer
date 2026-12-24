extends "res://tests/golden_purse_host.gd"
const E=Mall.Premium
const Sz=preload("res://game/school_weapon.gd")
const QualityPower=preload("res://game/native_equipment_quality_power.gd")
const ITEM="570003"
const TARGET="570004"
const STONE="8003013"
func done():
	if is_instance_valid(ui):ui.free()
	print("PREMIUM_WEAPON_HOST ",JSON.stringify({"ok":failures.is_empty(),"passed":passed,"errors":failures,"actual":measures}));quit(0 if failures.is_empty() else 1)
func run():
	var h=OS.get_environment("HOME");root.size=Vector2i(1280,800)
	if not ck(h.get_file().begins_with("kx-premium-weapon-paid-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and FileAccess.file_exists(SLOT),"only dedicated copy of actual slot"):done();return
	var orig=disk().profile;var w=Mall.ledger(orig)
	if not ck(orig.wins==3 and orig.level==193 and int(orig.gold) in [216,162] and int(w.balance) in [103,5] and w.earned==200,"existing earned funds; never set level or money"):done();return
	if not ck(await start_host(),"same character and map entered"):done();return
	if w.balance==103:
		if not ck(open_mall(),"actual original spirit shop"):done();return
		var pg=page_();pg.choose_group("500");pg.inspect(ITEM)
		if not ck(pg.native_background and pg.model.goods[ITEM].price==98 and pg.model.goods[ITEM].gear_facts.slot=="right_hand" and not pg.modal.find_child("ConfirmSpiritBuy",true,false).disabled,"exact original grade-3 main-hand confirmation"):done();return
		pg.dismiss();ck(Mall.ledger(disk().profile).balance==103 and not disk().profile.inventory.has(ITEM),"preview cancellation does not buy")
		pg.inspect(ITEM);pg.modal.find_child("ConfirmSpiritBuy",true,false).pressed.emit();await process_frame
		pg.back_requested.emit();await process_frame
	var cur=disk().profile;var id=TARGET if cur.inventory.has(TARGET) else ITEM
	if not ck(E.Titles.issued(cur,id) and Sz.available(cur,id) and cur.get(Sz.RECEIPTS,{}).is_empty() and Mall.ledger(cur).balance==5 and cur[E.KEY].orders.size()==1,"actual independently paid UID, no ordinary silver-store weapon title"):done();return
	var uid=int(E.A.record(cur,id).uid)
	var eq=go_equipment()
	if not ck(eq!=null and id in eq.owned,"physical item visible in same player's bag"):done();return
	if Sz.hand(cur)!=id:
		eq.show_purchase(id)
		if not ck(not eq.wear.disabled,"real bag right-hand action enabled"):done();return
		eq.wear.pressed.emit();await process_frame
	if not ck(Sz.hand(disk().profile)==id,"worn by original school and required proficiency"):done();return
	if id==ITEM:
		if not ck(click("品质改良 · 装备"),"existing actual quality smith, not new voucher or synthetic operation"):done();return
		var q=ui.body.find_child("QualitySmith",true,false);var ix=q.ids.find(id) if q!=null else -1
		if not ck(ix>=0,"source item present in native quality window"):done();return
		q.page=int(ix/40);q.refresh();q.cells[ix%40].pressed.emit()
		if not ck(q.chosen==id,"exact selected weapon"):done();return
		if not disk().profile.inventory.has(STONE):
			if not ck(disk().profile.gold==216 and not q.buy_btn.disabled,"existing local 54 silver white jade purchase available"):done();return
			q.buy_btn.pressed.emit();q.confirm.pressed.emit();await process_frame
		if not ck(disk().profile.gold==162 and disk().profile.inventory.get(STONE)==1 and not q.mend_btn.disabled,"actually bought one real white stone with 54 earned silver"):done();return
		q.mend_btn.pressed.emit();q.confirm.pressed.emit();await process_frame
		if not ck(q.chosen==TARGET and not disk().profile.inventory.has(STONE) and click("返回人物背包"),"one actual grade upgrade; consumed stone and switched physical record"):done();return
	if not ck(click("返回探索") and click("进入斗法") and ui.sim.units.has("hero1"),"next actual ordinary fight opened; no next-win reward claimed"):done();return
	var c=disk().profile;var mark=E.A.record(c,TARGET);var bare=c.duplicate(true);bare.erase(Sz.KEY)
	var sim=preload("res://game/battle_sim.gd").new().setup(ui.sim.book);sim.start(bare)
	var pw=QualityPower.read(c,ui.sim.book).get("slots",{}).get("right_hand",{})
	ck(Sz.hand(c)==TARGET and E.Titles.issued(c,TARGET) and not E.Titles.issued(c,ITEM) and mark.get("uid")==uid and pw.get("uid")==uid and pw.get("grade")==4 and pw.get("points")==15,"same signed UID after smith, native grade4 power once")
	ck(ui.sim.units.hero1.atk>sim.units.hero1.atk and ui.sim.units.hero1.max_hp==sim.units.hero1.max_hp and ui.sim.units.hero1.max_mp==sim.units.hero1.max_mp,"actual hand raises owner's attack, not health or mana")
	ck(c.wins==3 and c.gold==162 and Mall.ledger(c).balance==5 and c[E.KEY].orders.size()==1 and c.get(Sz.RECEIPTS,{}).is_empty(),"only one premium payment and one silver material, no other rights or wins")
	measures={"uid":uid,"source":ITEM,"worn":Sz.hand(c),"silver":c.gold,"spirit":Mall.ledger(c).balance,"naked_atk":sim.units.hero1.atk,"worn_atk":ui.sim.units.hero1.atk,"power":pw.get("points")};done()
