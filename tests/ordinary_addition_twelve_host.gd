extends "res://tests/full_gear_addition_host.gd"
# Exact completed M43C host copy only; no XP/funds/items are injected here.
func finish():
	if is_instance_valid(ui):ui.free()
	print("ORDINARY_ADDITION_TWELVE_HOST ",JSON.stringify({"passed":passed,"errors":failures,"evidence":measures}));quit(0 if failures.is_empty() else 1)
func select_tier(pg,rank:int)->bool:
	for i in pg.material_picker.item_count:
		if int(pg.material_picker.get_item_metadata(i))==rank:
			pg.material_picker.select(i);pg.material_picker.item_selected.emit(i);return pg.material_rank==rank
	return false
func buy_open_tier(pg,rank:int)->bool:
	if not select_tier(pg,rank) or pg.buy_button.disabled:return false
	pg.buy_button.pressed.emit();pg.confirm.pressed.emit()
	if pg.open_button.disabled:return false
	pg.open_button.pressed.emit();pg.confirm.pressed.emit()
	return State.material_quantity(State.inspect(ui.profile),"stones",rank)>0
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-addition-twelve-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"isolated tested prerequisite only"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	var old=disk().profile
	var weapon="431121";var next="431122";var wrist="121071";var robe="133081"
	if not ck(int(old.wins)==13 and int(old.level)==136 and int(old.gold)==18927 and SchoolWeapon.hand(old)==weapon and old.equipment_slots.wrist==wrist and old.armor_worn_v1.robe==robe and State.record(old,weapon).uid==3 and State.record(old,weapon).rank==1 and State.record(old,wrist).uid==2 and State.record(old,robe).uid==1,"exact completed M43C fixture and earned real transactions"):finish();return
	if not ck(await start_host() and open_bag(),"actual prior high equipment cold host"):finish();return
	var before=model(ui.profile).units.hero1.duplicate(true);var pg=open_add();var mark=State.record(ui.profile,weapon).duplicate(true)
	if not ck(pg!=null and pg.system.policy.max_rank==12 and pg.material_picker.item_count==11 and pg.art.diagnostics.Equip_SuperadditionBG.loaded and pg.art.diagnostics.Pack_BG.loaded and choose(pg,weapon),"actual original addition window with eleven distinct sourced material tier options"):finish();return
	if not ck(buy_open_tier(pg,11) and int(ui.profile.gold)==11427 and ui.profile.inventory[State.STONE]==1 and State.material_quantity(State.inspect(ui.profile),"stones",1)==0 and State.material_quantity(State.inspect(ui.profile),"stones",11)==1 and not pg.add_button.disabled,"actual +11 pack7500 purchase, opens one grade11 generic ID"):finish();return
	pg.add_button.pressed.emit();pg.confirm.pressed.emit()
	if not ck(State.record(disk().profile,weapon).rank==11 and State.record(disk().profile,weapon).points==20 and State.record(disk().profile,weapon).uid==3 and not disk().profile.inventory.has(State.STONE),"actual first +11 -> rank11 with 20 leftover points"):finish();return
	if not ck(buy_open_tier(pg,11) and int(ui.profile.gold)==3927,"second actual +11 purchased and opened, no extra silver"):finish();return
	var bytes=FileAccess.get_file_as_bytes(SLOT);pg.add_button.pressed.emit()
	ck(pg.confirm.visible and pg.system.pending.quote.overflow==20 and pg.detail.text.contains("舍弃20剩余点") and FileAccess.get_file_as_bytes(SLOT)==bytes,"actual terminal explicit overflow and no mutation before confirmation")
	pg.cancel.pressed.emit();ck(bytes==FileAccess.get_file_as_bytes(SLOT),"actual canceled confirmation keeps physical stone")
	pg.add_button.pressed.emit();var token0=pg.token;var writer=pg.persist_profile
	pg.persist_profile=func(_p):return {"ok":false}
	pg.confirm.pressed.emit()
	pg.persist_profile=writer
	ck(bytes==FileAccess.get_file_as_bytes(SLOT) and not pg.system.commit(ui.profile,token0,writer).ok,"actual failed writer and repeat cannot consume")
	pg.add_button.pressed.emit();pg.confirm.pressed.emit()
	var achieved=State.record(disk().profile,weapon).duplicate(true)
	if not ck(achieved.rank==12 and achieved.points==0 and achieved.uid==mark.uid and State.socket_gems(achieved)==State.socket_gems(mark) and int(achieved.wear)==int(mark.wear) and not disk().profile.inventory.has(State.STONE) and pg.proc_label.text.contains("上限"),"actual true +12 unique weapon, dual holes and original wear unchanged"):finish();return
	if not ck(choose(pg,wrist) and buy_open_tier(pg,2) and buy_open_tier(pg,1) and ui.profile.inventory[State.STONE]==2 and State.material_quantity(State.inspect(ui.profile),"stones",1)==1 and State.material_quantity(State.inspect(ui.profile),"stones",2)==1,"separate bought +1 and +2 generic-ID stones coexist"):finish();return
	select_tier(pg,2);pg.add_button.pressed.emit();pg.confirm.pressed.emit()
	if not ck(State.record(disk().profile,wrist).rank==2 and State.record(disk().profile,wrist).points==20 and ui.profile.inventory[State.STONE]==1 and State.material_quantity(State.inspect(ui.profile),"stones",1)==1,"actual +2 use only its receipt, old +1 remains and wrist retains 20"):finish();return
	select_tier(pg,1);pg.add_button.pressed.emit();pg.confirm.pressed.emit()
	if not ck(State.record(disk().profile,wrist).rank==2 and State.record(disk().profile,wrist).points==40 and not ui.profile.inventory.has(State.STONE) and same_marker(State.record(ui.profile,weapon),achieved) and State.record(ui.profile,robe).rank==1 and click("返回人物背包"),"actual +1 selected separately, no effect on other physical pieces"):finish();return
	var q=open_smith()
	if not ck(mend(q,weapon,next) and SchoolWeapon.hand(ui.profile)==next and same_marker(State.record(disk().profile,next),achieved) and click("返回人物背包") and select_bag(next) and bag().detail.text.contains("追加+12") and bag().detail.text.contains("直接附加伤害 +250"),"actual high quality preserves same +12 physical weapon in true bag"):finish();return
	if not ck(click("返回探索") and await reload_host() and SchoolWeapon.hand(ui.profile)==next and click("进入斗法"),"cold actual host enters next real battle with high piece"):finish();return
	var after=ui.sim.units.hero1.duplicate(true)
	if not ck(after.atk>before.atk and after.socket_weapon_damage==250 and after.get("socket_experience_proof",{}).get("raw_percent")==20 and no_blade(ui.stage.actors.hero1) and State.record(ui.profile,next).rank==12 and State.record(ui.profile,next).uid==3 and State.record(ui.profile,wrist).uid==2 and State.record(ui.profile,robe).uid==1,"true high attack and same two XP/damage contributions, genuine independent armor and wrist"):finish();return
	var level0=int(ui.profile.level);var xp0=int(ui.profile.xp);var xp_base=int(ui.book.values.reward_xp)
	if not ck(await auto_win() and click("返回地图") and int(ui.profile.wins)==14,"actual next victory after +12 and higher quality"):finish();return
	var earned=(int(ui.profile.level)-level0)*int(ui.book.values.level_xp)+int(ui.profile.xp)-xp0
	ck(earned==xp_base+floori(xp_base*.20) and State.wear_lost(disk().profile,next)==20 and State.wear_lost(disk().profile,wrist)==110 and State.wear_lost(disk().profile,robe)==130,"actual owner experience unchanged and three physical wear records preserved")
	measures={"continued_fixture":true,"wins":ui.profile.wins,"source":weapon,"dest":next,"uid":3,"rank":12,"spent_grade11":15000,"discarded_points":20,"other_wrist_rank":2,"other_wrist_points":40,"atk_before":before.atk,"atk_after":after.atk,"xp_earned":earned,"gold":ui.profile.gold}
	finish()
