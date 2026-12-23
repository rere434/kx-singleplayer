extends "res://tests/ordinary_capture_host.gd"
const Journal=preload("res://game/pet_journal.gd")
func finish():
	if is_instance_valid(ui):ui.free()
	print("PET_JOURNAL_HOST ",JSON.stringify({"passed":passed,"errors":failures,"example":measures}));quit(0 if failures.is_empty() else 1)
func readout(page,uid:String)->bool:
	for i in page.journal_pets.item_count:
		if page.journal_pets.get_item_metadata(i).uid==uid:
			page.journal_pets.select(i);page.journal_pets.item_selected.emit(i);return true
	return false
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-pet-journal-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and not FileAccess.file_exists(SLOT),"isolated fresh named profile"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	if not ck(await launch_new() and click("捕兽与出征") and click("行历"),"new character opens new tab of existing pet page"):finish();return
	var page=view(ui.body,"taming_requested")
	var before=ui.profile.duplicate(true);var bytes=FileAccess.get_file_as_bytes(SLOT)
	ck(page.journal_header.text.contains("已见 0 种") and page.journal_header.text.contains("普通实抓 0 只") and page.journal_header.text.contains("有实战收据 0 只"),"newborn owned pets not falsely seen/caught or used")
	page.render_journal();ck(before==ui.profile and bytes==FileAccess.get_file_as_bytes(SLOT) and not before.has(Journal.KEY),"just reading history never writes or invents evidence")
	if not ck(click("返回探索") and choose_map("southgate") and click("进入斗法") and await wait_for_owner(),"real southern gate field and actual owner turn"):finish();return
	var br=ui.stage.get_node("BattleHUD").wild_capture
	br.sys.rng.seed=roll(br.sys.chance(ui.sim.units.enemy1),true)
	if not ck(click("捕捉"),"open real capture input"):finish();return
	ui.block_save=true;step_target("enemy1");ui.block_save=false
	ck(br.response.code=="disk" and not ui.profile.has(Journal.KEY) and not disk().profile.has(Journal.KEY),"failed existing capture save has no history leak")
	step_target("enemy1")
	if not ck(br.response.code=="caught","same RNG succeeds and stores animal normally"):finish();return
	var id=br.response.pet_id;var b=disk().profile.capture.cages[id].pet.birth6;var uid=b.uid
	var j=disk().profile[Journal.KEY]
	ck(j.seen.size()==2 and j.seen.has("100110") and j.seen.has("401800") and j.individuals[uid].acq.route=="ordinary_local" and not j.individuals[uid].released and not j.individuals[uid].entered and int(disk().profile.gold)==0,"both actual foes observed on committed catch, captured not yet owned/used, no payout")
	if not ck(click("返回地图") and await reload_host() and click("捕兽与出征") and click("行历"),"retreat without victory, cold reopen existing menu"):finish();return
	page=view(ui.body,"taming_requested")
	if not ck(readout(page,uid) and page.journal_detail.text.contains("笼中") and page.journal_detail.text.contains("实抓 · 南门普通战") and page.journal_detail.text.contains("怪物 10033") and page.journal_detail.text.contains("幸运") and page.journal_header.text.contains("已见 2 种") and page.journal_header.text.contains("普通实抓 1 只"),"durable cage card shows exact source and all six, distinct from unowned chieftain"):finish();return
	if not ck(click("在牢笼 / 出征页定位该个体") and page.tab_idx==1 and page.picked_cage==id and click_access("放出") and click("查看储备 / 出征  →") and page.picked_pet==id,"source card jumps to real cage then released specific roster entry"):finish();return
	ck(disk().profile[Journal.KEY].individuals[uid].released and ui.profile.pets[id].birth6.born==b.born,"release marker written with existing transaction; no reroll")
	if not ck(click("行历") and readout(page,uid) and page.journal_detail.text.contains("储备") and page.journal_detail.text.contains("尚无存档实战收据") and click("在牢笼 / 出征页定位该个体") and page.picked_pet==id and click("登记为候补副将"),"same named pet jumps to roster and registers real available reserve"):finish();return
	if not ck(click("返回探索") and click("进入斗法") and await wait_for_owner(),"second real southern gate encounter with reserve"):finish();return
	ck(not disk().profile[Journal.KEY].individuals[uid].entered,"registration alone never counts as actual field use")
	if not ck(await owner_swap(id) and ui.sim.units.pet1.source_pet_id==id,"owner summons exact captured pet; original model/skill slot"):finish();return
	ck(ui.sim.units.pet1.source_appearance=="monster_400","real sea lion body used")
	if not ck(await auto_win(),"real rewarded battle with swapped captured pet won"):finish();return
	var prof=disk().profile;j=prof[Journal.KEY];var a=j.individuals[uid]
	ck(int(prof.wins)==1 and int(prof.gold)==72 and a.entered and int(a.wins)==1 and int(a.earned)>0 and int(prof.pets[id].xp)==int(a.earned) and not prof.pets[id].deployed,"only existing real XP pool; records actual entered deputy, no permanent promotion")
	ui.refresh_battle();ck(disk().profile[Journal.KEY]==j,"refresh victory cannot double record use or XP")
	if not ck(click("返回地图") and await reload_host() and click("捕兽与出征") and click("行历"),"after win cold reopen roster/history"):finish();return
	page=view(ui.body,"taming_requested");ck(readout(page,uid) and page.journal_detail.text.contains("第1候补") and page.journal_detail.text.contains("已结算胜场 1") and page.journal_detail.text.contains("记录经验 +"+str(int(a.earned))),"distinct current reserve and actual historical win label")
	if not ck(click("返回探索") and click("进入斗法") and await wait_for_owner(),"new legitimately earned catch opportunity"):finish();return
	br=ui.stage.get_node("BattleHUD").wild_capture;br.sys.rng.seed=roll(br.sys.chance(ui.sim.units.enemy1),true)
	if not ck(click("捕捉"),"same species second wild pet"):finish();return
	step_target("enemy1")
	if not ck(br.response.code=="caught","second independent real catch"):finish();return
	var id2=br.response.pet_id;var b2=disk().profile.capture.cages[id2].pet.birth6;var uid2=b2.uid
	ck(uid2!=uid and b2.born!=b.born and b2.type_id==b.type_id,"two sea lions have separate UIDs and six initial vectors")
	if not ck(click("返回地图") and await reload_host() and click("捕兽与出征") and click("行历"),"both specimens survive reload"):finish();return
	page=view(ui.body,"taming_requested")
	ck(page.journal_header.text.contains("普通实抓 2 只") and page.journal_header.text.contains("已见 2 种"),"one seen species can have multiple real caught individuals")
	ck(readout(page,uid) and page.journal_detail.text.contains("第1候补") and readout(page,uid2) and page.journal_detail.text.contains("笼中"),"same species can select different individual cards")
	var copy=ui.profile.duplicate(true);copy[Journal.KEY]={"version":1,"seen":{},"individuals":{"bad":{}}};var saved=copy.duplicate(true)
	var res=Journal.project(copy,ui.growth.initials)
	ck(not res.intact and res.individuals.size()>0 and copy==saved,"malformed optional log never mutates real profile or claims bogus history")
	var prior=ui.profile.duplicate(true);var old=prior.duplicate(true);old.erase(Journal.KEY)
	res=Journal.project(old,ui.growth.initials)
	ck(res.intact and res.individuals.any(func(r):return r.uid==uid and r.acq.route=="ordinary_local" and not r.entered),"pre-M19 old valid acquisition stays real; no invented prior participation")
	var duplicates=ui.profile.duplicate(true);duplicates.pets["duplicate_fixture"]=duplicates.pets[id].duplicate(true)
	res=Journal.project(duplicates,ui.growth.initials)
	ck(not res.individuals.any(func(r):return r.verified and r.uid==uid),"duplicate live UIDs cannot both count as authenticated individuals")
	var fake=ui.profile.duplicate(true);fake[Journal.KEY].individuals[uid].acq.receipt="ordinary:fake:broken:wrong:100110"
	ck(not Journal.project(fake,ui.growth.initials).intact,"invalid archived receipt is not silently accepted")
	measures={"caught1":id,"born1":b.born,"caught2":id2,"born2":b2.born,"same_type":b2.type_id,"actual_wins":a.wins,"earned_xp":a.earned,"silver":prof.gold}
	finish()
