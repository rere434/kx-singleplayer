extends "res://tests/vital_draughts_host.gd"
## Real fresh named adventure with deliberately local, shortened XP thresholds;
## no synthetic XP, items, stars, birth values, pets or victory receipts.
const Office=preload("res://game/pet_offices.gd")
const Star=preload("res://game/local_star_assessment.gd")
const Power=preload("res://game/local_battle_power.gd")
var report={}
var purchased=[]
var fusion_count=0
func finish():
	if failures.is_empty() and not report.has("final"):ck(false,"complete actual power appointment route")
	if is_instance_valid(ui):ui.free()
	print("PET_OFFICE_POWER_HOST ",JSON.stringify({"passed":passed,"errors":failures,"actual":report,"purchases":purchased}));quit(0 if failures.is_empty() else 1)
func presentation()->bool:
	var until=Time.get_ticks_msec()+15000
	while ui.screen=="battle" and ui.stage.presentation_blocked() and Time.get_ticks_msec()<until:await process_frame
	return ui.screen=="battle" and not ui.stage.presentation_blocked()
func auto_win()->bool:
	if not ui.automated and not click("自动 / 手动"):return false
	for _i in 400:
		if ui.sim.result!="":break
		ui.auto_t.stop()
		if not await presentation():return false
		if ui.sim.result!="":break
		ui.advance_auto();await process_frame
	return ui.sim.result=="win"
func one_win(label:String,keys:Array=[])->bool:
	var old=ui.profile.duplicate(true)
	if not ck(click("进入斗法") and ui.screen=="battle","actual entrance "+label):return false
	for key in keys:
		if not ck(ui.sim.units.values().any(func(u):return u.get("source_pet_id")==key and u.get("source_type")=="401800" and u.get("source_appearance")=="monster_480" and ui.stage.loaded.get(u.id,false)),"actual same owned original chief body "+key):return false
	if not ck(await auto_win() and ui.profile.gold==int(old.gold)+72 and int(ui.profile.wins)==int(old.wins)+1,"actual ordinary earned reward "+label):return false
	if not ck(not ui.profile.pets.has("feed1") and not ui.profile.pets.has("pet1") and not ui.profile.pets.has("pet2"),"formal adventure never receives demo gifted pet"):return false
	if not click("返回地图"):return false
	print("OFFICE_POWER_REAL_WIN ",label," ",JSON.stringify({"gold":ui.profile.gold,"wins":ui.profile.wins,"hero":ui.profile.level,"chiefs":keys.map(func(k):return [k,ui.profile.pets[k].level])}))
	return true
func buy_chief()->String:
	if not click("捕兽与出征") or not click("孵化所"):return ""
	var cp=page();var hp=cp.hatch_panel
	if not ck(await wait_until(func():return not hp.service.panel_loading and hp.service.quote().ok),"actual local original hatch species available"):return ""
	var found=false
	for i in hp.species_picker.item_count:
		if hp.species_picker.get_item_metadata(i).type_id=="401800":
			hp.species_picker.select(i);hp.species_picker.item_selected.emit(i);found=true;break
	if not ck(found and await wait_until(func():var q=hp.service.quote();return q.get("ok",false) and q.get("species","")=="401800",45000),"actual chosen native chief model source verified: "+str(hp.service.quote())):return ""
	var old=ui.profile.duplicate(true)
	var quote=hp.service.quote()
	if not ck(quote.ok and quote.price==40 and quote.seconds==1 and press(hp.buy_btn) and press(hp.confirm_btn),"actual native chief purchase costs40 earned silver"):return ""
	if not ck(await wait_until(func():return hp.service.remaining()==0,6000),"actual isolated 1s hatch timing"):return ""
	hp.refresh()
	if not ck(press(hp.claim_btn) and cp.picked_pet!="" and ui.profile.gold==old.gold-40,"actual native egg claim and exact money"):return ""
	var key=cp.picked_pet
	var pet=ui.profile.pets.get(key,{})
	if not ck(not old.pets.has(key) and pet.get("type_id")=="401800" and pet.get("avatar")=="monster_480" and pet.get("origin")=="local_egg_hatch" and ui.growth.initials.inspect(pet).ok and Star.effective(pet)==0,"actual observed independent own chief birth UID, no preset stars"):return ""
	purchased.append({"key":key,"uid":pet.birth6.uid,"born":pet.birth6.born.duplicate(true),"price":40})
	return key if click("返回探索") else ""
func deploy(key:String,value:bool)->bool:
	if not ck(click("捕兽与出征") and click("出征"),"real roster actions "+key):return false
	var pg=page()
	if not ck(pick_pet(pg,key),"actual selected owned identity "+key):return false
	if not ck(press(pg.btn_deploy if value else pg.btn_recall) and ui.profile.pets[key].deployed==value,"actual roster change "+key+" "+str(value)):return false
	return click("返回探索")
func prospective(main:String,donor:String)->Dictionary:
	var x=ui.profile.pets[main];var y=ui.profile.pets[donor]
	var q=ui.growth.initials.preview(x,[y],ui.book.values)
	if not q.ok:return {}
	return ui.growth.star_policy.offer(ui.profile,x,ui.growth.initials.inspect(x),q.after,true)
func office_page():
	return ui.body.find_child("PetOffices",true,false)
func assign_power(key:String,expect:int)->bool:
	if not ck(click("幻兽官职") and office_page()!=null,"actual officer HUD entry"):return false
	var pg=office_page()
	if not ck(press(pg.role_buttons["7"]) and pg.pick_buttons.has(key),"actual eligible 70/65 original chief displayed"):return false
	var old=ui.profile.duplicate(true);var raw=FileAccess.get_file_as_bytes(SLOT)
	if not ck(press(pg.pick_buttons[key]) and press(pg.cancel) and old==ui.profile and raw==FileAccess.get_file_as_bytes(SLOT),"real appointment preview/cancel unchanged"):return false
	var lock=ProjectSettings.globalize_path(SLOT)+".writing"
	if not ck(press(pg.pick_buttons[key]) and DirAccess.make_dir_absolute(lock)==OK,"actual save lock before appointment"):return false
	var attempt=press(pg.confirm);DirAccess.remove_absolute(lock)
	if not ck(attempt and old==ui.profile and raw==FileAccess.get_file_as_bytes(SLOT),"failed real save cannot appoint or change roster"):return false
	if not ck(press(pg.pick_buttons[key]) and press(pg.confirm),"actual confirms appointment"):return false
	var active=ui.profile[Office.KEY].roles["7"]
	var candidate=ui.book.pet_offices.candidate(ui.profile,"7",key)
	var ef=ui.book.pet_offices.effect("7",candidate,Office.cfg())
	old[Office.KEY]=ui.profile[Office.KEY].duplicate(true)
	if not ck(active.key==key and active.uid==ui.profile.pets[key].birth6.uid and active.type=="401800" and ef.power==expect and Compare.same_data(old,ui.profile) and Compare.same_data(old,disk().profile),"only genuine role association written, exact expected source power"):return false
	return click("返回地图")
func revoke()->bool:
	if not ck(click("幻兽官职") and office_page()!=null,"actual power officer screen"):return false
	var pg=office_page();var old=ui.profile.duplicate(true);var raw=FileAccess.get_file_as_bytes(SLOT)
	if not ck(press(pg.remove_buttons["7"]) and press(pg.cancel) and raw==FileAccess.get_file_as_bytes(SLOT),"actual revoke cancel does not remove role"):return false
	if not ck(press(pg.remove_buttons["7"]) and press(pg.confirm) and ui.profile[Office.KEY].roles.is_empty() and ui.profile.pets==old.pets and ui.profile.gold==old.gold,"actual revoke leaves pet roster and earned money intact"):return false
	return click("返回地图")
func combat_power(key:String,expected:int,appointed:bool)->Dictionary:
	if not ck(click("进入斗法") and ui.screen=="battle","actual normal battle for power"):return {}
	var h=ui.sim.units.hero1;var q=h.get(Power.KEY,{})
	if not ck(not q.is_empty() and q.get("offices")==expected and q.total==q.level+q.equipment+q.pets+q.gems+q.offices,"actual simulator locked local power breakdown incl officer"):return {}
	var part=h.get("local_pet_office",{})
	if appointed:
		if not ck(part.get("parts",[]).size()==1 and part.parts[0].uid==ui.profile.pets[key].birth6.uid and part.parts[0].power==expected,"actual effect from same real appointed chief, not field slot guess"):return {}
	else:
		if not ck(part.is_empty(),"unappointed body has no residual officer effect"):return {}
	if not ck(not ui.sim.units.hero2.has("local_pet_office") and not ui.sim.units.hero2.has(Power.KEY),"companion does not inherit person's appointment"):return {}
	var out=q.duplicate(true)
	return out if click("返回地图") else {}
func fusion(main:String,donor:String)->bool:
	if not ck(click("幻兽与装备"),"actual main fusion altar"):return false
	var altar=ui.body.get_child(0)
	var chosen=false
	for b in altar.find_children("*","Button",true,false):
		if b.get_meta("pet_id","")==donor and b.text.begins_with("选择 ") and b.is_visible_in_tree() and not b.disabled:
			b.pressed.emit();chosen=true;break
	if not ck(altar.focus==main and chosen and altar.chosen==[donor],"actual positively selected same-species reserve donor"):return false
	var old=ui.profile.duplicate(true);var raw=FileAccess.get_file_as_bytes(SLOT)
	var q=ui.growth.fusion_preview(ui.profile,main,donor,"",true)
	if not ck(q.ok and q.local_star.write and q.local_star.delta>0,"genuine positive observed birth-axis preview under default local assessment"):return false
	if not altar.star_opt:
		if not ck(click("启用单机初值评星（可选）") and altar.star_opt and raw==FileAccess.get_file_as_bytes(SLOT),"assessment opt-in not immediate grant"):return false
	if not ck(click("幻化") and click("取消") and raw==FileAccess.get_file_as_bytes(SLOT),"actual opt-in fusion cancel leaves both individuals"):return false
	if not ck(click("幻化") and click("确认消耗副宠并幻化"),"actual committed positive same-species fusion"):return false
	var pet=ui.profile.pets[main];var rating=Star.saved(pet)
	if not ck(not rating.is_empty() and int(rating.score)==int(q.local_star.after.score) and Star.effective(pet)==int(q.local_star.next_effective) and pet.total_stars==0 and pet.birth6.uid==old.pets[main].birth6.uid and pet.birth6.born==old.pets[main].birth6.born and pet.level==old.pets[main].level and not ui.profile.pets.has(donor) and ui.profile[Office.KEY]==old[Office.KEY],"real local star proof, same appointed UID/level/ordinary stars, exactly consumed donor"):return false
	fusion_count+=1
	if not report.has("fusions"):report.fusions=[]
	report.fusions.append({"main":main,"donor":donor,"score":rating.score,"local_stars":rating.stars,"level":pet.level})
	print("OFFICE_POWER_FUSION ",JSON.stringify(report.fusions[-1]))
	return click("返回探索")
func run():
	root.size=Vector2i(1000,600)
	var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-power-office-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT),"fresh isolated formal profile"):finish();return
	# The real 70/65 office threshold is NOT changed. Existing local XP
	# threshold settings accelerate lawful normal victories only.
	put("user://rules.local.json",{"level_xp":2,"pet_level_xp":1,"initial_xp_curve":"flat"})
	put("user://presentation.local.json",{"mode":"fast","fast_ms":240});put(Hatch.OVER,{"seconds":1})
	if not ck(await new_adventure() and ui.profile.gold==0 and ui.profile.wins==0 and ui.profile.pets.size()==1 and ui.book.values.level_xp==2 and ui.book.values.pet_level_xp==1,"genuine new account and explicit accelerated local XP only"):finish();return
	if not await one_win("赚购蛋银") or not await one_win("赚购蛋银2"):finish();return
	var first=await buy_chief();var second=await buy_chief()
	if not ck(first!="" and second!="" and first!=second and ui.profile.gold==64 and purchased[0].uid!=purchased[1].uid,"two independently acquired native chiefs, exact real funds and unique UID"):finish();return
	var service=ui.book.pet_offices
	if not ck(service.fresh() and service.admitted.has("7") and ui.profile.level<70 and service.candidate(ui.profile,"7",first).is_empty(),"real prequalification denies before owner70 and chief65"):finish();return
	if not deploy("starter",false) or not deploy(first,true) or not deploy(second,true):finish();return
	for i in 6:
		if int(ui.profile.level)>=70 and int(ui.profile.pets[first].level)>=65 and int(ui.profile.pets[second].level)>=65:break
		if not await one_win("真同养"+str(i+1),[first,second]):finish();return
	if not ck(int(ui.profile.level)>=70 and int(ui.profile.pets[first].level)>=65 and int(ui.profile.pets[second].level)>=65 and Star.effective(ui.profile.pets[first])==0 and Star.effective(ui.profile.pets[second])==0,"original 70/65 after actual wins, not bypassed with config"):finish();return
	var pa=prospective(first,second);var pb=prospective(second,first);var main=first;var donor=second
	if not ck(pa.get("write",false) or pb.get("write",false),"genuine pair admits positive fusion, no manufactured birth values"):finish();return
	if not pa.get("write",false) or (pb.get("write",false) and pb.after.score>pa.after.score):main=second;donor=first
	if not deploy(donor,false):finish();return
	report.qualified={"hero":ui.profile.level,"pet":ui.profile.pets[main].level,"wins":ui.profile.wins,"gold":ui.profile.gold,"key":main,"uid":ui.profile.pets[main].birth6.uid}
	var baseline=combat_power(main,0,false)
	if not ck(not baseline.is_empty() and assign_power(main,0) and await reload_host(),"real eligible zero-star appointment and cold slot"):finish();return
	var zero=combat_power(main,0,true)
	if not ck(zero==baseline,"zero real stars grant no unsupported power"):finish();return
	if not fusion(main,donor):finish();return
	# If the actual independent birth combination rates under five stars,
	# buy and train more genuine donors, never edit the saved grade or reset a daily limit.
	for _i in 4:
		if Star.effective(ui.profile.pets[main])>=5:break
		var more=await buy_chief()
		if more=="" or not deploy(more,true):finish();return
		for _try in 4:
			if int(ui.profile.pets[more].level)>=20:break
			if not await one_win("真养额外同种副宠",[main,more]):finish();return
		if not ck(int(ui.profile.pets[more].level)>=20,"actual extra donor reached level20 within bounded ordinary fights"):finish();return
		if not deploy(more,false):finish();return
		var r=prospective(main,more)
		if not r.get("write",false):continue
		if not fusion(main,more):finish();return
	var stars=Star.effective(ui.profile.pets[main])
	var source_power=ui.book.pet_offices.effect("7",ui.book.pet_offices.candidate(ui.profile,"7",main),Office.cfg()).power
	if not ck(stars>=5 and source_power==mini(6,floori(float(stars)/5.)) and source_power>0,"real scored chief reaches source positive combat-power threshold"):finish();return
	if not ck(await reload_host(),"actual durable same appointed UID and real assessed stars"):finish();return
	var with_office=combat_power(main,source_power,true)
	if not ck(not with_office.is_empty() and revoke() and await reload_host(),"actual positive source effect seen and actual revocation persisted"):finish();return
	var after=combat_power(main,0,false)
	if not ck(not after.is_empty() and with_office.total-after.total==source_power and with_office.pets==after.pets and with_office.level==after.level and with_office.equipment==after.equipment and with_office.gems==after.gems,"exact officer-only power difference, no double counting pet grade"):finish();return
	if not ck(assign_power(main,source_power) and await reload_host() and not combat_power(main,source_power,true).is_empty() and await one_win("实际益战任命后胜利",[main]),"real reappointment retained and ordinary win with actual body"):finish();return
	report.final={"stars":stars,"officer_power":source_power,"without":after.total,"with":with_office.total,"wins":ui.profile.wins,"gold":ui.profile.gold,"uid":ui.profile.pets[main].birth6.uid,"fusions":fusion_count}
	finish()
