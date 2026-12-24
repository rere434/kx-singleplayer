extends "res://tests/main_hand_quality_host.gd"
# Continuation of the actual M39 ten-win host save, not a fixture with granted resources.
func finish():
	if is_instance_valid(ui):ui.free()
	print("FULL_GEAR_ADDITION_HOST ",JSON.stringify({"passed":passed,"errors":failures,"evidence":measures}));quit(0 if failures.is_empty() else 1)
func merchant():
	for n in ui.body.find_children("*","VBoxContainer",true,false):
		if "shelf_buttons" in n:return n
	return null
func open_add():
	if not click("装备追加 · 补天石"):return null
	return ui.body.find_child("AdditionSmith",true,false)
func add_stone(pg,id:String)->bool:
	if not choose(pg,id) or pg.buy_button.disabled:return false
	pg.buy_button.pressed.emit();pg.confirm.pressed.emit()
	if pg.open_button.disabled:return false
	pg.open_button.pressed.emit();pg.confirm.pressed.emit()
	if pg.add_button.disabled:return false
	pg.add_button.pressed.emit();pg.confirm.pressed.emit()
	return pg.status.text.begins_with("已保存") and not ui.profile.inventory.has(State.STONE)
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-full-gear-addition-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"own prior natural ten-win host copy only"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	var weapon="431012";var graded="431013";var robe="133000";var robe_grade="133001";var belt="161000"
	var prior=disk().profile
	if not ck(int(prior.wins)==10 and int(prior.gold)==196 and int(prior.created_role.school_id)==3 and SchoolWeapon.hand(prior)==weapon and prior.inventory.get("431000")==1 and State.record(prior,weapon).uid==1 and State.record(prior,weapon).rank==0 and State.record(prior,weapon).socket.gem=="8001004" and State.record(prior,weapon).socket.gem2=="8001016" and State.wear_lost(prior,weapon)==0,"exact earned M39 checkpoint, no injected resources"):finish();return
	if not ck(await start_host() and open_bag() and click("服装商 · 门派衣服"),"continue actual world with true school clothes merchant"):finish();return
	var shop=merchant();shop.shelf_buttons[0].pressed.emit()
	if not ck(shop.chosen==robe and not shop.buy.disabled,"actual Shura clothing available"):finish();return
	shop.buy.pressed.emit();shop.confirm.pressed.emit()
	if not ck(shop.last_bought==robe and int(ui.profile.gold)==165,"actual 31 silver robe acquired"):finish();return
	shop.back.pressed.emit()
	if not ck(select_bag(robe) and not bag().wear.disabled,"own robe selectable"):finish();return
	bag().wear.pressed.emit()
	if not ck(click("防具商 · 鞋与腰带"),"actual original armor shelf"):finish();return
	shop=merchant()
	if not ck(buy_id(shop,belt) and int(ui.profile.gold)==134,"actual 31 silver agility belt"):finish();return
	shop.back.pressed.emit()
	if not ck(select_bag(belt) and not bag().wear.disabled,"belt selectable"):finish();return
	bag().wear.pressed.emit()
	var u=model(ui.profile).units;var prior_stats=u.hero1.duplicate(true);var other=u.hero2.duplicate(true)
	var pg=open_add()
	if not ck(pg!=null and pg.system.facts.rows.size()==85 and pg.system.facts.armor_rows.size()==800 and pg.system.facts.weapon_rows.size()==1040 and pg.art.diagnostics.Equip_SuperadditionBG.loaded and pg.art.diagnostics.Pack_BG.loaded,"original panel with 160 defense, 208 weapon and old 17 accessory low-addition families"):finish();return
	for id in [weapon,robe,belt]:
		if not ck(add_stone(pg,id) and State.record(disk().profile,id).rank==1 and int(State.record(disk().profile,id).points)==0,"actual 44-silver +1 stone on "+id):finish();return
	ck(ui.profile.gold==2 and State.record(ui.profile,weapon).uid==1 and State.record(ui.profile,weapon).socket.holes==2 and State.record(ui.profile,robe).uid!=State.record(ui.profile,belt).uid,"three paid stones, old weapon UID and both original gems, new independent armor marks")
	if not ck(click("返回人物背包") and select_bag(weapon) and bag().detail.text.contains("追加+1") and click("返回探索") and click("进入斗法"),"actual next fight shows +1 owner physical record"):finish();return
	var raised=ui.sim.units.hero1.duplicate(true)
	if not ck(raised.atk>prior_stats.atk and raised.def>prior_stats.def and raised.spd>prior_stats.spd and raised.max_mp==prior_stats.max_mp and raised.socket_weapon_damage==250 and ui.sim.units.hero2.atk==other.atk and ui.sim.units.hero2.def==other.def and ui.sim.units.hero2.spd==other.spd and no_blade(ui.stage.actors.hero1),"three actual kinds affect only their owner; weapon keeps both gemstones and no fabricated appearance"):finish();return
	if not ck(await auto_win() and click("返回地图") and open_bag() and int(ui.profile.wins)==11,"actual 11th ordinary victory pays stone"):finish();return
	var q=open_smith();var mark=State.record(ui.profile,weapon).duplicate(true)
	if not ck(mend(q,weapon,graded) and same_marker(State.record(disk().profile,graded),mark) and SchoolWeapon.hand(ui.profile)==graded and int(ui.profile.gold)==20,"real next weapon quality preserves exact +1 and both gems/wear"):finish();return
	if not ck(click("返回人物背包") and click("返回探索") and await reload_host() and click("进入斗法"),"cold after actual marked grade3 weapon and two new armor pieces"):finish();return
	var cold=ui.sim.units.hero1.duplicate(true)
	if not ck(cold.atk>raised.atk and cold.socket_weapon_damage==250 and State.record(ui.profile,graded).rank==1 and State.record(ui.profile,graded).uid==1 and await auto_win() and click("返回地图") and open_bag() and int(ui.profile.wins)==12,"actual cold grade3 battle and twelfth victory"):finish();return
	q=open_smith();var robe_mark=State.record(ui.profile,robe).duplicate(true)
	if not ck(mend(q,robe,robe_grade) and same_marker(State.record(disk().profile,robe_grade),robe_mark) and ui.book.armor.worn(ui.profile,"robe")==robe_grade and click("返回人物背包") and click("返回探索") and await duel() and open_bag(),"actual own robe quality change preserves low addition and UID, thirteenth victory"):finish();return
	pg=open_add()
	if not ck(add_stone(pg,graded) and State.record(ui.profile,graded).rank==1 and State.record(ui.profile,graded).points==20 and add_stone(pg,graded) and State.record(ui.profile,graded).rank==2 and State.record(ui.profile,graded).points==0 and State.record(ui.profile,graded).uid==1,"two paid real stones advance grade3 weapon to +2, same UID and gems"):finish();return
	if not ck(click("返回人物背包") and click("返回探索") and await reload_host() and click("进入斗法"),"second cold load with grade3 +2 weapon and grade1 +1 robe"):finish();return
	var final=ui.sim.units.hero1
	ck(final.atk>cold.atk and final.def>cold.def and final.socket_weapon_damage==250 and State.record(ui.profile,graded).socket.gem2=="8001016" and State.record(ui.profile,robe_grade).uid==robe_mark.uid and State.record(ui.profile,belt).rank==1,"real all independent effects persist cold; no copied marks")
	measures={"continued_from_wins":10,"wins":ui.profile.wins,"base":[prior_stats.atk,prior_stats.def,prior_stats.spd],"add":[raised.atk,raised.def,raised.spd],"cold_grade3":[cold.atk,cold.def,cold.spd],"cold_final":[final.atk,final.def,final.spd],"weapon":graded,"weapon_uid":1,"weapon_rank":2,"robe":robe_grade,"robe_uid":robe_mark.uid,"belt_uid":State.record(ui.profile,belt).uid,"gold":ui.profile.gold}
	finish()
