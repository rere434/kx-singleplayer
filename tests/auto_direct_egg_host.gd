extends "res://tests/direct_spirit_egg_host.gd"
const Admission=preload("res://game/direct_egg_sources.gd")
const NEW={"10100300":["卜卜","100300",2],"10100800":["红刀","100800",3]}
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("AUTO_DIRECT_HOST ",JSON.stringify({"passed":passed,"failed":failures,"actual":evidence}));quit(0 if failures.is_empty() else 1)
func run():
	root.size=Vector2i(1280,800);var seed=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--verified-slot="):seed=a.trim_prefix("--verified-slot=")
	var home=OS.get_environment("HOME")
	if not ck(home.get_file().begins_with("kx-auto-direct-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(seed) and not FileAccess.file_exists(SLOT),"isolated real ten-win check"):done();return
	var checksum=FileAccess.get_sha256(seed);var initial=JSON.parse_string(FileAccess.get_file_as_string(seed)).profile
	if not ck(initial.wins==10 and initial.pets.size()==16 and DirectWallet.ledger(initial).balance==48 and not initial.has(Packs.DIRECT_KEY),"48 actually earned spirit in unmodified prior play, no direct stock"):done();return
	write_opt("user://rules.local.json",{"initial_xp_curve":"interpreted_source","source_xp_numerator":1,"source_xp_denominator":10000,"reward_xp":2150})
	write_opt(Immortal.LOCAL,{"seconds_per_point":1,"crystals_required":3,"crystal_chance_pct":100});write_opt(Hatch.OVER,{"seconds":1})
	var f=FileAccess.open(SLOT,FileAccess.WRITE);f.store_buffer(FileAccess.get_file_as_bytes(seed));f.close()
	if not ck(await start_seed() and click("捕兽与出征") and click("孵化所"),"actual world→incubator"):done();return
	var page=await hatch_view();page.spirit_btn.pressed.emit();await process_frame
	var w=page.direct_popup
	if not ck(is_instance_valid(w) and w.selection.item_count==31 and w.model.direct_rows.size()==31,"31 validated actual local purchases exposed"):done();return
	var balance=48;var out=[]
	for e in NEW:
		if not ck(not Packs.EGGS.has(e) and choose_direct(w,e) and w.quote.price==NEW[e][2] and w.model.facts[e].name==NEW[e][0],"not static: original row, price, name and image "+e):done();return
		w.confirm.pressed.emit();await process_frame;balance-=int(NEW[e][2])
		if not ck(disk().profile.inventory.get(e)==1 and DirectWallet.ledger(disk().profile).balance==balance,"actual paid inventory credited once "+e):done();return
	w.close_btn.pressed.emit();await process_frame
	if not ck(click("返回探索") and click("幻兽与装备") and click("装备与战利品"),"ordinary equipment bag"):done();return
	var bag=null
	for node in ui.body.find_children("*","VBoxContainer",true,false):
		if node.has_method("_set_model"):bag=node;break
	if not ck(bag!=null,"bag initialized"):done();return
	for e in NEW:
		bag.show_purchase(e)
		if not ck(bag.selected==e and bag.owned.has(e) and bag.detail.text.contains(NEW[e][0]+"蛋") and bag.wear.disabled and bag.clear_wear.disabled,"actual original-named held bag entry is not an equippable or quick-use "+e):done();return
	if not ck(await reload_world() and click("捕兽与出征") and click("孵化所"),"cold reload real paid eggs"):done();return
	var first=true
	for e in NEW:
		page=await hatch_view()
		if not ck(page!=null and choose_hatch(page,e) and page.face.texture!=null and page.buy_btn.text=="核对孵化","exact held new variant in incubator "+e):done();return
		page.buy_btn.pressed.emit()
		if not ck(page.quote_data.get("price")==0 and page.quote_data.get("count")==1,"paid stock must not charge silver "+e):done();return
		page.confirm_btn.pressed.emit();await process_frame
		var job=ui.profile.egg_hatch.job.duplicate(true)
		if not ck(not job.is_empty() and job.get("held")==true and job.pet.type_id==NEW[e][1] and not ui.profile.inventory.has(e),"stock consumed into own typed birth "+e):done();return
		if first:
			first=false;write_opt(Admission.OVER,{"mode":"reviewed_only"})
			if not ck(click("返回探索") and await reload_world() and same(ui.profile.egg_hatch.job,job) and click("捕兽与出征") and click("孵化所"),"same saved in-flight individual reopens under stricter purchasing policy"):done();return
			page=await hatch_view();page.spirit_btn.pressed.emit();await process_frame;w=page.direct_popup
			if not ck(not choose_direct(w,e) and choose_direct(w,"10200600"),"narrower policy stops only new automatic sales, existing reviewed option remains selectable"):done();return
			w.cancel.pressed.emit();w.close_btn.pressed.emit();await process_frame
		var stop=Time.get_ticks_msec()+7000
		while page.service.remaining()>0 and Time.get_ticks_msec()<stop:await process_frame
		page.refresh()
		if not ck(not page.claim_btn.disabled,"original held individual collectible "+e):done();return
		page.claim_btn.pressed.emit();await process_frame
		var pet=disk().profile.pets.get(job.id,{})
		if not ck(not pet.is_empty() and pet.birth6.uid==job.pet.birth6.uid and pet.type_id==NEW[e][1] and not pet.deployed,"same source-resolved actual reserve, no forced field deployment "+e):done();return
		out.append({"id":job.id,"uid":pet.birth6.uid,"species":pet.type_id,"name":pet.name,"actor_ready":not ui.book.egg_catalog.combat_pet(pet).is_empty()})
		if out.size()<2:scan_view(ui.body,"capture_page").select_tab(4);await process_frame
	var last=disk().profile
	if not ck(last.pets.size()==18 and last.gold==initial.gold and DirectWallet.ledger(last).balance==43 and last.wins==10 and last[Packs.DIRECT_KEY].receipts.size()==2,"2 genuine dynamic species, total 5 earned spirit, no silver and no invented wins"):done();return
	if not ck(click("返回探索") and await reload_world() and out.all(func(row):return ui.profile.pets[row.id].birth6.uid==row.uid) and FileAccess.get_sha256(seed)==checksum,"cold full roster preserves both original identities, seed untouched"):done();return
	evidence={"menu_count":31,"real_earned":48,"real_spent":5,"remaining":43,"silver_change":0,"animals":out};done()
