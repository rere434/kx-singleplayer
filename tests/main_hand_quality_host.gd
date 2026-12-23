extends "res://tests/main_hand_gems_host.gd"
func finish():
	if is_instance_valid(ui):ui.free()
	print("MAIN_HAND_QUALITY_HOST ",JSON.stringify({"passed":passed,"errors":failures,"evidence":measures}));quit(0 if failures.is_empty() else 1)
func same_marker(a:Dictionary,b:Dictionary)->bool:
	return not a.is_empty() and JSON.parse_string(JSON.stringify(a))==JSON.parse_string(JSON.stringify(b))
func mend(pg,id:String,dest:String)->bool:
	if not choose(pg,id) or pg.buy_btn.disabled:return false
	pg.buy_btn.pressed.emit();pg.confirm.pressed.emit()
	if pg.mend_btn.disabled:return false
	pg.mend_btn.pressed.emit();pg.confirm.pressed.emit()
	return pg.chosen==dest
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-main-hand-quality-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT),"fresh actual Shura without injected money/items"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	var first="431000";var grade1="431001";var grade2="431002";var target="431012"
	if not ck(await launch_new() and await duel() and open_bag(),"actual first ordinary victory funds weapon"):finish();return
	var c=counter();c.choose(first)
	if not ck(c.school_mode and c.data.entries.size()==14 and not c.order.disabled and c.status.text.contains("仅实战属性"),"original weapon store 14 white goods, no fake blade"):finish();return
	c.ask();c.purchase();c.change.pressed.emit();c.ask_train();c.purchase()
	if not ck(SchoolWeapon.hand(disk().profile)==first and SchoolWeapon.skill(ui.profile,"431",c.data.policy)==2 and int(ui.profile.gold)==21 and no_blade(bag().avatar),"31 silver actual wheel +20 original class training from one victory"):finish();return
	if not ck(click("返回探索") and await duel() and open_bag(),"second real battle creates wear UID"):finish();return
	var uid=int(State.record(ui.profile,first).uid);var pg=open_socket()
	if not ck(pg!=null and pg.system.facts.weapon_items.size()==56 and pg.system.facts.weapon_graded_items.size()==224 and choose(pg,first) and pg.blood_box.visible and perform(pg,pg.buy3) and perform(pg,pg.unpack3) and perform(pg,pg.weapon1) and set_gem(pg,"8001004") and perform(pg,pg.gem_button) and perform(pg,pg.inlay_button),"actual original first hole with three blood stones and +250 direct"):finish();return
	if not ck(click("返回人物背包") and click("返回探索") and await duel() and await duel() and open_bag(),"real third and fourth wins earn second stone package"):finish();return
	pg=open_socket()
	if not ck(choose(pg,first) and perform(pg,pg.buy10) and perform(pg,pg.unpack10) and perform(pg,pg.weapon2),"actual ten stones open original second hole"):finish();return
	pg.second_slot.pressed.emit()
	if not ck(set_gem(pg,"8001016") and perform(pg,pg.gem_button) and perform(pg,pg.inlay_button) and click("返回人物背包") and click("返回探索") and click("进入斗法"),"actual second +50 speed separate from damage gem"):finish();return
	var white_atk=int(ui.sim.units.hero1.atk);var speed_bonus=int(ui.sim.units.hero1.spd)-int(no_gems(first).units.hero1.spd)
	if not ck(speed_bonus==50 and ui.sim.units.hero1.socket_weapon_damage==250 and hit(model(ui.profile),100)==350 and no_blade(ui.stage.actors.hero1) and await auto_win() and click("返回地图") and open_bag(),"actual white-grade dual-hole fight, no fake visual"):finish();return
	var q=open_smith()
	if not ck(q!=null and q.system.facts.weapon_grade.rows.size()==280 and q.system.facts.weapon_grade.edges.size()==224 and q.system.weapon.grade_rows.size()==224 and q.art.diagnostics.Equip_MendBG.loaded and q.art.diagnostics.Pack_BG.loaded,"all 56 families candidate grades and actual native window"):finish();return
	var old=State.record(ui.profile,first).duplicate(true)
	if not ck(mend(q,first,grade1) and same_marker(State.record(disk().profile,grade1),old) and State.record(ui.profile,first).is_empty() and not ui.profile.inventory.has(first) and SchoolWeapon.hand(ui.profile)==grade1 and ui.profile[SchoolWeapon.RECEIPTS].get(grade1)==1 and not ui.profile[SchoolWeapon.RECEIPTS].has(first),"actual white stone consumes one old physical weapon and rights, new grade1 same UID/gems/loss"):finish();return
	if not ck(click("返回人物背包") and select_bag(grade1) and bag().detail.text.contains("品质1") and bag().detail.text.contains("直接附加伤害 +250") and bag().detail.text.contains("仅实战属性") and click("返回探索") and click("进入斗法"),"actual high-grade name and no borrowed sword; real battle"):finish();return
	var grade_atk=int(ui.sim.units.hero1.atk)
	if not ck(grade_atk>white_atk and ui.sim.units.hero1.socket_weapon_damage==250 and ui.sim.units.hero1.spd==no_gems(grade1).units.hero1.spd+50 and no_blade(ui.stage.actors.hero1) and await auto_win() and click("返回地图") and open_bag(),"actual grade1 raises base attack but no copied gems/model"):finish();return
	q=open_smith();old=State.record(ui.profile,grade1).duplicate(true)
	if not ck(mend(q,grade1,grade2) and same_marker(State.record(disk().profile,grade2),old) and SchoolWeapon.hand(ui.profile)==grade2 and click("返回人物背包"),"second earned white stone same UID and two original blood holes"):finish();return
	c=counter();c.choose(grade2)
	if not ck(c.order.disabled and c.status.text.contains("非货架售品") and SchoolWeapon.skill(ui.profile,"431",c.data.policy)==2 and SchoolWeapon.skill(ui.profile,"440",c.data.policy)==1 and click("返回探索") and click("进入斗法"),"high grade cannot buy, wheel and umbrella proficiency independent; next real fight"):finish();return
	var grade2_atk=int(ui.sim.units.hero1.atk)
	if not ck(grade2_atk>grade_atk and ui.sim.units.hero1.socket_weapon_damage==250 and hit(model(ui.profile),100)==350 and await auto_win() and click("返回地图") and open_bag(),"original second grade real attack increases with exact unchanged direct gem"):finish();return
	var f=open_forge();old=State.record(ui.profile,grade2).duplicate(true)
	if not ck(f!=null and f.system.weapon_routes.size()==48 and f.system.weapon_graded_routes.size()==192 and select_id(f,grade2) and f.system.target(grade2)==target and not f.upgrade.disabled,"actual 192 candidate same-grade weapon level edges and existing 48 white edges"):finish();return
	var cash=int(ui.profile.gold);var fee=int(f.system.fee(grade2));f.upgrade.pressed.emit();f.confirm.pressed.emit()
	if not ck(f.latest==target and SchoolWeapon.hand(disk().profile)==target and not ui.profile.inventory.has(grade2) and ui.profile[SchoolWeapon.RECEIPTS].has(target) and not ui.profile[SchoolWeapon.RECEIPTS].has(grade2) and same_marker(State.record(disk().profile,target),old) and int(ui.profile.gold)==cash-fee,"real level advance preserves exact grade2, unique rights, UID two holes and wear"):finish();return
	if not ck(click("返回人物背包") and select_bag(target) and bag().detail.text.contains("品质2") and click("返回探索") and await reload_host() and click("进入斗法"),"cold exact grade2 same-family weapon next-level"):finish();return
	var intact=int(ui.sim.units.hero1.atk)
	if not ck(intact>grade2_atk and ui.sim.units.hero1.socket_weapon_damage==250 and ui.sim.units.hero1.spd==no_gems(target).units.hero1.spd+50 and int(ui.sim.units.hero1.socket_recorded_power)==2 and no_blade(ui.stage.actors.hero1) and await auto_win() and click("返回地图") and open_bag(),"real cold graded weapon base attack plus two original gem effects, no fake blade"):finish();return
	c=counter();c.choose(first)
	if not ck(not c.order.disabled,"previous white physical weapon can be legally repurchased"):finish();return
	c.ask();c.purchase();c.change.pressed.emit()
	if not ck(SchoolWeapon.hand(ui.profile)==first and State.record(ui.profile,first).is_empty() and State.record(ui.profile,target).uid==uid and int(bag().stat_values[2].text)<intact,"repurchased original empty weapon has no old grade or copied gems"):finish();return
	c.choose(target);c.change.pressed.emit();pace(1400)
	if not ck(SchoolWeapon.hand(ui.profile)==target and click("返回探索") and await duel() and State.wear_lost(disk().profile,target)==State.wear_cap(ui.book.wear_source.row(target)) and click("进入斗法"),"accelerate only wear to genuine zero via actual reward, not grade, levels, or money"):finish();return
	var broken=int(ui.sim.units.hero1.atk)
	if not ck(broken==naked().units.hero1.atk and ui.sim.units.hero1.socket_weapon_damage==0 and ui.sim.units.hero1.spd==naked().units.hero1.spd and await auto_win() and click("返回地图") and open_bag() and select_bag(target) and bag().detail.text.contains("失效"),"zero graded weapon disables base attack and actual two gems, can unwear but not rewear"):finish();return
	c=counter();c.choose(target);c.change.pressed.emit()
	if not ck(SchoolWeapon.hand(ui.profile)=="" and c.change.disabled and click("装备修理 · 耐久"),"broken hand remove, real repair window"):finish();return
	pg=ui.body.find_child("RepairSmith",true,false)
	if not ck(choose(pg,target) and pg.normal_button.disabled and pg.special_button.disabled and perform(pg,pg.ore_button) and perform(pg,pg.special_button) and State.record(disk().profile,target).uid==uid and State.wear_lost(disk().profile,target)==0 and State.record(ui.profile,target).socket.gem=="8001004" and State.record(ui.profile,target).socket.gem2=="8001016","real quality10 ore special repair same grade2 and two blood holes"):finish();return
	pace(10)
	if not ck(click("返回人物背包") and select_bag(target),"repaired grade2 in actual bag"):finish();return
	c=counter();c.choose(target);c.change.pressed.emit()
	if not ck(SchoolWeapon.hand(ui.profile)==target and click("返回探索") and await reload_host() and click("进入斗法"),"cold repaired unique grade2 main hand actual fight"):finish();return
	var restored=int(ui.sim.units.hero1.atk)
	ck(restored>broken and ui.sim.units.hero1.socket_weapon_damage==250 and ui.sim.units.hero1.spd==naked().units.hero1.spd+50 and not ui.book.armor.rows.has(target),"restored exact original weapon attack and stone effects, not armor or borrowed visuals")
	measures={"uid":uid,"item":target,"source_grade_rows":280,"source_grade_edges":224,"source_same_grade_level_edges":192,"atk_white":white_atk,"atk_grade1":grade_atk,"atk_grade2":grade2_atk,"atk_level_next":intact,"atk_broken":broken,"atk_restored":restored,"direct_hit":350,"speed_delta":50,"wins":ui.profile.wins,"fee":fee}
	finish()
