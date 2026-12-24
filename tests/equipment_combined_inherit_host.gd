extends "res://tests/equipment_attach_host.gd"
func finish():
	if is_instance_valid(ui):ui.free()
	print("EQUIPMENT_COMBINED_INHERIT_HOST ",JSON.stringify({"passed":passed,"errors":failures,"evidence":measures}));quit(0 if failures.is_empty() else 1)
func modes(pg,star:bool,soul:bool):
	pg.star_choice.button_pressed=star;pg.soul_choice.button_pressed=soul;pg.refresh()
func without_selected(r:Dictionary,star:bool,soul:bool)->Dictionary:
	var c=r.duplicate(true)
	if star:c.erase("refine")
	if soul:c.erase("soul")
	return c
func put_soul(pg,id:String)->bool:
	if not pick_attach(pg,id,State.SOUL_BASIC) or not action(pg,pg.buy_btn):return false
	pg.system.rng.seed=seed_count(pg.system,State.SOUL_BASIC,1)
	return action(pg,pg.roll_btn)
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-combined-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"isolated actual M52 24-win verified copy"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	var old=disk().profile;var main="110023";var cross="111010";var donor="110010";var wrist="121072";var weapon="431123"
	if not ck(int(old.wins)==24 and int(old.gold)==1684 and int(old.inventory[donor])==20 and not old.inventory.has(cross) and State.record(old,main).uid==4 and State.record(old,main).refine.rank==2 and State.record(old,main).has("soul") and State.record(old,donor).uid==6 and State.record(old,wrist).dragon.rank==14,"exact verified existing true 24-win record, no new materials seeded"):finish();return
	if not ck(await start_host() and open_bag() and click("饰品铺 · 单机试营业"),"actual original jewelry shop"):finish();return
	var sh=merchant()
	if not ck(sh!=null and buy_id(sh,cross),"actual existing same charm slot different life type item purchased"):finish();return
	sh.back.pressed.emit()
	var initial=State.record(ui.profile,main).duplicate(true)
	var pg=attach_open()
	if not ck(pg!=null and put_soul(pg,cross) and State.record(ui.profile,cross).has("soul") and click("返回人物背包"),"actual separate life-type charm has a paid first attachment"):finish();return
	var cross_piece=State.record(disk().profile,cross).duplicate(true);var cross_uid=int(cross_piece.uid)
	var inh=inherit_open()
	if not ck(inh!=null and inh.system.source.current(true) and inh.system.source.soul_fee==29 and inh.system.source.fee_rows.size()==120,"original two checkbox layout, original star raw136 and attachment raw29"):finish();return
	modes(inh,false,true)
	if not ck(select_pair(inh,main,cross) and not inh.apply.disabled,"actual same-slot cross-type attachment-only accepted"):finish();return
	var q=inh.system.preview(ui.profile,main,cross,false,true)
	ck(q.ok and q.soul_fee==29 and q.star_fee==0 and q.fee==29 and inh.system.preview(ui.profile,main,cross,true,true).code=="type" and inh.system.preview(ui.profile,main,cross,false,false).code=="selection","cross-type only attachment, star conversion unverified and no-empty selection")
	var raw=FileAccess.get_file_as_bytes(SLOT);inh.apply.pressed.emit();ck(inh.confirm.visible and raw==FileAccess.get_file_as_bytes(SLOT),"actual two-piece preview without changes")
	inh.cancel.pressed.emit();ck(raw==FileAccess.get_file_as_bytes(SLOT),"cancel atomic")
	inh.apply.pressed.emit();var writer=inh.persist_profile;var stale=inh.token
	inh.persist_profile=func(_p):return {"ok":false}
	inh.confirm.pressed.emit();inh.persist_profile=writer
	ck(raw==FileAccess.get_file_as_bytes(SLOT) and not inh.system.commit(ui.profile,stale,writer).ok,"failed writer and stale confirmation no consumption")
	var coins=int(ui.profile.gold);var counts=ui.profile.inventory.duplicate(true)
	if not ck(action(inh,inh.apply) and int(ui.profile.gold)==coins-29 and same_native(ui.profile.inventory,counts),"actual independent local29 silver attachment-only transfer no consumption of equipment"):finish();return
	var p=State.record(disk().profile,main);var d=State.record(disk().profile,cross)
	if not ck(same_native(without_selected(p,false,true),without_selected(initial,false,true)) and same_native(p.soul,cross_piece.soul) and not d.has("soul") and d.uid==cross_uid and State.pure_wear(ui.profile,cross),"actual exact donor attachment replaces only main attachment, donor UID preserved and original main refine/dragon/nimbus/gems untouched"):finish();return
	if not ck(click("返回人物背包"),"return to real existing same-type donor"):finish();return
	pg=attach_open()
	if not ck(pg!=null and put_soul(pg,donor) and State.record(ui.profile,donor).uid==6 and State.record(ui.profile,donor).rank==1,"actual existing ordinary donor prior UID6 +1 gains first attach"):finish();return
	if not ck(action(pg,pg.buy_btn) and action(pg,pg.roll_btn) and State.record(ui.profile,donor).has("soul_offer") and click("返回人物背包"),"true paid candidate on donor now unresolved"):finish();return
	inh=inherit_open();modes(inh,false,true)
	if not ck(select_pair(inh,main,donor) and inh.apply.disabled and inh.system.preview(ui.profile,main,donor,false,true).code=="pending_soul","original rule rejects unresolved paid candidate before any transfer"):finish();return
	if not ck(click("返回人物背包"),"return to make real paid choice"):finish();return
	pg=attach_open()
	if not ck(pick_attach(pg,donor,State.SOUL_BASIC) and action(pg,pg.new_btn) and not State.record(ui.profile,donor).has("soul_offer") and click("返回人物背包"),"actual explicit chosen paid attachment now resolved"):finish();return
	var rf=refine_open()
	if not ck(rf!=null and pick_refine(rf,donor),"actual rank refining same physical ordinary donor"):finish();return
	for i in 3:
		if not ck(purchase_refine(rf) and actual_refine(rf,true),"real paid source refinement rank "+str(i+1)):finish();return
	if not ck(State.record(ui.profile,donor).refine.rank==3 and State.record(ui.profile,donor).uid==6 and click("返回人物背包"),"higher star and paid attachment on same actual donor UID6"):finish();return
	inh=inherit_open();modes(inh,true,true)
	if not ck(select_pair(inh,main,donor) and not inh.apply.disabled,"native both original checkboxes selected"):finish();return
	q=inh.system.preview(ui.profile,main,donor,true,true)
	ck(q.ok and q.before==2 and q.after==3 and q.star_fee==136 and q.soul_fee==29 and q.fee==165,"original respective raw prices and explicit local combined sum")
	var locked=ui.profile.duplicate(true);locked[State.KEY].pieces[donor].binding=State.record(ui.profile,wrist).binding.duplicate(true)
	ck(inh.system.preview(locked,main,donor,true,true).code=="bound","actual-bound marker on detached donor triggers original prohibited auxiliary restriction")
	var receiver=State.record(ui.profile,main).duplicate(true);var source=State.record(ui.profile,donor).duplicate(true);counts=ui.profile.inventory.duplicate(true);coins=int(ui.profile.gold)
	var baseline=model(ui.profile).units.hero1
	if not ck(action(inh,inh.apply) and int(ui.profile.gold)==coins-165 and same_native(ui.profile.inventory,counts),"actual combined selection one atomic payment, both real quantities remain"):finish();return
	var mn=State.record(disk().profile,main);var dn=State.record(disk().profile,donor)
	if not ck(same_native(without_selected(mn,true,true),without_selected(receiver,true,true)) and same_native(without_selected(dn,true,true),without_selected(source,true,true)) and same_native(mn.soul,source.soul) and same_native(mn.refine,source.refine) and not dn.has("soul") and not dn.has("refine") and dn.rank==1 and dn.uid==6 and mn.uid==4,"actual both selected records transferred exactly; other fields independently identical"):finish();return
	var before_vector=soul_vector(receiver.soul);var new_vector=soul_vector(mn.soul);var expected=[]
	for i in 5:expected.append(new_vector[i]-before_vector[i]+(8 if i==1 else 0))
	ck(delta(model(ui.profile).units.hero1,baseline)==expected,"real same-slot star-mana increment +8 and actual selected attached records only")
	if not ck(click("返回人物背包") and click("返回探索") and await reload_host() and click("进入斗法"),"cold actual battle after both transfers"):finish();return
	var plain=ui.profile.duplicate(true)
	plain[State.KEY].pieces[main].erase("refine");plain[State.KEY].pieces[main].erase("soul")
	expected=soul_vector(mn.soul);expected[1]+=24
	if not ck(delta(ui.sim.units.hero1,model(plain).units.hero1)==expected and ui.sim.units.hero1.socket_weapon_damage==250 and State.record(ui.profile,wrist).dragon.rank==14 and State.record(ui.profile,weapon).dragon.rank==3 and State.record(ui.profile,main).dragon.rank==2 and not State.record(ui.profile,donor).has("soul"),"cold actual effect of selected two axes, independent previous high/ordinary dragons still in place"):finish();return
	if not ck(await auto_win() and click("返回地图") and int(ui.profile.wins)==25,"actual ordinary 25th victory"):finish();return
	var end=disk().profile
	ck(end.wins==25 and State.record(end,main).uid==4 and State.record(end,donor).uid==6 and same_native(State.record(end,main).soul,mn.soul) and State.record(end,main).refine.rank==3 and not State.record(end,donor).has("refine"),"actual final write includes separate selected physical records")
	measures={"original_star_fee":136,"original_soul_fee":29,"actual_soul_only_cross_type_uid":cross_uid,"actual_soul_only_fee":29,"actual_both_fee":165,"receiver_uid":4,"donor_uid":6,"receiver_refine_rank":3,"receiver_soul":mn.soul.attrs,"cold_combined_stats":expected,"wins":end.wins}
	finish()
