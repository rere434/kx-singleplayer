extends "res://tests/fusion_grass_host.gd"
const Rating=preload("res://game/local_cultivation_rating.gd")
const Custody=preload("res://game/mature_egg_custody.gd")
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("LOCAL_CULTIVATION_HOST ",JSON.stringify({"passed":passed,"failed":failures,"actual":evidence}));quit(0 if failures.is_empty() else 1)
func open_rating(key:String):
	var a=altar_main(key)
	if a==null or not btn(a.find_child("CultivationEntry",true,false)):return null
	await process_frame
	return a.get_node_or_null("PetCultivationWindow")
func run():
	root.size=Vector2i(1280,800)
	var home=OS.get_environment("HOME");var seed="";var class_seed="";var source="";var extra=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--verified-slot="):seed=a.trim_prefix("--verified-slot=")
		elif a.begins_with("--class-slot="):class_seed=a.trim_prefix("--class-slot=")
		elif a.begins_with("--source="):source=a.trim_prefix("--source=")
		elif a.begins_with("--supplement="):extra=a.trim_prefix("--supplement=")
	if not ck(home.get_file().begins_with("kx-cultivation-proof-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT) and FileAccess.file_exists(seed),"isolated previous true paid-grass slot"):done();return
	var old_raw=FileAccess.get_sha256(seed);var old=JSON.parse_string(FileAccess.get_file_as_string(seed)).profile
	var class_raw=FileAccess.get_sha256(class_seed);var old_class=JSON.parse_string(FileAccess.get_file_as_string(class_seed)).profile
	var key="hatched_10";var uid=old.pets[key].birth6.uid;var raw_star=old.pets[key].total_stars
	if not ck(old.pets[key].fusion_daily.used==5 and old.inventory[Grass.REAL]==1 and not old.has(Rating.KEY) and old.pets[key].fusion_practice>=50,"real existing five prior confirmations, one held original grass, no new assessment history"):done();return
	write_opt("user://connection.json",{"root":source,"supplement":extra})
	write_opt("user://rules.local.json",{"initial_xp_curve":"interpreted_source","source_xp_numerator":1,"source_xp_denominator":10000,"reward_xp":2150})
	var f=FileAccess.open(SLOT,FileAccess.WRITE);f.store_buffer(FileAccess.get_file_as_bytes(seed));f.close()
	if not ck(await start_seed(),"actual normal formal avatar and source-roster cold startup"):done();return
	var before=disk().profile;var w=await open_rating(key)
	if not ck(w!=null and w.visible and w.enroll_btn.disabled and not w.model.view(ui.profile,key).enabled and not before.has(Rating.KEY),"real opt-in page visible disabled by default"):done();return
	var q=w.model.view(ui.profile,key)
	ck(q.ok and q.confirmations==0 and q.score<=35000 and q.fusion_score==0,"old five fusion scalar not retrocredited")
	var c=w.model.view(old_class,key)
	ck(c.ok and c.class_record.recorded and c.class_record.values["2"]==100 and c.class_score==208 and c.confirmations==0,"real completed 100-point paid old classroom, independent 208 score")
	var j=w.model.view(ui.profile,"starter")
	ck(j.ok and j.battle_record.recorded and j.battle_record.wins==10 and j.battle_record.earned==680 and j.battle_score==1000,"true starter ten wins/680 journal XP; minimum of both targets, not profile wins")
	w.queue_free();await process_frame
	write_opt(Rating.LOCAL,{"enabled":true})
	w=await open_rating(key)
	if not ck(w!=null and not w.enroll_btn.disabled and btn(w.enroll_btn) and w.confirm.visible,"enabled independent UID enrollment requires explicit confirmation"):done();return
	w.confirm.hide();await process_frame
	ck(disk().profile==before and not ui.profile.has(Rating.KEY),"enter/cancel enrollment never writes")
	var lock=ProjectSettings.globalize_path(SLOT)+".writing"
	if not ck(btn(w.enroll_btn) and DirAccess.make_dir_absolute(lock)==OK,"lock independent enrollment actual save"):done();return
	w.confirm.confirmed.emit();w.confirm.hide();await process_frame;DirAccess.remove_absolute(lock)
	ck(disk().profile==before and not ui.profile.has(Rating.KEY),"locked enrollment changes nothing")
	if not ck(btn(w.enroll_btn),"actual enrollment retry"):done();return
	w.confirm.confirmed.emit();w.confirm.hide();await process_frame
	var enrolled=disk().profile;var rec=Rating.ledger(enrolled).get("data",{}).get("records",{}).get(uid,{})
	if not ck(not rec.is_empty() and rec.receipts.is_empty() and rec.policy.fusion_points==200 and enrolled.pets==before.pets and enrolled.inventory==before.inventory and enrolled.gold==before.gold and enrolled.xp==before.xp,"actual enrollment freezes true UID policy only, no ordinary stars or rewards"):done();return
	w.queue_free();await process_frame
	var donor=""
	for k in ["hatched_6","hatched_7"]:
		if ui.growth.fusion_preview(ui.profile,key,k,"",true).ok:donor=k;break
	if donor=="":done();return
	var aux=enrolled.pets[donor].birth6.uid
	var a=select_pair(key,donor);var preview=ui.growth.fusion_preview(ui.profile,key,donor,"",true)
	if not ck(a!=null and preview.ok and preview.grass_cost==1 and preview.will_consume,"actual next original paid confirmation; real eligible donor"):done();return
	if not ck(click("幻化") and DirAccess.make_dir_absolute(lock)==OK,"block actual paid fusion write"):done();return
	click("确认消耗副宠并幻化");await process_frame;DirAccess.remove_absolute(lock)
	ck(disk().profile==enrolled and ui.profile.pets.has(donor) and ui.profile.inventory[Grass.REAL]==1,"failed CAS leaves donor, grass, score and original state")
	if not ck(click("幻化") and click("确认消耗副宠并幻化"),"real next CAS fusion with independent score"):done();return
	await process_frame
	var after=disk().profile;var whole=Rating.ledger(after)
	if not ck(not whole.is_empty() and whole.data.records[uid].receipts.size()==1 and not after.pets.has(donor) and not after.inventory.has(Grass.REAL) and after.pets[key].birth6.uid==uid and after.pets[key].total_stars==raw_star and after.pets[key].fusion_daily.used==6 and after.pets[key].fusion_practice==enrolled.pets[key].fusion_practice+10,"true sixth paid consumes one original grass plus donor; original ordinary stars and UID unchanged"):done();return
	var receipt=whole.data.records[uid].receipts[0]
	ck(receipt.aux.size()==1 and receipt.aux[0].uid==aux and receipt.grass==1 and receipt.real_grass==1 and receipt.ordinal==6,"source identity, unique consumed UID and actual cost sealed once")
	var bad=after.duplicate(true);bad[Rating.KEY].records[uid].receipts[0].real_grass=0
	ck(Rating.ledger(bad).is_empty(),"tampered cost/seal fails")
	var dup=after.duplicate(true);var rr=receipt.duplicate(true);rr.seq=2;rr.ordinal=7;rr.seal=Rating.receipt_seal(uid,rec.fp,rr);dup[Rating.KEY].records[uid].receipts.append(rr)
	ck(Rating.ledger(dup).is_empty(),"same actual donor cannot count twice even with matching seal")
	write_opt(Rating.LOCAL,{"enabled":true,"fusion_points":999})
	w=await open_rating(key)
	q=w.model.view(ui.profile,key)
	ck(q.ok and q.enrolled and q.confirmations==1 and q.fusion_score==200 and q.policy.fusion_points==200 and q.original_stars==raw_star,"changed config does not recompute old UID receipts")
	w.queue_free();await process_frame
	write_opt(Rating.LOCAL,{"enabled":false})
	w=await open_rating(key)
	q=w.model.view(ui.profile,key)
	ck(q.ok and not q.enabled and q.enrolled and q.fusion_score==200 and w.enroll_btn.disabled,"disabled mode keeps historical read-only index")
	w.queue_free();await process_frame
	if not ck(click("返回探索") and await reload_world(),"actual cold restart of full player state"):done();return
	w=await open_rating(key);q=w.model.view(ui.profile,key)
	ck(q.ok and q.confirmations==1 and q.fusion_score==200 and q.original_stars==raw_star and Rating.ledger(disk().profile).data.records[uid].receipts[0]==receipt,"cold exact independent receipt, no new original gate")
	ck(FileAccess.get_sha256(seed)==old_raw and FileAccess.get_sha256(class_seed)==class_raw,"both genuine original seed files remained byte-identical")
	evidence={"slot":ProjectSettings.globalize_path(SLOT),"new_receipts":1,"new_fusion_score":200,"previous_legacy_confirmations":5,"original_star":raw_star,"grass_consumed":1,"class_source_score":208,"battle_source_score":1000}
	done()
