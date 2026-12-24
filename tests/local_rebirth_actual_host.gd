extends "res://tests/journey_ui.gd"
## Real already earned archived strict failure. No battle result, old gear,
## original levels, prior failures or XP edited; actual temporary state
## grows only from visible own independent battle controls and source body.
const R=preload("res://game/local_rebirth.gd")
const Rank=preload("res://game/ascension_authority.gd")
const Rise=preload("res://game/local_ascension.gd")
var measures={}
func finish():
	if failures.is_empty() and not measures.has("final"):ck(false,"complete real cold restoration")
	if is_instance_valid(ui):ui.free()
	print("LOCAL_REBIRTH_ACTUAL ",JSON.stringify({"passed":passed,"errors":failures,"proof":measures,"home":OS.get_environment("HOME")}));quit(0 if failures.is_empty() else 1)
func put_(path:String,v:Dictionary):
	var f=FileAccess.open(path,FileAccess.WRITE);f.store_string(JSON.stringify(v));f.close()
func start_host()->bool:
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui)
	var until=Time.get_ticks_msec()+180000
	while ui.scan_result.is_empty() and Time.get_ticks_msec()<until:await process_frame
	if not ui.scan_result.get("ok",false) or ui.sim==null or ui.block_save:return false
	if ui.screen=="rebirth":return is_instance_valid(page())
	for b in ui.body.find_children("*","Button",true,false):
		if b.text.begins_with("进入地图") and b.is_visible_in_tree() and not b.disabled:
			b.pressed.emit();await process_frame;await process_frame
			return ui.screen=="world"
	return false
func page():return ui.body.find_child("LocalRebirthPage",true,false)
func action_(caption:String)->bool:
	var v=page()
	if v==null or not click(caption) or not v.confirm.visible:return false
	v.confirm.hide();v.confirm.confirmed.emit();await process_frame;await process_frame;return true
func play()->bool:
	if not click("自动 / 手动"):return false
	var until=Time.get_ticks_msec()+120000
	while ui.sim.result=="" and Time.get_ticks_msec()<until:
		if not ui.battle_presentation_blocked():ui.auto_t.timeout.emit()
		await process_frame
	if ui.sim.result!="win":return false
	while ui.battle_presentation_blocked() and Time.get_ticks_msec()<until:await process_frame
	ui.refresh_battle();await process_frame
	return not ui.battle_presentation_blocked()
func run():
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED;root.size=Vector2i(1280,800)
	var h=OS.get_environment("HOME");var seed=OS.get_environment("KX_REAL_REBIRTH_PROFILE")
	if not ck(h.get_file().begins_with("kx-m82-rebirth-actual-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and FileAccess.file_exists(SLOT) and FileAccess.file_exists(seed) and FileAccess.get_sha256(SLOT)==FileAccess.get_sha256(seed),"exact prior actual historical failure copied into isolated writable slot"):finish();return
	var source_sha=FileAccess.get_sha256(seed)
	put_("user://rules.local.json",{"initial_xp_curve":"flat","level_xp":1,"pet_level_xp":1,"reward_xp":45,"reward_gold":72})
	put_("user://presentation.local.json",{"mode":"fast"})
	put_(Rise.ASCEND_OVERRIDE,{"allow_substitute":true,"retry_on_defeat":false})
	put_(R.OVER,{})
	if not ck(await start_host() and ui.screen=="world","actual previous legitimate named archive cold open"):finish();return
	var old=disk().profile;var exact=FileAccess.get_sha256(SLOT);var initial=Rank.status(old)
	if not ck(exact==source_sha and initial.phase=="failed" and initial.record.waves.size()==5 and initial.record.waves.back().result=="lose" and old.level==148 and old.wins==6 and old.local_yuanying.level==130 and not old.has(R.KEY),"old authentic four wins then fifth strict failure; exact 148/130 and 6 ordinary wins"):finish();return
	if not ck(click("资源台") and click("兵解恢复 · 本机可选") and is_instance_valid(page()) and page().status.text.contains("严格默认关闭") and not click("确认开始本机兵解（临时1级）") and FileAccess.get_sha256(SLOT)==exact,"strict default true source existing failure preserved, not available"):finish();return
	var policy={"allow_local":true,"target_level":4,"xp_per_level":100,"xp_per_win":100}
	put_(R.OVER,policy)
	if not ck(click("返回资源台") and click("兵解恢复 · 本机可选") and await action_("确认开始本机兵解（临时1级）"),"explicit isolated local recovery and one real UI confirmation"):finish();return
	var opened=disk().profile;var st=R.status(opened,ui.source)
	if not ck(st.ok and st.active.level==1 and st.active.xp==0 and st.active.failed_record==initial.record and R.frozen_hash(opened)==R.frozen_hash(old) and R.locked(opened) and ui.screen=="rebirth","actual original archive sealed, independent temporary level1 only"):finish();return
	var active_sha=FileAccess.get_sha256(SLOT);ui.enter_world();ui.save()
	if not ck(ui.screen=="rebirth" and FileAccess.get_sha256(SLOT)==active_sha and not click("确认回复真身（仅恢复失败前）"),"direct old-world or general save escape impossible, cannot restore before genuine wins"):finish();return
	put_(R.OVER,{"allow_local":false});ui.rebirth_page()
	if not ck(page().status.text.contains("冻结参数") and not click("开始本机兵解历练斗法") and await reload_host() and ui.screen=="rebirth" and FileAccess.get_sha256(SLOT)==active_sha and not click("确认回复真身（仅恢复失败前）"),"actual turning off policy and cold cannot escape to previous body or overwrite sealed archive"):finish();return
	put_(R.OVER,policy);ui.rebirth_page()
	var records=[]
	for i in 3:
		var pre=disk().profile;var before_sha=FileAccess.get_sha256(SLOT);var before_state=R.status(pre,ui.source)
		if not ck(before_state.ok and before_state.active.level==i+1 and click("开始本机兵解历练斗法") and ui.screen=="battle" and ui.sparring_backup.has("rebirth_plan"),"actual independently leveled body enters source-rendered combat "+str(i+1)):finish();return
		var plan=ui.sparring_backup.rebirth_plan
		if not ck(ui.sim.battle_id=="" and ui.sim.yuan_context.is_empty() and not ui.sim.units.has("pet1") and not ui.sim.units.has("pet2") and ui.sim.units.hero1.name==old.created_role.name and ui.stage.loaded.hero1 and ui.stage.loaded.enemy1 and ui.stage.loaded.enemy2 and FileAccess.get_sha256(SLOT)==before_sha,"true user body and exact two native enemies, no previous Yuan/pets/ordinary ticket"):finish();return
		if not ck(await play() and ui.sim.result=="win" and ui.sim.units.enemy1.hp==0 and ui.sim.units.enemy2.hp==0 and FileAccess.get_sha256(SLOT)==before_sha,"actual genuine combat outcome; no automatic ordinary reward/experience"):finish();return
		if i==0:
			var lock=ProjectSettings.globalize_path(SLOT)+".writing"
			if not ck(DirAccess.make_dir_absolute(lock)==OK and click("保存本次真实历练经验") and not plan.settled and FileAccess.get_sha256(SLOT)==before_sha,"actual CAS-rejected save preserves true combat and frozen old profile"):finish();return
			DirAccess.remove_absolute(lock)
		if not ck(click("保存本次真实历练经验"),"actual explicit save of one genuine winning fight"):finish();return
		var after=disk().profile;var progress=R.status(after,ui.source)
		if not ck(plan.settled and progress.ok and progress.active.level==i+2 and progress.active.xp==0 and progress.active.battles.size()==i+1 and R.frozen_hash(after)==R.frozen_hash(old) and not click("保存本次真实历练经验"),"actual temporary +100 XP, one level, no old ordinary reward or duplicate"):finish();return
		records.append(progress.active.battles.back().duplicate(true))
		if not ck(click("返回兵解历练") and ui.screen=="rebirth","real dedicated return, no ordinary map or auto retry"):finish();return
		if i==0:
			var sha=FileAccess.get_sha256(SLOT)
			if not ck(await reload_host() and ui.screen=="rebirth" and FileAccess.get_sha256(SLOT)==sha and R.status(disk().profile,ui.source).active.level==2,"actual cold mid-progress resumes temporary level2 exactly"):finish();return
	var ready=disk().profile
	if not ck(R.status(ready,ui.source).active.level==4 and not click("开始本机兵解历练斗法") and await action_("确认回复真身（仅恢复失败前）"),"real independently earned threshold, separate user restore confirmation"):finish();return
	var final=disk().profile;var hist=R.status(final,ui.source);var want=old.duplicate(true);want.erase(Rank.KEY)
	if not ck(hist.ok and not R.locked(final) and hist.history.size()==1 and hist.history[0].failed_record==initial.record and hist.history[0].battles==records and R.frozen_hash(final)==R.digest(want) and Rank.status(final).phase=="mortal" and Rank.status(final).rank==0 and Rise.eligibility(final,ui.source).eligible and final.local_yuanying==old.local_yuanying and final.pets==old.pets and final.inventory==old.inventory and final.gold==old.gold and final.wins==old.wins and final.level==old.level and final.xp==old.xp and not final.has("local_god_power_v1"),"only lawful former rank0 gate reopened; same old owned records/level/Yuan/GP/XP/6 wins and original failure archived"):finish();return
	var final_sha=FileAccess.get_sha256(SLOT);put_(R.OVER,{})
	if not ck(await reload_host() and ui.screen=="world" and FileAccess.get_sha256(SLOT)==final_sha and FileAccess.get_sha256(seed)==source_sha and R.status(disk().profile,ui.source).history.size()==1 and Rise.eligibility(disk().profile,ui.source).eligible and not R.begin_candidate(disk().profile,ui.source).ok,"actual strict final cold restored body and all original old seed bytes, no repeated restore or automatically earned ascension"):finish();return
	measures={"archive_sha":source_sha,"original_failure":initial.record,"local_policy":policy,"actual_receipts":records,"final":{"sha":final_sha,"rank":0,"old_level":final.level,"yuan":final.local_yuanying.level,"old_wins":final.wins,"old_gold":final.gold}}
	finish()
