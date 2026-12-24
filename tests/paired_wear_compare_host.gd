extends "res://tests/paired_same_type_donor_host.gd"
func finish():
	if is_instance_valid(ui):ui.free()
	print("PAIRED_WEAR_COMPARE_HOST ",JSON.stringify({"checks":passed,"errors":failures,"actual":measures}));quit(0 if failures.is_empty() else 1)
func run():
	var h=OS.get_environment("HOME");root.size=Vector2i(1280,800)
	if not ck(h.get_file().begins_with("kx-paired-compare-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and FileAccess.file_exists(SLOT),"isolated genuine 31-win owner copy only"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	var id="150030";var k="12";var seed=disk().profile
	if not ck(int(seed.wins)==31 and int(State.record(seed,id).uid)==14 and int(Pair.inspect(seed).pieces[k].mark.rank)==14 and await start_host() and open_bag() and select_bag(id),"actual M72 survivors: UID14 +13 in normal slot, UID12 +14 resting"):finish();return
	var u=bag();var saved=FileAccess.get_file_as_bytes(SLOT);var p=ui.profile.duplicate(true)
	if not ck(u.compare_button.visible,"primary inventory item exposes optional real-stat comparison"):finish();return
	u.compare_button.pressed.emit();var n=u.last_comparison
	if not ck(n.get("ok",false) and n.before.size()==5 and n.after.size()==5 and int(n.after[0])<int(n.before[0]) and u.compare_panel.dialog_text.contains("+13套装件数 1 → 0") and FileAccess.get_file_as_bytes(SLOT)==saved and ui.profile==p,"read-only primary +13 removal quotes the actual five stats and a lost set row"):finish();return
	u.compare_panel.confirmed.emit();await process_frame;await process_frame
	u.clear_wear.pressed.emit()
	if not ck(stats(model(ui.profile).units.hero1)==n.after and State.record(disk().profile,id).uid==14 and ui.profile.gold==p.gold,"real subsequent primary removal exactly matches all five quoted stats without moving the marked UID"):finish();return
	u.wear.pressed.emit()
	if not ck(stats(model(ui.profile).units.hero1)==n.before,"real re-equip restores exact former five numbers"):finish();return
	var d=dialog(u,"ear");var key="wear:"+k;saved=FileAccess.get_file_as_bytes(SLOT);p=ui.profile.duplicate(true)
	if not ck(d.actions.has(key),"real resting +14 physical piece available"):finish();return
	d.actions[key].pressed.emit()
	if not ck(d.pending.ok and d.inspect_btn.visible,"preview option only after selecting an actual physical move"):finish();return
	d.check.custom_action.emit(&"compare");var v=d.last_comparison
	if not ck(v.get("ok",false) and v.before==n.before and v.after!=v.before and d.check.dialog_text.contains("+13套装件数 1 → 2") and d.check.dialog_text.contains("+14套装件数 0 → 1") and FileAccess.get_file_as_bytes(SLOT)==saved and ui.profile==p,"read-only second-slot +14 shows both real set thresholds and no mutations"):finish();return
	d.check.canceled.emit();d.check.hide()
	if not ck(FileAccess.get_file_as_bytes(SLOT)==saved and not Pair.inspect(ui.profile).slots.has("ear"),"canceling the compared move leaves actual slot empty"):finish();return
	if not ck(actu(d,key) and stats(model(ui.profile).units.hero1)==v.after and int(disk().profile.gold)==int(p.gold),"actual same physical UID worn produces exactly all five predicted stats"):finish();return
	await close_dialog(u)
	if not ck(click("返回探索") and await reload_host() and click("进入斗法") and stats(ui.sim.units.hero1)==v.after and ui.sim.units.hero1.high_add_set_proof[13].count==2 and ui.sim.units.hero1.high_add_set_proof[14].count==1 and await auto_win() and click("返回地图") and disk().profile.wins==32,"cold real ordinary fight confirms quoted numbers and two set tiers; actual 32nd victory"):finish();return
	measures={"wins":32,"primary_remove":n.delta,"equipped_before":v.before,"equipped_after":v.after,"offhand_add":v.delta,"before_uid":14,"offhand_uid":12};finish()
