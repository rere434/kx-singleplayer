extends "res://tests/converted_accessory_level_host.gd"
const Pair=preload("res://game/paired_reserve.gd")
func finish():
	if is_instance_valid(ui):ui.free()
	print("PAIRED_DOUBLE_HOST ",JSON.stringify({"passed":passed,"errors":failures,"actual":measures}));quit(0 if failures.is_empty() else 1)
func actu(d,key:String)->bool:
	if not d.actions.has(key):return false
	d.actions[key].pressed.emit()
	if d.pending.is_empty() or not d.check.visible:print("PAIR_NOT_READY ",key," ",d.result.text);return false
	d.check.confirmed.emit();d.check.hide();return not d.result.text.is_empty()
func dialog(u,k:String):
	u.secondary_sites[k+"_2"].pressed.emit();return u.paired_popup
func close_dialog(u):
	u.paired_popup.queue_free();await process_frame;await process_frame
func run():
	var home=OS.get_environment("HOME")
	if not ck(home.get_file().begins_with("kx-paired-double-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"only isolated genuine 21-win test copy"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	var before=disk().profile;var initial=int(before.gold)
	var resumed=OS.get_environment("KX_PAID_CHECKPOINT")=="yes";var u
	if resumed:
		if not ck(before.wins==21 and initial==7805 and not before.has(Pair.KEY) and before.inventory.get("140030")==2 and before.inventory.get("150020")==1 and Gear.worn(before,"ring")=="140030" and State.record(before,"141044").uid==5 and State.record(before,"151054").uid==4,"verified paid checkpoint from the first seven checks; no second purchases"):finish();return
		if not ck(await start_host() and open_bag(),"cold restart with exactly the bought goods"):finish();return
		u=bag()
	else:
		if not ck(before.wins==21 and initial==9360 and not before.has(Pair.KEY) and State.record(before,"141044").uid==5 and State.record(before,"151054").uid==4,"genuine source slot/balance/primary marked gear"):finish();return
		if not ck(await start_host() and open_bag() and click("饰品铺 · 单机试营业"),"formal scene → original 17-row shop"):finish();return
		var shop
		for n in ui.body.find_children("*","VBoxContainer",true,false):
			if "shelf_buttons" in n:shop=n;break
		if not ck(shop!=null and int(shop.system.items["140030"].uPrice)==1447 and int(shop.system.items["150020"].uPrice)==992 and int(shop.system.price("140030"))==579 and int(shop.system.price("150020"))==397,"original shelf raw 1447/992; actual default 40 percent quotes 579/397 silver"):finish();return
		if not ck(buy_id(shop,"140030") and buy_id(shop,"140030") and buy_id(shop,"150020") and disk().profile.gold==initial-1555 and int(disk().profile.inventory["140030"])==2,"two actual identical rings and one ear purchased, exact 1555 silver"):finish();return
		shop.back.pressed.emit();u=bag()
		if not ck(is_instance_valid(u),"actual equipment panel"):finish();return
		u.show_purchase("140030");u.wear.pressed.emit()
	if not ck(Gear.worn(ui.profile,"ring")=="140030" and Gear.worn(ui.profile,"ear")=="151054" and not State.record(ui.profile,"141044").is_empty(),"ordinary first ring actually worn; old enhanced ring preserved"):finish();return
	var singles=model(ui.profile).units.hero1
	var d=dialog(u,"ring")
	if not ck(is_instance_valid(d) and actu(d,"take:140030"),"real secondary native ring control, confirmed reference to only extra actual copy"):finish();return
	var x=Pair.inspect(ui.profile);var ruid=str(x.slots.ring);var first=int(State.record(ui.profile,"140030").uid)
	if not ck(int(ruid)>first and first>5 and int(ui.profile.inventory["140030"])==1 and Gear.worn(ui.profile,"ring")=="140030" and x.pieces[ruid].id=="140030" and State.record(ui.profile,"141044")==State.record(before,"141044"),"primary and secondary SAME item id have distinct persistent UIDs, +9 source never cloned"):finish();return
	var paid_before_probe=disk().profile.duplicate(true)
	var duplicate_try=Pair.prepare(ui.profile,ui.book,"take","140030")
	if not ck(not duplicate_try.ok and disk().profile==paid_before_probe and int(disk().profile.inventory["140030"])==1 and disk().profile[Pair.KEY].slots.ring==ruid,"cannot equip a third or copy the primary"):finish();return
	await close_dialog(u);d=dialog(u,"ear")
	if not ck(is_instance_valid(d) and actu(d,"take:150020"),"real second-ear action draws actual purchased one; first +9 ear untouched"):finish();return
	x=Pair.inspect(ui.profile);var euid=str(x.slots.ear)
	if not ck(not ui.profile.inventory.has("150020") and State.record(ui.profile,"151054")==State.record(before,"151054") and int(euid)>int(ruid),"physical secondary removed from legacy spendable inventory, independent of marked first ear"):finish();return
	await close_dialog(u)
	if not ck(click("返回探索") and await reload_host() and click("进入斗法"),"cold load enters a real fight with both rings and both ears"):finish();return
	var hero=ui.sim.units.hero1
	if not ck(hero.atk>singles.atk and hero.max_hp>singles.max_hp and hero.max_mp==singles.max_mp and hero.spd==singles.spd and Gear.worn(ui.profile,"ring")=="140030","same-id second ring increases actual attack, HP ear actual maxHP; other two stats untouched"):finish();return
	var combat=[singles.atk,hero.atk,singles.max_hp,hero.max_hp,singles.max_mp,hero.max_mp]
	if not ck(await auto_win() and click("返回地图") and disk().profile.wins==22 and open_bag(),"real 22nd win and settlement"):finish();return
	u=bag();x=Pair.inspect(ui.profile)
	if not ck(x.slots.ring==ruid and x.slots.ear==euid and x.pieces[ruid].wear>0 and x.pieces[euid].wear>0 and State.record(ui.profile,"140030").uid==first,"separate true wear for each physically participating UID"):finish();return
	d=dialog(u,"ring");var primary_before=State.record(ui.profile,"140030").duplicate(true);var cash=int(ui.profile.gold);var due=Pair.prepare(ui.profile,ui.book,"repair","",ruid)
	if not ck(due.ok and int(due.payment.cost)>0 and actu(d,"repair:"+ruid) and int(ui.profile.gold)==cash-int(due.payment.cost) and int(Pair.inspect(ui.profile).pieces[ruid].wear)==0 and State.record(ui.profile,"140030")==primary_before,"actual paid original repair touches ONLY second UID, not identical primary"):finish();return
	if not ck(actu(d,"rest:"+ruid) and not Pair.inspect(ui.profile).slots.has("ring") and not Pair.prepare(ui.profile,ui.book,"return","",ruid).ok and State.record(ui.profile,"140030")==primary_before and actu(d,"wear:"+ruid) and Pair.inspect(ui.profile).slots.ring==ruid,"unwear preserves UID; returning into identical marked bag is refused; re-wear same UID"):finish();return
	measures={"true_wins":22,"ring_item_id":"140030","ring_uid1":first,"ring_uid2":ruid,"ear_uid1":4,"ear_uid2":euid,"purchases":1555,"repair":due.payment.cost,"before_after_attack_hp_mp":combat};finish()
