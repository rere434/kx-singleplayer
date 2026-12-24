extends "res://tests/converted_accessory_level_host.gd"
## Independent post-settlement readback; no writer or store of synthetic comparison.
func run():
	var h=OS.get_environment("HOME")
	if not ck(h.get_file().begins_with("kx-converted-level-host-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and FileAccess.file_exists(SLOT),"isolated M63 QA copy only"):finish();return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):external=arg.trim_prefix("--asset-root=")
	var p=disk().profile;var before=FileAccess.get_sha256(SLOT)
	if not ck(p.wins==20 and Gear.worn(p,"ring")=="141034" and Gear.worn(p,"ear")=="151054" and D.Wallet.ledger(p).spent==760 and State.record(p,"141034").uid==5 and State.protected_id(p,"141034") and State.record(p,"151054").uid==4,"twentieth real victory; true wallets and both original UIDs cold"):finish();return
	if not ck(await start_host() and open_bag() and click("装备降级 · 童小灵"),"real client dual windows"):finish();return
	var low=ui.body.find_child("EquipmentDowngrade",true,false)
	var main_panel=low.find_child("LowerWindow",true,false);var stone_panel=low.find_child("StoneWindow",true,false)
	if not ck((main_panel.position-stone_panel.position).is_equal_approx(Vector2(160,-42)*low.S),"stone window actually 160 source px left and 42 below the main window"):finish();return
	var hypothetical=p.duplicate(true)
	var moved=low.system.forge.stage_equipment_transition(hypothetical,{"id":"141034","dest":"141044","wear_replaced":true,"old_count":1,"dest_count":0})
	if not ck(moved.ok and Gear.worn(hypothetical,"ring")=="141044" and hypothetical.level==p.level,"isolated same-level counterfactual only; never persisted"):finish();return
	var high=model(hypothetical).units.hero1
	if not ck(click("返回人物背包") and click("返回探索") and click("进入斗法"),"same cold live combat"):finish();return
	var c=ui.sim.units.hero1
	print("M63_MATCHED_LEVEL_SPD ",high.spd," -> ",c.spd," HP ",c.max_hp," MP ",c.max_mp," ATK ",c.atk)
	ck(c.spd<high.spd and c.max_hp==high.max_hp and c.max_mp==high.max_mp and c.atk==high.atk and FileAccess.get_sha256(SLOT)==before,"only speed changes at matched hero level, no transaction replay, no profile writes")
	finish()
