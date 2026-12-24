extends "res://tests/paired_native_gems_host.gd"
const PowerCalc=preload("res://game/local_battle_power.gd")
const Ledger=preload("res://game/equipment_socket_power.gd")
const HIGH_POWER="8001003"
func finish():
	if is_instance_valid(ui):ui.free()
	print("WORN_SOCKET_POWER ",JSON.stringify({"passed":passed,"errors":failures,"evidence":measures}));quit(0 if failures.is_empty() else 1)
func receipt(p)->Dictionary:return Ledger.capture(p,ui.book)
func by_uid(r,uid:int)->Dictionary:
	for x in r.get("rows",[]):
		if x.uid==uid:return x
	return {}
func swap_high(pg,id)->bool:
	if not choose(pg,id) or not pick_original(pg,HIGH_POWER):return false
	pg.select_hole(2)
	var before=int(ui.profile.gold)
	if not perform(pg,pg.gem_button) or pg.replace_button.disabled:return false
	pg.replace_button.pressed.emit()
	if not pg.confirm.visible or pg.confirm.text!="确认销毁旧石并替换" or int(pg.system.pending.quote.cost)!=12:return false
	pg.confirm.pressed.emit();return State.record(ui.profile,id).socket.gem2==HIGH_POWER and int(ui.profile.gold)==before-108
func run():
	var h=OS.get_environment("HOME");root.size=Vector2i(1280,800)
	if not ck(h.get_file().begins_with("kx-worn-power-host-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and FileAccess.file_exists(SLOT),"isolated earned QA save only"):finish();return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):external=arg.trim_prefix("--asset-root=")
	var initial=disk().profile;var ring="140030";var robe="133081";var sword="431121"
	if not ck(((initial.wins==33 and initial.gold==9042) or (initial.wins==35 and initial.gold==9026)) and State.record(initial,ring).uid==7 and Pair.inspect(initial).slots=={"ear":"12"},"prior authentic 33-win working or 35-win worn-out set; real UID7 and UID6 separate"):finish();return
	if not ck(await start_host() and open_bag(),"full source/import, actual saved game host and inventory"):finish();return
	var r0=receipt(ui.profile);print("INITIAL_RECEIPT ",JSON.stringify(r0));var a0=model(ui.profile).units.hero1
	if initial.wins==35:
		if not ck(r0.ok and r0.total==4 and by_uid(r0,2).points==4 and by_uid(r0,3).is_empty() and by_uid(r0,1).is_empty() and State.wear_lost(initial,sword)==1350 and State.wear_lost(initial,robe)==800,"two real source-backed BROKEN pieces count zero, active wrist 2 holes and 2 high bonuses; no charges"):finish();return
		measures={"real_broken_wins":35,"gold":initial.gold,"receipt":r0};finish();return
	if not ck(r0.get("ok",false) and r0.total==10 and r0.other_holes==4 and r0.high_bonuses==4 and r0.weapon_holes==2 and r0.base_gems==0 and by_uid(r0,1).get("points")==3 and by_uid(r0,2).get("points")==4 and by_uid(r0,3).get("points")==3 and by_uid(r0,7).is_empty() and by_uid(r0,6).is_empty(),"correct 4 original high gems plus six actual holes on three physical items; two unworn rings excluded"):finish();return
	var pg=open_socket()
	if not ck(pg!=null and swap_high(pg,sword) and receipt(ui.profile).total==15 and by_uid(receipt(ui.profile),3).points==8 and State.record(ui.profile,sword).socket.gem=="8001004","paid sword UID3: high XP replaced with high power; same 2 holes/high bonus, native base +5, damage stone unchanged"):finish();return
	if not ck(swap_high(pg,robe) and receipt(ui.profile).total==20 and by_uid(receipt(ui.profile),1).points==8 and State.record(ui.profile,robe).socket.gem=="8001013","paid original robe UID1, high mana exchanged for high power (only +5), no duplication of high bonus"):finish();return
	if not ck(swap_high(pg,ring) and receipt(ui.profile).total==20 and by_uid(receipt(ui.profile),7).is_empty() and ui.profile.gold==8718 and click("返回人物背包"),"third actual payment, bag item UID7 not counted yet"):finish();return
	var a1=model(ui.profile).units.hero1
	if not ck(a0.atk==a1.atk and a0.max_hp==a1.max_hp and a0.max_mp>a1.max_mp,"no power-to-damage, retained HP gem, only displaced mana gem loses MP"):finish();return
	var u=bag();u.show_purchase(ring);u.wear.pressed.emit()
	var primary=receipt(ui.profile)
	if not ck(primary.total==28 and by_uid(primary,7).slot=="ring" and by_uid(primary,7).points==8 and by_uid(primary,6).is_empty(),"primary actual UID7 +8, same type reserve UID6 +0"):finish();return
	u.show_purchase(ring);u.clear_wear.pressed.emit();var d=dialog(u,"ring")
	if not ck(receipt(ui.profile).total==20 and actu(d,"marked:"+ring) and Pair.inspect(ui.profile).slots.ring=="7","real unequip and re-equip the same physical ring through secondary UI"):finish();return
	await close_dialog(u)
	var secondary=receipt(ui.profile)
	if not ck(secondary.total==28 and by_uid(secondary,7).slot=="ring_2" and by_uid(secondary,7).points==8 and by_uid(secondary,6).is_empty(),"only secondary UID7 hole2 contributes; no duplicate type-based credit"):finish();return
	var broken=ui.profile.duplicate(true);var m=broken[Pair.KEY].pieces["7"];var limit=State.wear_cap(ui.book.socket_source.row(ring));m.wear=limit;m.mark.wear=limit
	if not ck(limit>0 and not Pair.inspect(broken).is_empty() and receipt(broken).ok and receipt(broken).total==20 and receipt(ui.profile).total==28,"isolated read-only broken-UID boundary loses exactly 8; untouched live slot still 28"):finish();return
	var invalid=ui.profile.duplicate(true);invalid[Pair.KEY].slots.ear="7"
	if not ck(not receipt(invalid).ok and not model(invalid).units.hero1.has(PowerCalc.KEY),"malformed double slot refused; no partial fake score"):finish();return
	var disk_before=disk().profile
	if not ck(click("返回探索") and await reload_host() and click("进入斗法"),"actual cold restart and world-to-battle encounter"):finish();return
	var hero=ui.sim.units.hero1;var committed=hero.get(PowerCalc.KEY,{})
	if not ck(committed.get("gems")==28 and hero.get("socket_recorded_power")==28 and committed.get("socket_components")==secondary and hero.atk==model(disk_before).units.hero1.atk,"cold arena uses frozen exact receipt for four physical equipment UIDs; no hidden damage scaling"):finish();return
	for k in ui.sim.units:
		if k!="hero1" and not ck(not ui.sim.units[k].has(PowerCalc.KEY),"no inherited owner score on "+str(k)):finish();return
	if not ck(await auto_win() and disk().profile.wins==34 and click("返回地图"),"real ordinary win 34 and back to world"):finish();return
	var after=disk().profile
	if not ck(after.gold==8718+int(ui.book.values.reward_gold) and after.local_paired_jewelry_v1.slots.ring=="7" and State.record(after,robe).socket.gem2==HIGH_POWER and State.record(after,sword).socket.gem2==HIGH_POWER and receipt(after).total==28,"cold persisted physical gems, normal silver and true win; no fabricated equipment or reward"):finish();return
	measures={"before":r0,"after":secondary,"spent":324,"wins":after.wins,"gold":after.gold,"with_old_mana_mp":a0.max_mp,"without_old_mana_mp":a1.max_mp,"atk":hero.atk};finish()
