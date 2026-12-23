extends "res://tests/ordinary_capture_host.gd"
const F=preload("res://game/first_pet_path.gd")
const Hatch=preload("res://game/egg_hatch.gd")
const Cap=preload("res://game/capture_system.gd")
const Role=preload("res://game/role_creation.gd")
const Journal=preload("res://game/pet_journal.gd")
const Trial=preload("res://quests/bamboo_trial/trial.gd")
var route="wild"
func finish():
	if is_instance_valid(ui):ui.free()
	print("ADVENTURE_FIRST_PET ",JSON.stringify({"route":route,"passed":passed,"errors":failures,"result":measures}));quit(0 if failures.is_empty() else 1)
func no_gifts(p:Dictionary)->bool:
	return not p.pets.has("pet1") and not p.pets.has("pet2") and not p.pets.has("feed1") and int(p.get("fusion_grass",0))==0
func new_adventure()->bool:
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui)
	var until=Time.get_ticks_msec()+90000
	while ui.scan_result.is_empty() and Time.get_ticks_msec()<until:await process_frame
	if not ui.scan_result.get("ok",false) or not click("创建人物 · 选择原生幻兽"):return false
	var form=view(ui.body,"created")
	if form==null or form.opening!="adventure":return false
	form.school_buttons[6].pressed.emit();form.body_buttons[0].pressed.emit()
	form.name_input.text="寻宠者";form.name_input.text_changed.emit("寻宠者")
	return click("核对创建信息") and click("确认新建并保存")
func guide():
	var g=ui.world_view.get_node_or_null("ArrivalGuide")
	if g==null:return null
	g.toggle.pressed.emit();await process_frame
	return g if g.win.visible else null
func page():
	return view(ui.body,"taming_requested")
func finish_path()->bool:
	var w=ui.world_view
	for i in 1000:
		if ui.screen=="battle":return true
		if not is_instance_valid(w) or w.is_queued_for_deletion():break
		if w.state().steps_left==0:break
		w._process(.05);await process_frame
	return ui.screen=="battle"
func rejoin()->bool:
	return click("返回探索") and await reload_host()
func check_no_demo()->bool:
	var old=disk().profile
	if not click("捕兽与出征"):return false
	var pg=page()
	if pg==null:return false
	pg.select_tab(0)
	var allowed=not Cap.training_awards_allowed(ui.profile) and pg.btn_begin.disabled
	pg.begin()
	var direct=Cap.new();var p=ui.profile.duplicate(true);direct.attach_profile(p,false)
	var r1=direct.begin_training(p);var r2=direct.training_turn(p,"capture",0);var r3=direct.capture_preview(p,{},"wild")
	return allowed and pg.system.training_state().is_empty() and r1.code=="adventure" and r2.code=="adventure" and r3.code=="adventure" and Trial.same_data(disk().profile,old) and click("返回探索")
func verify_earned(key:String,body:String)->bool:
	if not click("进入斗法"):return false
	if not ck(ui.sim.units.has("pet2") and ui.sim.units.pet2.source_pet_id==key and ui.sim.units.pet2.source_appearance==body and ui.stage.loaded.get("pet2",false) and ui.stage.actors.pet2.unit_id==body,"new user's exact individual has native animated body in real battle"):return false
	var xp=int(ui.profile.pets[key].xp);var lv=int(ui.profile.pets[key].level);var born=ui.profile.pets[key].birth6.duplicate(true);var old_wins=int(ui.profile.wins);var paid=int(ui.profile.gold)
	if not await auto_win():return false
	var p=disk().profile
	if not ck(int(p.wins)==old_wins+1 and int(p.gold)==paid+72 and no_gifts(p) and p.pets[key].birth6.uid==born.uid and Trial.same_data(p.pets[key].birth6.born,born.born) and (int(p.pets[key].xp)>xp or int(p.pets[key].level)>lv),"ordinary win gives genuine individual growth without demo gifts"):return false
	if not ck(click("返回地图") and await reload_host(),"cold reload acquired live individual"):return false
	var g=await guide()
	if not ck(g!=null and g.first_individual.key==key and g.first_individual.state=="entered" and int(g.first_individual.earned)>0,"guide distinguishes roster from actual saved fight+XP"):return false
	measures={"type":p.pets[key].type_id,"source":body,"route":p.pets[key].birth6.acquired.route,"individual":key,"level":p.pets[key].level,"xp":p.pets[key].xp,"wins":p.wins,"silver":p.gold}
	g.close();return true
func wild_path():
	var g=await guide()
	if not ck(g!=null and g.natural and g.first_individual.is_empty() and g.current_wild.map=="southgate" and g.current_wild.names==["海狮","酋长"] and g.wild_note.text.contains("以战场实时概率为准") and not g.pet_path.native_body,"natural guide lists exact eligible source route and actual missing native body"):return
	ck(g.egg_note.text.contains("还缺40银") and g.egg_note.text.contains("180秒"),"real alternative incubator price and production duration")
	var before=FileAccess.get_file_as_bytes(SLOT)
	g.wild_route.pressed.emit();await process_frame
	if not ck(ui.screen=="world" and ui.world_view.state().map=="southgate" and FileAccess.get_file_as_bytes(SLOT)==before,"explicit map choice reaches real southgate without saving or granting"):return
	g=await guide()
	if not ck(g!=null and g.wild_route.text.begins_with("步行") and not g.wild_route.disabled,"same guide now walks ordinary gate, not contradictory catch hint"):return
	g.wild_route.pressed.emit()
	if not ck(await finish_path() and ui.battle_map_id=="southgate","genuine map walk starts normal battle"):return
	if not ck(ui.sim.units.has("pet1") and not ui.sim.units.has("pet2") and ui.sim.units.enemy1.source_type=="100110" and ui.sim.units.enemy2.source_type=="401800" and ui.stage.loaded.enemy1 and ui.stage.loaded.enemy2,"only original starter joins; actual two native wild models"):return
	var caught_id="";var attempts=0;var encounters=0
	while caught_id=="" and encounters<4:
		encounters+=1
		while ui.sim.result=="" and attempts<24:
			if not await wait_for_owner():break
			var hud=ui.stage.get_node("BattleHUD");var bridge=hud.wild_capture
			if bridge==null or not bridge.available():break
			if not ck(bridge.sys.chance(ui.sim.units.enemy1)>=4500 and "enemy1" in bridge.sys.choices(),"current real available sea lion chance, no owner/KO target"):return
			var gold=ui.profile.gold
			if not click("捕捉"):break
			step_target("enemy1");attempts+=1
			if bridge.response.get("code")=="caught":caught_id=bridge.response.pet_id;break
			if not ck(bridge.response.get("code")=="miss" and ui.profile.gold==gold and not ui.profile.has(Catch.REC),"actual random miss spends turn not inventory/coins"):return
		if caught_id!="":break
		if not click("返回地图") or not click("进入斗法"):break
	if not ck(caught_id!="","natural unseeded normal capture succeeds after "+str(attempts)+" attempts"):return
	var captured=disk().profile.capture.cages[caught_id].pet
	if not ck(ui.profile.gold==0 and ui.profile.wins==0 and no_gifts(ui.profile) and captured.birth6.acquired.route=="ordinary_local" and captured.type_id=="100110" and not ui.sim.units.has("enemy1"),"no money/win prerequisite; direct real enemy removal and persistent cage"):return
	if not ck(click("返回地图") and await reload_host(),"leave actual fight without ordinary reward, durable cage after cold startup"):return
	g=await guide()
	if not ck(g!=null and g.first_individual.key==caught_id and g.first_individual.state=="cage" and g.wild_route.disabled and g.wild_note.text.contains("先赢一场"),"actual guide points exact cage and explains repeat entry restriction"):return
	g.cages.pressed.emit();var pg=page()
	if not ck(pg!=null and pg.tab_idx==1 and pg.picked_cage==caught_id and not pg.btn_open.disabled,"guide locates actual earned cage, no automatic release"):return
	pg.btn_open.pressed.emit()
	if not ck(caught_id in disk().profile.pets and not disk().profile.pets[caught_id].deployed and not disk().profile.capture.cages.has(caught_id),"manual original cage action keeps exact individual in reserve"):return
	if not ck(click("返回探索"),"return to guide for deployment"):return
	g=await guide()
	if not ck(g!=null and g.first_individual.key==caught_id and g.first_individual.state=="reserve" and g.first_individual.preview.ok,"guide now reports actual eligible empty seat"):return
	g.cages.pressed.emit();pg=page()
	if not ck(pg!=null and pg.tab_idx==2 and pg.picked_pet==caught_id and not pg.btn_deploy.disabled and Cap.formation(ui.profile).size()==1,"locates correct animal, starter untouched and one seat free"):return
	pg.btn_deploy.pressed.emit()
	if not ck(disk().profile.pets[caught_id].deployed and disk().profile.pets.starter.deployed and Trial.same_data(disk().profile.pets[caught_id].birth6,captured.birth6),"manual deploy same durable individual with original starter"):return
	if not ck(click("返回探索"),"back to southgate"):return
	g=await guide();ck(g!=null and g.first_individual.state=="deployed" and g.first_individual.key==caught_id,"configured seat not claimed as already tested in combat");g.close()
	if not await verify_earned(caught_id,"monster_400"):return
	measures["capture_attempts"]=attempts;measures["capture_encounters"]=encounters;measures["paid"]=0
func egg_path():
	var g=await guide()
	if not ck(g!=null and g.egg_note.text.contains("还缺40银") and g.egg_route!=null and not g.egg_route.disabled,"guide shows unaffordable actual local price, still can browse"):return
	g.egg_route.pressed.emit();var pg=page()
	if not ck(pg!=null and pg.tab_idx==4 and pg.hatch_panel.loaded and not pg.hatch_panel.service.quote().ok and int(disk().profile.gold)==0 and not disk().profile.has(Hatch.KEY),"guide opens actual incubation, purchase refused without silver"):return
	if not ck(click("返回探索") and click("进入斗法") and await auto_win() and int(disk().profile.gold)==72 and no_gifts(disk().profile) and disk().profile.pets.size()==1 and click("返回地图"),"initial solo starter party earns natural ordinary victory, no gifted body"):return
	g=await guide()
	if not ck(g!=null and g.egg_note.text.contains("银两已足"),"guide updates after genuine cash earned"):return
	g.egg_route.pressed.emit();pg=page()
	var panel=pg.hatch_panel
	var row=-1
	for i in panel.species_picker.item_count:
		if str(panel.species_picker.get_item_metadata(i).type_id)=="200110":row=i;break
	if not ck(row>=0,"fire cloud egg present in actual source catalog"):return
	panel.species_picker.select(row);panel.species_picker.item_selected.emit(row)
	var until_ready=Time.get_ticks_msec()+30000
	while panel.buy_btn.disabled and Time.get_ticks_msec()<until_ready:await process_frame
	if not ck(panel.service.selected=="200110" and panel.service.quote().ok and panel.service.quote().price==40 and click("核对购蛋") and click("取消购蛋") and int(disk().profile.gold)==72,"actual quote/cancel no debit"):return
	if not ck(click("核对购蛋") and click("确认购蛋") and int(disk().profile.gold)==32 and disk().profile.egg_hatch.job.pet.type_id=="200110","pay exactly40 actual silver, no gifted pet"):return
	var job=disk().profile.egg_hatch.job.duplicate(true)
	if not ck(click("返回探索") and await reload_host(),"real time pending egg survives cold startup"):return
	g=await guide()
	if not ck(g!=null and g.egg_note.text.contains("已购买") and g.egg_note.text.contains("火云老道"),"first guide recognizes actual persisted egg, not a new gift"):return
	g.egg_route.pressed.emit();pg=page();panel=pg.hatch_panel
	var until=Time.get_ticks_msec()+30000
	while (panel.service.remaining()>0 or panel.claim_btn.disabled) and Time.get_ticks_msec()<until:await process_frame
	panel.refresh()
	if not ck(not panel.claim_btn.disabled,"real elapsed time reaches ready egg"):return
	panel.claim_btn.pressed.emit()
	var id=job.id;var p=disk().profile
	if not ck(pg.tab_idx==2 and pg.picked_pet==id and p.pets.has(id) and Trial.same_data(p.pets[id].birth6,job.pet.birth6) and p.egg_hatch.job.is_empty() and not p.pets[id].deployed and not pg.btn_deploy.disabled,"manual claim same paid seed, reserve and empty real seat"):return
	pg.btn_deploy.pressed.emit()
	if not ck(disk().profile.pets[id].deployed and disk().profile.pets.starter.deployed and click("返回探索"),"deploy earned egg without recalling native starter"):return
	if not await verify_earned(id,"monster_101"):return
	measures["paid"]=40;measures["test_duration_override"]=8;measures["production_duration"]=180
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-adventure-pet-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and not FileAccess.file_exists(SLOT),"fresh isolated slot"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
		if a.begins_with("--route="):route=a.trim_prefix("--route=")
	if route=="egg":
		if not ck(Hatch.rules().seconds==180,"production actual wait180"):finish();return
		var f=FileAccess.open("user://egg_hatch.local.json",FileAccess.WRITE);f.store_string(JSON.stringify({"seconds":8}));f.close()
	var created=await new_adventure()
	if not ck(created and ui.screen=="world" and FileAccess.file_exists(SLOT),"actual default adventure creation and save"):finish();return
	var initial=disk().profile
	if not ck(F.is_adventure(initial) and F.is_adventure(ui.profile),"same role marker adventure in actual saved and live role: "+str(initial.get("created_role"))+" / "+str(ui.profile.get("created_role"))):finish();return
	if not ck(initial.pets.size()==1 and initial.pets.has("starter") and ui.profile.pets.size()==1 and ui.profile.pets.has("starter"),"only original starter in saved and live role: "+str(initial.pets.keys())+" / "+str(ui.profile.pets.keys())):finish();return
	if not ck(int(initial.gold)==0 and initial.inventory.is_empty() and no_gifts(initial) and int(ui.profile.gold)==0 and ui.profile.inventory.is_empty() and no_gifts(ui.profile),"actual zero gold/gear/grasses and no demonstration feed: "+str([initial.gold,initial.inventory,initial.fusion_grass,ui.profile.gold,ui.profile.inventory,ui.profile.fusion_grass])):finish();return
	if not ck(check_no_demo(),"UI and all backend tutorial grant entries blocked in adventure; no save change"):finish();return
	if route=="wild":await wild_path()
	elif route=="egg":await egg_path()
	else:ck(false,"unknown route")
	finish()
