extends "res://tests/equipment_refine_host.gd"
const Inherit=preload("res://game/equipment_inherit_smith.gd")
func finish():
	if is_instance_valid(ui):ui.free()
	print("EQUIPMENT_INHERIT_HOST ",JSON.stringify({"passed":passed,"errors":failures,"evidence":measures}));quit(0 if failures.is_empty() else 1)
func inherit_open():
	if not click("千锤百炼 · 传承"):return null
	return ui.body.find_child("EquipmentInherit",true,false)
func select_pair(pg,a:String,b:String)->bool:
	var i=pg.ids.find(a);var j=pg.donor_ids.find(b)
	if i<1 or j<1:return false
	pg.main_pick.select(i);pg.main_pick.item_selected.emit(i);pg.donor_pick.select(j);pg.donor_pick.item_selected.emit(j);return pg.main_id==a and pg.donor_id==b
func money_mode(mode:String):
	var f=FileAccess.open(Inherit.OVER,FileAccess.WRITE);f.store_string(JSON.stringify({"fee_basis":mode}));f.close()
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-inherit-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"isolated exact verified M48 copy"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	var old=disk().profile;var main="110022";var donor="110010";var w="431123"
	if not ck(int(old.wins)==20 and int(old.gold)==2438 and int(old.inventory[donor])==16 and State.record(old,main).uid==4 and State.record(old,main).refine.rank==1 and State.record(old,main).nimbus.points==18000 and State.record(old,donor).is_empty() and State.record(old,w).has("binding"),"true M48 twenty-win predecessor and 16 actual rewarded ordinary donors"):finish();return
	if not ck(await start_host() and open_bag(),"cold actual original-source host"):finish();return
	var add=open_add()
	if not ck(add!=null and add_stone(add,donor) and State.record(ui.profile,donor).rank==1 and click("返回人物背包"),"actual spare gains independent +1 on real purchased material; UID assigned"):finish();return
	var donor_uid=int(State.record(ui.profile,donor).uid)
	var r=refine_open()
	if not ck(r!=null and pick_refine(r,donor) and purchase_refine(r) and actual_refine(r,true) and purchase_refine(r) and actual_refine(r,true) and State.record(ui.profile,donor).refine.rank==2 and State.record(ui.profile,donor).refine.value==16 and State.record(ui.profile,donor).uid==donor_uid and click("返回人物背包"),"real paid twice native 65% success paths on donor only; deterministic seed test"):finish();return
	var pg=inherit_open()
	if not ck(pg!=null and pg.system.source.current(true) and pg.system.source.fee_rows.size()==120 and pg.system.source.layout.size()==13 and select_pair(pg,main,donor) and not pg.apply.disabled,"actual source geometry and 120 raw fee rows; two different UID selected"):finish();return
	var a=State.record(ui.profile,main).duplicate(true);var b=State.record(ui.profile,donor).duplicate(true);var inv=ui.profile.inventory.duplicate(true);var money=int(ui.profile.gold)
	var q=pg.system.preview(ui.profile,main,donor)
	ck(q.ok and q.before==1 and q.after==2 and q.fee==136 and q.main_uid==4 and q.donor_uid==donor_uid,"preview raw original table 136 and explicit singleplayer rank-difference fee")
	ck(pg.system.preview(ui.profile,main,main).code=="same" and pg.system.preview(ui.profile,w,donor).code=="type" and pg.system.preview(ui.profile,donor,main).code=="rank","same physical, wrong slot, lower donor rejected")
	var clone=ui.profile.duplicate(true);clone[State.KEY].pieces[donor].binding=State.record(ui.profile,w).binding.duplicate(true)
	ck(pg.system.preview(clone,main,donor).code=="bound","actual saved bound marker on detached donor yields exact original restriction")
	clone=ui.profile.duplicate(true);clone[State.KEY].pieces[donor].refine.value=999
	ck(pg.system.preview(clone,main,donor).code=="donor_refine","altered original donor value rejected")
	var raw=FileAccess.get_file_as_bytes(SLOT);pg.apply.pressed.emit()
	ck(pg.confirm.visible and raw==FileAccess.get_file_as_bytes(SLOT),"preview no changes")
	pg.cancel.pressed.emit();ck(raw==FileAccess.get_file_as_bytes(SLOT),"cancel atomic")
	pg.apply.pressed.emit();var writer=pg.persist_profile;var stale=pg.token
	pg.persist_profile=func(_p):return {"ok":false}
	pg.confirm.pressed.emit();pg.persist_profile=writer
	ck(raw==FileAccess.get_file_as_bytes(SLOT) and not pg.system.commit(ui.profile,stale,writer).ok,"failed writer, repeat refused")
	# Alternate price basis is an explicit local choice; preview only, no
	# actual save/charging until restored default original test path.
	money_mode("donor_rank");var alt=Inherit.new();var good=alt.setup(external,ui.book);var other=alt.preview(ui.profile,main,donor)
	ck(good and other.ok and other.fee==272 and other.fee_units==2,"explicit configurable donor-rank fee")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Inherit.OVER))
	pg.apply.pressed.emit();pg.confirm.pressed.emit()
	var x=State.record(disk().profile,main);var y=State.record(disk().profile,donor)
	if not ck(pg.status.text.begins_with("已保存") and same_native(Inherit.other_fields(x),Inherit.other_fields(a)) and same_native(Inherit.other_fields(y),Inherit.other_fields(b)) and same_native(x.refine,b.refine) and not y.has("refine") and int(ui.profile.gold)==money-136 and same_native(inv,ui.profile.inventory),"actual atomic override: main rank2, donor zero but +1 persists, both UIDs, quantities and other attributes unchanged"):finish();return
	var enhanced=model(ui.profile).units.hero1
	var plain=ui.profile.duplicate(true);plain[State.KEY].pieces[main].erase("refine")
	ck(enhanced.max_mp==model(plain).units.hero1.max_mp+16 and enhanced.socket_weapon_damage==250,"updated source rank2 gives mapped +16 mana; actual earlier weapon gem unaffected")
	if not ck(click("返回人物背包") and select_bag(donor) and not bag().wear.disabled,"actual donor physically still available to equip"):finish();return
	bag().wear.pressed.emit();var donor_worn=model(ui.profile).units.hero1
	var unmodified=ui.profile.duplicate(true);unmodified[State.KEY].pieces[main].erase("refine")
	ck(ui.profile.equipped==donor and donor_worn.max_mp==model(unmodified).units.hero1.max_mp and State.record(ui.profile,donor).rank==1 and State.record(ui.profile,donor).uid==donor_uid,"actual donor receives no copied star bonus and still retains old +1")
	if not ck(select_bag(main) and not bag().wear.disabled,"actual original receiver can be worn back"):finish();return
	bag().wear.pressed.emit()
	if not ck(click("返回探索") and await reload_host() and click("进入斗法"),"cold actual battle with receiver equipped"):finish();return
	plain=ui.profile.duplicate(true);plain[State.KEY].pieces[main].erase("refine")
	if not ck(ui.sim.units.hero1.max_mp==model(plain).units.hero1.max_mp+16 and State.record(ui.profile,main).uid==4 and State.record(ui.profile,donor).uid==donor_uid and not State.record(ui.profile,donor).has("refine"),"cold real battle exact +16, both same physical pieces"):finish();return
	if not ck(await auto_win() and click("返回地图") and ui.profile.wins==21,"actual 21st victory after transfer"):finish();return
	var after=disk().profile
	ck(after.wins==21 and State.record(after,main).refine.rank==2 and not State.record(after,donor).has("refine") and State.record(after,donor).rank==1,"real written save two physical markers still separate")
	measures={"source_fee_rows":120,"native_ui_geometry_controls":13,"main_uid":4,"main_rank_after":2,"donor_uid":donor_uid,"donor_rank_after":0,"donor_addition_after":1,"original_raw_fee":136,"local_actual_fee_silver":136,"mana_mapped_gain":16,"wins":after.wins}
	finish()
