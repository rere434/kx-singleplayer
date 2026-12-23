extends "res://tests/wild_drill_host.gd"
const H=preload("res://game/egg_hatch.gd")
const Arts=preload("res://game/pet_arts.gd")
const ER=preload("res://game/pet_relief.gd")
var born_keys=[]
func finish():
	if is_instance_valid(ui):ui.free()
	print("FIRST_ECHELON_HOST ",JSON.stringify({"passed":passed,"errors":failures,"observed":measures,"scope":"isolated genuine adventure, actual paid source eggs; only incubation time 2 seconds instead of production180; normal battle target selected legally in one deterministic incoming-hit probe"}));quit(0 if failures.is_empty() else 1)
func source_egg(sid:String):
	if not click("捕兽与出征") or not click("孵化所"):return ""
	var pg=page();var panel=pg.hatch_panel
	var until=Time.get_ticks_msec()+50000
	var matched=false
	while Time.get_ticks_msec()<until:
		await process_frame
		if panel.service.panel_loading:continue
		for i in panel.species_picker.item_count:
			var x=panel.species_picker.get_item_metadata(i)
			if x is Dictionary and str(x.get("type_id",""))==sid:
				panel.species_picker.select(i);panel.species_picker.item_selected.emit(i);matched=true;break
		if matched:break
	if not matched:return ""
	until=Time.get_ticks_msec()+30000
	while panel.buy_btn.disabled and Time.get_ticks_msec()<until:await process_frame
	var old=int(ui.profile.gold)
	if panel.buy_btn.disabled or not panel.service.quote().ok or not click("核对购蛋") or not click("确认购蛋"):return ""
	var job=ui.profile.egg_hatch.job.duplicate(true);var key=str(job.get("id",""))
	if not ck(job.pet.type_id==sid and int(ui.profile.gold)==old-40 and key!="","paid exact original species egg "+sid):return ""
	until=Time.get_ticks_msec()+10000
	while panel.service.remaining()>0 and Time.get_ticks_msec()<until:await process_frame
	panel.refresh()
	if not ck(not panel.claim_btn.disabled,"real wait/claim condition"):return ""
	panel.claim_btn.pressed.emit();await process_frame
	var pet=ui.profile.pets.get(key,{})
	if not ck(pet.get("origin")=="local_egg_hatch" and pet.birth6.uid==job.pet.birth6.uid and pet.birth6.acquired.route=="local_egg_hatch" and not key in born_keys and pg.picked_pet==key and pg.tab_idx==2,"genuine new distinct individual, source and birth proof from paid egg"):return ""
	born_keys.append(key);return key
func ordinary_win():
	return click("进入斗法") and await auto_win() and click("返回地图")
func total(p):
	return int(p.level)*80+int(p.xp)
func until_turn(id:String,hit:=false):
	var until=Time.get_ticks_msec()+50000;var hit_once=false
	while ui.sim.result=="" and Time.get_ticks_msec()<until:
		await process_frame
		var s=ui.sim;var hud=ui.stage.get_node("BattleHUD")
		ui.auto_t.stop()
		if s.actor==id and not hud.cast_lock and (not hit or hit_once):
			return true
		if s.actor.begins_with("enemy"):
			if hit and not hit_once and s.units.pet1.hp>0 and "pet1" in s.targets("attack"):
				# QA controls the actual enemy's legal command, never alters HP, stats,
				# action order, or the real simulator's random state.
				var old=int(s.units.pet1.hp);ui.handle_turn(s.act("attack","pet1"));hit_once=s.units.pet1.hp<old
			else:ui.handle_turn(s.auto_step())
		elif not hud.cast_lock:
			if not click("防御"):return false
	return false
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-first-team-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(home+"/") and not FileAccess.file_exists(SLOT),"fresh isolated save"):finish();return
	var f=FileAccess.open(H.OVER,FileAccess.WRITE);f.store_string('{"seconds":2}');f.close()
	if not ck(await new_adventure() and ui.profile.pets.size()==1 and ui.profile.gold==0 and no_gifts(ui.profile),"true adventure with one natural starter and no gifts"):finish();return
	if not ck(await ordinary_win(),"first actual ordinary wages"):finish();return
	var second=await source_egg("100110")
	if not ck(second!="" and click("让它出征") and disk().profile.pets[second].field_slot=="pet2" and click("返回探索"),"paid second resident seat"):finish();return
	if not ck(await ordinary_win(),"second actual wages"):finish();return
	var deputy1=await source_egg("401800")
	if not ck(deputy1!="" and click("登记为候补副将") and disk().profile.pets[deputy1][ER.KEY]==1 and click("返回探索"),"actually owned deputy1; not resident"):finish();return
	if not ck(await ordinary_win(),"third actual wages"):finish();return
	var deputy2=await source_egg("200110")
	if not ck(deputy2!="" and click("登记为候补副将") and disk().profile.pets[deputy2][ER.KEY]==2 and click("返回探索"),"actually owned deputy2"):finish();return
	var first=await source_egg("200110")
	if not ck(first!="" and first!=deputy2 and disk().profile.pets[first].birth6.uid!=disk().profile.pets[deputy2].birth6.uid,"third real reserve distinct from same-species deputy"):finish();return
	var pg=page()
	if not ck(pg.first_slots.size()==9 and pg.deputy_slots.size()==2 and pg.first_slots[8].get_meta("pet_id","")=="" and pg.first_slots[8].is_visible_in_tree(),"real 3×3 array with two vice cards"):finish();return
	pg.first_slots[8].pressed.emit()
	if not ck(disk().profile.pets[first][ER.FIRST]==9 and not ui.profile.pets[first].deployed and not ui.profile.pets[first].has(ER.KEY) and pg.first_slots[8].get_meta("pet_id")==first and pg.first_slots[8].icon!=null,"selected actual original portrait in ninth slot, persisted"):finish();return
	var disk0=FileAccess.get_file_as_string(SLOT);ui.block_save=true;pg.first_slots[0].pressed.emit();ui.block_save=false
	if not ck(disk0==FileAccess.get_file_as_string(SLOT) and ui.profile.pets[first][ER.FIRST]==9,"failed write leaves slot9 intact"):finish();return
	pg.first_slots[0].pressed.emit()
	if not ck(ui.profile.pets[first][ER.FIRST]==1 and pg.first_slots[8].get_meta("pet_id")=="" and pg.first_slots[0].get_meta("pet_id")==first and click("研习本宠神技"),"atomic move to empty spot and select individual skill"):finish();return
	pg.art_confirm.get_ok_button().pressed.emit();await process_frame
	if not ck(ui.profile.pets[first][Arts.KEY].skill_id=="6101374" and not ui.profile.pets[deputy2].has(Arts.KEY) and ui.profile.gold==20 and not Cap.training_awards_allowed(ui.profile),"one paid real lesson on first pet only; all4 egg receipts and no teaching grants"):finish();return
	if not ck(click("返回探索") and await reload_host() and ER.ranked(ui.profile)==[deputy1,deputy2] and ER.first(ui.profile)[0]==first and ui.profile.pets.size()==5 and click("进入斗法"),"cold exact roster, ordinary host"):finish();return
	var rot=ui.sim.relief;var gold=int(ui.profile.gold);var wins=int(ui.profile.wins)
	var levels={};for k in ui.profile.pets:levels[k]=total(ui.profile.pets[k])
	if not ck(rot!=null and rot.keys==[deputy1,deputy2,first] and rot.auto_keys==[deputy1,deputy2] and ui.sim.units.pet2.source_pet_id==second and rot.labels[first]=="第一梯队 1","manual list includes genuine third reserve; auto list only deputies"):finish();return
	if not ck(await until_turn("hero1") and await owner_swap(first) and ui.stage.loaded.pet1 and ui.stage.actor_sources.pet1=="monster_101" and ui.sim.units.pet1.source_pet_id==first and ui.sim.units.pet1.skills==["6101374"],"actual first-ech summon through command picker, own original model and learned spell"):finish();return
	if not ck(ui.sim.actor!="pet1" and not rot.options(ui.sim).any(func(o):return o.key==first),"arriving pet doesn't get immediate extra turn or appear in own swap bank"):finish();return
	if not ck(await until_turn("pet1"),"next pet action after actual summon"):finish();return
	var mp=int(ui.sim.units.pet1.mp);var hp=int(ui.sim.units.pet1.hp)
	if not ck(mp>=500 and click("法术") and click("化骨伤筋　·　500 法力"),"real learned spell on rotated pet, genuine cost"):finish();return
	step_target("enemy2")
	if not ck(int(ui.sim.units.pet1.mp)==mp-500 and ui.sim.units.enemy1.hg_turns==2 and ui.sim.units.enemy2.hg_turns==2,"same individual debuffs its actual both enemies, mana spent"):finish();return
	if not ck(await until_turn("hero1",true),"legal incoming enemy hit applied without state fabrication"):finish();return
	var wounded=ui.sim.units.pet1.duplicate(true)
	if not ck(wounded.hp<hp and await owner_swap("starter"),"hit pet removed through actual summon"):finish();return
	if not ck(rot.bank[first].hp==wounded.hp and rot.bank[first].mp==wounded.mp and await until_turn("hero1") and await owner_swap(first),"recall same wounded first-ech individual via next legal owner turn"):finish();return
	if not ck(ui.sim.units.pet1.hp==wounded.hp and ui.sim.units.pet1.mp==wounded.mp and ui.sim.units.pet1.skills==wounded.skills and rot.entered==["starter",first],"same HP/MP/learned skill, unique shared XP participant"):finish();return
	if not ck(await auto_win() and int(ui.profile.gold)==gold+72 and int(ui.profile.wins)==wins+1,"legitimate ordinary win, single reward"):finish();return
	var xp={};for k in ui.profile.pets:xp[k]=total(ui.profile.pets[k])-levels[k]
	if not ck(xp.starter+xp[first]==40 and xp[second]==40 and xp[deputy1]==0 and xp[deputy2]==0 and xp[first]==20 and ui.profile.pets[first].birth6.uid==disk().profile.pets[first].birth6.uid,"main pool shared only actual participants, unused deputies zero, independent resident pool"):
		finish();return
	measures={"paid_eggs":born_keys,"first_id":first,"first_slots":ER.first(ui.profile),"first_uid":ui.profile.pets[first].birth6.uid,"HP_retained":wounded.hp,"MP_retained":wounded.mp,"award":{"starter":xp.starter,"first":xp[first],"second":xp[second],"deputies":[xp[deputy1],xp[deputy2]]},"gold":ui.profile.gold}
	if not ck(click("返回地图") and await reload_host() and ui.profile.pets[first][ER.FIRST]==1 and ui.profile.pets[first][Arts.KEY].level==1 and choose_map("5topure05-01"),"cold start still true first registration and skills"):finish();return
	var g=await gate()
	if not ck(g!=null and g.plan.phase=="ready","ordinary drill candidate ready"):finish();return
	g.formation.select(1);g.formation.item_selected.emit(1)
	var until=Time.get_ticks_msec()+50000
	while g.plan.phase not in ["ready","failed"] and Time.get_ticks_msec()<until:await process_frame
	if not ck(g.plan.phase=="ready" and await walk_to(g) and click("开始本图斗法") and ui.sim.units.has("enemy3") and ui.stage.diagnostics().original_stage and ui.sim.relief!=null and first in ui.sim.relief.keys and ui.stage.get_node("BattleHUD").wild_capture==null,"real three-enemy original cave, same first-ech roster, no newly licensed capture"):finish();return
	if not ck(await until_turn("hero1") and await owner_swap(first) and ui.sim.units.pet1.source_pet_id==first and ui.sim.units.has("enemy3") and click("返回地图") and ui.profile.gold==gold+72,"manual first-ech in actual three-enemy battle; escape no reward"):finish();return
	measures.three_enemy=true;finish()
