extends "res://tests/graded_forge_host.gd"
const State=preload("res://game/addition_state.gd")
func finish():
	if is_instance_valid(ui):ui.free()
	print("ADDITION_HOST ",JSON.stringify({"passed":passed,"errors":failures,"evidence":measures}));quit(0 if failures.is_empty() else 1)
func open_add():
	if not click("装备追加 · 补天石"):return null
	return ui.body.find_child("AdditionSmith",true,false)
func stone(pg)->bool:
	if pg.buy_button.disabled:return false
	pg.buy_button.pressed.emit();pg.confirm.pressed.emit()
	if pg.open_button.disabled:return false
	pg.open_button.pressed.emit();pg.confirm.pressed.emit()
	return ui.profile.inventory.get(State.STONE)==1
func add_stone(pg)->bool:
	if pg.add_button.disabled:return false
	pg.add_button.pressed.emit();pg.confirm.pressed.emit()
	return pg.status.text.begins_with("已保存")
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-addition-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT),"fresh formal player"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	var base="121000";var quality="121001";var graded="121011"
	if not ck(await launch_new() and await duel() and open_bag() and click("饰品铺 · 单机试营业"),"real ordinary earnings"):finish();return
	var shop=merchant()
	if not ck(shop!=null and buy_id(shop,base) and buy_id(shop,base) and int(disk().profile.inventory[base])==2,"two acquired identical cuffs"):finish();return
	shop.back.pressed.emit();if not ck(select_bag(base) and not bag().wear.disabled,"owned ordinary cuff"):finish();return
	bag().wear.pressed.emit()
	var before=Sim.new().setup(ui.book);before.start(ui.profile,91);var old_atk=before.units.hero1.atk;var old_hit=before._damage(before.units.hero1,before.units.enemy1,1.)
	var pg=open_add()
	if not ck(pg!=null and pg.system.facts.rows.size()==85 and pg.art.diagnostics.Equip_SuperadditionBG.loaded and pg.art.diagnostics.Pack_BG.loaded and pg.add_button.icon!=null and choose(pg,base),"verified 85 forms and real original panel"):finish();return
	if not ck(pg.add_button.disabled and stone(pg) and int(disk().profile.gold)==2 and disk().profile.inventory.get(State.STONE)==1 and not disk().profile.inventory.has(State.PACK),"44 earned silver buys real package; opened one qualified stone"):finish();return
	var old=FileAccess.get_file_as_bytes(SLOT);pg.add_button.pressed.emit();ck(pg.confirm.visible and old==FileAccess.get_file_as_bytes(SLOT),"preview no write")
	pg.cancel.pressed.emit();ck(old==FileAccess.get_file_as_bytes(SLOT),"cancel preserves")
	pg.add_button.pressed.emit();var writer=pg.persist_profile
	pg.persist_profile=func(_p):return {"ok":false}
	pg.confirm.pressed.emit()
	pg.persist_profile=writer;ck(old==FileAccess.get_file_as_bytes(SLOT),"failed save atomic")
	if not ck(add_stone(pg) and int(disk().profile.inventory[base])==2 and not disk().profile.inventory.has(State.STONE) and State.record(disk().profile,base).rank==1,"one marked +1 instance, other copy ordinary"):finish();return
	var uid=int(State.record(ui.profile,base).uid)
	if not ck(click("返回人物背包") and select_bag(base) and bag().detail.text.contains("同ID共2件") and click("返回探索") and await reload_host() and click("进入斗法"),"explicit marked piece in bag, cold ordinary battle"):finish();return
	var after=Sim.new().setup(ui.book);after.start(ui.profile,91);var atk=ui.sim.units.hero1.atk;var hit=after._damage(after.units.hero1,after.units.enemy1,1.)
	if not ck(atk>old_atk and atk==after.units.hero1.atk and hit>old_hit and ui.sim.units.hero2.atk==before.units.hero2.atk and atk==old_atk+roundi(218*.03)+3,"one bonus only, no companion boost"):finish();return
	if not ck(await auto_win() and click("返回地图") and open_bag() and click("饰品铺 · 单机试营业"),"actual subsequent win"):finish();return
	shop=merchant();ck(not shop.resale.preview(ui.profile,base,1).ok,"marked ID not sold as ordinary")
	shop.back.pressed.emit();var improve=open_smith()
	if not ck(choose(improve,base),"quality window real marked source"):finish();return
	improve.buy_btn.pressed.emit();improve.confirm.pressed.emit();improve.mend_btn.pressed.emit();improve.confirm.pressed.emit()
	if not ck(State.record(disk().profile,quality).uid==uid and State.record(disk().profile,quality).rank==1 and State.record(disk().profile,base).is_empty() and int(disk().profile.inventory[base])==1 and Gear.worn(ui.profile,"wrist")==quality,"quality change moves same UID; original duplicate remains ordinary"):finish();return
	if not ck(click("返回人物背包") and click("返回探索"),"return to world"):finish();return
	for i in 3:
		if not ck(await duel(),"natural ordinary win "+str(i+3)):finish();return
	if not ck(int(ui.profile.level)==15 and open_bag(),"natural Lv15"):finish();return
	pg=open_add()
	if not ck(choose(pg,quality) and stone(pg) and add_stone(pg) and State.record(ui.profile,quality).rank==1 and State.record(ui.profile,quality).points==20 and stone(pg) and add_stone(pg) and State.record(ui.profile,quality).rank==2 and State.record(ui.profile,quality).uid==uid,"twice real stones fill +1→+2 with same grade1 UID"):finish();return
	if not ck(click("返回人物背包"),"return bag"):finish();return
	var old_grade=Sim.new().setup(ui.book);old_grade.start(ui.profile,91);var forge=open_forge()
	if not ck(select_id(forge,quality) and forge.detail.text.contains("标记件") and not forge.upgrade.disabled,"level upgrade discloses marked item"):finish();return
	forge.upgrade.pressed.emit();forge.confirm.pressed.emit()
	if not ck(forge.latest==graded and State.record(disk().profile,graded).rank==2 and State.record(disk().profile,graded).uid==uid and State.record(disk().profile,quality).is_empty() and Gear.worn(disk().profile,"wrist")==graded and int(disk().profile.inventory[base])==1,"preserve UID, +2, grade1, slot and plain duplicate"):finish();return
	if not ck(click("返回人物背包") and click("返回探索") and await reload_host() and click("进入斗法"),"actual cold restart after true level upgrade"):finish();return
	var final_attack=ui.sim.units.hero1.atk
	if not ck(final_attack>old_grade.units.hero1.atk,"ordinary battle reflects new level and addition source"):finish();return
	if not ck(await auto_win() and click("返回地图") and open_bag() and select_bag(base) and not bag().wear.disabled,"ordinary duplicate retained and selectable"):finish();return
	bag().wear.pressed.emit();var plain_atk=int(bag().stat_values[2].text)
	if not ck(plain_atk<final_attack and State.record(disk().profile,base).is_empty() and State.record(disk().profile,graded).uid==uid and select_bag(graded),"plain copy does not inherit marked bonus"):finish();return
	bag().wear.pressed.emit();ck(Gear.worn(disk().profile,"wrist")==graded and State.record(disk().profile,graded).rank==2,"rewear marked advanced item")
	measures={"catalog":85,"uid":uid,"base_attack":old_atk,"added_attack":atk,"hit_before":old_hit,"hit_after":hit,"before_level_up":old_grade.units.hero1.atk,"after_level_up":final_attack,"plain_duplicate_attack":plain_atk,"rank":2,"remaining_silver":ui.profile.gold}
	finish()
