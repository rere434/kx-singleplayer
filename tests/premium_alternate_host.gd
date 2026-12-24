extends "res://tests/golden_purse_host.gd"
const E=Mall.Premium
const Pair=E.Pair
const Gear=E.Gear
const QP=preload("res://game/native_equipment_quality_power.gd")
const ITEMS=["141033","151023"]
func done():
	if is_instance_valid(ui):ui.free()
	print("PREMIUM_ALTERNATE_HOST ",JSON.stringify({"ok":failures.is_empty(),"passed":passed,"errors":failures,"actual":measures}));quit(0 if failures.is_empty() else 1)
func run():
	var home=OS.get_environment("HOME");root.size=Vector2i(1280,800)
	if not ck(home.get_file().begins_with("kx-premium-alternates-paid-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"private copied actual slot"):done();return
	var orig=disk().profile;var wallet=Mall.ledger(orig)
	var ordered=orig.get(E.KEY,{}).get("orders",[])
	if not ck(orig.wins==28 and int(orig.gold) in [7099,7045] and ordered.size()<=2 and wallet.balance==622-ordered.size()*98,"actual old role, permit exact recovery point without duplicating payment"):done();return
	if not ck(await start_host() and open_mall(),"real NPC-style spirit shop UI"):done();return
	var pg=page_();pg.choose_group("500")
	for id in ITEMS:
		var cur=disk().profile;var exists=false
		for o in cur.get(E.KEY,{}).get("orders",[]):
			if o.id==id:exists=true
		if exists:continue
		pg.inspect(id)
		if not ck(not pg.modal.find_child("ConfirmSpiritBuy",true,false).disabled and pg.model.goods[id].price==98,"real original 98 confirmation "+id):done();return
		pg.modal.find_child("ConfirmSpiritBuy",true,false).pressed.emit();await process_frame
		if not ck(disk().profile.inventory.get(id)==1 and Mall.ledger(disk().profile).balance==622-disk().profile[E.KEY].orders.size()*98,"real original price and one actual ID "+id):done();return
	pg.back_requested.emit();await process_frame
	var eq=go_equipment();var c=disk().profile;var u1=str(int(c[E.KEY].orders[0].uid));var u2=str(int(c[E.KEY].orders[1].uid))
	if not ck(eq!=null and u1!=u2 and Mall.ledger(c).balance==426,"two independent physical pieces; same earned account"):done();return
	if not Pair.inspect(c).slots.has("ring"):
		eq.secondary_sites["ring_2"].pressed.emit();var d=eq.paired_popup;var key="marked:141033"
		if not ck(d!=null and d.actions.has(key),"real second ring slot lists our new UID"):done();return
		d.actions[key].pressed.emit()
		if not ck(d.check.visible and d.pending.get("ok",false),"moving one marked ring requires player confirmation"):done();return
		d.check.confirmed.emit();d.check.hide();d.queue_free();await process_frame
	if not ck(Pair.inspect(disk().profile).slots.get("ring")==u1 and not disk().profile.inventory.has(ITEMS[0]),"unique speed ring now in second slot, not also in main bag"):done();return
	c=disk().profile
	var ear="151024" if c.inventory.has("151024") else "151023"
	if Gear.worn(c,"ear")!=ear:
		eq.show_purchase(ear);eq.wear.pressed.emit();await process_frame
	if not ck(Gear.worn(disk().profile,"ear")==ear and Gear.speed_parts(disk().profile,ui.book.catalog.items)==[28,27],"real primary ear + independently worn secondary speed ring"):done();return
	if ear=="151023":
		if not ck(click("品质改良 · 装备"),"actual existing native quality UI"):done();return
		var q=ui.body.find_child("QualitySmith",true,false);var ix=q.ids.find(ear) if q!=null else -1
		if not ck(ix>=0,"source ear present"):done();return
		q.page=int(ix/40);q.refresh();q.cells[ix%40].pressed.emit()
		if not disk().profile.inventory.has("8003013"):
			if not ck(disk().profile.gold==7099 and not q.buy_btn.disabled,"enough actual silver for current local white stone"):done();return
			q.buy_btn.pressed.emit();q.confirm.pressed.emit();await process_frame
		if not ck(disk().profile.inventory.get("8003013")==1 and disk().profile.gold==7045 and not q.mend_btn.disabled,"real 54 silver buys one stone; not free premium gear grade"):done();return
		q.mend_btn.pressed.emit();q.confirm.pressed.emit();await process_frame
		if not ck(q.chosen=="151024" and click("返回人物背包"),"same ear improved one grade and eligible for full-grade consumer, no exchange purchase"):done();return
	if not ck(click("返回探索") and click("进入斗法"),"real next bamboo fight entered; claim no win"):done();return
	c=disk().profile
	var h1=ui.sim.units.hero1;var bare=c.duplicate(true);bare.erase(Pair.KEY);bare.equipment_slots={};var sim=preload("res://game/battle_sim.gd").new().setup(ui.sim.book);sim.start(bare,91);var h0=sim.units.hero1
	var mods=Gear.modifiers(c,ui.book.catalog.items);var pow=QP.read(c,ui.sim.book)
	ck(Gear.speed_parts(c,ui.book.catalog.items)==[28,27] and [mods[0][1],mods[1][1]]==[39,59] and h1.spd>h0.spd and h1.max_mp>h0.max_mp and h1.atk==h0.atk and h1.max_hp==h0.max_hp,"real speed-only ring and truly mana ear; no HP/attack compensation")
	ck(pow.get("slots",{}).get("ring_2",{}).get("points")==8 and pow.get("slots",{}).get("ear",{}).get("points")==15 and int(E.A.record(c,"151024").get("uid",-1))==int(u2),"correct independent physical UIDs and quality in different active slots")
	ck(c.wins==28 and c.gold==7045 and c[E.KEY].orders.size()==2 and Mall.ledger(c).balance==426 and not c.inventory.has("151023"),"original tickets retained once after legitimate upgrade with unchanged wins")
	measures={"ring_uid":u1,"ear_uid":u2,"start_mana":h0.max_mp,"end_mana":h1.max_mp,"start_speed":h0.spd,"end_speed":h1.spd,"spirit":Mall.ledger(c).balance,"silver":c.gold};done()
