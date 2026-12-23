extends "res://tests/journey_ui.gd"
func finish()->void:
	if is_instance_valid(ui):ui.free()
	print("TAMING_HOST ",JSON.stringify({"checks":passed+failures.size(),"errors":failures,"stations":stations}));quit(0 if failures.is_empty() else 1)
func view(n,signal_name:String):
	if n.has_signal(signal_name):return n
	for ch in n.get_children():
		var got=view(ch,signal_name)
		if got!=null:return got
	return null
func open_request()->bool:
	return click("捕兽与出征") and ui.screen=="capture" and click("本机驯兽委托") and ui.screen=="taming"
func click_access(label_:String)->bool:
	for b in ui.body.find_children("*","Button",true,false):
		if b.accessibility_name==label_ and b.is_visible_in_tree() and not b.disabled:b.pressed.emit();return true
	return false
func pick_pet(w,id:String)->bool:
	for i in w.pet_picker.item_count:
		if str(w.pet_picker.get_item_metadata(i))==id:
			w.pet_picker.select(i);w.pet_picker.item_selected.emit(i);return true
	return false
func run()->void:
	root.size=Vector2i(1280,760)
	var safe=OS.get_environment("KX_TAMING_TMP")
	if not ck(safe.is_absolute_path() and safe.get_file().begins_with("kx-taming-") and ProjectSettings.globalize_path(SLOT).begins_with(safe+"/") and not FileAccess.file_exists(SLOT),"fresh isolated slot"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	if not ck(external.is_absolute_path() and await start_host(),"host opens native exploration"):finish();return
	if not ck(open_request(),"field icon→capture→dedicated taming desk"):finish();return
	var f=view(ui.body,"open_cages");var before=ui.profile.duplicate(true)
	if not ck(f!=null and f.logic._ready and f.actor_view.info().id=="monster_400" and click("酋长委托") and f.actor_view.info().id=="monster_480","both verified native models visible by selection"):finish();return
	if not ck(click("开始委托战") and f.logic.sim!=null and f.stage.loaded.enemy1 and f.stage.loaded.enemy2 and f.stage.actors.enemy1.unit_id=="monster_480","dedicated native real arena"):finish();return
	if not ck(click("自动作战"),"button starts actual combat"):finish();return
	var locked=f.logic.sim.snapshot().duplicate(true);var epoch=f.stage.last_presentation.get("epoch",-1)
	f._do();f._step_auto();f._toggle();f._toggle()
	if not ck(f.stage.presentation_blocked() and f.stage.last_presentation.get("epoch",-1)==epoch and f.logic.sim.snapshot()==locked,"real taming manual and automatic commands both refuse same pending stage gate"):finish();return
	var ticks=1;var until=Time.get_ticks_msec()+180000
	while f.logic.sim.result=="" and ticks<320 and Time.get_ticks_msec()<until:
		if f.stage.presentation_blocked():await process_frame;continue
		f.auto.timeout.emit();ticks+=1;await process_frame
	while is_instance_valid(f.stage) and f.stage.presentation_blocked() and Time.get_ticks_msec()<until:await process_frame
	if not ck(f.logic.sim.result=="win" and f.proof_btn.visible and click("保存胜场"),"real first fight saved through response control"):finish();return
	var rec=disk().profile.local_taming_contracts.records["401800"]
	if not ck(rec.phase=="won" and disk().profile.gold==before.gold and disk().profile.wins==before.wins and disk().profile.get("capture",{}).get("cages",{}).is_empty(),"win is a saved pending reward, not money, XP or cage"):finish();return
	if not ck(await reload_host() and open_request() and click("酋长委托"),"full quit/reopen unclaimed win"):finish();return
	f=view(ui.body,"open_cages")
	if not ck(f.logic.state("401800")=="won" and f.go_btn.disabled and click("收服入笼") and not click("收服入笼"),"claim once in real UI"):finish();return
	var p=disk().profile;var kid=str(p.local_taming_contracts.records["401800"].pet_id)
	if not ck(p.capture.cages.has(kid) and not p.pets.has(kid) and click("打开牢笼") and ui.screen=="capture","claim writes just cage and opens cage tab"):finish();return
	var cp=view(ui.body,"taming_requested")
	if not ck(cp!=null and cp.tab_idx==1 and click("酋长") and click_access("放出") and disk().profile.pets.has(kid),"open real cage by original monster name"):finish();return
	if not ck(click("查看储备 / 出征  →") and pick_pet(cp,kid) and not click("让它出征"),"full slots prevent overwriting pet"):finish();return
	if not ck(pick_pet(cp,"pet2") and click("召回到储备") and pick_pet(cp,kid) and click("让它出征") and disk().profile.pets[kid].deployed,"real recall/select/deploy retained"):finish();return
	if not ck(click("返回探索") and click("进入斗法") and ui.screen=="battle","returns to ordinary map then ordinary encounter"):finish();return
	var me=ui.sim.units.pet2
	if not ck(me.source_type=="401800" and me.source_appearance=="monster_480" and ui.stage.loaded.pet2 and ui.stage.actors.pet2.unit_id=="monster_480" and me.skills==["6101360"],"actual native owned chieftain + expected skill in normal battle"):finish();return
	if not ck(click("自动 / 手动"),"normal HUD auto control"):finish();return
	var n=0;var proc=false;until=Time.get_ticks_msec()+180000
	while ui.sim.result=="" and n<320 and Time.get_ticks_msec()<until:
		# Observe actual single automatic submission, not an unobserved timer
		# racing the probe between presentation frames.
		ui.auto_t.stop()
		if ui.battle_presentation_blocked():await process_frame;continue
		var actor=str(ui.sim.actor);var old_mp=int(me.mp);var hp_before=[ui.sim.units.enemy1.hp,ui.sim.units.enemy2.hp]
		ui.auto_t.timeout.emit();n+=1
		if actor=="pet2" and int(me.mp)<old_mp and (ui.sim.units.enemy1.hp<hp_before[0] or ui.sim.units.enemy2.hp<hp_before[1]) and str(ui.sim.last_message).contains("绝命撕咬"):proc=true
		await process_frame
	print("TAMING_NORMAL_RECEIPT ",JSON.stringify({"result":ui.sim.result,"actions":n,"observed_pet_damage":proc,"pet_mana":me.mp}))
	if not ck(ui.sim.result=="win" and proc,"normal battle solves with pet casting and contributing real damage"):finish();return
	if not ck(int(disk().profile.wins)==int(before.wins)+1 and disk().profile.pets[kid].xp>0 and disk().profile.gold>before.gold,"normal wins and individual XP alone grant ordinary rewards"):finish();return
	if not ck(await reload_host() and ui.profile.pets[kid].deployed and ui.profile.pets[kid].xp>0 and open_request() and click("酋长委托") and not click("开始委托战") and not click("收服入笼"),"restarted save retains deployment and XP; cannot reclaim"):finish();return
	stations.append({"trained":"401800","avatar":"monster_480","skill":"6101360","commission_actions":ticks,"normal_actions":n,"earned_xp":ui.profile.pets[kid].xp,"wins":ui.profile.wins,"cage_id":kid})
	finish()
