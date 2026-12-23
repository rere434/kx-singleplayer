extends "res://tests/natural_fusion_host.gd"
## True fresh default adventure, actual two captures and all normal training.
## No mutation of a pet, birth RNG, levels, items, game clock or reward result.
const Star=preload("res://game/local_star_assessment.gd")
var assessments=[]
var chosen_main=""
var spent=0
func finish():
	if is_instance_valid(ui):ui.free();ui=null
	print("LOCAL_STAR_HOST "+JSON.stringify({"passed":passed,"failed":failures,"elapsed_ms":Time.get_ticks_msec()-started,"routes":route,"assessments":assessments,"observed":measures}));quit(0 if failures.is_empty() else 1)
func resulting(main:Dictionary,donor:Dictionary)->Dictionary:
	var r=ui.growth.initials.preview(main,[donor],ui.book.values)
	if not r.ok:return {}
	return ui.growth.star_policy.offer(ui.profile,main,ui.growth.initials.inspect(main),r.after,true)
func select_donor(altar,id:String)->bool:
	for b in altar.find_children("*","Button",true,false):
		if b.get_meta("pet_id","")==id and b.text.begins_with("选择 ") and b.is_visible_in_tree() and not b.disabled:b.pressed.emit();return true
	return false
func expected_slots(n:int)->int:return 1 if n<15 else (2 if n<30 else 4)
func assessment_from_altar(main:String,donor:String,first:bool)->bool:
	if not click("幻兽与装备"):return false
	var altar=ui.body.get_child(0)
	if not ck(altar.focus==main and select_donor(altar,donor) and altar.chosen==[donor],"actual trained main and exact reserve donor selected by UI"):return false
	var before=disk().profile;var bytes=FileAccess.get_file_as_bytes(SLOT)
	var old=Star.effective(before.pets[main])
	var quoted=ui.growth.fusion_preview(ui.profile,main,donor,"",true)
	if not ck(quoted.ok and quoted.local_star.write and quoted.local_star.delta>0 and quoted.slots==expected_slots(old),"valid preview before scoring uses prior slot/grass thresholds"):return false
	if first:
		if not ck(not altar.star_opt and not Star.mode_enabled(ui.profile) and not ui.profile.pets[main].has(Star.RECORD) and not ui.growth.fusion_preview(ui.profile,main,donor).local_star.write,"first actual altar is visibly opt-in, default disabled"):return false
		if not ck(click("启用单机初值评星（可选）") and altar.star_opt and click("停用本次单机初值评星") and not altar.star_opt and click("启用单机初值评星（可选）") and FileAccess.get_file_as_bytes(SLOT)==bytes and before==disk().profile,"toggle on/off/on alone never writes or awards stars"):return false
		if not ck(click("幻化") and click("取消") and FileAccess.get_file_as_bytes(SLOT)==bytes and not Star.mode_enabled(ui.profile),"cancel opt-in positive offer does not save"):return false
		if not ck(click("幻化"),"arm actual fusion confirmation"):return false
		ui.block_save=true;var rejected=click("确认消耗副宠并幻化");ui.block_save=false
		if not ck(rejected and FileAccess.get_file_as_bytes(SLOT)==bytes and not Star.mode_enabled(ui.profile) and ui.profile.pets.has(donor) and not ui.profile.pets[main].has(Star.RECORD),"failed actual persistence rolls back donor, initial change, score and mode"):return false
	else:
		if not ck(altar.star_opt and Star.mode_enabled(ui.profile),"previous explicitly saved opt-in retained on real altar"):return false
	if not ck(click("幻化") and click("确认消耗副宠并幻化"),"actual positive normal fusion confirmation"):return false
	var p=disk().profile;var row=p.pets[main];var confirmed=Star.saved(row);var r=quoted.local_star
	if not ck(confirmed.score==r.after.score and Star.effective(row)==r.next_effective and row.total_stars==before.pets[main].total_stars and row.birth6.uid==before.pets[main].birth6.uid and row.birth6.born==before.pets[main].birth6.born and row.level==before.pets[main].level and not p.pets.has(donor) and Star.mode_enabled(p),"atomically preserves old ordinary stars, birth UID and level while only confirmed local score/donor changes"):return false
	var next=ui.growth.fusion_preview(ui.profile,main,[])
	if not ck(next.slots==expected_slots(Star.effective(row)) and p.fusion_grass==before.fusion_grass-quoted.grass_cost,"new slot capacity appears only in next transaction; grass exactly prior quote"):return false
	assessments.append({"main":main,"donor":donor,"ordinary":row.total_stars,"born":r.born.score,"prior_assessment":r.previous.get("score",null),"before_estimate":r.current.score,"after_score":confirmed.score,"gain":r.delta,"previous_slots":quoted.slots,"next_slots":next.slots,"local_stars":confirmed.stars,"current":row.birth6.current})
	spent+=1
	if not ck(click("返回探索") and await reload_host() and Star.mode_enabled(ui.profile) and Star.saved(ui.profile.pets[main]).score==confirmed.score and not ui.profile.pets.has(donor) and click("幻兽与装备") and ui.growth.fusion_preview(ui.profile,main,[]).slots==next.slots,"actual scene cold read keeps exactly prior score, consumption and next-slot gate"):return false
	altar=ui.body.get_child(0);var stable=FileAccess.get_file_as_bytes(SLOT)
	if not ck(altar.star_opt and click("停用本次单机初值评星") and not altar.star_opt and Star.effective(ui.profile.pets[main])==confirmed.stars and click("启用单机初值评星（可选）") and FileAccess.get_file_as_bytes(SLOT)==stable,"cold toggle never grants or removes confirmed score"):return false
	return click("返回探索")
func run():
	started=Time.get_ticks_msec();root.size=Vector2i(1280,800)
	var home=OS.get_environment("HOME")
	if not ck(home.get_file().begins_with("kx-star-adventure-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not Disk.slot_artifacts(SLOT),"fresh private adventure"):finish();return
	if not ck(await launch_adventure() and NativeRole.opening_mode(ui.profile)=="adventure" and ui.profile.pets.size()==1 and not Star.mode_enabled(ui.profile),"real default named adventure, no opt-in or preset pets"):finish();return
	var first=await field_capture()
	if not ck(first!="" and released(first,true),"captured real firecloud via actual bamboo location and released into battle"):finish();return
	subject_ids=[first]
	var second=await capture_second()
	if not ck(second!="" and released(second,true,true),"captured separate real same-kind foe of regular combat, real remaining foe defeated"):finish();return
	subject_ids=[first,second]
	# Ordinary player choice: compare both actual directions and choose the stronger result
	# from these exact two already acquired individuals, never reroll.
	var a=resulting(ui.profile.pets[first],ui.profile.pets[second]);var b=resulting(ui.profile.pets[second],ui.profile.pets[first])
	if not ck(not a.is_empty() and not b.is_empty() and (a.write or b.write),"at least one true quality improvement from independent individuals"):finish();return
	var main=first;var donor=second
	if not a.write or (b.write and b.after.score>a.after.score):main=second;donor=first
	chosen_main=main
	measures["pair"]={first:ui.profile.pets[first].birth6.born.duplicate(),second:ui.profile.pets[second].birth6.born.duplicate()}
	if not ck(choose_map("bamboo"),"normal original bamboo combat"):finish();return
	var n=0
	while int(ui.profile.pets[main].level)<30 and n<36:
		if not ck(click("进入斗法") and ui.stage.loaded.pet1 and ui.stage.loaded.pet2,"both real acquired source avatars in arena "+str(n+1)):finish();return
		if not await learn_win("同养 "+str(n+1),true):finish();return
		n+=1
	if not ck(int(ui.profile.pets[main].level)>=30 and int(ui.profile.pets[donor].level)>=20 and click("捕兽与出征") and click("出征"),"only real ordinary victories satisfy fusion min levels"):finish();return
	var page=cap_page()
	if not ck(pick_pet(page,donor) and click("召回到储备") and click("返回探索"),"recall exact eligible same-kind donor; no gifted training pet"):finish();return
	measures["first_win_count"]=int(ui.profile.wins)
	if not await assessment_from_altar(main,donor,true):finish();return
	subject_ids=[main]
	# If this random pair was below the two-slot gate, continue normal capture and only
	# fuse independently acquired donors with a positive quality improvement. No retrying
	# births or artificial daily resets. Stop at the actual daily/free boundary.
	var attempts=0
	while Star.effective(ui.profile.pets[main])<15 and spent<5 and attempts<10:
		attempts+=1
		var fresh=await capture_second()
		if not ck(fresh!="" and released(fresh,false),"next exact independent same-kind captured Lv20, reserve not gifted"):finish();return
		var quote=ui.growth.fusion_preview(ui.profile,main,fresh,"",true)
		if not quote.ok or not quote.local_star.write:continue
		if not await assessment_from_altar(main,fresh,false):finish();return
	measures["real_two_slots_achieved"]=Star.effective(ui.profile.pets[main])>=15
	measures["extra_acquired"]=attempts;measures["normal_wins"]=int(ui.profile.wins)
	if not ck(not ui.profile.pets.has("feed1") and ui.profile.fusion_grass==0 and ui.profile.pets.starter.deployed==false and ui.profile.pets[main].total_stars==0,"unrelated original stars/pet, no demo pet or grass throughout"):finish();return
	if not ck(choose_map("bamboo") and click("进入斗法"),"normal battle after assessment, no unproved spell granted"):finish();return
	var u=ui.sim.units.get("pet1",{}) if ui.sim.units.get("pet1",{}).get("source_pet_id")==main else ui.sim.units.get("pet2",{})
	if not ck(u.get("source_pet_id")==main and u.get("skills",[]).is_empty(),"ordinary nonnative firecloud score grants no made-up native skill"):finish();return
	if not await learn_win("升星后的正常斗法",false):finish();return
	ck(Star.saved(ui.profile.pets[main]).score==assessments[-1].after_score,"ordinary victory does not farm abstract quality score")
	finish()
