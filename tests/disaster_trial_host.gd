extends "res://tests/vital_draughts_host.gd"
const NineTrial=preload("res://game/disaster_trial.gd")
const DisasterReady=preload("res://game/disaster_readiness.gd")
const NineFormation=preload("res://game/local_battle_formation.gd")
var audit={}
var base_profile={}
var raw=PackedByteArray()
var original_sha=""
func finish():
	if is_instance_valid(ui):ui.free()
	print("DISASTER_TRIAL_HOST ",JSON.stringify({"passed":passed,"errors":failures,"actual":audit}));quit(0 if failures.is_empty() else 1)
func test_cfg(between:String,basis:String="max")->Dictionary:
	# Explicit expedited independent training balance, not real 130 gameplay.
	return {"between_waves":between,"lightning_basis":basis,"soldier_hp":75,"soldier_mp":20,"soldier_atk":16,"soldier_def":8,"soldier_spd":45,"king_hp":90,"king_mp":20,"king_atk":22,"king_def":10,"king_spd":50,"final_hp":120,"final_mp":20,"final_atk":30,"final_def":15,"final_spd":55,"king_growth_pct_per_star":0}
func page_():
	return ui.body.find_child("DisasterPracticePage",true,false)
func start_trial(config:Dictionary):
	put(NineTrial.LOCAL,config)
	if not ck(ui.screen=="home" and click("九战预演 · 无奖励"),"actual resource desk entry"):return null
	var screen=page_()
	if not ck(screen!=null and not screen.practice_btn.disabled and screen.original_btn.disabled and screen.report.text.contains("缺件") and screen.report.text.contains("原指南") and not DisasterReady.status(ui.profile).can_begin,"actual fallback and locked original separate, no true qualification"):return null
	if not ck(press(screen.practice_btn) and ui.screen=="battle" and ui.sparring_backup.has("disaster_plan"),"actual no-award nine-battle entry"):return null
	return ui.sparring_backup.disaster_plan
func stable()->bool:
	return raw==FileAccess.get_file_as_bytes(SLOT) and ui.slot_revision==original_sha and Compare.same_data(base_profile,ui.profile) and Compare.same_data(base_profile,disk().profile)
func avail(plan,w:int,between:String,prior:Dictionary={},basis:String="max")->bool:
	var s=ui.sim;var es=NineFormation.disaster_ids(NineTrial.slot_count(w));var enemies=s.units.values().filter(func(u):return u.side=="enemy")
	var actual=ui.stage
	if not ck(plan.sim==s and plan.index==w and enemies.size()==es.size() and s.battle_id=="" and s.yuan_context.is_empty(),"actual distinct wave sim, no receipt, no yuan swap "+str(w+1)):return false
	var ids=[];var n=[]
	for e in enemies:
		ids.append(e.id);n.append(e.name)
		if not ck(actual.loaded.get(e.id,false) and actual.actors[e.id].unit_id==e.source_appearance and e.source_appearance==plan.wave.rows[ids.size()-1].avatar and e.source_type==plan.wave.rows[ids.size()-1].type_id,"real native model independent "+e.id):return false
	if not ck(ids==es and ui.stage.actors.size()==enemies.size()+4 and s.units.hero1.name==base_profile.created_role.name and s.units.pet1.source_pet_id=="starter" and s.units.pet2.source_pet_id=="hatched_1","same actual formal character team and unique seats"):return false
	var seen=[]
	for id in es:
		var handle=actual.actors[id].get_instance_id()
		if handle in seen:return false
		seen.append(handle)
	var percentage=int(NineTrial.Source.LIGHTNING[w]);var verified=[]
	for loss in plan.wave.losses:
		var u=s.units[loss.seat]
		var expected_b=int(loss.max_hp if basis=="max" else loss.from)
		var expect=mini(int(loss.from),roundi(expected_b*percentage*.01))
		if not ck(loss.basis==expected_b and loss.loss==expect and int(u.hp)==int(loss.from)-expect and int(u.mp)==int(loss.mp),"actual thunder HP delta "+loss.seat+" wave"+str(w+1)):return false
		if not prior.is_empty():
			var old=prior[loss.seat]
			var before=mini(int(old.hp),int(u.max_hp))
			var mp=mini(int(old.mp),int(u.max_mp))
			if between=="refill" and int(old.hp)>0:before=int(u.max_hp);mp=int(u.max_mp)
			if not ck(loss.from==before and u.mp==mp,"exact carry/refill selection, downed stay down "+loss.seat):return false
		if not ck(not u.guard and int(u.sleep)==0 and int(u.bind)==0 and int(u.bleed)==0 and int(u.weak)==0 and int(u.formation)==0 and not u.has(Vitals.UNIT),"new wave clears temporary statuses without changing underlying actual unit"):return false
		verified.append({"seat":loss.seat,"loss":loss.loss,"hp":u.hp,"mp":u.mp,"prior":loss.from})
	var hud=actual.get_node("BattleHUD")
	if not ck(not hud.medicine.authorized() and not hud.wild_capture and s.relief==null and stable(),"no real inventory/catch/reward path; formal file stays byte-identical"):return false
	return true
func win_current()->bool:
	if ui.sim.result=="win":return true
	if ui.sim.result!="":return false
	return await auto_win()
func run():
	root.size=Vector2i(1000,600);var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-nine-host-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and not FileAccess.file_exists(SLOT),"fresh independent formal account"):finish();return
	put(Hatch.OVER,{"seconds":1})
	if not ck(await new_adventure() and ui.profile.gold==0 and ui.profile.wins==0 and ui.profile.pets.size()==1,"actual newly created formal role, no gifts"):finish();return
	if not ck(click("进入斗法") and await auto_win() and ui.profile.gold==72 and ui.profile.wins==1 and click("返回地图"),"actually earn first win-silver before practice"):finish();return
	if not ck(click("捕兽与出征") and click("孵化所"),"actual pet incubator"):finish();return
	var cp=page();var hp=cp.hatch_panel
	if not ck(await wait_until(func():return not hp.service.panel_loading and hp.service.quote().ok),"native egg catalog"):finish();return
	for i in hp.species_picker.item_count:
		if hp.species_picker.get_item_metadata(i).type_id=="100110":hp.species_picker.select(i);hp.species_picker.item_selected.emit(i);break
	if not ck(hp.service.quote().price==40 and press(hp.buy_btn) and press(hp.confirm_btn) and await wait_until(func():return hp.service.remaining()==0,6000),"real spent 40; isolated accelerated incubation timer"):finish();return
	hp.refresh()
	if not ck(press(hp.claim_btn) and cp.picked_pet=="hatched_1" and press(cp.btn_deploy) and ui.profile.gold==32,"actual native sea lion deployed, own UID"):finish();return
	if not ck(click("返回探索") and click("资源台"),"real HUD resource desk"):finish();return
	await process_frame;await process_frame
	base_profile=ui.profile.duplicate(true);raw=FileAccess.get_file_as_bytes(SLOT);original_sha=ui.slot_revision
	if not ck(ui._wild_slot_current() and stable(),"stable actual formal profile before any nine battle"):finish();return
	var plan=start_trial(test_cfg("refill"))
	if plan==null:finish();return
	var result=[]
	var prior={}
	for w in 9:
		await process_frame
		if not await avail(plan,w,"refill",prior):finish();return
		if w==0:
			if not ck(not ui._store_slot(base_profile,ui.world_record).ok and stable(),"even direct guarded save cannot write in this mode"):finish();return
			if not ck(ui.sim.actor in ["hero1","hero2","pet1","pet2"] and click("普攻") and ui.stage.legal==["enemy1"],"manual sole native enemy actual targeting"):finish();return
			step_target("enemy1");await process_frame
		if not ck(await win_current() and plan.completed==w+1 and ui.sim.result=="win" and stable(),"real wave win without formal reward "+str(w+1)):finish();return
		var s=plan.history[-1];prior=s.remaining
		result.append({"wave":w+1,"enemy_count":NineTrial.slot_count(w),"losses":s.losses,"remaining":prior,"result":s.result})
		var next=ui.stage.get_node("BattleHUD/LocalShortcuts").get_node("DisasterNextWave")
		if w<8:
			if not ck(next.visible and not next.disabled and plan.state=="await_next" and click("确认进入第%d战"%(w+2)),"explicit next-wave command only after actual victory"):finish();return
		else:
			if not ck(plan.state=="complete" and plan.history.size()==9 and not next.visible and not plan.advance().ok and stable(),"nine complete, no tenth, no ascension/attempt/reward"):finish();return
	audit.complete_waves=result
	if not ck(click("返回资源台") and ui.screen=="home" and ui.sparring_backup.is_empty() and stable(),"end successful trial restores normal host and actual file"):finish();return
	# Same genuine profile, new carry/max session. Even the easy independent
	# enemies cannot cancel accumulated lightning. Observe an actual defeat.
	plan=start_trial(test_cfg("carry"))
	if plan==null:finish();return
	prior={};var failed=false;var failure_waves=[]
	for w in 9:
		await process_frame
		if not await avail(plan,w,"carry",prior):finish();return
		if ui.sim.result=="":
			await win_current()
		var rec=plan.history[-1] if not plan.history.is_empty() else {}
		if not ck(not rec.is_empty() and rec.wave==w+1 and stable(),"real carry wave settled exclusively in memory"):finish();return
		failure_waves.append({"wave":rec.wave,"result":rec.result,"remaining":rec.remaining,"losses":rec.losses})
		var next=ui.stage.get_node("BattleHUD/LocalShortcuts/DisasterNextWave")
		if plan.state=="failed":
			failed=true
			if not ck(ui.sim.result=="lose" and not next.visible and not plan.advance().ok,"actual loss cannot advance, no automatic resurrection"):finish();return
			break
		prior=rec.remaining
		if not ck(plan.state=="await_next" and click("确认进入第%d战"%(w+2)),"real carry next"):finish();return
	if not ck(failed and click("结束预演") and stable(),"actual lost nine-battle attempt does not touch formal save"):finish();return
	audit.carry_failure=failure_waves
	# Test the alternate actual-current base on two waves, then cancel.
	plan=start_trial(test_cfg("carry","current"))
	if plan==null:finish();return
	if not await avail(plan,0,"carry",{},"current") or not await win_current():finish();return
	prior=plan.history[-1].remaining
	if not ck(click("确认进入第2战"),"actual current-HP option next wave"):finish();return
	await process_frame
	if not await avail(plan,1,"carry",prior,"current"):finish();return
	# Independent guard fixture based on actual private team, explicitly altered
	# carry input (not a real death or edit to any formal player profile).
	var sample=prior.duplicate(true);sample.pet1.hp=0;var old_mode=plan.cfg.between_waves
	plan.cfg.between_waves="refill"
	var detached=plan._make(1,sample)
	plan.cfg.between_waves=old_mode
	if not ck(detached.ok and int(detached.sim.units.pet1.hp)==0 and int(detached.sim.units.pet2.mp)==int(detached.sim.units.pet2.max_mp) and int(detached.sim.units.pet2.hp)>0 and stable(),"separate dead-slot guard: live refill never revives dead unit"):finish();return
	audit.current_second=plan.wave.losses
	if not ck(click("结束预演") and plan.state=="cancelled" and stable(),"cancel during actual wave, no file changes"):finish();return
	if not ck(await reload_host() and stable() and not DisasterReady.status(ui.profile).can_begin and not ui.profile.has(DisasterReady.KEY),"cold reload original exact role and no formal readiness/attempt awarded"):finish();return
	if not ck(click("进入斗法") and await auto_win() and ui.profile.gold==104 and ui.profile.wins==2,"return to normal actual reward path remains intact"):finish();return
	audit.after_normal={"gold":ui.profile.gold,"wins":ui.profile.wins}
	finish()
