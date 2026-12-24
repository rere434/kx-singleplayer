extends "res://tests/equipment_convert_host.gd"
const Normal=preload("res://game/ordinary_level_forge.gd")
const XpMath=preload("res://game/experience_progression.gd")
func finish():
	if is_instance_valid(ui):ui.free()
	print("ORDINARY_LEVEL_FORGE_HOST ",JSON.stringify({"passed":passed,"errors":failures,"evidence":measures}));quit(0 if failures.is_empty() else 1)
func seed_for(obj,bp:int,success:bool)->int:
	for i in 100:
		obj.rng.seed=i
		if obj.rolled(bp)==success:
			obj.rng.seed=i;return i
	return -1
func try_forge(pg)->bool:
	if pg.upgrade.disabled:return false
	pg.upgrade.pressed.emit()
	if not pg.confirm.visible:return false
	pg.confirm.pressed.emit();return true
func expected_failure(before:Dictionary,id:String,q:Dictionary)->Dictionary:
	var c=before.duplicate(true);var a=c[State.KEY];var old=a.pieces.get(id,{})
	if old.is_empty():old={"uid":int(a.next),"points":0,"rank":0};a.next=int(a.next)+1
	old.wear=int(q.fail_durability.lost);a.pieces[id]=old
	c.level=q.fail_xp.level;c.xp=q.fail_xp.xp
	c.inventory[Normal.MATERIAL]=int(c.inventory[Normal.MATERIAL])-1
	if c.inventory[Normal.MATERIAL]==0:c.inventory.erase(Normal.MATERIAL)
	a[State.SOUL_BASIC_SUPPLY]=int(a.get(State.SOUL_BASIC_SUPPLY,0))-1
	return c
func restore_at_counter(id:String):
	if not click("返回人物背包"):return null
	if not click("装备修理 · 耐久"):return null
	var repair=ui.body.find_child("RepairSmith",true,false)
	if repair==null or not choose(repair,id):return null
	var quote=repair.system.preview(ui.profile,"normal",id)
	if not quote.ok:return null
	var silver=int(ui.profile.gold)
	if not perform(repair,repair.normal_button) or int(ui.profile.gold)!=silver-int(quote.cost) or State.wear_lost(ui.profile,id)!=0 or not click("返回人物背包"):return null
	var forge=open_forge()
	if forge==null or not select_id(forge,id):return null
	forge.regular_button.pressed.emit();return forge
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-normal-forge-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"isolated genuine M56 slot only"):finish();return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):external=arg.trim_prefix("--asset-root=")
	var start=disk().profile;var low="110024";var src="110034";var dest="110044"
	if "--resume-confirmed-success" in OS.get_cmdline_user_args():
		var mark=State.record(start,dest)
		if not ck(start.wins==27 and start.equipped==dest and start.gold==278 and start.xp==90 and mark.uid==4 and mark.dragon.rank==2 and mark.socket.holes==2 and not start.inventory.has(Normal.MATERIAL),"resume already-paid success and previously checked failure; no extra RNG or purchases"):finish();return
		if not ck(await start_host() and click("进入斗法"),"cold actual original Lv73 equipped; real ordinary battle opens"):finish();return
		await finish_battle(src,dest,mark,4);return
	var resume="--resume-paid-low" in OS.get_cmdline_user_args()
	var mark=State.record(start,src if resume else low).duplicate(true)
	if not ck(start.wins==27 and start.gold==(278 if resume else 716) and start.equipped==(src if resume else low) and mark.uid==4 and mark.socket.holes==2 and mark.dragon.rank==2,"exact 27-win actual rich MP charm with two sockets"):finish();return
	if not ck(await start_host() and open_bag(),"real host scan, adventure, equipment bag"):finish();return
	var pg
	if resume:
		pg=open_forge()
		if not ck(pg!=null and pg.system.ordinary.stock(ui.profile)==2 and pg.diagnostics.Equip_UpgradeBG.loaded and pg.diagnostics.Pack_BG.loaded,"exact previously paid two original stones + original Lv53 upgrade; do not repurchase"):finish();return
	else:
		var supply=attach_open()
		if not ck(supply!=null and action(supply,supply.buy_btn) and action(supply,supply.buy_btn) and int(disk().profile.gold)==692 and ui.profile.inventory[Normal.MATERIAL]==2 and click("返回人物背包"),"two original 8003000 from existing same supply ledger for total24 silver"):finish();return
		pg=open_forge()
		if not ck(pg!=null and pg.diagnostics.Equip_UpgradeBG.loaded and pg.diagnostics.Pack_BG.loaded and select_id(pg,low) and pg.system.target(low)==src and not pg.regular_button.visible and try_forge(pg),"existing deterministic lower-level same-grade source→53 before new high path"):finish();return
	var after_low=State.record(disk().profile,src).duplicate(true)
	if not ck(same_native(mark,after_low) and ui.profile.equipped==src and select_id(pg,src) and pg.regular_button.visible and pg.upgrade.disabled,"same genuine UID4 gems, dragon, addition and spirit; no strong stone"):finish();return
	pg.regular_button.pressed.emit();var prior_quote=pg.system.preview(ui.profile,src,true)
	if not ck(not prior_quote.ok and prior_quote.code=="durability" and State.wear_lost(ui.profile,src)>0 and pg.upgrade.disabled,"current worn-in real UID4 cannot roll or pay before ordinary repair"):finish();return
	pg=restore_at_counter(src)
	if not ck(pg!=null,"original normal repair really paid; UID4 is full before ordinary forging"):finish();return
	mark=State.record(ui.profile,src).duplicate(true)
	var o=pg.system.ordinary;var before=disk().profile;var q=pg.system.preview(ui.profile,src,true)
	if not ck(q.ok and q.chance_bp==4500 and o.chance("weapon")==4000 and q.fail_xp.requested==4 and q.fail_xp.accepted==4 and pg.upgrade.disabled==false and q.dest==dest,"actual source-backed 45% nonweapon vs 40% weapon; source graphic, local 0.05×80 preview4"):finish();return
	pg.upgrade.pressed.emit();pg.cancel.pressed.emit()
	if not ck(same_native(before,disk().profile) and o.stock(ui.profile)==2,"open and cancel do not roll, spend or gain XP"):finish();return
	pg.upgrade.pressed.emit();var tok=pg.token;var writer=pg.persist_profile;pg.persist_profile=func(_c):return {"ok":false}
	var fail_seed=seed_for(o,4500,false);pg.confirm.pressed.emit();pg.persist_profile=writer
	if not ck(fail_seed>=0 and same_native(disk().profile,before) and same_native(ui.profile,before) and not pg.system.commit(ui.profile,tok,writer).ok,"a failing atomic writer cannot spend or train; quote consumed even on failed save"):finish();return
	o.rng.seed=fail_seed
	if not ck(try_forge(pg) and pg.status.text.contains("锻造失败") and o.stock(ui.profile)==1 and ui.profile.equipped==src,"natural production-rate failure spends one regular stone; same equipped UID"):finish();return
	var failed=disk().profile
	if not ck(same_native(expected_failure(before,src,q),failed) and State.wear_lost(failed,src)==q.fail_durability.before-q.fail_durability.after and int(failed.xp)==int(before.xp)+4,"cold disk exact all-fields diff only XP, this UID wear and real shared stone counts (no daily ball/extra item/strong-stone/win)"):finish();return
	if not ck(not pg.system.preview(ui.profile,src,true).ok and pg.upgrade.disabled and pg.system.ordinary.stock(ui.profile)==1,"failed half-durable original cannot be retried without repairing, keeps stone"):finish();return
	pg=restore_at_counter(src)
	if not ck(pg!=null and same_native(mark,State.record(ui.profile,src)),"same UID paid repair, both gems/soul and original maximum restored; no effects borrowed"):finish();return
	o=pg.system.ordinary
	var win_seed=seed_for(o,4500,true)
	if not ck(win_seed>=0 and try_forge(pg) and pg.latest==dest and o.stock(ui.profile)==0 and not ui.profile.inventory.has(src) and ui.profile.equipped==dest and same_native(State.record(disk().profile,dest),mark),"real 45% successful roll uses second shared stone; target genuine Lv73 and UID4 intact"):finish();return
	if not ck(click("返回人物背包") and click("返回探索") and await reload_host() and ui.profile.equipped==dest and click("进入斗法"),"cold reload actual new gear starts battle"):finish();return
	await finish_battle(src,dest,mark,int(failed.xp)-int(before.xp))
func finish_battle(src:String,dest:String,mark:Dictionary,earned:int):
	# Prepare player-owned equipment sources first, exactly as the existing
	# cold game scene does; a pre-cold projection lacks the freshly loaded book.
	var real=ui.sim.units.hero1;var calc=model(ui.profile).units.hero1
	var prior=ui.profile.duplicate(true);prior.inventory.erase(dest);prior.inventory[src]=1;prior.equipped=src
	prior[State.KEY].pieces[src]=prior[State.KEY].pieces[dest];prior[State.KEY].pieces.erase(dest)
	var old_calc=model(prior).units.hero1
	print("M57_BATTLE ",JSON.stringify({"live":[real.max_hp,real.max_mp,real.def,real.spd],"calc":[calc.max_hp,calc.max_mp,calc.def,calc.spd],"previous_mp":old_calc.max_mp,"wins":ui.profile.wins}))
	if not ck(real.max_mp==calc.max_mp and real.max_hp==calc.max_hp and real.spd==calc.spd and real.def==calc.def and real.max_mp>old_calc.max_mp and ui.profile.wins==27,"real battle compared to same cold book; original tier raises mana with same UID"):finish();return
	var mana=int(real.max_mp)
	if not ck(await auto_win() and click("返回地图") and int(disk().profile.wins)==28 and State.record(disk().profile,dest).uid==4,"28th real win returns and keeps physical investment"):finish();return
	measures={"from":src,"to":dest,"uid":mark.uid,"accepted_xp":earned,"normal_stones_used":2,"native_nonweapon_bp":4500,"native_weapon_bp":4000,"actual_wins":ui.profile.wins,"hero_mp":mana,"previous_same_uid_mp":old_calc.max_mp,"source_ledger":State.SOUL_BASIC_SUPPLY}
	finish()
