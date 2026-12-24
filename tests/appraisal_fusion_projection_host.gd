extends "res://tests/family_appraisal_host.gd"
var complete=false
func done():
	if not complete and failures.is_empty():failures.append("host stopped before cold recheck")
	if is_instance_valid(ui):ui.free();ui=null
	print("APPRAISAL_FUSION_PROJECTION_HOST ",JSON.stringify({"passed":passed,"failed":failures,"actual":evidence}));quit(0 if failures.is_empty() else 1)
func panel_for(id:String):
	if not click("捕兽与出征") or not click("孵化所"):return null
	return await window_for_uid(id)
func back_from(a)->bool:
	var w=a.parent_view;a.queue_free();await process_frame;w.queue_free();await process_frame
	return click("返回探索")
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME");var path=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--verified-slot="):path=arg.trim_prefix("--verified-slot=")
	if not ck(home.get_file().begins_with("kx-projection-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT) and FileAccess.file_exists(path),"isolated clone of genuinely paid appraisal"):done();return
	var sha=FileAccess.get_sha256(path);var p=JSON.parse_string(FileAccess.get_file_as_string(path)).profile
	var j=p[Family.KEY].slots["海洋系:2"];var primary=p.pets["hatched_21"];var x=primary.birth6.uid;var y=j.pet.birth6.uid
	if not ck(p.gold==520 and p.wins==10 and p[Appraise.KEY].receipts.size()==2 and p[Appraise.KEY].receipts.has(x) and p[Appraise.KEY].receipts.has(y) and int(primary.level)==1 and int(j.pet.level)==1,"two different real low-level Bubu, already paid comparison; not therefore eligible to fuse"):done();return
	var base={"initial_xp_curve":"interpreted_source","source_xp_numerator":1,"source_xp_denominator":10000,"reward_xp":2150}
	write_opt("user://rules.local.json",base);write_opt(Immortal.LOCAL,{"seconds_per_point":1,"crystals_required":3,"crystal_chance_pct":100})
	var f=FileAccess.open(SLOT,FileAccess.WRITE);f.store_buffer(FileAccess.get_file_as_bytes(path));f.close()
	if not ck(await start_seed(),"cold normal map with real imported 5670 assets"):done();return
	var a=await panel_for(x)
	if not ck(a!=null and a.cell_id==y,"real paid pair selected through same-species normal UI"):done();return
	var file_before=FileAccess.get_sha256(SLOT);a.compare_btn.pressed.emit()
	var args_=a.parent_view.fusion_values
	var r=a.service.compare(ui.profile,x,y,args_);var exact=ui.growth.initials.preview(primary,[j.pet],ui.book.values)
	var gains0={"hp":0,"mp":0,"atk":0,"def":27,"agi":15,"luck":0};var after0={"hp":152,"mp":96,"atk":72,"def":37,"agi":79,"luck":8}
	if not ck(r.ok and r.absorption.ok and exact.ok and same(r.absorption.gains,gains0) and same(r.absorption.after,after0) and same(exact.gains,gains0) and same(exact.after,after0),"same live altar helper: original 37 and 21 positive gaps -> floor 27 and 15; negative/Luck0 ignored"):done();return
	if not ck(a.result.text.contains("若幻化 +27 → 37") and a.result.text.contains("若幻化 +15 → 79") and a.result.text.contains("若幻化 +0 → 8") and a.forecast.text.contains("75.0%") and a.forecast.text.contains("不是原服评分") and a.forecast.text.contains("等级") and a.forecast.text.contains("未消费"),"real visible explicit conditional forecast, six lines plus note"):done();return
	var cold=ui.profile.duplicate(true);cold[Appraise.KEY].receipts.erase(y)
	if not ck(not a.service.compare(cold,x,y,args_).ok and not a.service.compare(cold,x,y,args_).has("absorption"),"one unpaid individual discloses no forecast"):done();return
	var bad=a.service.compare(ui.profile,x,y,{"fusion_rate":1})
	if not ck(bad.ok and not bad.absorption.ok and not bad.absorption.has("gains") and not bad.absorption.has("after") and bad.rows.size()==6,"malformed or unavailable config preserves paid raw values but not an invented outcome"):done();return
	if not ck(FileAccess.get_sha256(SLOT)==file_before and FileAccess.get_sha256(path)==sha and ui.profile[Family.KEY].slots.size()==9 and ui.profile[Appraise.KEY].receipts.size()==2,"multiple views did not spend a currency/grass, consume props or change a save byte"):done();return
	if not ck(await back_from(a),"close normal view"):done();return
	var tuned=base.duplicate();tuned.fusion_rate=0.5;tuned.fusion_rounding="ceil";write_opt("user://rules.local.json",tuned)
	write_opt("user://pet_birth.local.json",{"rate_weight_percent":{"def":50,"luck":100}})
	if not ck(await reload_world(),"full cold reload with local 50%, ceil and per-field weight override"):done();return
	a=await panel_for(x)
	if not ck(a!=null and a.cell_id==y,"exact same paid pair, not re-funded or rerolled"):done();return
	a.compare_btn.pressed.emit();var tuned_result=a.service.compare(ui.profile,x,y,a.parent_view.fusion_values);var gain1={"hp":0,"mp":0,"atk":0,"def":10,"agi":11,"luck":1}
	if not ck(tuned_result.ok and tuned_result.absorption.ok and same(tuned_result.absorption.gains,gain1) and same(ui.growth.initials.preview(primary,[j.pet],ui.book.values).gains,gain1) and a.result.text.contains("若幻化 +10 → 20") and a.result.text.contains("若幻化 +11 → 75") and a.result.text.contains("若幻化 +1 → 9") and a.forecast.text.contains("50.0%"),"same source identities but actual changed rules, including defender weight/rounding/Luck"):done();return
	if not ck(same(disk().profile.pets,p.pets) and same(disk().profile[Family.KEY],p[Family.KEY]) and same(disk().profile[Appraise.KEY],p[Appraise.KEY]) and disk().profile.gold==520 and FileAccess.get_sha256(path)==sha,"after cold check: no charging, fusion, removal or change to either original"):done();return
	evidence={"uids":[x,y],"default":gains0,"overridden":gain1,"silver":520,"same_low_levels":[primary.level,j.pet.level]};complete=true;done()
