extends "res://tests/family_hatch_host.gd"
var finished_all=false
func done():
	if not finished_all and failures.is_empty():failures.append("legacy custody test stopped before cold recheck")
	if is_instance_valid(ui):ui.free();ui=null
	print("LEGACY_EGG_CUSTODY_HOST ",JSON.stringify({"passed":passed,"failed":failures,"actual":evidence}));quit(0 if failures.is_empty() else 1)
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME");var path=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--verified-slot="):path=arg.trim_prefix("--verified-slot=")
	if not ck(h.get_file().begins_with("kx-legacy-custody-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and not FileAccess.file_exists(SLOT) and FileAccess.file_exists(path),"disposable clone only"):done();return
	var p=JSON.parse_string(FileAccess.get_file_as_string(path)).profile;var sha=FileAccess.get_sha256(path);var j=p.get("egg_hatch",{}).get("job",{});var uid=j.get("pet",{}).get("birth6",{}).get("uid","")
	if not ck(not j.is_empty() and j.held and not uid.is_empty() and p.pets.size()<24 and j.due<int(Time.get_unix_time_from_system()),"previous actual paid mature legacy job retained"):done();return
	write_opt("user://rules.local.json",{"initial_xp_curve":"interpreted_source","source_xp_numerator":1,"source_xp_denominator":10000,"reward_xp":2150})
	write_opt(Immortal.LOCAL,{"seconds_per_point":1,"crystals_required":3,"crystal_chance_pct":100})
	var f=FileAccess.open(SLOT,FileAccess.WRITE);f.store_buffer(FileAccess.get_file_as_bytes(path));f.close()
	if not ck(await start_seed() and click("捕兽与出征") and click("孵化所"),"real old save, local incubator action"):done();return
	var panel=await hatch_view()
	if not ck(panel!=null and panel.service.can_claim().ok and panel.service.job().pet.birth6.uid==uid,"legitimate prior payment and identity recognized"):done();return
	var svc=panel.service;var actually=svc.profile;var bad=actually.duplicate(true);var copy=j.duplicate(true);copy.id="different-occupant"
	bad[Family.KEY]={"slots":{"海洋系:6":copy}}
	var oldsha=FileAccess.get_sha256(SLOT);svc.profile=bad;var reject=svc.claim();svc.profile=actually
	if not ck(not reject.ok and reject.get("code")=="custody" and str(reject.message).contains("其他批量孵化格") and FileAccess.get_sha256(SLOT)==oldsha,"bad in-memory family-grid UID blocks OLD actual claim path before any storage write"):done();return
	panel.claim_btn.pressed.emit();await process_frame
	var got=disk().profile
	if not ck(got.egg_hatch.job.is_empty() and got.pets.size()==p.pets.size()+1 and got.pets[j.id].birth6.uid==uid and got.gold==p.gold and got[Packs.KEY]==p[Packs.KEY],"real, nonconflicting old-form paid egg grants the same animal once"):done();return
	if not ck(click("返回探索") and await reload_world() and ui.profile.pets[j.id].birth6.uid==uid and ui.profile.egg_hatch.job.is_empty() and FileAccess.get_sha256(path)==sha,"legally saved egg survives cold restart; source unchanged"):done();return
	evidence={"uid":uid,"species":j.pet.name,"roster":[p.pets.size(),got.pets.size()],"silver":got.gold};finished_all=true;done()
