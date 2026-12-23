extends "res://tests/socket_host.gd"
const Yuan=preload("res://game/yuan_ying.gd")
const Dev=preload("res://game/yuanying_growth.gd")
const Compare=preload("res://quests/bamboo_trial/trial.gd")
func finish():
	if is_instance_valid(ui):ui.free()
	print("YUAN_SOCKET_JOINT ",JSON.stringify({"passed":passed,"errors":failures,"evidence":measures}))
	quit(0 if failures.is_empty() else 1)
func yuan_panel():
	for n in ui.body.get_children():
		if n.has_signal("back_requested"):return n
	return null
func select_gear(pg,slot:String,id:String)->bool:
	pg.slots[slot].pressed.emit()
	if not pg.gear_choice.visible:return false
	for i in pg.gear_picker.item_count:
		if pg.gear_picker.get_item_metadata(i)==id:
			pg.gear_picker.select(i);pg.gear_picker.item_selected.emit(i);return true
	return false
func hero_turn_yuan()->bool:
	var deadline=Time.get_ticks_msec()+60000
	while ui.sim.result=="" and Time.get_ticks_msec()<deadline:
		await process_frame
		var hud=ui.stage.get_node("BattleHUD")
		if ui.sim.actor=="hero1" and not hud.cast_lock:return true
		if ui.sim.actor.begins_with("enemy"):ui.auto_t.timeout.emit()
		elif not hud.cast_lock and not click("防御"):return false
	return false
func run():
	root.size=Vector2i(1280,800)
	var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-yuan-socket-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and not FileAccess.file_exists(SLOT),"isolated genuine new adventure"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	var f=FileAccess.open(Yuan.OVERRIDE,FileAccess.WRITE);f.store_string(JSON.stringify({"unlock_level":13,"initial_level":13,"level_xp":10}));f.close()
	var base="121000";var charm="110010"
	if not ck(await launch_new() and await duel() and open_bag() and click("饰品铺 · 单机试营业"),"real first-earned silver"):finish();return
	var shop=merchant()
	if not ck(shop!=null and buy_id(shop,base) and buy_id(shop,base) and int(disk().profile.inventory[base])==2,"genuine two same-ID ordinary cuffs"):finish();return
	shop.back.pressed.emit()
	if not ck(select_bag(base) and not bag().wear.disabled,"real main equipment choice"):finish();return
	bag().wear.pressed.emit()
	var add=open_add()
	if not ck(choose(add,base) and stone(add) and add_stone(add) and State.record(ui.profile,base).rank==1,"real marked +1 cuff"):finish();return
	var uid=int(State.record(ui.profile,base).uid)
	if not ck(click("返回人物背包") and click("返回探索") and await duel() and open_bag(),"second real victory funds socket"):finish();return
	var test_sim=Sim.new().setup(ui.book);test_sim.start(ui.profile,91);var old_mp=test_sim.units.hero1.max_mp
	var socket=open_socket()
	if not ck(socket!=null and choose(socket,base) and perform(socket,socket.drill_button) and perform(socket,socket.gem_button) and perform(socket,socket.open_button) and perform(socket,socket.inlay_button),"actual original first hole and gem purchased/inserted"):finish();return
	var inlaid=disk().profile;var ledger=inlaid[State.KEY].duplicate(true)
	if not ck(State.record(inlaid,base).uid==uid and State.record(inlaid,base).rank==1 and State.record(inlaid,base).socket.gem==State.MANA_GEM and not State.inspect(inlaid).is_empty() and int(inlaid.inventory[base])==2 and int(inlaid.inventory[charm])==2,"real valid socket-bearing ledger, two other earned charms"):finish();return
	if not ck(click("返回人物背包") and click("元婴") and ui.screen=="yuanying" and click("凝结元婴"),"activate same formal role's Yuan after real socket"):finish();return
	var pg=yuan_panel()
	if not ck(pg!=null and pg.confirm.visible,"actual original Yuan confirmation"):finish();return
	pg.confirm.get_ok_button().pressed.emit();await process_frame
	var st=Yuan.status(ui.profile)
	var bare=Yuan.stats(st.data,Yuan.policy())
	if not ck(st.ok and st.exists and Compare.same_data(ui.profile[State.KEY],ledger) and select_gear(pg,"wrist",base),"valid Yuan and preserved real socket ledger; same-ID candidate shown"):finish();return
	var before=FileAccess.get_file_as_bytes(SLOT)
	if not ck(pg.gear_choice.get_ok_button().disabled and not Yuan.development_request(ui.profile,external,"gear",{"slot":"wrist","id":base}).ok and before==FileAccess.get_file_as_bytes(SLOT),"same marked ID including ordinary twin refused"):finish();return
	pg.gear_choice.get_cancel_button().pressed.emit();await process_frame
	if not ck(select_gear(pg,"charm",charm) and not pg.gear_choice.get_ok_button().disabled,"unrelated ordinary charm works despite real socket ledger"):finish();return
	pg.gear_choice.get_ok_button().pressed.emit();await process_frame
	if not ck(pg.confirm.visible and pg.offer.get("kind")=="gear","actual Yuan ordinary transfer preview"):finish();return
	pg.confirm.get_ok_button().pressed.emit();await process_frame
	var worn=disk().profile;var trained=Yuan.status(worn).data;var stats=Yuan.stats(trained,Yuan.policy(),Dev.source_facts(external))
	if not ck(Compare.same_data(worn[State.KEY],ledger) and State.record(worn,base).uid==uid and Gear.worn(worn,"wrist")==base and int(worn.inventory[base])==2 and trained[Dev.KEY].slots.charm==charm and int(worn.inventory[charm])==1,"ordinary item ownership transferred once, no marked UID/socket/rank/owner change"):finish();return
	if not ck(stats.mp==bare.mp+roundi(bare.mp*.04)+8 and stats.mp<bare.mp+250 and stats.atk==bare.atk,"only charm original 4percent+8 mana applies, no main socket/attack inherited"):finish();return
	if not ck(click("返回人物") and click("返回探索") and await reload_host() and click("进入斗法"),"cold reload genuine combat with two independently equipped bodies"):finish();return
	var actual_owner=ui.sim.units.hero1.max_mp;var actual_yuan=ui.sim.yuan_reserve.max_mp
	# Controlled marked main-hand field tests independent Yuan construction;
	# actual weapon gem source/purchase is separately verified by main-hand host.
	var marked=ui.sim.units.hero1.duplicate(true);marked.socket_weapon_damage=500
	var other=Yuan.hero_body(marked,Yuan.combat_record(ui.profile,external))
	ck(not other.has("socket_weapon_damage") and marked.socket_weapon_damage==500,"independent Yuan excludes main-hand socket damage")
	if not ck(actual_owner==old_mp+250 and actual_yuan==stats.mp and ui.sim.yuan_reserve.atk==stats.atk,"true owner+250 and independent Yuan actual stats"):finish();return
	if not ck(await hero_turn_yuan() and click("辅助") and click("元婴参战") and ui.sim.units.hero1.max_mp==stats.mp and ui.sim.yuan_reserve.max_mp==actual_owner,"actual tactical body swap does not copy owner's gem"):finish();return
	if not ck(await auto_win(),"actual subsequent combat victory"):finish();return
	# Yuan may genuinely fall and the owner may replace it before victory.
	# In that case ordinary wear is expected, unlike a Yuan-active finish.
	var finished_as_hero=ui.sim.yuan_active=="hero"
	if not ck(click("返回地图") and open_bag() and click("元婴"),"actual return and re-open own Yuan"):finish();return
	var post_battle_ledger=disk().profile[State.KEY].duplicate(true)
	var expected_after_battle=ledger.duplicate(true)
	if finished_as_hero:
		var step=int(preload("res://game/durability_smith.gd").settings().wear_per_victory_raw)
		expected_after_battle.pieces[base].wear=mini(int(ui.book.wear_source.row(base).max),int(ledger.pieces[base].get("wear",0))+step)
	if not ck(Compare.same_data(post_battle_ledger,expected_after_battle),"only expected actual owner-active victory wear; every socket and UID unchanged"):finish();return
	pg=yuan_panel();before=FileAccess.get_file_as_bytes(SLOT)
	var corrupt=ui.profile.duplicate(true);corrupt[State.KEY].pieces[base].socket.holes=2
	ck(not Yuan.development_request(corrupt,external,"gear",{"slot":"charm","id":""}).ok and before==FileAccess.get_file_as_bytes(SLOT),"malformed shared ledger fails closed without touching real profile")
	var corrupt_pack=ui.profile.duplicate(true);corrupt_pack.inventory[State.PACK]=1
	ck(not State.inspect(corrupt_pack).is_empty() and not Yuan.development_request(corrupt_pack,external,"gear",{"slot":"charm","id":""}).ok,"valid structure but mismatched old material balance rejected")
	var corrupt_socket=ui.profile.duplicate(true);corrupt_socket.inventory[State.DRILL]=1
	ck(not State.inspect(corrupt_socket).is_empty() and not Yuan.development_request(corrupt_socket,external,"gear",{"slot":"charm","id":""}).ok and before==FileAccess.get_file_as_bytes(SLOT),"mismatched socket supply balance also rejected, actual file untouched")
	var n=int(disk().profile.inventory[charm])
	if not ck(select_gear(pg,"charm","") and not pg.gear_choice.get_ok_button().disabled,"unrelated item return allowed under valid gem ledger"):finish();return
	pg.gear_choice.get_ok_button().pressed.emit();await process_frame;pg.confirm.get_ok_button().pressed.emit();await process_frame
	var final=disk().profile
	ck(Compare.same_data(final[State.KEY],post_battle_ledger) and State.record(final,base).uid==uid and int(final.inventory[base])==2 and int(final.inventory[charm])==n+1 and Yuan.status(final).data[Dev.KEY].slots.is_empty(),"ordinary return conserves inventory, unique main socket intact")
	measures={"uid":uid,"main_mp_before_socket":old_mp,"main_mp_with_socket":actual_owner,"yuan_plain_mp":bare.mp,"yuan_charm_mp":actual_yuan,"ordinary_twin_count":int(final.inventory[base]),"charm_returned":int(final.inventory[charm]),"gem":State.record(final,base).socket.gem}
	finish()
