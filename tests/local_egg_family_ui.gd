extends "res://tests/family_hatch_host.gd"
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("FAMILY_CATALOG_UI ",JSON.stringify({"passed":passed,"errors":failures,"actual":evidence}));quit(0 if failures.is_empty() else 1)
func run():
	root.size=Vector2i(1280,800);var seed="";var cat=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--verified-slot="):seed=a.trim_prefix("--verified-slot=")
		if a.begins_with("--codex="):cat=a.trim_prefix("--codex=")
	var home=OS.get_environment("HOME")
	if not ck(home.get_file().begins_with("kx-egg-family-ui-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(seed) and FileAccess.file_exists(cat) and not FileAccess.file_exists(SLOT),"fresh home; genuine M62 held-egg archive + original imported codex"):done();return
	var orig=FileAccess.get_sha256(seed);var ch=FileAccess.get_sha256(cat);var book="user://kx_codex/catalog.json";DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(book).get_base_dir())
	var f=FileAccess.open(book,FileAccess.WRITE);f.store_buffer(FileAccess.get_file_as_bytes(cat));f.close()
	f=FileAccess.open(SLOT,FileAccess.WRITE);f.store_buffer(FileAccess.get_file_as_bytes(seed));f.close()
	write_opt("user://rules.local.json",{"initial_xp_curve":"interpreted_source","source_xp_numerator":1,"source_xp_denominator":10000,"reward_xp":2150});write_opt(Immortal.LOCAL,{"seconds_per_point":1,"crystals_required":3,"crystal_chance_pct":100})
	if not ck(await start_seed() and DirectWallet.ledger(ui.profile).balance==34 and ui.profile.pets.size()==18 and ui.profile.inventory.get(KNIFE)==2 and click("捕兽与出征") and click("孵化所"),"natural real 5670 world from actual earned save, 18 pets and coin retained"):done();return
	var p=await hatch_view()
	if not ck(p!=null and not p.spirit_btn.disabled,"actual existing incubator in past play"):done();return
	p.spirit_btn.pressed.emit();await process_frame
	var store=p.direct_popup;var audit=store.find_child("EggOfferCheck",true,false);var kept=FileAccess.get_sha256(SLOT);audit.pressed.emit();await process_frame
	var w=store.audit_popup;var stop=Time.get_ticks_msec()+120000
	while is_instance_valid(w) and not w.ready_report and w.t!=null and Time.get_ticks_msec()<stop:await process_frame
	if not ck(w.ready_report and w.ids.size()==118 and w.families.catalog.valid,"real complete shop catalog joins a private 124-PID book inside game"):done();return
	w.filter.select(15);w.filter.item_selected.emit(15)
	var family_count=w.ids.size();var reviewed=JSON.parse_string(FileAccess.get_file_as_string("res://rules/reviewed_dedicated_egg_links.json")).rows
	ck(family_count>=46 and reviewed.keys().all(func(e):return e in w.ids),"original verified family results plus all 16 reviewed identities under family filter")
	w.query.text="卜卜";w.query.text_changed.emit(w.query.text)
	ck(w.ids==[BOBO] and w.info.text.contains("海洋系 · 宝典PID 41") and w.info.text.contains("12项"),"Bubu family, official PID, provenance visible to player")
	w.query.text="";w.filter.select(16);w.filter.item_selected.emit(16)
	var unbound_count=w.ids.size()
	ck(unbound_count==118-family_count,"remaining unbound original offers visible and not lumped in as absent")
	w.query.text="魔灯";w.query.text_changed.emit(w.query.text)
	ck(w.ids==["10100700"] and w.info.text.contains("12项与原出生数值不一致") and w.info.text.contains("原专用购蛋价：2"),"source distinguishes conflicting agility fields from genuine purchase price")
	w.query.text="圣姑";w.query.text_changed.emit(w.query.text)
	ck(w.ids==["10211900"] and w.info.text.contains("并孵分系：未核") and w.info.text.contains("uAmountLimit=1"),"true item restriction not bypassed by official book")
	w.queue_free();store.queue_free();await process_frame
	var win=await open_family()
	ck(win!=null and pick(win,WATER,KNIFE) and win.source_line.tooltip_text.contains("本机宝典唯一同名") and win.hub.state(ui.profile).slots["海洋系:0"].pet.name=="红刀","existing paid occupant preserved and receipt-proven family is visible at actual hatch input")
	ck(FileAccess.get_sha256(SLOT)==kept and FileAccess.get_sha256(seed)==orig and FileAccess.get_sha256(cat)==ch,"UI review and old occupant changed no real seed/book/new save")
	evidence={"catalog":118,"family_verified":family_count,"unbound":unbound_count,"balance":34,"old_held":2,"old_occupant":"红刀"};done()
