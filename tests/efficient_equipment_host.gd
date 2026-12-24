extends "res://tests/converted_accessory_level_host.gd"
func run():
	var home=OS.get_environment("HOME")
	if not ck(home.get_file().begins_with("kx-verified-equip-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"only copied previous 20-win real slot"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	var before=disk().profile
	if not ck(before.wins==20 and D.Wallet.ledger(before).spent==760 and State.record(before,"141034").uid==5 and State.protected_id(before,"141034") and State.record(before,"151054").uid==4,"before: real M63 equipment bound +9 and prior receipts"):finish();return
	if not ck(await start_host() and open_bag(),"live scene"):finish();return
	var f=open_forge()
	if not ck(f.system.admitted.values().all(func(x):return x==true) and select_id(f,"141034") and f.diagnostics.Equip_UpgradeBG.loaded and f.diagnostics.Pack_BG.loaded,"open original art and real selected ring through four copied proven catalogs"):finish();return
	if not ck(f.system.transfer_cache.get("res://game/socket_source.gd")==ui.book.socket_source and f.system.transfer_cache.get("res://game/addition_source.gd")==ui.book.addition_source and f.system.transfer_cache.get("res://game/durability_source.gd")==ui.book.wear_source,"selection reused checked original gem/addition/wear consumers for both true endpoints"):finish();return
	var original=State.record(ui.profile,"141034").duplicate(true);var money=int(ui.profile.gold)
	# Exercise stale UI disk CAS separately using the actual writer and a rejected duplicate reference.
	var q=f.system.quote(ui.profile,f.system.STONE);var baseline=ui.profile.duplicate(true)
	if not ck(q.ok and not f.system.commit(ui.profile.duplicate(true),q.token,f.persist_profile).ok and ui.profile==baseline and disk().profile==before,"different live profile cannot pay an armed quote or change the store"):finish();return
	f.system.cancel()
	if not ck(step(f,"141034","141044","ring") and ui.profile.gold==money-120 and State.protected_id(ui.profile,"141044") and same_native(State.record(ui.profile,"141044"),original),"real original source-checked payment + one guaranteed forge 120 silver, one real bound UID not a clone"):finish();return
	if not ck(click("返回人物背包") and click("返回探索") and await reload_host() and click("进入斗法") and Gear.worn(ui.profile,"ring")=="141044" and await auto_win() and click("返回地图") and disk().profile.wins==21,"genuine 21st ordinary victory after cold load"):finish();return
	measures={"actual_wins":21,"silver":120,"uid":5};finish()
