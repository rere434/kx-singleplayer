extends "res://tests/direct_spirit_egg_host.gd"
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("OFFER_AUDIT_HOST ",JSON.stringify({"passed":passed,"errors":failures,"details":evidence}));quit(0 if failures.is_empty() else 1)
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME");var seed=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--verified-slot="):seed=a.trim_prefix("--verified-slot=")
	if not ck(home.get_file().begins_with("kx-offer-audit-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(seed) and not FileAccess.file_exists(SLOT),"isolated copy of an ordinary played save"):done();return
	var srcsha=FileAccess.get_sha256(seed);var p=JSON.parse_string(FileAccess.get_file_as_string(seed)).profile
	if not ck(p.pets.size()==18 and p.wins==10 and DirectWallet.ledger(p).balance==43 and p[Packs.DIRECT_KEY].receipts.size()==2,"actual played 43 spirit + two prior paid/hatched eggs"):done();return
	write_opt("user://rules.local.json",{"initial_xp_curve":"interpreted_source","source_xp_numerator":1,"source_xp_denominator":10000,"reward_xp":2150})
	write_opt(Immortal.LOCAL,{"seconds_per_point":1,"crystals_required":3,"crystal_chance_pct":100});write_opt(Hatch.OVER,{"seconds":1})
	var f=FileAccess.open(SLOT,FileAccess.WRITE);f.store_buffer(FileAccess.get_file_as_bytes(seed));f.close()
	if not ck(await start_seed() and click("捕兽与出征") and click("孵化所"),"ordinary world/real hatch navigation"):done();return
	var panel=await hatch_view()
	if not ck(panel!=null and not panel.spirit_btn.disabled,"actual dedicated window available"):done();return
	panel.spirit_btn.pressed.emit();await process_frame
	var store=panel.direct_popup;var open=store.find_child("EggOfferCheck",true,false)
	if not ck(is_instance_valid(open) and open.visible,"read-only link in same game shop"):done();return
	var hash_start=FileAccess.get_sha256(SLOT);open.pressed.emit();await process_frame
	var w=store.audit_popup;var stop=Time.get_ticks_msec()+120000
	while is_instance_valid(w) and not w.ready_report and w.t!=null and Time.get_ticks_msec()<stop:await process_frame
	if not ck(w.ready_report and w.ids.size()==118 and w.status.text.contains("48"),"real loaded 118/48 and searchable in-game"):done();return
	w.filter.select(8);w.filter.item_selected.emit(8)
	if not ck(w.ids.size()==3 and "10211900" in w.ids,"three restricted originals included as locked, not hidden"):done();return
	w.query.text="圣姑";w.query.text_changed.emit(w.query.text)
	if not ck(w.ids==["10211900"] and w.info.text.contains("真实头像：已解码") and w.info.text.contains("uAmountLimit=1") and w.info.text.contains("1–268"),"real original face and HP + explicit unresolved rule visible"):done();return
	w.query.text="";w.query.text_changed.emit("");w.filter.select(6);w.filter.item_selected.emit(6)
	if not ck(w.ids.size()==2 and "10100910" in w.ids and "10402300" in w.ids,"two price discrepancies independently inspectable"):done();return
	w.query.text="步兵龟";w.query.text_changed.emit(w.query.text)
	if not ck(w.info.text.contains("原专用购蛋价：3") and w.info.text.contains("物品表灵石价：2") and w.info.text.contains("无可信外观，不猜"),"conflicting original 3/2, not price selection or absent falsely claimed"):done();return
	w.filter.select(0);w.filter.item_selected.emit(0);w.query.text="10100800";w.query.text_changed.emit(w.query.text)
	if not ck(w.ids.size()==1 and w.info.text.contains("红刀蛋") and w.info.text.contains("1.c3") and w.info.text.contains("520.c3") and w.inspect.disabled,"real partial-source reserve: missing actual body and casts listed"):done();return
	w.query.text="海狮";w.query.text_changed.emit(w.query.text)
	if not ck("10100110" in w.ids and not w.inspect.disabled and w.info.text.contains("九个文件在盘"),"no claim until selected actual verification"):done();return
	w.inspect.pressed.emit();stop=Time.get_ticks_msec()+90000
	while w.t!=null and Time.get_ticks_msec()<stop:await process_frame
	if not ck(w.audit.checked_visual.get("10100110")=="verified" and w.info.text.contains("已实际解析"),"actual original sea lion C3/DDS/seven actions independently parsed"):done();return
	if not ck(FileAccess.get_sha256(SLOT)==hash_start and DirectWallet.ledger(disk().profile).balance==43 and disk().profile.pets.size()==18 and FileAccess.get_sha256(seed)==srcsha,"entire new panel left save bytes, currency, pets and prior source unchanged"):done();return
	evidence={"catalogue":118,"approved":48,"amount_flag":3,"price_conflicts":2,"resolved_visual":"monster_400","real_spirit_before_after":[43,43],"private_slot_unchanged":true};done()
