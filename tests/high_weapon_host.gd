extends "res://tests/full_gear_addition_host.gd"
# Continue the completed real M43B isolation fixture. All 12 training receipts,
# silver purchases, source weapon and later stones come from the actual host.
func finish():
	if is_instance_valid(ui):ui.free()
	print("HIGH_WEAPON_HOST ",JSON.stringify({"passed":passed,"errors":failures,"evidence":measures}));quit(0 if failures.is_empty() else 1)
func train(c,rank:int)->bool:
	if c.train.disabled:return false
	c.ask_train()
	if not c.confirm.visible:return false
	c.purchase()
	return SchoolWeapon.skill(ui.profile,"431",c.data.policy)==rank
func buy_wear(c,id:String)->bool:
	c.choose(id)
	if c.order.disabled:return false
	c.ask();c.purchase()
	if c.change.disabled:return false
	c.switch()
	return SchoolWeapon.hand(ui.profile)==id
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-high-weapon-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"safe isolated prior checkpoint only"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	var old=disk().profile
	if not ck(int(old.wins)==4 and int(old.level)==131 and int(old.gold)==23064 and old.armor_worn_v1.robe=="133081" and old.equipment_slots.wrist=="121071" and State.record(old,"133081").uid==1 and State.record(old,"121071").uid==2 and SchoolWeapon.hand(old)=="","exact prior M43B genuine four-win fixture"):finish();return
	if not ck(await start_host(),"real existing high fixture cold start"):finish();return
	for i in range(8):
		if not ck(await duel() and int(ui.profile.wins)==i+5,"actual ordinary win receipt "+str(i+5)):finish();return
	if not ck(open_bag(),"actual weapon counter after 12 ordinary victories"):finish();return
	var c=counter()
	if not ck(c!=null and c.data.entries.size()==14 and SchoolWeapon.skill(ui.profile,"431",c.data.policy)==1 and buy_wear(c,"431000"),"true original starter weapon purchase/wear, only own fourteen ordinary items"):finish();return
	for rank in range(2,8):
		if not ck(train(c,rank),"actual paid ordinary native proficiency "+str(rank)):finish();return
	var id="431060";var graded="431061";var next="431071"
	if not ck(buy_wear(c,id) and SchoolWeapon.hand(disk().profile)==id and no_blade(bag().avatar),"true original Lv61 wheel bought and worn, no fabricated model"):finish();return
	var pg=open_socket()
	if not ck(choose(pg,id) and perform(pg,pg.buy3) and perform(pg,pg.unpack3) and perform(pg,pg.weapon1) and set_gem(pg,"8001004") and perform(pg,pg.gem_button) and perform(pg,pg.inlay_button) and perform(pg,pg.buy10) and perform(pg,pg.unpack10) and perform(pg,pg.weapon2),"paid actual first and second weapon stone holes, direct damage250"):finish();return
	pg.second_slot.pressed.emit()
	if not ck(set_gem(pg,"8001012") and perform(pg,pg.gem_button) and perform(pg,pg.inlay_button) and click("返回人物背包"),"second actual high XP10% stone independently"):finish();return
	var add=open_add()
	if not ck(add!=null and add_stone(add,id) and click("返回人物背包"),"real original +1 material purchase and application"):finish();return
	var mark=State.record(ui.profile,id).duplicate(true);var q=open_smith()
	if not ck(mend(q,id,graded) and same_marker(State.record(disk().profile,graded),mark) and SchoolWeapon.hand(ui.profile)==graded and click("返回人物背包"),"actual grade1 unchanged receipt and both holes"):finish();return
	var before=model(ui.profile).units.hero1.duplicate(true)
	var f=open_forge()
	if not ck(f!=null and f.system.advanced_routes.size()==1720 and f.diagnostics.Equip_UpgradeBG.loaded and select_id(f,graded) and f.upgrade.disabled and not f.buy_stone.disabled,"original high weapon window correct gate"):finish();return
	f.buy_stone.pressed.emit();f.confirm.pressed.emit()
	if not ck(f.system.stone_stock(ui.profile)==1 and f.upgrade.disabled and click("返回人物背包"),"true bought stone cannot bypass missing native rank8"):finish();return
	c=counter()
	for rank in range(8,14):
		if not ck(train(c,rank) and SchoolWeapon.skill(ui.profile,"440",c.data.policy)==1,"actual paid newly opened independent proficiency "+str(rank)):finish();return
	var cash=int(ui.profile.gold);f=open_forge()
	for i in range(6):
		var raw=graded if i==0 else next;var dest=str(int(raw)+10)
		if not ck(select_id(f,raw),"actual selected previous same-grade physical weapon "+raw):finish();return
		if i>0:
			f.buy_stone.pressed.emit();f.confirm.pressed.emit()
		if not ck(not f.upgrade.disabled,"actual high edge unlocked by earned rank and stone "+dest):finish();return
		f.upgrade.pressed.emit();f.confirm.pressed.emit()
		if not ck(f.latest==dest and SchoolWeapon.hand(ui.profile)==dest and same_marker(State.record(disk().profile,dest),mark) and disk().profile[SchoolWeapon.RECEIPTS].get(dest)==1 and not disk().profile[SchoolWeapon.RECEIPTS].has(raw) and f.system.stone_stock(ui.profile)==0,"actual real grade1 high transaction exact item/receipt "+dest):finish();return
		next=dest
	if not ck(next=="431121" and f.system.target(next)=="431131" and int(ui.profile.gold)==cash-600 and click("返回人物背包") and select_bag(next) and bag().detail.text.contains("直接附加伤害 +250") and bag().detail.text.contains("仅实战属性"),"six actual guaranteed stones, original Lv121 rank13 checkpoint, no new retail or model"):finish();return
	c=counter();c.choose(next)
	if not ck(c.order.disabled and c.status.text.contains("非货架售品") and SchoolWeapon.skill(ui.profile,"431",c.data.policy)==13 and not c.data.training_offer(ui.profile).ok,"actual final level receipt and independent proficiency ceiling"):finish();return
	if not ck(click("返回探索") and await reload_host() and SchoolWeapon.hand(ui.profile)==next and click("进入斗法"),"cold host actual final high original weapon battle"):finish();return
	var cold=ui.sim.units.hero1.duplicate(true)
	if not ck(cold.atk>before.atk and cold.socket_weapon_damage==250 and cold.get("socket_experience_proof",{}).get("raw_percent")==20 and no_blade(ui.stage.actors.hero1) and State.record(ui.profile,next).uid==mark.uid and State.record(ui.profile,"133081").uid==1 and State.record(ui.profile,"121071").uid==2,"true high attack; actual owner direct gem and two independent XP stones, not borrowed visual"):finish();return
	var level0=int(ui.profile.level);var xp0=int(ui.profile.xp);var base=int(ui.book.values.reward_xp)
	if not ck(await auto_win() and click("返回地图") and int(ui.profile.wins)==13,"real thirteenth ordinary victory with final high weapon"):finish();return
	var earned=(int(ui.profile.level)-level0)*int(ui.book.values.level_xp)+int(ui.profile.xp)-xp0
	ck(earned==base+floori(base*.20) and State.wear_lost(ui.profile,next)==10 and ui.profile[SchoolWeapon.RANK].wins_used==12,"actual owner receives both gems and exactly twelve consumed ordinary training receipts")
	measures={"continued_fixture":true,"start_wins":4,"final_wins":ui.profile.wins,"training_rank":13,"used_wins":ui.profile[SchoolWeapon.RANK].wins_used,"source":graded,"dest":next,"attack_before":before.atk,"attack_after":cold.atk,"uid":mark.uid,"actual_stones":6,"forge_cost":720,"xp_earned":earned,"base_xp":base}
	finish()
