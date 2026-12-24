extends "res://tests/control_resist_draughts_host.gd"
func finish():
	if failures.is_empty() and not audit.has("final"):ck(false,"complete actual route must reach final cold battle")
	if is_instance_valid(ui):ui.free()
	print("ICE_DRAUGHTS_HOST ",JSON.stringify({"passed":passed,"errors":failures,"actual":audit,"production":crafts}));quit(0 if failures.is_empty() else 1)
# Integrated presentation gating must remain real for this test. Fast mode is
# a supported existing player setting; no damage/XP/rules changes before wins.
func await_presentation()->bool:
	var deadline=Time.get_ticks_msec()+15000
	while ui.screen=="battle" and ui.stage.presentation_blocked() and Time.get_ticks_msec()<deadline:await process_frame
	return ui.screen=="battle" and not ui.stage.presentation_blocked()
func auto_win()->bool:
	if not ui.automated and not click("自动 / 手动"):return false
	for _i in 400:
		if ui.sim.result!="":break
		ui.auto_t.stop()
		if not await await_presentation():return false
		if ui.sim.result!="":break
		ui.advance_auto();await process_frame
	return ui.sim.result=="win"
func any_human_turn()->bool:
	if ui.automated and not click("自动 / 手动"):return false
	for _i in 60:
		if ui.sim.result!="":return false
		ui.auto_t.stop()
		if not await await_presentation():return false
		var hud=ui.stage.get_node("BattleHUD")
		if ui.sim.actor in ["hero1","hero2"] and not hud.cast_lock:return true
		if ui.sim.actor.begins_with("enemy"):ui.advance_auto()
		elif not await defend_step():return false
		await process_frame
	return false
func defend_step()->bool:
	var hud=ui.stage.get_node("BattleHUD")
	# A canceled medicine preview may leave the command menu in "assist".
	# Close it through the real visible cancel command and synchronize the
	# presentation lock from the existing stage rather than forcing it clear.
	if hud.modes!="order" and not click("取消"):return false
	await process_frame
	hud._sync_presentation_lock()
	var ok=click("防御")
	if not ok:printerr("ICE_ACTUAL_CONTROL_UNAVAILABLE ",JSON.stringify({"round":ui.sim.round_no,"actor":ui.sim.actor,"mode":hud.modes,"locked":hud.cast_lock,"auto":ui.automated,"blocked":ui.stage.presentation_blocked()}))
	return ok
func play_one()->bool:
	if ui.sim.result!="":return false
	ui.auto_t.stop()
	if not await await_presentation():return false
	if ui.sim.actor.begins_with("enemy"):ui.advance_auto()
	elif not await defend_step():return false
	await process_frame
	return true
func probes(s)->bool:
	# Only use the M48 original 501224 loader and real placed ground trap.
	# Ordinary bamboo enemies are not modified to pretend they know this spell.
	var m=s.book.combat_school_advanced[5]
	if not ck(ResourceLoader.exists("res://game/school_traps.gd") and m.rows.has("501224"),"integrated actual source ice trap loader"):return false
	var trap=load("res://game/school_traps.gd");var grid=load("res://game/trap_grid.gd")
	var row=m.rank_row("501224",9)
	if not ck(row.id=="501224" and row.rank==9 and row.chance==90 and row.cost==102 and row.status_group=="buff504" and row.has("route_proof"),"actual rank IX native source table and status proof"):return false
	var out={};var missed=false
	# Isolated same real combat bodies, actual original source-verified trap,
	# explicitly opposing caster fixture. Real bamboo enemies are not granted it.
	# Source-verified contact is isolated here so a native ordinary opponent
	# without the spell does not falsely become a source spell test.
	for seed_ in 150:
		var a=Sim.new().setup(s.book);a._v=s._v.duplicate(true);a.units=s.units.duplicate(true);a.round_no=s.round_no;a.rng.seed=seed_;a.traps={}
		var u=a.units.hero1;u.side="enemy";var v=a.units.pet2;var old_hp=int(v.hp);var old_mp=int(u.mp)
		if not ck(u.mp>=int(row.cost),"real caster MP enough"):return false
		var route=grid.path(a.units,"pet2","hero1");var placeable=trap.targets(a,u,row);var tile=""
		for x in route:
			if x in placeable:tile=x;break
		if not ck(tile!="","actual legal cell on target approach"):return false
		var placed=[];var roll=RandomNumberGenerator.new();roll.seed=seed_;var expected_hit=roll.randf()<.90
		if not ck(trap.place(a,placed,u,tile,row) and a.traps.has(tile) and u.mp==old_mp-102 and v.hp==old_hp,"actual source trap placement, no direct damage"):return false
		var b=Sim.new().setup(s.book);b._v=s._v.duplicate(true);b.units=a.units.duplicate(true);b.round_no=a.round_no;b.rng.seed=seed_;b.traps=a.traps.duplicate(true)
		a.units.pet2.erase(Resist.unit_key(Resist.ICE));a.units.pet2.erase("ice_draught_owner_uid")
		var ea=[];var eb=[]
		var ar=trap.trigger(a,ea,a.traps[tile],a.units.pet2);var br=trap.trigger(b,eb,b.traps[tile],b.units.pet2)
		if not expected_hit:
			if not ck(not ar and not br and a.rng.state==b.rng.state and a.rng.state==roll.state and ea[-1].reason=="冰冻陷阱命中未成功","native miss uses only original hit draw, no medicine roll"):return false
			missed=true;continue
		var expected_resist=roll.randf()<.20
		if not ck(ar and br==(not expected_resist) and a.units.pet2.has(trap.FROZEN) and b.units.pet2.has(trap.FROZEN)==br and b.rng.state==roll.state and a.units.pet2.hp==old_hp and b.units.pet2.hp==old_hp,"original hit unchanged; exactly one extra resistance draw, no HP damage or additional turn"):return false
		if expected_resist and out.is_empty():
			if not ck(eb[-1].ice_draught_pct==20 and eb[-1].chance_pct==90 and eb[-1].ice_resist_pct==20,"true source hit + exact independent resisted event"):return false
			var old=a.units.pet2[trap.FROZEN].duplicate(true);b.units.pet2[trap.FROZEN]=old.duplicate(true);b.rng.seed=seed_
			var prior=[];trap.trigger(b,prior,b.traps[tile],b.units.pet2)
			if not ck(prior[-1].get("ice_draught_pct",0)==20 and b.units.pet2[trap.FROZEN]==old,"resisting another real trap does not erase existing freeze"):return false
			out={"seed":seed_,"cell":tile,"chance":row.chance,"cost":row.cost,"without":ea,"with":eb}
		if missed and not out.is_empty():break
	if not ck(missed and not out.is_empty(),"actual native 501224 hit, miss and medicated post-hit result verified"):return false
	audit.mechanism=out;print("ICE_DRAUGHT_SOURCE_PROOF ",JSON.stringify(out));return true
func run():
	root.size=Vector2i(1000,600);var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-ice-draughts-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT),"genuine fresh formal adventure profile"):finish();return
	put(Hatch.OVER,{"seconds":1});put("user://presentation.local.json",{"mode":"fast","fast_ms":240})
	if not ck(await new_adventure() and ui.profile.gold==0 and ui.profile.wins==0 and ui.profile.pets.size()==1,"no gifts or injected assets"):finish();return
	for i in range(1,10):
		var won=false
		for attempt in 3:
			if not click("进入斗法"):break
			won=await auto_win()
			if not click("返回地图"):break
			if won:break
		if not ck(won and ui.profile.gold==72*i and ui.profile.wins==i,"actual ordinary victory "+str(i)):finish();return
	var pg=alchemy_page()
	if not ck(pg!=null and pg.model.recipes.size()==81 and pg.model.verified_herbs.size()==202 and pg.model.resist.items.size()==27,"real source catalog all verified"):finish();return
	var bill=0
	for rid in ["11501","11502","11503","11504","11505","11506","11501","11501","11301"]:
		bill+=pg.model.fee(rid)
		if not await one_recipe(pg,rid,false):finish();return
	if not ck(bill==168 and ui.profile.gold==480 and pg.model.remaining(ui.profile)==0 and ui.profile.inventory.get("1100076",0)==1 and ui.profile.inventory.get("1100071",0)==2 and ui.profile.inventory.get("1100060",0)==1,"all six real recipes consume their predecessor, extra low and old sleep actual fees"):finish();return
	if not ck(close_alchemy() and click("捕兽与出征") and click("孵化所"),"purchase real additional native pet from earned silver"):finish();return
	var cp=page();var hp=cp.hatch_panel
	if not ck(await wait_until(func():return not hp.service.panel_loading and hp.service.quote().ok),"actual source egg catalog"):finish();return
	for i in hp.species_picker.item_count:
		if hp.species_picker.get_item_metadata(i).type_id=="100110":hp.species_picker.select(i);hp.species_picker.item_selected.emit(i);break
	if not ck(hp.service.quote().price==40 and press(hp.buy_btn) and press(hp.confirm_btn) and await wait_until(func():return hp.service.remaining()==0,6000),"actual40 silver paid"):finish();return
	hp.refresh()
	if not ck(press(hp.claim_btn) and cp.picked_pet=="hatched_1" and press(cp.btn_deploy) and ui.profile.gold==440,"actual two true owned pet UIDs, deployed"):finish();return
	audit.bill=bill;audit.earned=ui.profile.wins;audit.gold_after_craft_egg=ui.profile.gold
	print("ICE_DRAUGHTS_EARNED ",ui.profile.wins," silver=",ui.profile.gold)
	var copy=FileAccess.open("user://earned-before-ice-dose.json",FileAccess.WRITE);copy.store_buffer(FileAccess.get_file_as_bytes(SLOT));copy.close()
	if not ck(click("返回探索"),"leave actual hatchery"):finish();return
	# Isolation only for the ensuing long-round expiry test; prior victories
	# and the entire medicine acquisition used expected default balance.
	put("user://rules.local.json",{"guard_factor":0.05})
	if not ck(await reload_host() and click("进入斗法") and ui.sim._v.guard_factor==0.05 and ui.stage.loaded.pet2,"actual new battle in isolated long-duration QA config"):finish();return
	for q in [["1100071","pet1",3],["1100076","pet2",20],["1100060","pet2",3]]:
		if not await dose_group(q[0],q[1],q[2]):finish();return
	var sim=ui.sim
	print("ICE_DRAUGHTS_DOSED ",JSON.stringify(audit))
	if not ck(Resist.bonus_pct(sim.units.pet1,sim.round_no,Resist.ICE)==3 and Resist.bonus_pct(sim.units.pet2,sim.round_no,Resist.ICE)==20 and Resist.bonus_pct(sim.units.pet2,sim.round_no)==3 and Resist.bonus_pct(sim.units.pet1,sim.round_no)==0,"two independent ice resistances and sleep marker on actual target, not shared"):finish();return
	if not probes(sim):finish();return
	if not ck(await any_human_turn(),"next actual human action"):finish();return
	var b=overlay("1100071","pet2");var before=ui.profile.duplicate(true);var frozen=sim.snapshot()
	if not ck(b!=null and b.use_btn.disabled and b.detail.text.contains("更强") and sim.snapshot()==frozen and int(before.inventory["1100071"])==1,"weak ice dose retained"):finish();return
	b.window.hide()
	var due=0
	for r in treated.values():due=maxi(due,int(r.expires))
	var visited=[]
	for _i in 150:
		if sim.round_no>=due:break
		if sim.result!="" or sim.units.pet1.hp<=0 or sim.units.pet2.hp<=0:break
		if not ck(await play_one(),"actual normal defend/enemy action during long round"):finish();return
		if visited.is_empty() or visited[-1]!=sim.round_no:visited.append(sim.round_no)
		for rec in treated.values():
			var want=int(rec.points) if sim.round_no<int(rec.expires) else 0
			if Resist.bonus_pct(sim.units[rec.seat],sim.round_no,rec.group)!=want:
				ck(false,"independent exact expiry "+rec.seat+"/"+rec.group);finish();return
	if not ck(sim.round_no>=due and sim.units.pet1.hp>0 and sim.units.pet2.hp>0 and Compare.same_data(before,ui.profile) and Compare.same_data(before,disk().profile),"real complete combat rounds, all statuses expire without new payment/stat persistence"):finish();return
	for who in ["pet1","pet2"]:
		for g in Resist.GROUPS:
			if not ck(not sim.units[who].has(Resist.unit_key(g)),"actual status erased "+who+"/"+g):finish();return
	audit.rounds=visited;audit.last_expiry=sim.round_no
	if not ck(await auto_win() and ui.profile.wins==10 and ui.profile.gold==512 and click("返回地图") and await reload_host(),"actual normal settlement and cold reopen"):finish();return
	if not ck(click("进入斗法") and ui.sim.units.pet2.source_pet_id=="hatched_1" and ui.profile.inventory.get("1100071",0)==1 and not ui.profile.inventory.has("1100076"),"persistent actual identity/stock"):finish();return
	for u in ui.sim.units.values():
		for g in Resist.GROUPS:
			if not ck(not u.has(Resist.unit_key(g)),"paid effect not carried into new battle "+u.id+"/"+g):finish();return
	audit.final={"gold":ui.profile.gold,"wins":ui.profile.wins};finish()
