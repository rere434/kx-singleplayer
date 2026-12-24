extends "res://tests/equipment_convert_host.gd"
## Dedicated isolated snapshot of the actual two successful M56 conversions,
## before the ordinary battle. Proves a real held bind symbol is not stripped.
func finish():
	if is_instance_valid(ui):ui.free()
	print("EQUIPMENT_CONVERT_BOUND_HOST ",JSON.stringify({"passed":passed,"errors":failures,"evidence":measures}));quit(1 if not failures.is_empty() else 0)
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-convert-bound-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"dedicated pre-battle exact copy only"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	var life="111024";var dest="110024";var p=disk().profile;var piece=State.record(p,life)
	if not ck(int(p.wins)==26 and int(p.gold)==698 and p.equipped==life and p.armor_worn_v1.belt=="161004" and piece.uid==4 and piece.rank==9 and not piece.has("binding") and piece.dragon.rank==2 and piece.socket.holes==2,"two actual exchanges already saved; real UID4 not artificially bound"):finish();return
	if not ck(await start_host() and open_bag() and symbols([Bond.BIND]),"actual shop purchased authentic original eternal symbol for one silver"):finish();return
	var bd=right_symbol(Bond.BIND)
	if not ck(bd!=null and pick_bind(bd,life) and use_binding(bd,"bind") and int(ui.profile.gold)==697 and State.record(disk().profile,life).binding.release_at==0 and click("返回人物背包"),"actual right-click bound same UID and persisted; no time acceleration"):finish();return
	var original=State.record(ui.profile,life).duplicate(true);var pg=convert_open()
	if not ck(pg!=null and pick_convert(pg,life) and action(pg,pg.buy_btn) and action(pg,pg.convert_btn),"a separate original stone reverse-converts the previously bound UID"):finish();return
	var got=State.record(disk().profile,dest)
	if not ck(ui.profile.equipped==dest and int(ui.profile.gold)==643 and not ui.profile.inventory.has(life) and not ui.profile.inventory.has(ConvertSrc.MATERIAL) and same_native(marker_without_refine(original),marker_without_refine(got)) and State.protected_id(ui.profile,dest) and got.binding.release_at==0 and got.refine.value==24 and got.refine.stat=="mp","binding timestamps, UID, gems, spirit, nimbus, dragon, attached soul and wear survived, reverse target remains protected"):finish();return
	measures={"uid":got.uid,"wear":got.get("wear",0),"first_gem":got.socket.gem,"second_gem":got.socket.gem2,"dragon_rank":got.dragon.rank,"gold":ui.profile.gold,"wins":ui.profile.wins,"same_binding":same_native(original.binding,got.binding)}
	finish()
