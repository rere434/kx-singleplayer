extends "res://tests/ordinary_capture_host.gd"
const Bathroom=preload("res://game/roster_bath.gd")
var phase="boot";var evidence={};var seed="";var seed_sha="";var source_path=""
func finish():
	if phase!="complete" and failures.is_empty():failures.append("early "+phase)
	if is_instance_valid(ui):ui.free();ui=null
	print("ROSTER_BATH_HOST ",JSON.stringify({"passed":passed,"errors":failures,"phase":phase,"evidence":evidence,"slot":ProjectSettings.globalize_path(SLOT)}));quit(0 if failures.is_empty() else 1)
func policy(val:String):
	var f=FileAccess.open(Bathroom.OVER,FileAccess.WRITE);f.store_string(val);f.close()
func dialog():
	if ui.screen=="world" and not click("幻兽与装备"):return null
	if ui.screen!="pets" or not click("清洁 / 洗澡"):return null
	return ui.body.get_node_or_null("RosterBathDialog")
func run():
	root.size=Vector2i(1280,810);var h=OS.get_environment("HOME")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--verified-slot="):seed=a.trim_prefix("--verified-slot=")
		if a.begins_with("--asset-root="):source_path=a.trim_prefix("--asset-root=")
	if not ck(h.get_file().begins_with("kx-roster-bath-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and not FileAccess.file_exists(SLOT) and FileAccess.file_exists(seed),"isolated genuine saved character, no credit injection"):finish();return
	seed_sha=FileAccess.get_sha256(seed);var file=FileAccess.open(SLOT,FileAccess.WRITE);file.store_buffer(FileAccess.get_file_as_bytes(seed));file.close()
	var started=await start_host();if not started:printerr("BATH_BOOT ",JSON.stringify({"screen":ui.screen,"source_ok":ui.scan_result.get("ok"),"wallet":ui.profile.get("gold"),"wins":ui.profile.get("wins"),"blocked":ui.block_save}))
	if not ck(started and ui.profile.gold>=10000 and ui.profile.wins>=1,"actual paid-capable ordinary slot"):finish();return
	if not ck(Bathroom.npc_identity(source_path) and not Bathroom.at_npc(ui.world_view.state(),ui.world_view.can_talk_source_quest(false)),"four local source files identify Tao and rate; sample map is not a fake city counter"):finish();return
	phase="capture"
	if not ck(choose_map("southgate") and click("进入斗法") and await wait_for_owner(),"actual fight to acquire second roster member"):finish();return
	var bridge=ui.stage.get_node("BattleHUD").wild_capture;bridge.sys.rng.seed=roll(bridge.sys.chance(ui.sim.units.enemy1),true)
	if not ck(click("捕捉"),"old battle command on actual field"):finish();return
	step_target("enemy1")
	if not ck(bridge.response.get("code")=="caught","earned actual seal, no gift"):finish();return
	var id=bridge.response.pet_id;var receipt=disk().profile.capture.cages[id];var uid=receipt.pet.birth6.uid
	if not ck(click("返回地图") and click("捕兽与出征"),"normal cage screen"):finish();return
	var cage=view(ui.body,"taming_requested");cage.select_tab(1)
	if not ck(click_access("放出") and disk().profile.pets.has(id) and disk().profile.pets[id].birth6.uid==uid and click("返回探索"),"released the same UID into reserve"):finish();return
	phase="wash";var original=disk().profile.duplicate(true);var w=dialog()
	if not ck(w!=null and w.api.anchor and not w.api.onsite and w.action.disabled and not w.api.quote(ui.profile,"npc").ok and not w.api.quote(ui.profile,"offsite").ok,"default gate and no remote appointment fake"):finish();return
	var untouched=FileAccess.get_sha256(SLOT)
	policy('{"allow_offsite_test_counter":2}');w.refresh()
	if not ck(w.action.disabled and FileAccess.get_sha256(SLOT)==untouched,"invalid developer setting fails closed"):finish();return
	policy('{"allow_offsite_test_counter":true}');w.refresh()
	var q=w.api.batch(ui.profile);if not ck(q.ok and q.change and q.rows.size()==ui.profile.pets.size() and q.rows.size()>=2 and not w.action.disabled,"real origin of all current carried individuals; missing cleanliness isn't zero"):finish();return
	var sample=ui.profile.duplicate(true);sample.gold=9999;var r=w.api.quote(sample,"offsite")
	if not ck(not r.ok and r.message.contains("不足") and FileAccess.get_sha256(SLOT)==untouched,"insufficient-funds negative case only; no real slot edited"):finish();return
	for container in ["cage","class","camp","home","city"]:
		var bad=ui.profile.duplicate(true)
		match container:
			"cage":bad.capture.cages["test-conflict"]={"pet":bad.pets[id]}
			"class":bad.local_pet_classroom_v1={"active":{"test-conflict":{"pet":bad.pets[id]}}}
			"camp":bad.local_pet_barracks_v1={"stationed":{"test-conflict":{"pet":bad.pets[id]}}}
			"home":bad.singleplayer_home={"pets":{"test-conflict":bad.pets[id]}}
			"city":bad.local_city_pet_keeper_v1={"v":1,"pets":{"test-conflict":bad.pets[id]}}
		if not ck(not w.api.quote(bad,"offsite").ok and FileAccess.get_sha256(SLOT)==untouched,"cross-custody conflict not cleaned: "+container):finish();return
	w.action.pressed.emit()
	if not ck(w.token>0 and w.action.text=="没问题，开始洗吧！" and w.body_text.text.contains("10000") and w.body_text.text.contains("海狮"),"first click quotes the whole current roster + exact original price"):finish();return
	w.no_.pressed.emit();await process_frame;await process_frame
	if not ck(FileAccess.get_sha256(SLOT)==untouched and not disk().profile.has(Bathroom.RECEIPT),"declining leaves both money and pet records untouched"):finish();return
	w=dialog();if not ck(w!=null,"reopens active paid counter"):finish();return
	w.action.pressed.emit();var lock=ProjectSettings.globalize_path(SLOT)+".writing"
	if not ck(DirAccess.make_dir_absolute(lock)==OK,"isolated deliberate disk denial"):finish();return
	w.action.pressed.emit();DirAccess.remove_absolute(lock)
	if not ck(w.hint.text.contains("保存失败") and ui.profile.gold==original.gold and FileAccess.get_sha256(SLOT)==untouched,"failed payment never cleans or spends"):finish();return
	w.action.pressed.emit();var proof=w.token;w.action.pressed.emit()
	var now=disk().profile;var clean=now.get(Bathroom.RECEIPT,{})
	if not ck(clean.get("paid")==10000 and clean.get("npc")=="4189" and clean.get("uids",[]).size()==original.pets.size() and int(now.gold)==int(original.gold)-10000,"one real payment and actual full carried roster receipt"):finish();return
	for k in original.pets:
		var copy=now.pets[k].duplicate(true);var rec_clean=copy[Bathroom.FIELD];copy.erase(Bathroom.FIELD)
		if not ck(copy==original.pets[k] and rec_clean.uid==copy.birth6.uid and int(rec_clean.value)==0 and Bathroom.row(now.pets[k]).text.begins_with("焕然一新"),"no birth, growth, loyalty, skills or loadout changed: "+k):finish();return
	var final_sha=FileAccess.get_sha256(SLOT)
	if not ck(w.action.disabled and not w.api.quote(ui.profile,"offsite").ok and not w.api.commit(ui.profile,proof,w.save_).ok and final_sha==FileAccess.get_sha256(SLOT),"double confirmation or already-clean roster cannot charge twice"):finish();return
	if not ck(now.wins==original.wins and now.inventory==original.inventory and now.capture==original.capture and FileAccess.get_sha256(seed)==seed_sha,"no achievements/capture rewrites, no original save changes"):finish();return
	evidence={"money_before":int(original.gold),"money_after":int(now.gold),"wins":now.wins,"actual_roster":clean.uids,"caught_uid":uid,"sample_real_city":false};phase="complete";finish()
