extends "res://tests/paired_refined_dragon_host.gd"
func finish():
	if is_instance_valid(ui):ui.free()
	print("PAIRED_HIGH_SET ",JSON.stringify({"checks":passed,"errors":failures,"actual":measures}));quit(0 if failures.is_empty() else 1)
func run():
	var h=OS.get_environment("HOME");root.size=Vector2i(1280,800)
	if not ck(h.get_file().begins_with("kx-paired-high-host-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and FileAccess.file_exists(SLOT),"isolated existing real gear slot; no public resources/saves"):finish();return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):external=arg.trim_prefix("--asset-root=")
	var p=disk().profile;var original="150030";var a1="150031";var a2="150032";var a3="150033";var initial=int(p.gold)
	if not ck(p.wins==26 and State.record(p,"140030").uid==7 and Pair.inspect(p).slots.ear=="4" and not p.inventory.has(original) and not p.inventory.has(a1) and not p.inventory.has(a2) and not p.inventory.has(a3),"real completed 26-win M70 and no generated target equipment"):finish();return
	# This isolated accessibility test changes a single normal-win reward once. Neither gear prices nor inventory entries are edited.
	var local="user://rules.local.json";var file=FileAccess.open(local,FileAccess.WRITE);file.store_string('{"reward_gold":68000}');file.close()
	if not ck(await start_host() and int(ui.book.values.reward_gold)==68000 and await duel() and int(disk().profile.gold)==initial+68000 and disk().profile.wins==27,"funding solely from one actual win under explicit isolated 68000 silver override (production 72)"):finish();return
	DirAccess.remove_absolute(ProjectSettings.globalize_path(local))
	if not ck(await reload_host() and int(ui.book.values.reward_gold)==72 and open_bag() and click("饰品铺 · 单机试营业"),"normal game config restored before any purchase or high battle"):finish();return
	var sg
	for n in ui.body.find_children("*","VBoxContainer",true,false):
		if "shelf_buttons" in n:sg=n;break
	if not ck(sg!=null and sg.system.items.has(original) and sg.system.price(original)>0,"actual ordinary source shop and price for four 150030, not equipment gifts"):finish();return
	var price=int(sg.system.price(original));var start=int(ui.profile.gold)
	for i in 4:
		if not buy_id(sg,original):break
	if not ck(ui.profile.inventory.get(original,0)==4 and int(ui.profile.gold)==start-4*price,"four real original earrings purchased at actual price for each"):finish();return
	sg.back.pressed.emit();var q=open_smith()
	if not ck(q!=null and mend(q,original,a1) and mend(q,a1,a2) and mend(q,a2,a3) and mend(q,original,a1) and mend(q,a1,a2) and mend(q,original,a1) and click("返回人物背包"),"six native quality upgrades give four distinct, actual same-family earrings without cloning"):finish();return
	var before=int(ui.profile.gold);var add=open_add()
	if not ck(add!=null and int(add.system.policy.tier_prices["11"])==7500 and add.system.facts.material_tiers["11"].points==72000,"production +11 package price and source experience are unmodified"):finish();return
	var uids={}
	for id in [original,a1,a2,a3]:
		if not to_twelve(add,id):break
		uids[id]=int(State.record(ui.profile,id).uid)
	if not ck(uids.size()==4 and int(ui.profile.gold)==before-60000 and not ui.profile.inventory.has(State.pack_id(11)) and not ui.profile.inventory.has(State.STONE) and click("返回人物背包"),"eight actual +11 packs cost exactly 60000 silver; four independent +12s; all input packs consumed"):finish();return
	var high=high_open()
	if not ck(high!=null and high_pair(high,a3,a2) and attempt(high,true) and high_pair(high,a1,original) and attempt(high,true) and State.record(ui.profile,a3).rank==13 and State.record(ui.profile,a1).rank==13 and not ui.profile.inventory.has(a2) and not ui.profile.inventory.has(original),"two genuine high promotions use distinct real donors once; success draws fixed only in isolated QA"):finish();return
	if not ck(State.record(ui.profile,a3).advanced_add.promotion.donor_uid==uids[a2] and State.record(ui.profile,a1).advanced_add.promotion.donor_uid==uids[original] and click("返回人物背包"),"two +13 source-stage receipts identify which real UID was consumed for each"):finish();return
	var u=bag();var d=dialog(u,"ear")
	if not ck(actu(d,"rest:4") and not Pair.inspect(ui.profile).slots.has("ear"),"prior M69/M70 earring preserved in independent storage, not used as high donor"):finish();return
	await close_dialog(u);u.show_purchase(a1);u.wear.pressed.emit();d=dialog(u,"ear")
	if not ck(actu(d,"marked:"+a3) and Pair.inspect(ui.profile).slots.get("ear","")==str(uids[a3]),"original +13 promotion receipt moves with actual object to second slot"):finish();return
	var two=High.active_set(ui.profile,ui.book);var native2=ui.book.high_add_source.sets.get("13/2",{})
	if not ck(two.sets.get(13,{}).get("count",0)==2 and same_native(two.sets[13].stats,native2.stats) and not two.sets.has(14) and int(two.battle_power)==int(native2.battle_power),"primary+secondary +13 set counts two physical UIDs, exact original modifier split from recorded battle power"):finish();return
	var invalid=ui.profile.duplicate(true);invalid[Pair.KEY].pieces[str(uids[a3])].mark.advanced_add.promotion.donor_uid=uids[a1]
	if not ck(Pair.inspect(invalid).is_empty(),"reject 'consumed' UID that still exists on another actual equipped piece"):finish();return
	invalid=ui.profile.duplicate(true);invalid[Pair.KEY].pieces[str(uids[a3])].mark.advanced_add.promotion.donor_uid=uids[original]
	if not ck(Pair.inspect(invalid).is_empty(),"two high promotion receipts cannot claim the same consumed donor"):finish();return
	await close_dialog(u);var vec13=stats(model(ui.profile).units.hero1)
	if not ck(click("返回探索") and await reload_host() and click("进入斗法") and stats(ui.sim.units.hero1)==vec13 and int(ui.sim.units.hero1.high_add_set_proof.get(13,{}).get("count",0))==2 and await auto_win() and click("返回地图") and disk().profile.wins==28 and open_bag(),"cold 28th real win with source +13 two-piece set"):finish();return
	u=bag();d=dialog(u,"ear")
	if not ck(actu(d,"rest:"+str(uids[a3])) and actu(d,"return:"+str(uids[a3])),"return actual +13 and its entire source history for the next real promotion"):finish();return
	await close_dialog(u);u.show_purchase(a1);u.clear_wear.pressed.emit();high=high_open()
	if not ck(high_pair(high,a3,a1) and attempt(high,true) and State.record(ui.profile,a3).rank==14 and State.record(ui.profile,a3).advanced_add.promotion.donor_uid==uids[a1] and not ui.profile.inventory.has(a1) and click("返回人物背包"),"unworn +13 donor consumed once, real original +14 receipt tied to original surviving main UID"):finish();return
	u=bag();u.show_purchase(a3);u.wear.pressed.emit();var first=stats(model(ui.profile).units.hero1);var asfirst=High.active_set(ui.profile,ui.book)
	u.clear_wear.pressed.emit();d=dialog(u,"ear")
	if not ck(actu(d,"marked:"+a3),"actual +14 into second earring slot"):finish();return
	await close_dialog(u);var finalset=High.active_set(ui.profile,ui.book)
	if not ck(same_native(finalset,asfirst) and finalset.sets[13].count==1 and finalset.sets[14].count==1 and stats(model(ui.profile).units.hero1)==first,"one actual +14 applies both original lower-compatible 13/1 and 14/1 set rows; all five statistics identical first vs second alone"):finish();return
	if not ck(click("返回探索") and await reload_host() and click("进入斗法") and stats(ui.sim.units.hero1)==first and same_native(ui.sim.units.hero1.high_add_set_proof,finalset.sets) and await auto_win() and click("返回地图") and disk().profile.wins==29,"actual 29th cold win with +14 sole earring and both original rows"):finish();return
	measures={"wins":29,"qa_reward_once":68000,"regular_win_reward":72,"per_original_piece_silver":price,"four_originals_cost":4*price,"eight_plus11_packs_silver":60000,"actual_uids":uids,"two_plus13_row":native2.stats,"two_plus13_stats":vec13,"one_plus14_rows":finalset.sets,"one_plus14_stats_both_slots":first};finish()
