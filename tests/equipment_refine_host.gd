extends "res://tests/equipment_binding_host.gd"
const Refine=preload("res://game/equipment_refine_smith.gd")
const RefineSource=preload("res://game/equipment_refine_source.gd")
func finish():
	if is_instance_valid(ui):ui.free()
	print("EQUIPMENT_REFINE_HOST ",JSON.stringify({"passed":passed,"errors":failures,"evidence":measures}));quit(0 if failures.is_empty() else 1)
func refine_open():
	if not click("千锤百炼 · 精炼"):return null
	return ui.body.find_child("EquipmentRefine",true,false)
func pick_refine(pg,id:String)->bool:
	var ix=pg.ids.find(id)
	if ix<1:return false
	pg.item_pick.select(ix);pg.item_pick.item_selected.emit(ix);return pg.chosen==id
func purchase_refine(pg)->bool:
	if pg.buy.disabled:return false
	pg.buy.pressed.emit()
	if not pg.confirm.visible:return false
	pg.confirm.pressed.emit();return pg.status.text.begins_with("已保存")
func seed_outcome(success:bool)->int:
	var r=RandomNumberGenerator.new()
	for i in 1000:
		r.seed=i
		if (r.randi_range(0,9999)<6500)==success:return i
	return -1
func actual_refine(pg,success:bool)->bool:
	if pg.refine.disabled:return false
	pg.system.rng.seed=seed_outcome(success) # deterministic isolated test only
	pg.refine.pressed.emit()
	if not pg.confirm.visible:return false
	pg.confirm.pressed.emit()
	return pg.status.text.begins_with("已保存：精炼成功" if success else "已保存：精炼未成功")
func plain_stats(p:Dictionary,id:String,accessory:String):
	var c=p.duplicate(true)
	c[State.KEY].pieces[id].erase("refine");c[State.KEY].pieces[accessory].erase("refine")
	return model(c).units.hero1
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-refine-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"isolated exact verified M47 copy"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	var old=disk().profile;var id="431122";var dest="431123";var charm="110022"
	if not ck(int(old.wins)==19 and int(old.gold)==2583 and State.record(old,id).uid==3 and State.record(old,id).rank==12 and State.record(old,charm).uid==4 and State.record(old,charm).nimbus.points==18000 and not old.inventory.has(RefineSource.STONE),"exact real 19-win predecessor; no refine stones injected"):finish();return
	if not ck(await start_host() and open_bag(),"cold native source host"):finish();return
	if not ck(symbols([Bond.BIND]),"purchase real original permanent symbol"):finish();return
	var b=right_symbol(Bond.BIND)
	if not ck(b!=null and pick_bind(b,id) and use_binding(b,"bind") and State.record(ui.profile,id).has("binding") and click("返回人物背包"),"actual previously enhanced weapon bound"):finish();return
	var base=State.record(ui.profile,id).duplicate(true);var charm_base=State.record(ui.profile,charm).duplicate(true)
	var pg=refine_open()
	if not ck(pg!=null and pg.system.source.current(true) and pg.system.source.rows.size()==121 and pg.system.source.types.size()>=RefineSource.TYPES.size() and pick_refine(pg,id) and pg.refine.disabled,"native 121 ranks/all required types; no free original stone"):finish();return
	var s=pg.system.source
	ck(s.effect(32,"atk",3).value==396 and s.effect(33,"atk",3).value==409 and s.effect(100,"atk",3).value==1500 and s.effect(120,"atk",3).value==2000 and s.effect(121,"atk",3).is_empty() and s.effect(33,"atk",1).is_empty(),"two independent original screenshot anchors and exact cap")
	var money=int(ui.profile.gold)
	if not ck(purchase_refine(pg) and int(ui.profile.gold)==money-54 and int(ui.profile.inventory[RefineSource.STONE])==1,"actual local 54-silver purchase of precise original stone, distinct premium price"):finish();return
	var bytes=FileAccess.get_file_as_bytes(SLOT);pg.refine.pressed.emit()
	ck(pg.confirm.visible and pg.system.pending.q.chance_bp==6500 and bytes==FileAccess.get_file_as_bytes(SLOT),"actual confirmation exact original 65%, no pre-consumption")
	pg.cancel.pressed.emit();ck(bytes==FileAccess.get_file_as_bytes(SLOT),"cancel atomic")
	pg.refine.pressed.emit();var writer=pg.persist_profile;var stale=pg.token
	pg.persist_profile=func(_p):return {"ok":false}
	pg.confirm.pressed.emit();pg.persist_profile=writer
	ck(bytes==FileAccess.get_file_as_bytes(SLOT) and not pg.system.commit(ui.profile,stale,writer).ok,"failed writer and stale replay atomic")
	if not ck(actual_refine(pg,false) and not ui.profile.inventory.has(RefineSource.STONE) and same_native(State.record(disk().profile,id),base),"actual fixed seeded original probability failure consumes one stone and preserves all UID attributes"):finish();return
	if not ck(purchase_refine(pg) and actual_refine(pg,true),"actual fixed seeded original probability success, one more purchased stone"):finish();return
	var marked=State.record(disk().profile,id)
	var same=marked.duplicate(true);same.erase("refine")
	if not ck(same_native(same,base) and marked.refine.rank==1 and marked.refine.stat=="atk" and marked.refine.column==3 and marked.refine.value==12 and not ui.profile.inventory.has(RefineSource.STONE),"attack +12 rank1 on same bound +12 UID, two prior gems and wear preserved"):finish();return
	if not ck(pick_refine(pg,charm) and purchase_refine(pg) and actual_refine(pg,true),"actual source mana accessory separate refine"):finish();return
	var charm_mark=State.record(disk().profile,charm);same=charm_mark.duplicate(true);same.erase("refine")
	ck(same_native(same,charm_base) and charm_mark.refine.stat=="mp" and charm_mark.refine.column==2 and charm_mark.refine.value==8 and charm_mark.nimbus.points==18000,"separate UID retains nimbus and two gems; mana local mapping explicitly +8")
	var live=model(ui.profile).units.hero1;var plain=plain_stats(ui.profile,id,charm)
	ck(live.atk==plain.atk+12 and live.max_mp==plain.max_mp+8 and live.socket_weapon_damage==250,"actual simulation uses native +12 attack and mapped +8 mana with old direct gem")
	var bad=ui.profile.duplicate(true);bad[State.KEY].pieces[id].refine.value=99999
	ck(not Refine.battle_issue(bad,ui.book).is_empty(),"modified source value refuses real battle, no silent drop")
	# Existing piece remembers the selected source column when tuning changes.
	var f=FileAccess.open(Refine.OVER,FileAccess.WRITE);f.store_string(JSON.stringify({"columns":{"mp":4,"def":2}}));f.close()
	var alt=Refine.new();var clone=ui.profile.duplicate(true)
	var configured=alt.setup(external,ui.book)
	var q=alt.quote(clone,"buy")
	var stock=q.ok and alt.commit(clone,q.token,func(_p):return {"ok":true}).ok
	var next=alt.preview(clone,"refine",charm)
	ck(configured and stock and next.ok and next.next.column==2 and Refine.config().columns.mp==4,"configuration swap is explicit; prior per-piece column not silently remapped")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Refine.OVER))
	if not ck(click("返回人物背包"),"return to actual grade smith"):finish();return
	var smith=open_smith()
	if not ck(smith!=null and mend(smith,id,dest) and same_native(State.record(disk().profile,dest),marked) and SchoolWeapon.hand(ui.profile)==dest and click("返回人物背包"),"actual quality advancement while bound preserves same refine UID and all prior fields"):finish();return
	if not ck(click("返回探索") and await reload_host() and click("进入斗法"),"cold actual battle with new graded same physical refine piece"):finish();return
	plain=plain_stats(ui.profile,dest,charm);live=ui.sim.units.hero1
	if not ck(live.atk==plain.atk+12 and live.max_mp==plain.max_mp+8 and live.socket_weapon_damage==250 and State.record(ui.profile,dest).uid==3 and State.record(ui.profile,charm).uid==4 and State.record(ui.profile,dest).has("binding"),"cold live battle verifies both effect increments, same original physical UIDs"):finish();return
	if not ck(await auto_win() and click("返回地图") and int(ui.profile.wins)==20,"actual ordinary battle award persists previous enhancements and refine"):finish();return
	var end=disk().profile
	ck(end.wins==20 and State.record(end,dest).refine.value==12 and State.record(end,charm).refine.value==8 and State.record(end,dest).has("binding"),"cold save after real victory")
	measures={"source_ranks":121,"source_title_rows":12,"source_type_count":s.types.size(),"chance_bp":6500,"actual_two_successes_and_one_failure":true,"seeded_outcomes_for_test_only":true,"local_three_stone_silver":162,"weapon_from":id,"weapon_to":dest,"weapon_uid":3,"attack_gain":12,"mana_uid":4,"mana_gain":8,"mana_mapping_local_config":true,"real_next_wins":end.wins}
	finish()
