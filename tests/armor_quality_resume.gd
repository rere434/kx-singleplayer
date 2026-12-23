extends "res://tests/armor_quality_host.gd"
## Optional recovery of the real M38 test's exact earned checkpoint after runner interruption.
## Only operate on an isolated copy of that test home, never a user's saved game.
func finish():
	if is_instance_valid(ui):ui.free()
	print("ARMOR_QUALITY_RESUME ",JSON.stringify({"passed":passed,"errors":failures,"evidence":measures}));quit(0 if failures.is_empty() else 1)
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-armor-quality-resume-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"strict isolated test home copy"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	var saved=disk().get("profile",{});var original={"robe":"131000","boots":"181000","belt":"161000"};var ids={"robe":"131001","boots":"181001","belt":"161000"}
	var phase2=int(saved.get("wins",0))==17 and int(saved.get("gold",0))==530 and saved.get("armor_worn_v1",{})=={"robe":"131002","boots":"181001","belt":"161001"} and not saved.get("inventory",{}).has("8003013")
	if phase2:ids={"robe":"131002","boots":"181001","belt":"161001"}
	if not ck(saved.get("created_role",{}).get("name")=="雾山" and int(saved.get("level",0))==20 and (phase2 or (int(saved.get("wins",0))==16 and int(saved.get("gold",0))==512 and saved.get("armor_worn_v1",{})==ids and int(saved.inventory.get("8003013",0))==1)) and int(saved.inventory.get("131000",0))==1,"recover precise real earned interrupted checkpoint only"):finish();return
	if not ck(await start_host() and open_bag(),"cold browser-independent host enters actual earned save"):finish();return
	var records={}
	for slot in ids:records[slot]=State.record(disk().profile,ids[slot]).duplicate(true)
	if not ck(records.robe.uid==1 and records.boots.uid==2 and records.belt.uid==3 and records.robe.socket.gem=="8001013" and records.robe.socket.gem2=="8001020" and records.boots.socket.gem=="8001016" and records.belt.socket.gem=="8001019" and int(records.robe.wear)==(160 if phase2 else 150) and int(records.boots.wear)==(150 if phase2 else 140) and int(records.belt.wear)==(150 if phase2 else 140),"exact four originally earned stones, all independent UIDs and loss"):finish();return
	var grade1=[];var old=""
	if phase2:
		# Prior process had already committed the second real quality stone.
		# Validate every physical field from the persisted receipt, do not replay the purchase.
		var grade_ref=ui.profile.duplicate(true);grade_ref.armor_worn_v1.robe="131001";grade_ref.inventory.erase("131002");grade_ref.inventory["131001"]=1
		grade_ref[State.KEY].pieces.erase("131002");grade_ref[State.KEY].pieces["131001"]=records.robe.duplicate(true)
		var observed=model(grade_ref).units.hero1;var white=white_model(original)
		grade1=[observed.def,observed.spd]
		if not ck(observed.def>white.def and observed.spd>white.spd and same_marker(State.record(ui.profile,"131002"),records.robe) and not ui.profile.inventory.has("8003013"),"confirmed second grade from actual persisted prior receipt; no redo"):finish();return
	else:
		var before=white_model(original)
		var q=open_smith()
		if not ck(q!=null and q.system.facts.armor_grade.items.size()==200 and q.system.facts.armor_grade.edges.size()==160 and q.system.facts.edges.size()==68 and q.art.diagnostics.Equip_MendBG.loaded and q.art.diagnostics.Pack_BG.loaded,"actual original grade window, all rows verified"):finish();return
		if not ck(choose(q,"161000") and not q.mend_btn.disabled,"pending third stone remains genuinely purchased before interruption"):finish();return
		q.mend_btn.pressed.emit();q.confirm.pressed.emit();ids.belt="161001"
		if not ck(q.chosen==ids.belt and same_marker(State.record(disk().profile,ids.belt),records.belt) and ui.book.armor.worn(ui.profile,"belt")==ids.belt and not disk().profile.inventory.has("8003013"),"resume only remaining real belt grade; no double purchase"):finish();return
		if not ck(click("返回人物背包") and select_bag(ids.robe) and bag().detail.text.contains("品质1") and bag().detail.text.contains("生命上限 +500") and bag().detail.text.contains("法力上限 +400") and click("返回探索") and click("进入斗法"),"all three grade1 actually worn and enter ordinary battle"):finish();return
		var upgraded=ui.sim.units.hero1
		grade1=[upgraded.def,upgraded.spd]
		if not ck(upgraded.max_hp==before.max_hp and upgraded.max_mp==before.max_mp and upgraded.def>before.def and upgraded.spd>before.spd and await auto_win() and click("返回地图") and open_bag(),"actual quality boosts original defense and speed without changing four stones"):finish();return
		q=open_smith();old=ids.robe;var high="131002";var prior=State.record(ui.profile,old).duplicate(true)
		if not ck(quality(q,old,high) and same_marker(State.record(disk().profile,high),prior) and click("返回人物背包"),"second real robe grade retains same uid, both holes and wear"):finish();return
		ids.robe=high
	var f=open_forge()
	if not ck(f!=null and f.system.armor_graded_routes.size()==120 and f.system.graded_routes.size()==44,"actual 120 new same-grade level routes and original accessory routes"):finish();return
	var destinations={};var white_targets={}
	for slot in ids:
		old=ids[slot];var dest=str(int(old)+10);destinations[slot]=dest;white_targets[slot]=str(int(original[slot])+10);var rec=State.record(ui.profile,old).duplicate(true)
		if not ck(select_id(f,old) and f.system.target(old)==dest and not f.upgrade.disabled,"same grade actual level eligibility "+slot):finish();return
		var cash=int(ui.profile.gold);var fee=int(f.system.fee(old));f.upgrade.pressed.emit();f.confirm.pressed.emit()
		if not ck(f.latest==dest and same_marker(State.record(disk().profile,dest),rec) and ui.book.armor.worn(ui.profile,slot)==dest and int(ui.profile.gold)==cash-fee,"actual same-grade next level, exact physical state "+slot):finish();return
	if not ck(click("返回人物背包") and select_bag(destinations.robe) and bag().detail.text.contains("品质2") and click("返回探索") and await reload_host() and click("进入斗法"),"cold restart real next-level battle"):finish();return
	var cold=ui.sim.units.hero1;var base=stripped();var white=white_model(white_targets)
	if not ck(cold.max_hp==base.max_hp+500 and cold.max_mp==base.max_mp+650 and cold.spd==base.spd+50 and cold.def>white.def and cold.spd>white.spd,"cold all four exact stone effects and high grade actual base stats"):finish();return
	measures={"recovered_previous_16_wins":true,"uid":{"robe":records.robe.uid,"shoe":records.boots.uid,"belt":records.belt.uid},"destinations":destinations,"worn_grade1":grade1,"white_reference":[white.def,white.spd],"cold":[cold.max_hp,cold.max_mp,cold.spd,cold.def],"wins":ui.profile.wins,"grade_rows":200,"grade_edges":160,"level_grade_edges":120}
	if not ck(await auto_win() and click("返回地图") and open_bag() and click("服装商 · 门派衣服"),"actual final victory and reopen own shop with high grade worn"):finish();return
	var s=merchant()
	ck(s!=null and s.shelf_ids().size()==4 and s.system.ids.size()==24 and not s.system.items.has(destinations.robe) and s.system.armor.worn(ui.profile,"robe")==destinations.robe and not s.resale.preview(ui.profile,destinations.robe,1).ok,"original white shelves only and higher grade guarded")
	finish()
