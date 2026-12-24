extends "res://tests/pet_feed_host.gd"
const Course=preload("res://game/pet_master_course.gd")
const Master=preload("res://game/pet_master.gd")
var where="boot";var facts={};var w;var seed="";var seedsha=""
func done():
	if where!="complete" and failures.is_empty():failures.append("early:"+where)
	if is_instance_valid(ui):ui.free();ui=null
	print("PET_MASTER_COURSE_HOST ",JSON.stringify({"passed":passed,"failed":failures,"stage":where,"facts":facts}));quit(0 if failures.is_empty() else 1)
func boot()->bool:
	if is_instance_valid(ui):ui.free();ui=null;await process_frame
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui)
	var t=Time.get_ticks_msec();var log_at=t+15000
	while Time.get_ticks_msec()-t<360000:
		if ui.scanning==null and not ui.scan_result.is_empty():break
		if Time.get_ticks_msec()>log_at:
			print("CARE_SOURCE_WAIT ",ui.scan_job.progress().stage if ui.scanning!=null else "start");log_at+=30000
		await process_frame
	print("CARE_SOURCE ",JSON.stringify({"ms":Time.get_ticks_msec()-t,"status":ui.scan_result.get("status",""),"ok":ui.scan_result.get("ok",false),"screen":ui.screen,"why":ui.store_error}))
	return ui.scanning==null and ui.scan_result.get("ok",false)
func get_course():
	if not equipment() or not press(ui.body.find_child("BreederOpen",true,false)) or not press(ui.body.find_child("PetMasterTab",true,false)):return null
	var pg=ui.body.find_child("PetMasterPage",true,false);if pg==null or not press(pg.find_child("HanyunziCourseOpen",true,false)):return null
	return pg.get_node_or_null("HanyunziCare")
func next_click()->bool:
	if not press(w.next_) or not w.conf.visible:return false
	w.conf.confirmed.emit();w.conf.hide();return true
func to_world()->bool:
	w.dismiss();var pg=ui.body.find_child("PetMasterPage",true,false);if pg==null:return false
	pg.back_requested.emit();return click("返回人物装备") and click("返回探索")
func policy(on:bool):
	var f=FileAccess.open(Course.OVER,FileAccess.WRITE);f.store_string(JSON.stringify({"allow_local_course":on}));f.close()
func run():
	root.size=Vector2i(1280,750);var h=OS.get_environment("HOME");for a in OS.get_cmdline_user_args():
		if a.begins_with("--verified-slot="):seed=a.trim_prefix("--verified-slot=")
	if not ck(h.get_file().begins_with("kx-hanyunzi-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and not FileAccess.file_exists(SLOT) and FileAccess.file_exists(seed),"isolated test; genuine old source required"):done();return
	seedsha=FileAccess.get_sha256(seed);var f=FileAccess.open(SLOT,FileAccess.WRITE);f.store_buffer(FileAccess.get_file_as_bytes(seed));f.close()
	f=FileAccess.open("user://rules.local.json",FileAccess.WRITE);f.store_string(JSON.stringify({"initial_xp_curve":"interpreted_source","source_xp_numerator":1,"source_xp_denominator":10000,"reward_xp":2150}));f.close()
	var started=await boot();facts.boot={"scan_ok":ui.scan_result.get("ok",false),"screen":ui.screen,"error":ui.store_error,"root_supplied":not ui.source.is_empty()};if not ck(started and ui.screen=="world","true host with original sources; no grants"):done();return
	var old=ui.profile.duplicate(true);var sha0=FileAccess.get_sha256(SLOT)
	if not ck(old.level>=20 and old.gold>=48 and old.inventory.get(Course.CRYSTAL,0)==0 and not old.has(Master.KEY) and not old.has(Course.KEY),"eligible adventurer, earned silver, no staged crystal or career"):done();return
	where="default";w=get_course()
	if not ck(w!=null and w.api.source_ok and w.api.rows.size()==6 and w.api.anchors.get("npc_id")==0 and w.next_.disabled and FileAccess.get_sha256(SLOT)==sha0,"six original rows and two source coordinates, sample not faked as field quest; default is read only"):done();return
	policy(true);w.refresh();if not ck(not w.next_.disabled and press(w.next_) and w.conf.visible,"intentional local opt in opens confirmation"):done();return
	w.conf.canceled.emit();w.conf.hide();if not ck(FileAccess.get_sha256(SLOT)==sha0 and not ui.profile.has(Course.KEY),"cancel never issues bear item"):done();return
	where="wash/train"
	for i in range(1,4):
		if not ck(next_click() and Course.record(ui.profile).held==Course.IDS[i] and Course.record(ui.profile).paid==0 and ui.profile.pets==old.pets and not ui.profile.has(Master.KEY),"distinct unrewarded issued item state "+str(i)):done();return
	if not ck(w.next_.disabled and not w.api.quote(ui.profile,"second").ok,"out of order or empty hands cannot feed"):done();return
	if not ck(to_world() and click("捕兽与出征"),"leave and obtain two actual crystals by normal existing buy"):done();return
	var pg=pet_page();var bag=open_feed(pg,"starter")
	if not ck(bag!=null and buy(bag) and buy(bag) and int(ui.profile.gold)==int(old.gold)-48,"two real inventory crystals for 48 previously earned silver in existing shop"):done();return
	bag.close();await process_frame
	if not ck(click("返回探索"),"continue purchased course materials"):done();return
	w=get_course();if not ck(w!=null and w.api.data(ui.profile).stock==2 and not w.next_.disabled,"same task and inventory after navigation"):done();return
	where="consume"
	var before_first=FileAccess.get_sha256(SLOT);if not ck(press(w.next_) and w.conf.visible,"first paid confirmation"):done();return
	var lk=ProjectSettings.globalize_path(SLOT)+".writing";if not ck(DirAccess.make_dir_absolute(lk)==OK,"controlled write-lock"):done();return
	w.conf.confirmed.emit();w.conf.hide();DirAccess.remove_absolute(lk)
	if not ck(FileAccess.get_sha256(SLOT)==before_first and Course.record(ui.profile).paid==0 and ui.profile.inventory[Course.CRYSTAL]==2,"write refusal preserves both crystals, exact course item and bytes"):done();return
	if not ck(next_click() and ui.profile.inventory[Course.CRYSTAL]==1 and Course.record(ui.profile).held=="2012599" and Course.record(ui.profile).paid==1,"first true crystal creates hungry item only"):done();return
	var uid=Course.record(ui.profile).uid;var once=FileAccess.get_sha256(SLOT)
	if not ck(not w.api.commit(ui.profile,-1,func(_n):return {"ok":true}).ok and FileAccess.get_sha256(SLOT)==once,"never replay first consumed crystal"):done();return
	if not ck(to_world() and await boot() and ui.screen=="world" and Course.record(ui.profile).uid==uid and Course.record(ui.profile).paid==1,"cold continuation retains precisely one paid, original held UID"):done();return
	w=get_course();if not ck(w!=null and next_click() and not ui.profile.inventory.has(Course.CRYSTAL) and Course.record(ui.profile).held=="2012608" and Course.record(ui.profile).paid==2,"second true crystal, original fed item, exhausted real stock"):done();return
	where="handoff"
	if not ck(next_click() and Course.record(ui.profile).phase==6 and Course.record(ui.profile).held=="" and w.next_.disabled,"return escrow item and close one course"):done();return
	if not ck(not ui.profile.has(Master.KEY) and ui.profile.pets==old.pets and ui.profile.inventory==old.inventory and ui.profile.xp==old.xp and ui.profile.gold==old.gold-48 and ui.profile.wins==old.wins,"no career granted, ordinary pet unchanged and no XP/loot/repeated payment"):done();return
	if not ck(Compare.same_data(disk().profile,ui.profile) and FileAccess.get_sha256(seed)==seedsha,"verified source unchanged and save contains genuine same bear course"):done();return
	facts={"original_stages":["2012596","2012597","2012598","2012599","2012608"],"stage_escrow_uid":uid,"spent_crystals":2,"spent_earned_silver":48,"held_pet_awarded":false,"granted_job":false,"original_map_file":w.api.goal_map}
	where="complete";done()
