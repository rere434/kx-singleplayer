extends "res://tests/native_egg_pack_host.gd"
const DirectWallet=preload("res://game/local_spirit_shop.gd")
const Feed=preload("res://game/pet_feed.gd")
const EXPECT={"10200600":2,"10202040":2,"10403000":2,"10403100":10,"10201800":10,"10200800":5}
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("DIRECT_SPIRIT_EGG_HOST ",JSON.stringify({"passed":passed,"failed":failures,"actual":evidence}));quit(0 if failures.is_empty() else 1)
func choose_direct(w,id:String)->bool:
	for i in w.selection.item_count:
		if w.selection.get_item_metadata(i)==id and not w.selection.is_item_disabled(i):
			w.selection.select(i);w.selection.item_selected.emit(i);w.preview.pressed.emit()
			return not w.quote.is_empty() and w.selection.get_item_icon(i)!=null
	return false
func same(a,b)->bool:return preload("res://quests/bamboo_trial/trial.gd").same_data(a,b)
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME");var seed=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--verified-slot="):seed=a.trim_prefix("--verified-slot=")
	if not ck(home.get_file().begins_with("kx-direct-egg-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(seed) and not FileAccess.file_exists(SLOT),"isolated copy of real earned wallet / 16-pet prior scenario"):done();return
	old=JSON.parse_string(FileAccess.get_file_as_string(seed));var orig=old.profile;var sha=FileAccess.get_sha256(seed)
	var earned=DirectWallet.ledger(orig)
	if not ck(earned.balance==48 and earned.earned==48 and earned.spent==0 and orig.wins==10 and orig.pets.size()==16 and not orig.has(Packs.DIRECT_KEY),"actual prior ten field wins earned spirit, no gifts or existing direct purchase receipts"):done();return
	write_opt("user://rules.local.json",{"initial_xp_curve":"interpreted_source","source_xp_numerator":1,"source_xp_denominator":10000,"reward_xp":2150})
	write_opt(Immortal.LOCAL,{"seconds_per_point":1,"crystals_required":3,"crystal_chance_pct":100})
	write_opt(Hatch.OVER,{"seconds":1})
	var f=FileAccess.open(SLOT,FileAccess.WRITE);f.store_buffer(FileAccess.get_file_as_bytes(seed));f.close()
	if not ck(await start_seed() and click("捕兽与出征") and click("孵化所"),"actual source world enters original incubator"):done();return
	orig=disk().profile.duplicate(true)
	var panel=await hatch_view()
	if not ck(panel!=null and not panel.spirit_btn.disabled,"actual separate dedicated original egg panel entry"):done();return
	panel.spirit_btn.pressed.emit();await process_frame
	var w=panel.direct_popup
	if not ck(is_instance_valid(w) and w.selection.item_count>=6 and EXPECT.keys().all(func(e):return w.model.direct_rows.has(e) and w.model.facts.has(e)),"six original supported purchase rows, no new invented merchandise"):done();return
	# This real original dedicated list is not a fabricated generic mall listing.
	var wallet_source=DirectWallet.new()
	if not ck(wallet_source.prepare(ui.source,false) and Packs.DIRECT_RESERVE.all(func(e):return not wallet_source.goods.has(e)),"independent real EmoneyShop original catalogue has none of the six IDs"):done();return
	var spent=0;var serial=0;var saved_q={}
	for id in Packs.DIRECT_RESERVE:
		var before=disk().profile
		if not ck(choose_direct(w,id) and w.quote.price==EXPECT[id] and w.quote.binding==w.model.direct_rows[id].binding,"actual listed original name/face/dual-table price "+id):done();return
		var q=w.quote.duplicate(true)
		if serial==0:
			w.cancel.pressed.emit();ck(disk().profile==before and w.quote.is_empty(),"actual cancel preserves cash and egg custody")
			if not ck(choose_direct(w,id),"same original egg reselected for purchase"):done();return
			lock_now();w.confirm.pressed.emit();ck(disk().profile==before and same(ui.profile,before),"actual write failure cannot debit spirit or mint held egg");unlock()
			saved_q=q
		w.confirm.pressed.emit();await process_frame;spent+=int(EXPECT[id]);serial+=1
		var cur=disk().profile;var state=cur[DirectWallet.KEY]
		if not ck(cur.inventory[id]==1 and state.balance==48-spent and state.spent==spent and state.count==serial and state.purchase.id==id and state.purchase.price==EXPECT[id] and cur[Packs.DIRECT_KEY].receipts[str(serial)].uid==state.purchase.uid,"one actual shared-wallet debit and dedicated paid receipt "+id):done();return
		ck(cur.gold==orig.gold and cur.pets==orig.pets and cur[Immortal.KEY]==orig[Immortal.KEY],"direct purchase produces only egg inventory, no newborn, silver or immortal change")
	ck(not w.model.purchase_direct(ui.profile,saved_q).ok,"original direct confirmation stale after real spending")
	var six=disk().profile
	if not ck(spent==31 and six[DirectWallet.KEY].balance==17 and six[Packs.DIRECT_KEY].receipts.size()==6 and six[Packs.KEY]==orig[Packs.KEY],"exact total31 of 48 earned, all six independent original paid items, existing 15-hatch history retained"):done();return
	w.close_btn.pressed.emit();await process_frame
	if not ck(click("返回探索") and await reload_world() and click("捕兽与出征") and click("孵化所"),"cold actual direct receipts and stock before hatch"):done();return
	var ids=[];var uids=[]
	for e in Packs.DIRECT_RESERVE:
		panel=await hatch_view()
		if not ck(panel!=null and choose_hatch(panel,e) and panel.face.texture!=null and panel.buy_btn.text=="核对孵化","actual held direct egg visible with real portrait "+e):done();return
		panel.buy_btn.pressed.emit();var q=panel.quote_data.duplicate(true)
		if not ck(q.price==0 and q.count==1 and q.seconds==1,"same already paid original egg, no extra silver"):done();return
		panel.confirm_btn.pressed.emit();await process_frame
		var job=ui.profile.egg_hatch.job.duplicate(true)
		if not ck(not job.is_empty() and job.held and job.paid==0 and not ui.profile.inventory.has(e) and job.pet.type_id==Packs.EGGS[e].type and job.pet.avatar=="monster_"+Packs.expected_look(Packs.EGGS[e].type),"actual exact original held egg consumed "+e):done();return
		var stop=Time.get_ticks_msec()+5000
		while panel.service.remaining()>0 and Time.get_ticks_msec()<stop:await process_frame
		panel.refresh()
		if not ck(not panel.claim_btn.disabled,"real elapsed incubation"):done();return
		panel.claim_btn.pressed.emit();await process_frame
		var pet=ui.profile.pets.get(job.id,{})
		if not ck(not pet.is_empty() and pet.birth6.uid==job.pet.birth6.uid and pet.birth6.uid not in uids and not pet.deployed,"actual original independent UID and reserve "+e):done();return
		ids.append(job.id);uids.append(pet.birth6.uid)
		var pg=scan_view(ui.body,"capture_page")
		ck(not pg.system.deploy_preview(ui.profile,job.id).ok and ui.book.egg_catalog.combat_pet(pet).is_empty(),"no source body/actions, reserve only "+e)
		pg.select_tab(4);await process_frame
	var all_hatched=disk().profile
	if not ck(all_hatched.pets.size()==22 and all_hatched.egg_hatch.serial==21 and Packs.DIRECT_RESERVE.all(func(e):return not all_hatched.inventory.has(e) and all_hatched[Packs.KEY].started.get(e)==1) and all_hatched[DirectWallet.KEY]==six[DirectWallet.KEY] and all_hatched.gold==orig.gold,"six original direct reserve births, no further spirit, silver or older receipt mutation"):done();return
	var pet_pg=scan_view(ui.body,"capture_page");pet_pg.select_tab(2);var key=ids[0]
	for i in pet_pg.pet_picker.item_count:
		if pet_pg.pet_picker.get_item_metadata(i)==key:pet_pg.pet_picker.select(i);pet_pg.pet_picker.item_selected.emit(i);break
	if not ck(pet_pg.picked_pet==key and not pet_pg.feed_button.disabled and ui.profile.pets[key].type_id=="200600","actual held egg hatch of exact cook species, not same-name monster variant"):done();return
	pet_pg.feed_button.pressed.emit();await process_frame
	var feed=pet_pg.feed_popup
	if not ck(is_instance_valid(feed) and feed.key==key and feed.face.texture!=null,"actual selected cook native portrait on feed page"):done();return
	feed.ball_tab.pressed.emit();var cost=int(feed.service.cfg.ball_silver)
	feed.ball_purchase.pressed.emit();feed.confirm.pressed.emit()
	if not ck(disk().profile.gold==orig.gold-cost and disk().profile.inventory.get(Feed.BALL)==1,"ordinary earned silver real original experience-ball purchase"):done();return
	var growth=feed.service.check(ui.profile,key,"feed",Feed.BALL)
	if not ck(growth.ok and growth.growth.level>int(all_hatched.pets[key].level),"actual experience preview with existing source XP curve"):done();return
	feed.ball_feed.pressed.emit();feed.confirm.pressed.emit();await process_frame
	var final=disk().profile;var cook=final.pets[key]
	if not ck(cook.level==growth.growth.level and cook.birth6.uid==uids[0] and cook.birth6==all_hatched.pets[key].birth6 and not cook.deployed and final.gold==orig.gold-cost and final[DirectWallet.KEY]==six[DirectWallet.KEY] and not final.inventory.has(Feed.BALL),"actual fed existing reserve cook levels, not altered UID or extra currency"):done();return
	feed.close();await process_frame
	if not ck(click("返回探索") and await reload_world() and same(ui.profile[Packs.DIRECT_KEY],final[Packs.DIRECT_KEY]) and same(ui.profile[Packs.KEY],final[Packs.KEY]) and same(ui.profile.pets[key],cook) and ui.profile.gold==final.gold and ui.profile[DirectWallet.KEY].balance==17,"cold true direct receipt history and cook individual preserved"):done();return
	ck(FileAccess.get_sha256(seed)==sha,"actual previously earned input slot unchanged")
	evidence={"real_earned_spirit_before":48,"real_spirit_spent":31,"remaining":17,"original_direct_eggs":6,"new_uid_count":uids.size(),"cook_id":key,"cook_type":"200600","cook_uid":uids[0],"cook_level":cook.level,"actual_silver_ball_cost":cost,"all_source_models_absent":true,"final_slot":ProjectSettings.globalize_path(SLOT)}
	done()
