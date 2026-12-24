extends "res://tests/native_egg_pack_host.gd"
const OFF="2014804"
const FISH="10101000"
const Job=preload("res://game/pet_offices.gd")
const Feed=preload("res://game/pet_feed.gd")
const PAY="local_immortal_office_pack_purchases"
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("OFFICER_EGG_PACK_HOST ",JSON.stringify({"passed":passed,"failed":failures,"actual":evidence}));quit(0 if failures.is_empty() else 1)
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME");var seed=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--verified-slot="):seed=a.trim_prefix("--verified-slot=")
	if not ck(home.get_file().begins_with("kx-officer-egg-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(seed) and not FileAccess.file_exists(SLOT),"independent copy of actual third paid pack"):done();return
	old=JSON.parse_string(FileAccess.get_file_as_string(seed));var orig=old.profile;var seed_sha=FileAccess.get_sha256(seed)
	if not ck(orig.inventory.get(OFF)==1 and orig.get(PAY,{}).get("count")==1 and orig.pets.size()==16 and orig.egg_hatch.serial==15 and orig[Packs.KEY].started.get(E5)==5 and orig[Packs.KEY].started.get(E10)==10,"real purchased third pack, previous two packs' 15 births actually retained"):done();return
	write_opt("user://rules.local.json",{"initial_xp_curve":"interpreted_source","source_xp_numerator":1,"source_xp_denominator":10000,"reward_xp":2150})
	write_opt(Immortal.LOCAL,{"seconds_per_point":1,"crystals_required":3,"crystal_chance_pct":100})
	write_opt(Hatch.OVER,{"seconds":1})
	var f=FileAccess.open(SLOT,FileAccess.WRITE);f.store_buffer(FileAccess.get_file_as_bytes(seed));f.close()
	if not ck(await start_seed(),"ordinary real saved world"):done();return
	orig=disk().profile.duplicate(true)
	var model=Packs.source(ui.source,ui.growth.initials,true)
	if not ck(model.pack_rows.size()==3 and (Packs.OFFICE_CHOICES+Packs.NATIVE_CHOICES).all(func(e):return model.facts.has(e)) and Packs.choices(OFF).size()==15 and Packs.choices(P5).size()==6 and not model.ledger(ui.profile).is_empty() and Immortal.purchased(ui.profile,ui.source,OFF)==1,"three original pack rows, 21 actual source facts, old actual paid counts still conserved"):done();return
	ck(not model.quote(ui.profile,OFF,E5).ok and FISH not in Packs.choices(P5),"cross-package species not authorized")
	if not ck(await bag_open(OFF),"actual backpack right-click original 30-pack"):done();return
	var w=current_bag().egg_popup
	if not ck(w.selection.item_count==15 and choose_egg(w,FISH) and w.quote.qty==30 and w.selection.get_item_icon(w.selection.get_selected_items()[0])!=null,"actual original 15 options; select one fish with its original portrait"):done();return
	var q=w.quote.duplicate(true);lock_now();w.confirm.pressed.emit()
	ck(disk().profile==orig and preload("res://quests/bamboo_trial/trial.gd").same_data(ui.profile,orig),"failed write preserves third paid pack and original 15 individuals");unlock()
	w.confirm.pressed.emit();await process_frame
	var opened=disk().profile
	if not ck(opened.inventory.get(FISH)==30 and not opened.inventory.has(OFF) and opened.pets==orig.pets and opened[Immortal.KEY]==orig[Immortal.KEY] and opened.gold==orig.gold and not model.opened(ui.profile,q).ok,"open exactly 30 same original eggs with no extra charge, stale confirmation rejected"):done();return
	ck(opened[Packs.KEY].opened[OFF][FISH]==1 and opened[Packs.KEY].opened[P5][E5]==1 and opened[Packs.KEY].opened[P10][E10]==1,"third actual receipt uses same open ledger without migration")
	if not ck(click("返回探索") and await reload_world() and click("捕兽与出征") and click("孵化所"),"cold actual bag contents and ordinary incubator"):done();return
	var roster_cap=int(scan_view(ui.body,"capture_page").system.carry_view(ui.profile).limit)
	var need=roster_cap-orig.pets.size();var keys=[];var uids=[]
	if not ck(need==8,"actual 24-pet roster has 8 remaining slots, stock 30 can exist before actual incubation"):done();return
	for i in need:
		var panel=await hatch_view()
		if not ck(panel!=null and choose_hatch(panel,FISH) and panel.face.texture!=null and panel.species_picker.item_count>1,"real held officer original face visible "+str(i+1)):done();return
		var occurrences=0
		for r in panel.species_picker.item_count:
			if panel.species_picker.get_item_metadata(r).egg==FISH:occurrences+=1
		if not ck(occurrences==1,"same-species silver/held candidate not duplicated"):done();return
		panel.buy_btn.pressed.emit()
		var quote=panel.quote_data.duplicate(true)
		if not ck(quote.price==0 and quote.count==30-i and quote.seconds==1,"actual one egg consumed only; no second silver cost "+str(i+1)):done();return
		panel.confirm_btn.pressed.emit();await process_frame
		var job=ui.profile.egg_hatch.job.duplicate(true)
		if not ck(not job.is_empty() and job.held and job.pet.type_id=="101000" and job.pet.avatar=="monster_478" and job.pet.birth6.acquired.native_held and int(ui.profile.inventory[FISH])==29-i and ui.profile.gold==orig.gold,"real source-bound start "+str(i+1)):done();return
		var stamp=Time.get_ticks_msec()+5000
		while panel.service.remaining()>0 and Time.get_ticks_msec()<stamp:await process_frame
		panel.refresh()
		if not ck(not panel.claim_btn.disabled,"real ready to collect"):done();return
		panel.claim_btn.pressed.emit();await process_frame
		var pet=ui.profile.pets.get(job.id,{})
		if not ck(not pet.is_empty() and pet.birth6.uid==job.pet.birth6.uid and pet.birth6.uid not in uids and not pet.deployed,"new true reserve fish, independent UID"):done();return
		keys.append(job.id);uids.append(pet.birth6.uid)
		var capture=scan_view(ui.body,"capture_page")
		ck(not capture.system.deploy_preview(ui.profile,job.id).ok and ui.book.egg_catalog.combat_pet(pet).is_empty(),"original 478 body/7 actions absent; no fake battle pet")
		capture.select_tab(4);await process_frame
	var full=await hatch_view();choose_hatch(full,FISH)
	var fullq=full.service.quote();var before_full=disk().profile
	if not ck(not fullq.ok and fullq.code=="full" and full.buy_btn.disabled and not full.service.buy(0,1).ok and preload("res://quests/bamboo_trial/trial.gd").same_data(ui.profile,before_full) and ui.profile.inventory[FISH]==22 and ui.profile.pets.size()==24,"capacity guard actual slot, 22 held eggs preserved with no added gold"):done();return
	var pg=scan_view(ui.body,"capture_page");pg.select_tab(2);var key=keys[0]
	for i in pg.pet_picker.item_count:
		if pg.pet_picker.get_item_metadata(i)==key:pg.pet_picker.select(i);pg.pet_picker.item_selected.emit(i);break
	if not ck(pg.picked_pet==key and ui.book.pet_offices.candidate(ui.profile,"102",key).is_empty() and not pg.feed_button.disabled,"untrained real same fish not yet eligible for officer, actual feed available"):done();return
	pg.feed_button.pressed.emit();await process_frame
	var feeder=pg.feed_popup
	if not ck(is_instance_valid(feeder) and feeder.key==key and feeder.face.texture!=null,"actual owned fish feed window with original portrait"):done();return
	feeder.ball_tab.pressed.emit()
	var cost=int(feeder.service.cfg.ball_silver);var before_feed=disk().profile;var ball=Feed.BALL
	if not ck(not feeder.ball_purchase.disabled and feeder.service.ball_row.get("id")==ball,"source original 8003030 through already supported actual procurement"):done();return
	feeder.ball_purchase.pressed.emit();feeder.confirm.pressed.emit()
	if not ck(disk().profile.gold==before_feed.gold-cost and disk().profile.inventory[ball]==int(before_feed.inventory.get(ball,0))+1,"one paid original experience ball from actually earned silver"):done();return
	var growth=feeder.service.check(ui.profile,key,"feed",ball)
	if not ck(growth.ok and growth.growth.level>=25 and not feeder.ball_feed.disabled,"real existing source curve and actual ball yield Lv25+ without editing saved XP"):done();return
	feeder.ball_feed.pressed.emit();feeder.confirm.pressed.emit();await process_frame
	var after_feed=disk().profile;var grown=after_feed.pets[key]
	if not ck(grown.level==growth.growth.level and grown.birth6.uid==uids[0] and grown.birth6==JSON.parse_string(JSON.stringify(before_feed.pets[key].birth6)) and after_feed.gold==before_feed.gold-cost and int(after_feed.inventory.get(ball,0))==int(before_feed.inventory.get(ball,0)) and after_feed.xp==before_feed.xp and keys.slice(1).all(func(id):return after_feed.pets[id]==before_feed.pets[id]),"actual one item consumed, same individual grew, other units and owner XP untouched"):done();return
	feeder.close();await process_frame
	if not ck(click("返回探索") and click("幻兽官职"),"actual HUD officer entry"):done();return
	var office=ui.body.find_child("PetOffices",true,false)
	if not ck(office!=null and not office.role_buttons["102"].disabled,"real source ward-general option"):done();return
	office.role_buttons["102"].pressed.emit()
	if not ck(office.pick_buttons.has(key) and office.service.candidate(ui.profile,"102",key).uid==uids[0],"actual same source reserve is now eligible, no body substitution"):done();return
	office.pick_buttons[key].pressed.emit();lock_now();office.confirm.pressed.emit()
	ck(disk().profile==after_feed,"actual failed officer write no hidden role award");unlock()
	office.pick_buttons[key].pressed.emit();office.confirm.pressed.emit()
	var final=disk().profile;var officer=final[Job.KEY].roles["102"]
	if not ck(officer.uid==uids[0] and officer.key==key and final.inventory[FISH]==22 and final.gold==orig.gold-cost and final.pets[key].deployed==false,"actual appointment of the unique paid-package-grown fish, no extra pet or currency"):done();return
	if not ck(click("返回地图") and await reload_world() and ui.profile[Job.KEY]==final[Job.KEY] and ui.profile[Packs.KEY]==final[Packs.KEY] and ui.profile.pets[key].birth6.uid==uids[0] and ui.profile.inventory[FISH]==22,"cold paid pack identity, 22 stock and officer retain"):done();return
	if not ck(click("进入斗法"),"actual ordinary combat after appointment"):done();return
	var hero=ui.sim.units.hero1;var bonus=hero.get("local_pet_office",{});var actual=int(bonus.get("resist_pct",0))
	if not ck(actual>0 and bonus.parts.any(func(r):return r.role=="102" and r.uid==uids[0]) and not ui.sim.units.hero2.has("local_pet_office") and not ui.sim.units.values().any(func(u):return u.get("source_pet_id","")==key),"actual ordinary owner resistance from genuine reservist officer; no phantom combat actor"):done();return
	ck(FileAccess.get_sha256(seed)==seed_sha,"actual paid input slot untouched")
	evidence={"paid_egg_stock":30,"new_births":8,"remaining_egg_stock":22,"real_roster_cap":24,"officer_type":"101000","officer_uid":uids[0],"level_after_real_ball":grown.level,"silver_ball_cost":cost,"actual_resist_pct":actual,"coins_after_purchase":final[Immortal.KEY].balance,"actual_final_slot":ProjectSettings.globalize_path(SLOT),"old_15_eggs_retained":true}
	done()
