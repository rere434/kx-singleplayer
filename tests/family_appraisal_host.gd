extends "res://tests/family_hatch_host.gd"
const Appraise=preload("res://game/hatch_appraisal.gd")
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("FAMILY_APPRAISE_HOST ",JSON.stringify({"passed":passed,"failed":failures,"actual":evidence}));quit(0 if failures.is_empty() else 1)
func window_for_uid(uid:String):
	var w=await open_family()
	if not w:return null
	var door=w.find_child("OpenHatchAppraisal",true,false)
	if not door:return null
	door.pressed.emit();await process_frame
	var a=w.appraisal_window
	if not a:return null
	a.lookup.text=uid;a.find_uid()
	return a if a.chosen==uid else null
func run():
	root.size=Vector2i(1280,800);var seed="";var home=OS.get_environment("HOME")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--verified-slot="):seed=arg.trim_prefix("--verified-slot=")
	if not ck(home.get_file().begins_with("kx-appraisal-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT) and FileAccess.file_exists(seed),"isolated fresh host from M60 paid queue"):done();return
	var sha=FileAccess.get_sha256(seed);var p=JSON.parse_string(FileAccess.get_file_as_string(seed)).profile
	if not ck(p.gold==720 and p.wins==10 and p.pets.size()==22 and p[Family.KEY].slots.size()==9 and not p.has(Appraise.KEY),"22 real pets, 9 paid living eggs, 720 real ordinary balance, no exhibition currency"):done();return
	write_opt("user://rules.local.json",{"initial_xp_curve":"interpreted_source","source_xp_numerator":1,"source_xp_denominator":10000,"reward_xp":2150})
	write_opt(Immortal.LOCAL,{"seconds_per_point":1,"crystals_required":3,"crystal_chance_pct":100})
	var f=FileAccess.open(SLOT,FileAccess.WRITE);f.store_buffer(FileAccess.get_file_as_bytes(seed));f.close()
	var ref=p.pets.hatched_21.birth6.uid;var s2=p[Family.KEY].slots["海洋系:2"];var other=s2.pet.birth6.uid
	if not ck(await start_seed() and click("捕兽与出征") and click("孵化所"),"real 5670 ordinary world -> pet incubation"):done();return
	var a=await window_for_uid(ref)
	if not ck(a!=null and a.service.current(true) and a.picker.item_count>0 and a.cells.item_count==8 and a.projected.has(other),"original family view -> original comparison host -> find hatch_21 by UID, exactly eight Bubu eggs"):done();return
	if not ck(a.cell_id==other and not a.compare_btn.disabled,"correct mature individual actually selected"):done();return
	a.compare_btn.pressed.emit()
	if not ck(a.result.text=="" and a.notice.text.contains("均须已鉴定"),"no unpurchased stats"):done();return
	a.batch_btn.pressed.emit();if not ck(a.quote.is_empty() and a.notice.text.contains("不足") and disk().profile.gold==720,"eight x100 over the 720 available: whole batch rejected before a single coin is spent"):done();return
	a.fee_btn.pressed.emit()
	if not ck(a.quote.selected.size()==2 and a.quote.total_native==20000 and a.quote.fee==200 and a.notice.text.contains("10000"),"actual confirmation: native two=20,000, local fee=200"):done();return
	var old_hash=FileAccess.get_sha256(SLOT);a.cancel_btn.pressed.emit()
	if not ck(FileAccess.get_sha256(SLOT)==old_hash and not ui.profile.has(Appraise.KEY),"cancel is read-only"):done();return
	a.fee_btn.pressed.emit();lock_now();a.ok_btn.pressed.emit();unlock()
	if not ck(a.notice.text.contains("保存失败") and FileAccess.get_sha256(SLOT)==old_hash and ui.profile.gold==720 and not ui.profile.has(Appraise.KEY),"failed real disk write keeps 720/unsupported appraisal unpaid"):done();return
	a.fee_btn.pressed.emit();a.ok_btn.pressed.emit();var actual=disk().profile
	if not ck(actual.gold==520 and actual[Appraise.KEY].receipts.size()==2 and actual[Family.KEY]==p[Family.KEY] and actual.pets==p.pets and DirectWallet.ledger(actual).balance==14 and FileAccess.get_sha256(SLOT+".bak")==old_hash,"actual atomic 720 -> 520, 14 earned spirit unchanged, original pets/bay not rerolled"):done();return
	a.compare_btn.pressed.emit();var numbers=a.result.text
	if not ck(numbers.split("\n").size()==6 and numbers.contains("初始生命") and numbers.contains("幸运") and a.notice.text.contains("不等于幻化评分"),"six signed real deltas, no effect score inventing"):done();return
	a.fee_btn.pressed.emit()
	if not ck(a.quote.is_empty() and a.notice.text.contains("没有需要鉴定") and disk().profile.gold==520,"no duplicate confirmation/charge"):done();return
	var w=a.parent_view;a.queue_free();await process_frame;w.queue_free();await process_frame
	if not ck(click("返回探索") and await reload_world() and click("捕兽与出征") and click("孵化所"),"cold close/re-enter ordinary world and incubator"):done();return
	a=await window_for_uid(ref)
	if not ck(a!=null and a.cell_id==other,"same individual reselected, no generated dummy"):done();return
	a.compare_btn.pressed.emit()
	if not ck(a.result.text==numbers and ui.profile.gold==520 and ui.profile[Appraise.KEY].receipts.has(ref) and ui.profile[Appraise.KEY].receipts.has(other) and FileAccess.get_sha256(seed)==sha,"real final cold save, identical six values by UID and original input untouched"):done();return
	evidence={"paid":200,"native_gold_sample":20000,"old_wallet":720,"new_wallet":520,"unchanged_spirit":14,"actual_comparison":numbers,"slot":ProjectSettings.globalize_path(SLOT)};done()
