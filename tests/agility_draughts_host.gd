extends "res://tests/vital_draughts_host.gd"
const Followup=preload("res://game/trio_followup_lessons.gd")
func finish():
	if is_instance_valid(ui):ui.free()
	print("AGILITY_DRAUGHTS_HOST ",JSON.stringify({"passed":passed,"errors":failures,"observed":observed,"crafts":crafts}));quit(0 if failures.is_empty() else 1)
func dose(w,key:String,id:String,seconds:int,blocked:bool=false)->bool:
	if not ck(pick(w.target_picker,key) and pick(w.item_picker,id),"real selected target and held pill "+key+"/"+id):return false
	var before=ui.profile.duplicate(true);var raw=FileAccess.get_file_as_bytes(SLOT);var count=int(before.inventory[id])
	if blocked:return ck(w.request.disabled and not press(w.request) and ui.profile==before and FileAccess.get_file_as_bytes(SLOT)==raw,"same-stat stronger effect prohibits wasting lower pill")
	if not ck(press(w.request) and press(w.cancel_btn) and ui.profile==before and FileAccess.get_file_as_bytes(SLOT)==raw,"true preview/cancel no write"):return false
	var lock=ProjectSettings.globalize_path(SLOT)+".writing"
	if not ck(press(w.request) and DirAccess.make_dir_absolute(lock)==OK,"real lock before confirmed timed dose"):return false
	var clicked=press(w.approve);DirAccess.remove_absolute(lock)
	if not ck(clicked and w.status.text.contains("保存失败") and ui.profile==before and FileAccess.get_file_as_bytes(SLOT)==raw,"real refusal no item or state change"):return false
	var who=w.model.target(ui.profile,key);var f=Vitals.FACTS[id]
	if not ck(press(w.request) and press(w.approve) and not press(w.approve) and int(ui.profile.inventory.get(id,0))==count-1,"single actual dose, exact count"):return false
	var rec=ui.profile[Vitals.KEY].targets[who.key][f[1]]
	var expected=before.duplicate(true)
	if count==1:expected.inventory.erase(id)
	else:expected.inventory[id]=count-1
	expected[Vitals.KEY]=ui.profile[Vitals.KEY].duplicate(true)
	return ck(rec.item==id and rec.until-rec.at==seconds and Compare.same_data(expected,ui.profile) and Compare.same_data(expected,disk().profile),"actual separate prescribed time and original owner receipt")
func speeds(sim)->Dictionary:
	var out={}
	for k in sim.units:out[k]=int(sim.units[k].spd)
	out["yuan_bank"]=int(sim.yuan_reserve.get("spd",0))
	return out
func run():
	root.size=Vector2i(1000,600)
	var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-agility-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT),"fresh isolated actual account"):finish();return
	# Only valid local shortened durations and native pet/Yuan gates in the QA home.
	put(Vitals.LOCAL,{"duration_seconds":180,"agility_duration_seconds":90});put(Yuan.OVERRIDE,{"unlock_level":13});put(Hatch.OVER,{"seconds":1})
	if not ck(await new_adventure() and ui.profile.gold==0 and ui.profile.wins==0 and not ui.profile.has(Vitals.KEY),"actual formal new role no gifts or states"):finish();return
	for i in range(1,9):
		var won=false
		for attempt in 3:
			if not click("进入斗法"):break
			won=await auto_win()
			if not click("返回地图"):break
			if won:break
		if not ck(won and ui.profile.gold==72*i and ui.profile.wins==i,"ordinary real earned win "+str(i)):finish();return
		if i==1 or i==8:print("AGILITY_EARNED ",i," silver=",ui.profile.gold)
	var pg=alchemy_page()
	if not ck(pg!=null and pg.model.recipes.size()==69 and pg.model.verified_herbs.size()==177 and pg.model.current_grade(ui.profile)==9,"all actual source recipes accessible through the normal earned gate"):finish();return
	var total=0
	for rid in ["11001","11002","11003","11004","11005","11001","11001","10601"]:
		total+=pg.model.fee(rid)
		if not await one_recipe(pg,rid,false):finish();return
	if not ck(pg.model.remaining(ui.profile)==0 and ui.profile.inventory.get("1100049",0)==1 and ui.profile.inventory.get("1100045",0)==2 and ui.profile.inventory.get("1100025",0)==1 and ui.profile.gold==576-total and total==148,"five-step complete native agility chain plus two spare low doses and one independent HP; actual cost"):finish();return
	if not ck(click("返回背包") and click("元婴") and click("凝结元婴"),"actual Yuan formation page"):finish();return
	var yp=null
	for n in ui.body.get_children():
		if "confirm" in n and "awaken" in n:yp=n;break
	if not ck(yp!=null and yp.confirm.visible,"actual confirmation visible"):finish();return
	yp.confirm.get_ok_button().pressed.emit();await process_frame
	if not ck(Yuan.status(ui.profile).exists and click("返回人物") and click("返回探索") and click("捕兽与出征") and click("孵化所"),"formed own Yuan and actual pet incubator"):finish();return
	var cp=page();var hp=cp.hatch_panel
	if not ck(await wait_until(func():return not hp.service.panel_loading and hp.service.quote().ok),"actual original pet catalog"):finish();return
	for i in hp.species_picker.item_count:
		if hp.species_picker.get_item_metadata(i).type_id=="100110":hp.species_picker.select(i);hp.species_picker.item_selected.emit(i);break
	if not ck(hp.service.quote().price==40 and hp.service.quote().seconds==1 and press(hp.buy_btn) and press(hp.confirm_btn) and await wait_until(func():return hp.service.remaining()==0,6000),"actual paid native sea lion born after local timer"):finish();return
	hp.refresh()
	if not ck(press(hp.claim_btn) and cp.picked_pet=="hatched_1" and press(cp.btn_deploy) and ui.profile.pets.hatched_1.deployed and ui.profile.gold==388,"real own original UID and deployment"):finish();return
	if not ck(click("返回探索") and click("幻兽与装备") and click("装备与战利品"),"normal actual backpack"):finish();return
	var ep=equip_page_widget();var idx=-1
	for i in ep.cells.size():
		if ep.cells[i].get_meta("item_id","")=="1100049":idx=i;break
	if not ck(idx>=0 and ep._name("1100049")=="迅风神行散","actual crafted native agility item"):finish();return
	var event=InputEventMouseButton.new();event.button_index=MOUSE_BUTTON_RIGHT;event.pressed=true;ep.cells[idx].gui_input.emit(event)
	var w=ep.vital_popup
	if not ck(w!=null and w.item()=="1100049" and w.model.items.size()==25,"real bag right-click actual timed consumable window"):finish();return
	if not dose(w,"hero","1100049",90) or not dose(w,"hero","1100045",90,true) or not dose(w,"yuan","1100045",90) or not dose(w,"pet/hatched_1","1100045",90) or not dose(w,"hero","1100025",180):finish();return
	var saved=ui.profile.duplicate(true);var ledger=saved[Vitals.KEY];var due=0
	for id in ledger.targets:
		if ledger.targets[id].has("spd"):due=maxi(due,int(ledger.targets[id].spd.until))
	observed["ledger"]=ledger;observed["fee"]=total;observed["gold"]=ui.profile.gold;observed["wins"]=ui.profile.wins
	# Editing only the *future* configured treatment length cannot extend paid state.
	put(Vitals.LOCAL,{"duration_seconds":180,"agility_duration_seconds":1})
	w.close();await process_frame
	if not ck(click("返回探索") and await reload_host() and Compare.same_data(saved,ui.profile),"cold restart preserves separate target/time records"):finish();return
	if not ck(click("进入斗法") and ui.stage.has_node("VitalBattleClock") and ui.sim.units.pet2.source_pet_id=="hatched_1" and ui.stage.loaded.pet2,"actual ordinary original sea lion fight"):finish();return
	var sim=ui.sim;var base_profile=ui.profile.duplicate(true);base_profile.erase(Vitals.KEY)
	var baseline=sim.get_script().new().setup(sim.book);baseline.start(base_profile,42);baseline.enable_yuanying(base_profile,ui.source)
	var orig=speeds(baseline);var buffed=speeds(sim)
	observed["baseline_speed"]=orig;observed["buffed_speed"]=buffed;observed["base_order"]=baseline.order.duplicate();observed["boosted_order"]=sim.order.duplicate()
	if not ck(buffed.hero1==orig.hero1+500 and buffed.pet2==orig.pet2+100 and buffed.yuan_bank==orig.yuan_bank+100 and buffed.hero2==orig.hero2 and buffed.pet1==orig.pet1 and sim.units.hero1.max_hp==baseline.units.hero1.max_hp+300 and sim.units.hero1.atk==baseline.units.hero1.atk and sim.units.hero1.def==baseline.units.hero1.def,"actual absolute spd once, independent living HP, no attack/defense change"):finish();return
	if not ck(sim.order[0]=="hero1" and sim.actor=="hero1" and sim.order!=baseline.order,"real initial acting order changes from base speed"):finish();return
	var old_order=sim.order.duplicate();var old_pos=sim.pos;var old_round=sim.round_no
	if not ck(click("辅助") and click("元婴参战") and sim.yuan_active=="yuan" and sim.units.hero1.spd==orig.yuan_bank+100 and sim.yuan_reserve.spd==orig.hero1+500 and sim.order==old_order and sim.pos==old_pos,"actual source body switch cannot inherit haste or insert action"):finish();return
	if not ck(click("辅助") and click("人物参战") and sim.yuan_active=="hero" and sim.units.hero1.spd==orig.hero1+500 and sim.order==old_order and sim.round_no==old_round,"actual switch back still same turn"):finish();return
	var raw=FileAccess.get_file_as_bytes(SLOT)
	# Natural idle expiry through production battle clock: no snapshot injection.
	if not ck(await wait_until(func():return Time.get_unix_time_from_system()>due and sim.units.hero1.spd==orig.hero1 and sim.units.pet2.spd==orig.pet2 and sim.yuan_reserve.spd==orig.yuan_bank,120000),"real elapsed agility duration removes all exact speed deltas automatically"):finish();return
	var stage_speed=-1
	for row in ui.stage.source_state.units:
		if row.id=="hero1":stage_speed=int(row.spd)
	if not ck(stage_speed==orig.hero1 and speeds(sim)==orig and sim.order==old_order and sim.actor=="hero1" and sim.pos==old_pos and sim.round_no==old_round and sim.units.hero1.max_hp==baseline.units.hero1.max_hp+300 and raw==FileAccess.get_file_as_bytes(SLOT),"expiry reverts actual speeds and HUD, preserves HP treatment independently and current acted order; no reward/write"):finish();return
	var seen=[]
	while sim.result=="" and sim.round_no==old_round and seen.size()<sim.order.size()+1:
		var actor=sim.actor;seen.append(actor)
		if actor.begins_with("enemy"):ui.handle_turn(sim.auto_step())
		else:ui.handle_turn(sim.act("defend",actor))
		await process_frame
	var expected=sim.order.duplicate()
	expected.sort_custom(func(a,b):var sa=Followup.initiative(sim.units[a],sim.round_no);var sb=Followup.initiative(sim.units[b],sim.round_no);return sa>sb if sa!=sb else str(a)<str(b))
	observed["acted_round1"]=seen;observed["next_order"]=sim.order.duplicate()
	if not ck(sim.round_no==old_round+1 and seen==old_order and sim.order==expected and sim.order==baseline.order and sim.order!=old_order and sim.actor==sim.order[0],"real actors each act once, next complete round reorders by actual base speed only"):finish();return
	if not ck(click("返回地图") and await reload_host() and Compare.same_data(ui.profile[Vitals.KEY],ledger) and click("进入斗法"),"cold expired record still not consumed a second time or restarted"):finish();return
	ck(speeds(ui.sim)==orig and ui.sim.order==baseline.order and ui.profile.gold==388 and ui.profile.wins==8,"next actual fight does not reapply speed, no extra win/silver")
	finish()
