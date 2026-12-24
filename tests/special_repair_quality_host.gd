extends "res://tests/grocery_repair_host.gd"
const RepairService=preload("res://game/durability_smith.gd")
func finish():
	if is_instance_valid(ui):ui.free()
	print("SPECIAL_REPAIR_QUALITY_HOST ",JSON.stringify({"checks":passed,"errors":failures,"actual":measures}));quit(0 if failures.is_empty() else 1)
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME")
	if not ck(home.get_file().begins_with("kx-grade-mend-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"isolated genuine inventory"):finish();return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):external=arg.trim_prefix("--asset-root=")
	var id="150030";var other="121071";var p=disk().profile;var twin=Pair.inspect(p).pieces["12"]
	var resume=(OS.get_environment("KX_AFTER_NATURAL_BREAK")=="yes")
	if not ck(int(p.wins)==(34 if resume else 33) and int(p.gold)==(9114 if resume else 9042) and twin.id=="150033" and twin.mark.rank==14 and State.record(p,id).uid==14 and State.record(p,id).rank==13 and State.record(p,other).uid==2 and not p.inventory.has(State.GOLD_ORE),"two proven original ear variants and a graded cuff, no ore"):finish();return
	if not ck(await start_host(),"real connected 5670 root and earned player"):finish();return
	if not resume:
		var s=FileAccess.open(RepairService.LOCAL,FileAccess.WRITE);s.store_string('{"wear_per_victory_raw":2000}');s.close()
		if not ck(await duel() and disk().profile.wins==34 and disk().profile.gold==9114,"accelerated wear only, actual 34th win normal72 silver"):finish();return
		DirAccess.remove_absolute(ProjectSettings.globalize_path(RepairService.LOCAL))
	var cap1=int(ui.book.wear_source.row(id).max);var cap2=int(ui.book.wear_source.row(twin.id).max);var cap3=int(ui.book.wear_source.row(other).max)
	if not ck(int(State.record(ui.profile,id).wear)==cap1 and int(Pair.inspect(ui.profile).pieces["12"].wear)==cap2 and int(State.record(ui.profile,other).wear)==cap3 and cap1==550 and cap3==1350,"one real settlement broke all three independently, not fabricated records"):finish();return
	if not ck(open_bag() and click("装备修理 · 耐久"),"actual special-repair counter, separate from Lao Jia"):finish();return
	var pg=ui.body.find_child("RepairSmith",true,false);var raw=FileAccess.get_file_as_bytes(SLOT)
	if not ck(pg!=null and pick_worn(pg,other) and pg.special_button.disabled and pg.system.preview(ui.profile,"special",other).code=="ore" and pick_worn(pg,id) and not pg.special_button.disabled and pg.normal_button.disabled,"grade1 requires mineral, grade0 +13 may use wages, neither can ordinary-repair at zero"):finish();return
	pg.special_button.pressed.emit();var quote=pg.system.pending.quote
	if not ck(quote.grade_terms.grade==0 and quote.ore_count==0 and int(quote.cost)==20 and pg.confirm.visible and FileAccess.get_file_as_bytes(SLOT)==raw,"exact original quality, 20 local silver, zero ore quoted; no premature debit"):finish();return
	pg.cancel.pressed.emit();pg.special_button.pressed.emit();var writer=pg.persist_profile
	pg.persist_profile=func(_c):return {"ok":false}
	pg.confirm.pressed.emit();pg.persist_profile=writer
	if not ck(pg.token==0 and pg.status.text.contains("保存失败") and raw==FileAccess.get_file_as_bytes(SLOT),"cancel/rejected save does not clear break or charge"):finish();return
	var before=State.record(ui.profile,id).duplicate(true);var before2=Pair.inspect(ui.profile).pieces["12"].duplicate(true);before.wear=0
	if not ck(perform(pg,pg.special_button) and disk().profile.gold==9094 and not disk().profile.inventory.has(State.GOLD_ORE) and same_native(State.record(disk().profile,id),before) and same_native(Pair.inspect(disk().profile).pieces["12"],before2),"white +13 UID14 restored for 20, same-family grade3 UID12 still broken; no material fabricated"):finish();return
	if not ck(perform(pg,pg.ore_button) and disk().profile.inventory.get(State.GOLD_ORE)==1 and disk().profile.gold==9044 and click("返回人物背包"),"one true gold ore purchased with 50 earned silver"):finish();return
	var u=bag();var d=dialog(u,"ear")
	if not ck(actu(d,"repair:12") and disk().profile.gold==9024 and not disk().profile.inventory.has(State.GOLD_ORE) and Pair.inspect(disk().profile).pieces["12"].mark.rank==14 and Pair.inspect(disk().profile).pieces["12"].wear==0 and State.record(disk().profile,other).wear==1350,"secondary grade3 +14 consumes one true ore plus 20, unrelated primary unchanged"):finish();return
	await close_dialog(u)
	if not ck(click("装备修理 · 耐久"),"reopen to repair graded primary"):finish();return
	pg=ui.body.find_child("RepairSmith",true,false)
	if not ck(pick_worn(pg,other) and pg.special_button.disabled and perform(pg,pg.ore_button) and perform(pg,pg.special_button) and disk().profile.gold==8954 and not disk().profile.inventory.has(State.GOLD_ORE) and State.record(disk().profile,other).uid==2 and State.record(disk().profile,other).socket.holes==2 and State.record(disk().profile,other).wear==0,"grade1 primary consumes one ore and fee; same two holes and UID"):finish();return
	if not ck(click("返回人物背包") and click("返回探索") and await reload_host() and click("进入斗法") and State.record(ui.profile,id).wear==0 and Pair.inspect(ui.profile).pieces["12"].wear==0 and State.record(ui.profile,other).wear==0,"cold real battle sees all three restored once"):finish();return
	if not ck(await auto_win() and click("返回地图") and disk().profile.wins==35 and disk().profile.gold==9026 and State.record(disk().profile,id).wear==10 and Pair.inspect(disk().profile).pieces["12"].wear==10 and State.record(disk().profile,other).wear==10,"35th actual victory pays 72, default wear10 on each UID"):finish();return
	measures={"white_uid":14,"white_native":"150030","white_quality":0,"white_addition":13,"white_ore":0,"second_uid":12,"second_native":"150033","second_quality":3,"second_addition":14,"second_ore":1,"wrist_uid":2,"wrist_native":"121071","wrist_quality":1,"wrist_ore":1,"each_fee":20,"each_ore_price":50,"wins":35,"silver":9026};finish()
