extends "res://tests/cooking_host.gd"
func finish():
	if is_instance_valid(ui):ui.free();ui=null
	print("COOKING_OFFICER_HOST ",JSON.stringify({"passed":passed,"errors":failures,"actual":measures}));quit(0 if failures.is_empty() else 1)
func start_seed()->bool:
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui);var limit=Time.get_ticks_msec()+180000
	while (ui.scan_result.is_empty() or ui.scanning!=null) and Time.get_ticks_msec()<limit:await process_frame
	for b in ui.body.find_children("*","Button",true,false):
		if b.text.begins_with("进入地图") and b.is_visible_in_tree() and not b.disabled:
			b.pressed.emit();await process_frame;await process_frame;return ui.screen=="world"
	return false
func run():
	root.size=Vector2i(1280,760);var home=OS.get_environment("HOME");var seed=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--verified-slot="):seed=a.trim_prefix("--verified-slot=")
	if not ck(home.get_file().begins_with("kx-chef-office-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT) and FileAccess.file_exists(seed),"isolated previous real two-cuisine M53 save"):finish();return
	var old=JSON.parse_string(FileAccess.get_file_as_string(seed)).profile
	if not ck(old.wins==1 and old.gold==49 and old.singleplayer_cooking.cuisine_xp["1"]==100 and old.singleplayer_cooking.cuisine_xp["8"]==140 and old.singleplayer_cooking.learned.has("8005"),"actual prior earned recipes and XP, no fabricated chef"):finish();return
	var f=FileAccess.open(SLOT,FileAccess.WRITE);f.store_buffer(FileAccess.get_file_as_bytes(seed));f.close()
	if not ck(await start_seed(),"actual previous exploration cold-loaded"):finish();return
	var k=await kitchen()
	if not ck(k!=null and k.loaded and ui.book.pet_offices.admitted.get("130",{}).has("200600"),"actual original officer catalog and mapped local kitchen ready"):finish();return
	if not ck(select_recipe(k,8,"8005") and await go_to(k),"same real original cave stove and previously learned dish"):finish();return
	var o=k.logic.offer(ui.profile,"8005");var before=disk().profile
	if not ck(o.ok and o.duration==35 and o.recipe.cuisine==8,"actual eligible learned dish with original35 seconds and eighth cuisine"):finish();return
	var ss=k.station_key
	if not ck(click("开始烹饪") and disk().profile.singleplayer_cooking.job.size()==8 and not disk().profile.singleplayer_cooking.job.has("chef_office"),"actual paid timed order; no phantom chef"):finish();return
	var pending=disk().profile
	if not ck(pending.gold==before.gold-o.cost and pending.singleplayer_cooking.job.end-pending.singleplayer_cooking.job.start==35,"original exact amount and duration unchanged"):finish();return
	k.close();await process_frame
	if not ck(await reload_host(),"cold reload in real pending timed order"):finish();return
	k=await kitchen()
	if not ck(k.loaded and k._arrived() and k.station_key==ss and await await_finish(k) and click("出锅领取"),"real elapsed timer, actual original dish payout"):finish();return
	var p=disk().profile;var a=p.singleplayer_cooking
	ck(a.cuisine_xp["8"]==140+o.recipe.profession and a.cuisine_xp["1"]==100 and a.profession_xp==240+o.recipe.profession and a.plates[-1].expires==pending.singleplayer_cooking.job.fresh_until and p.xp==before.xp and p.wins==before.wins,"only original base selected-cuisine XP and exact unboosted expiry; no battle/hero reward")
	ck(not click("出锅领取"),"cannot repeat actual receipt")
	k.close();await process_frame
	if not ck(await reload_host() and disk().profile.singleplayer_cooking==a,"actual cold durable independent cuisine receipt"):finish();return
	measures={"cuisine":"徽菜","before":140,"after":a.cuisine_xp["8"],"other":a.cuisine_xp["1"],"cost":o.cost,"duration":35,"source_rank":o.recipe.level,"scope":"real prior ordinary victory save, no chef present"}
	finish()
