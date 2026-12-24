extends "res://tests/golden_purse_host.gd"
const E=Mall.Premium
const ITEM="110013"
func done():
	if is_instance_valid(ui):ui.free()
	print("PREMIUM_EQUIPMENT_HOST ",JSON.stringify({"ok":failures.is_empty(),"passed":passed,"errors":failures,"actual":measures}));quit(0 if failures.is_empty() else 1)
func run():
	var h=OS.get_environment("HOME");root.size=Vector2i(1280,800)
	if not ck(h.get_file().begins_with("kx-premium-paid-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and FileAccess.file_exists(SLOT),"private actual seed copy"):done();return
	var orig=disk().profile;var w=Mall.ledger(orig)
	if not ck(orig.wins==3 and orig.level==193 and orig.gold==216 and int(w.balance) in [103,5] and w.earned==200,"existing earned funds; no grant or synthetic level"):done();return
	if not ck(await start_host(),"same actual character enters world"):done();return
	if int(w.balance)==103:
		if not ck(open_mall(),"real original spirit shop UI"):done();return
		var pg=page_();pg.choose_group("500");pg.inspect(ITEM)
		if not ck(pg.native_background and pg.model.goods[ITEM].price==98 and pg.model.goods[ITEM].gear_facts.grade==3 and not pg.modal.find_child("ConfirmSpiritBuy",true,false).disabled,"real native UI original 98 and grade 3 equipment"):done();return
		pg.dismiss();ck(Mall.ledger(disk().profile).balance==103 and not disk().profile.inventory.has(ITEM),"cancel without purchase")
		pg.inspect(ITEM);pg.modal.find_child("ConfirmSpiritBuy",true,false).pressed.emit();await process_frame
		var now=disk().profile
		if not ck(now.inventory.get(ITEM)==1 and Mall.ledger(now).balance==5 and E.A.record(now,ITEM).get("uid")==now.get(E.KEY,{}).get("orders",[{}])[0].get("uid") and now.gold==216,"actual independent debit and unique physical item"):done();return
		pg.back_requested.emit();await process_frame
	if E.Gear.worn(ui.profile,"charm")!=ITEM:
		var eq=go_equipment()
		if not ck(eq!=null and ITEM in eq.owned,"same actual equipment bag has exact original ID"):done();return
		eq.show_purchase(ITEM);if not ck(not eq.wear.disabled,"real bag wear action available"):done();return
		eq.wear.pressed.emit();await process_frame
		if not ck(E.Gear.worn(disk().profile,"charm")==ITEM and click("返回探索"),"saved actual physical equipment; back to world"):done();return
	if not ck(click("进入斗法") and ui.sim.units.has("hero1"),"actual bamboo battle entry (no victory or bonus claimed)"):done();return
	var c=disk().profile;var mark=E.A.record(c,ITEM);var bare=c.duplicate(true);bare.equipped=""
	var sim=preload("res://game/battle_sim.gd").new().setup(ui.sim.book);sim.start(bare)
	var h1=ui.sim.units.hero1;var h0=sim.units.hero1;var base_mana=int(h0.max_mp);var row=ui.sim.book.catalog.items[ITEM]
	ck(h1.max_mp>h0.max_mp and h1.max_mp-h0.max_mp==roundi(base_mana*int(row.unAttrPercentAdd_1)*.01)+int(row.unAttrValueAdd_1) and h1.atk==h0.atk and h1.max_hp==h0.max_hp,"observed actual mana exactly matches received pristine original row; no attack or HP increase")
	var pw=preload("res://game/native_equipment_quality_power.gd").read(c,ui.sim.book)
	ck(pw.get("slots",{}).get("charm",{}).get("grade")==3 and pw.slots.charm.uid==mark.uid and pw.slots.charm.points==8,"accepted existing combat grade and exact physical UID, no extra points added twice")
	ck(c.wins==3 and c.gold==216 and Mall.ledger(c).balance==5 and E.Gear.worn(c,"charm")==ITEM and E.A.pure_wear(c,ITEM),"same profile, booking and equipped state after entry")
	measures={"balance":int(Mall.ledger(c).balance),"uid":int(mark.uid),"old_mp":base_mana,"new_mp":int(h1.max_mp),"grade_power":pw.get("slots",{}).get("charm",{}).get("points",0)};done()
