extends "res://tests/school_weapon_host.gd"
const State=preload("res://game/addition_state.gd")
const Repair=preload("res://game/durability_smith.gd")
func finish():
	if is_instance_valid(ui):ui.free()
	print("MAIN_HAND_GEMS_HOST ",JSON.stringify({"passed":passed,"errors":failures,"evidence":measures}));quit(0 if failures.is_empty() else 1)
func select_bag(id:String)->bool:
	var pg=bag();if pg==null:return false
	var i=pg.owned.find(id);if i<0:return false
	pg.page=i/40;pg.refresh();pg.cells[i%40].pressed.emit();return pg.selected==id
func open_socket():
	if not click("宝石镶嵌 · 首孔"):return null
	return ui.body.find_child("SocketSmith",true,false)
func perform(pg,b:Button)->bool:
	if b.disabled:return false
	b.pressed.emit()
	if not pg.confirm.visible:return false
	pg.confirm.pressed.emit()
	return pg.status.text.begins_with("已保存")
func set_gem(pg,id:String)->bool:
	for i in pg.gem_picker.item_count:
		if pg.gem_picker.get_item_metadata(i)==id:
			pg.gem_picker.select(i);pg.gem_picker.item_selected.emit(i);return pg.chosen_gem==id
	return false
func pace(n:int)->void:
	var f=FileAccess.open(Repair.LOCAL,FileAccess.WRITE);f.store_string(JSON.stringify({"wear_per_victory_raw":n}));f.close()
func model(p:Dictionary):
	var sim=Sim.new().setup(ui.book);sim.start(p,91);return sim
func naked():
	var x=ui.profile.duplicate(true);x[SchoolWeapon.KEY]="";return model(x)
func no_gems(id:String):
	var x=ui.profile.duplicate(true);var info=x[State.KEY].pieces[id].socket;info.gem=""
	if int(info.holes)==2:info.gem2=""
	return model(x)
func hit(sim,total:int)->int:
	var ev=[];var v=sim.units.enemy1;var hp=int(v.hp);sim._apply(ev,sim.units.hero1,v,"attack",total);return hp-int(v.hp)
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-main-hand-gems-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT),"fresh actual Shura adventure"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	var first="431000";var next="431010"
	if not ck(await launch_new() and int(ui.profile.created_role.school_id)==3 and await duel() and open_bag(),"actual Shura earns first normal victory"):finish();return
	var c=counter();c.choose(first)
	if not ck(c.school_mode and not c.order.disabled and c.status.text.contains("仅实战属性"),"actual original wheel; missing model explicitly shown"):finish();return
	c.ask();c.purchase();c.change.pressed.emit();c.ask_train();c.purchase()
	if not ck(SchoolWeapon.hand(disk().profile)==first and SchoolWeapon.skill(ui.profile,"431",c.data.policy)==2 and int(disk().profile.gold)==21 and no_blade(bag().avatar),"31 earned silver actual weapon, 20 real practice and one win receipt; no fake blade"):finish();return
	if not ck(click("返回探索") and await duel() and open_bag() and State.wear_lost(disk().profile,first)==10,"second genuine fight, weapon actual durability wears"):finish();return
	var pg=open_socket()
	if not ck(pg!=null and pg.system.facts.weapon_items.size()==56 and pg.system.facts.materials.size()==23 and choose(pg,first) and pg.blood_box.visible and pg.art.diagnostics.WeaponDialog.loaded and not pg.drill_button.visible and pg.weapon1.disabled,"source original weapon, distinct original blood opening, not accessory tools"):finish();return
	var uid=int(State.record(ui.profile,first).uid)
	if not ck(perform(pg,pg.buy3) and disk().profile.inventory.get(State.BLOOD3)==1 and not disk().profile.inventory.has(State.BLOOD) and perform(pg,pg.unpack3) and not disk().profile.inventory.has(State.BLOOD3) and disk().profile.inventory.get(State.BLOOD)==3,"actual earned silver buys and opens original 3-stone pack"):finish();return
	var before=FileAccess.get_file_as_bytes(SLOT);pg.weapon1.pressed.emit()
	ck(pg.confirm.visible and pg.detail.text.contains("3枚真实血脂石") and before==FileAccess.get_file_as_bytes(SLOT),"explicit main hand original three stone preview")
	pg.cancel.pressed.emit();ck(before==FileAccess.get_file_as_bytes(SLOT),"cancellation unchanged")
	if not ck(perform(pg,pg.weapon1) and not disk().profile.inventory.has(State.BLOOD) and State.record(disk().profile,first).socket.method=="weapon_blood" and State.record(disk().profile,first).socket.spirit==0 and pg.weapon2.disabled,"exact3 consumed, original first hole only, no fake spirit or second free hole"):finish();return
	if not ck(set_gem(pg,"8001004") and perform(pg,pg.gem_button) and perform(pg,pg.inlay_button) and State.record(disk().profile,first).uid==uid and State.record(disk().profile,first).socket.gem=="8001004","actual weapon-only native damage stone, wear UID preserved"):finish();return
	if not ck(click("返回人物背包") and select_bag(first) and bag().detail.text.contains("直接附加伤害 +250") and click("返回探索") and click("进入斗法"),"real main hand displayed and actual ordinary battle"):finish();return
	var base=no_gems(first);var native_atk=int(base.units.hero1.atk);var low=hit(base,100);var high=hit(model(ui.profile),100)
	if not ck(low==100 and high==350 and ui.sim.units.hero1.socket_weapon_damage==250 and ui.sim.units.hero1.atk==native_atk and int(ui.sim.units.hero1.socket_recorded_power)==1 and no_blade(ui.stage.actors.hero1),"native +250 damage direct pipeline, base attack unchanged and no borrowed mesh"):finish();return
	if not ck(await auto_win() and click("返回地图") and await duel() and open_bag(),"third and fourth normal wins fund second hole"):finish();return
	pg=open_socket()
	if not ck(choose(pg,first) and pg.weapon2.disabled and perform(pg,pg.buy10) and pg.weapon2.disabled and perform(pg,pg.unpack10) and disk().profile.inventory.get(State.BLOOD)==10,"true ten pack, not allowed until actually opened"):finish();return
	before=FileAccess.get_file_as_bytes(SLOT);pg.weapon2.pressed.emit();ck(pg.confirm.visible and pg.detail.text.contains("10枚真实血脂石") and before==FileAccess.get_file_as_bytes(SLOT),"second hole has clear separate ten stone cost")
	var writer=pg.persist_profile;pg.persist_profile=func(_p):return {"ok":false}
	pg.confirm.pressed.emit();pg.persist_profile=writer;ck(before==FileAccess.get_file_as_bytes(SLOT) and disk().profile.inventory.get(State.BLOOD)==10,"failed write conserves ten real stones")
	if not ck(perform(pg,pg.weapon2) and not disk().profile.inventory.has(State.BLOOD) and State.record(disk().profile,first).socket.holes==2 and State.record(disk().profile,first).socket.gem=="8001004" and pg.weapon2.disabled,"second hole consumes exactly ten, first intact, no third"):finish();return
	pg.second_slot.pressed.emit()
	if not ck(set_gem(pg,"8001016") and perform(pg,pg.gem_button) and perform(pg,pg.inlay_button) and State.record(disk().profile,first).socket.gem2=="8001016","second own native speed stone +50"):finish();return
	if not ck(click("返回人物背包") and click("返回探索") and click("进入斗法") and ui.sim.units.hero1.spd==no_gems(first).units.hero1.spd+50 and ui.sim.units.hero1.socket_weapon_damage==250 and int(ui.sim.units.hero1.socket_recorded_power)==2,"actual two holes both direct damage and action speed"):finish();return
	if not ck(await auto_win() and click("返回地图") and open_bag(),"fifth actual victory"):finish();return
	pg=open_socket()
	if not ck(choose(pg,first) and set_gem(pg,"8001005") and perform(pg,pg.gem_button) and perform(pg,pg.replace_button) and State.record(disk().profile,first).socket.gem=="8001005" and not disk().profile.inventory.has("8001004"),"actual medium damage replacement destroys original"):finish();return
	if not ck(click("返回人物背包") and click("返回探索") and click("进入斗法") and ui.sim.units.hero1.socket_weapon_damage==400 and hit(model(ui.profile),100)==500 and await auto_win() and click("返回地图") and open_bag(),"sixth real fight has exact +400 damage path"):finish();return
	var forge=open_forge();var worn=State.wear_lost(ui.profile,first)
	if not ck(forge!=null and select_id(forge,first) and forge.system.target(first)==next and not forge.upgrade.disabled and forge.system.weapon_routes.size()==48,"actual original item grade and already-earned weapon skill permit upgrade"):finish();return
	var fee=int(forge.system.fee(first));var cash=int(ui.profile.gold);forge.upgrade.pressed.emit();forge.confirm.pressed.emit()
	if not ck(forge.latest==next and SchoolWeapon.hand(disk().profile)==next and not disk().profile.inventory.has(first) and disk().profile.inventory.get(next)==1 and not disk().profile[SchoolWeapon.RECEIPTS].has(first) and disk().profile[SchoolWeapon.RECEIPTS].get(next)==1 and State.record(disk().profile,next).uid==uid and State.record(disk().profile,next).socket.gem=="8001005" and State.record(disk().profile,next).socket.gem2=="8001016" and State.wear_lost(disk().profile,next)==worn and int(disk().profile.gold)==cash-fee,"real same-family upgrade migrates same weapon and rights; physical old consumed, both holes and wear unchanged"):finish();return
	if not ck(click("返回人物背包") and click("返回探索") and await reload_host() and click("进入斗法"),"cold start exact original upgraded main hand"):finish();return
	if not ck(ui.sim.units.hero1.socket_weapon_damage==400 and ui.sim.units.hero1.spd==no_gems(next).units.hero1.spd+50 and await auto_win() and click("返回地图") and open_bag(),"true cold battle preserves upgraded both effects"):finish();return
	pg=open_socket()
	if not ck(choose(pg,next) and set_gem(pg,"8001006") and perform(pg,pg.gem_button) and perform(pg,pg.replace_button),"seventh real earned victory buys actual high damage gem"):finish();return
	if not ck(click("返回人物背包") and click("返回探索") and click("进入斗法"),"actual strong weapon fight"):finish();return
	var high_atk=int(ui.sim.units.hero1.atk)
	if not ck(ui.sim.units.hero1.socket_weapon_damage==500 and hit(model(ui.profile),100)==600 and int(ui.sim.units.hero1.socket_recorded_power)==3 and await auto_win() and click("返回地图") and open_bag(),"high native +500 direct and only recorded +3 power with two weapon holes"):finish();return
	c=counter();c.choose(first)
	if not ck(not c.order.disabled,"source old sword/weapon was consumed, can legally reacquire a fresh physical first item"):finish();return
	c.ask();c.purchase();c.change.pressed.emit()
	if not ck(SchoolWeapon.hand(ui.profile)==first and State.record(ui.profile,first).is_empty() and int(bag().stat_values[2].text)<high_atk and State.record(ui.profile,next).uid==uid,"new previous-level ordinary wheel has no inherited socket"):finish();return
	c.choose(next);c.change.pressed.emit()
	if not ck(SchoolWeapon.hand(ui.profile)==next and click("返回探索") and await reload_host() and click("进入斗法"),"rewear exact UID and cold start"):finish();return
	var intact=ui.sim.units.hero1.atk
	if not ck(ui.sim.units.hero1.socket_weapon_damage==500 and ui.sim.units.hero1.spd==no_gems(next).units.hero1.spd+50,"main hand both effects after cold load"):finish();return
	pace(1400)
	if not ck(await auto_win() and click("返回地图") and State.wear_lost(disk().profile,next)==State.wear_cap(ui.book.wear_source.row(next)) and click("进入斗法"),"deliberately accelerated wear in real ninth normal win reaches zero"):finish();return
	var broken_atk=int(ui.sim.units.hero1.atk)
	if not ck(broken_atk==naked().units.hero1.atk and ui.sim.units.hero1.socket_weapon_damage==0 and ui.sim.units.hero1.spd==naked().units.hero1.spd and await auto_win() and click("返回地图") and open_bag() and select_bag(next) and bag().detail.text.contains("失效"),"broken weapon loses base and both gems, parent still holds actual item"):finish();return
	c=counter();c.choose(next);c.change.pressed.emit()
	if not ck(SchoolWeapon.hand(ui.profile)=="" and c.change.disabled,"broken weapon can remove but no re-wear"):finish();return
	if not ck(click("装备修理 · 耐久"),"ordinary repair interface for weapon"):finish();return
	pg=ui.body.find_child("RepairSmith",true,false)
	if not ck(choose(pg,next) and pg.normal_button.disabled and not pg.special_button.disabled and perform(pg,pg.special_button) and not disk().profile.inventory.has(State.GOLD_ORE) and State.record(disk().profile,next).uid==uid and State.wear_lost(disk().profile,next)==0 and State.record(disk().profile,next).socket.gem=="8001006" and State.record(disk().profile,next).socket.gem2=="8001016","true special repairs same weapon and two gems, no copied UID"):finish();return
	pace(10)
	if not ck(click("返回人物背包") and select_bag(next),"actual repaired weapon back in bag"):finish();return
	c=counter();c.choose(next);c.change.pressed.emit()
	if not ck(SchoolWeapon.hand(ui.profile)==next and click("返回探索") and await reload_host() and click("进入斗法"),"actual repaired same main hand cold reload"):finish();return
	var restored=int(ui.sim.units.hero1.atk);ck(restored>naked().units.hero1.atk and ui.sim.units.hero1.socket_weapon_damage==500 and ui.sim.units.hero1.spd==naked().units.hero1.spd+50,"all damage, speed and original main hand attack restored")
	measures={"uid":uid,"source_hands":56,"upgrade_fee":fee,"damage_low":350,"damage_medium":500,"damage_high":600,"base_attack":native_atk,"upgraded_intact_attack":intact,"broken_attack":broken_atk,"restored_attack":restored,"wins":ui.profile.wins}
	finish()
