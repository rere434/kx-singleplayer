extends "res://tests/equipment_combined_inherit_host.gd"
const High=preload("res://game/equipment_high_add_smith.gd")
const HighSource=preload("res://game/equipment_high_add_source.gd")
const Ordinary=preload("res://game/addition_smith.gd")
func finish():
	if is_instance_valid(ui):ui.free()
	print("EQUIPMENT_HIGH_ADD_HOST ",JSON.stringify({"passed":passed,"errors":failures,"evidence":measures}));quit(0 if failures.is_empty() else 1)
func high_open():
	if not click("高级追加 · 灰熊神工"):return null
	return ui.body.find_child("EquipmentHighAdd",true,false)
func high_pair(pg,a:String,b:String)->bool:
	var i=pg.ids.find(a);var j=pg.ids.find(b)
	if i<1 or j<1:return false
	pg.main_pick.select(i);pg.main_pick.item_selected.emit(i);pg.donor_pick.select(j);pg.donor_pick.item_selected.emit(j);return pg.main_id==a and pg.donor_id==b
func to_twelve(pg,id:String)->bool:
	if not choose(pg,id):return false
	for i in 2:
		if not buy_open_tier(pg,11) or pg.add_button.disabled:return false
		pg.add_button.pressed.emit();pg.confirm.pressed.emit()
	return State.record(ui.profile,id).rank==12 and State.record(ui.profile,id).points==0
func seed_chance(bp:int,success:bool)->int:
	var r=RandomNumberGenerator.new()
	for i in 1000:
		r.seed=i
		if (r.randi_range(0,9999)<bp)==success:return i
	return -1
func attempt(pg,success:bool)->bool:
	var q=pg.system.preview(ui.profile,"fuse",pg.main_id,pg.donor_id)
	if not q.ok:return false
	var n=seed_chance(q.chance_bp,success)
	if n<0:return false
	pg.system.rng.seed=n
	return action(pg,pg.fuse_btn) and pg.status.text.contains("合成成功" if success else "未成功")
func set_vector(s:Dictionary)->Array:return [s.hp,s.mp,s.atk,s.def,s.spd]
func normal_copy(id:String)->Dictionary:
	var p=ui.profile.duplicate(true);p[State.KEY].pieces[id].rank=12;p[State.KEY].pieces[id].erase("advanced_add");return p
func matching_set(id:String,want:Array)->bool:
	var s=High.active_set(ui.profile,ui.book);var live=model(ui.profile).units.hero1;var normal=model(normal_copy(id)).units.hero1
	var d=delta(live,normal)
	return set_vector(s)==want and d[0]==want[0] and d[2]==want[2] and d[3]==want[3] and d[4]==want[4] and d[1]>want[1]
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-high-add-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"isolated actual M53 25-win verified copy"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	var old=disk().profile;var main="110013";var d1="110010";var m2="110011";var d2="110012";var old_charm="110023";var weapon="431123";var wrist="121072"
	if not ck(int(old.wins)==25 and int(old.gold)==1305 and int(old.inventory[d1])==21 and State.record(old,d1).uid==6 and State.record(old,d1).rank==1 and not State.record(old,d1).has("advanced_add") and State.record(old,old_charm).refine.rank==3,"actual earned predecessor and 21 real prior rewards, no high equipment injected"):finish();return
	if not ck(await start_host() and open_bag(),"cold actual source host"):finish();return
	var row=ui.book.addition_source.row(d1)
	if not ck(row.bonus["12"]==[0,46,0,0,50,0] and row.bonus["13"]==[0,47,0,0,54,0] and row.bonus["14"]==[0,48,0,0,58,0] and not row.bonus.has("15"),"actual source +12/13/14 per-family stat vectors and current limit"):finish();return
	# Use ordinary real duplicate rewards to make four distinct grade IDs,
	# not four fabricated copies of one marked UID.
	var q=open_smith()
	if not ck(q!=null and mend(q,d1,m2) and mend(q,m2,d2) and mend(q,d2,main) and State.record(ui.profile,main).uid==6 and State.record(ui.profile,main).rank==1,"real three grade purchases move existing marked UID6 to grade3"):finish();return
	if not ck(mend(q,d1,m2) and mend(q,m2,d2) and mend(q,d1,m2) and ui.profile.inventory.has(d1) and ui.profile.inventory.has(m2) and ui.profile.inventory.has(d2) and ui.profile.inventory.has(main) and State.record(ui.profile,m2).is_empty() and State.record(ui.profile,d2).is_empty() and click("返回人物背包"),"real three independent grade transactions from actual ordinary rewards; all four distinct physical IDs"):finish();return
	# Production +11 pack costs7500 silver (not affordable in current verified
	# save). Isolated *documented price setting* only; native pack identities,
	# exact raw points, actual purchases and opening/consumption remain real.
	var f=FileAccess.open(Ordinary.LOCAL,FileAccess.WRITE);f.store_string(JSON.stringify({"tier_prices":{"11":1}}));f.close()
	var add=open_add()
	if not ck(add!=null and int(add.system.policy.tier_prices["11"])==1 and add.system.facts.material_tiers["11"].points==72000,"isolated explicit affordability setting with untouched actual raw grade11 point proof"):finish();return
	for id in [main,d1,m2,d2]:
		if not ck(to_twelve(add,id),"actual paid twice +11 native pack, opens real material, produces ordinary +12 on "+id):finish();return
	if not ck(State.record(ui.profile,main).uid==6 and not ui.profile.inventory.has(State.STONE) and not ui.profile.inventory.has(State.pack_id(11)) and click("返回人物背包"),"all actual eight native packages/stone receipts consumed, original UID preserved"):finish();return
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Ordinary.LOCAL))
	ck(int(Ordinary.config().tier_prices["11"])==7500,"production economic policy restored; this was controlled QA pricing only")
	var pg=high_open()
	if not ck(pg!=null and pg.system.source.current(true) and pg.system.source.limits.size()==791 and pg.system.source.sets.size()==60 and pg.system.source.layout.size()==11 and high_pair(pg,main,d1),"actual original high source limits, full raw set and native GUI data"):finish();return
	var initial=State.record(ui.profile,main).duplicate(true);var donor=State.record(ui.profile,d1).duplicate(true);var money=int(ui.profile.gold);var counts=ui.profile.inventory.duplicate(true)
	var p=ui.profile.duplicate(true);p[State.KEY].pieces[d1].binding=State.record(ui.profile,wrist).binding.duplicate(true)
	ck(pg.system.preview(p,"fuse",main,d1).code=="bound","native bound auxiliary forbidden")
	p=ui.profile.duplicate(true);p[State.KEY].pieces[d1].dragon=State.record(ui.profile,old_charm).dragon.duplicate(true)
	ck(pg.system.preview(p,"fuse",main,d1).code=="protected","native Dragon Soul auxiliary refusal; don't consume existing marked material")
	var quote=pg.system.preview(ui.profile,"fuse",main,d1)
	ck(quote.ok and quote.fee==168 and quote.chance_bp==3000 and quote.raw_bond.bonus_percent==0 and quote.wait_seconds==300,"initial actual raw fee/assistant and explicit inferred base/cooldown")
	var raw=FileAccess.get_file_as_bytes(SLOT);pg.fuse_btn.pressed.emit();ck(pg.confirm.visible and raw==FileAccess.get_file_as_bytes(SLOT),"quote no payment")
	pg.cancel.pressed.emit();ck(raw==FileAccess.get_file_as_bytes(SLOT),"cancel unchanged")
	pg.fuse_btn.pressed.emit();var writer=pg.persist_profile;var stale=pg.token
	pg.persist_profile=func(_p):return {"ok":false}
	pg.confirm.pressed.emit();pg.persist_profile=writer
	ck(raw==FileAccess.get_file_as_bytes(SLOT) and not pg.system.commit(ui.profile,stale,writer).ok,"real failed writer and stale replay preserve materials")
	if not ck(attempt(pg,false) and int(ui.profile.gold)==money-168 and same_native(ui.profile.inventory,counts) and same_native(State.record(ui.profile,d1),donor),"actual source-aware first failure pays local fee but keeps both real equipment"):finish();return
	var a=State.record(disk().profile,main);var x=a.advanced_add;var base=a.duplicate(true);base.erase("advanced_add")
	if not ck(a.rank==12 and same_native(base,initial) and x.failures==1 and int(x.until)-int(x.issued)==300 and pg.system.preview(ui.profile,"fuse",main,d1).code=="purify" and pg.system.source.bond(12,1).name=="土地神" and pg.system.source.bond(12,1).bonus_percent==2,"actual original prayer advancement and closed cooldown, both old markers retained"):finish();return
	if not ck(action(pg,pg.clear_btn) and int(ui.profile.gold)==money-168-54 and State.record(ui.profile,main).advanced_add.failures==1 and State.record(ui.profile,main).advanced_add.until==0,"actual configured paid clear removes cooldown without resetting the earned prayer"):finish();return
	quote=pg.system.preview(ui.profile,"fuse",main,d1)
	if not ck(quote.ok and quote.chance_bp==3200 and quote.raw_bond.bonus_percent==2 and attempt(pg,true),"actual next higher chance and source-assisted success"):finish();return
	var one=State.record(disk().profile,main).duplicate(true);var original_qty=int(counts[d1])
	if not ck(one.rank==13 and one.uid==6 and one.advanced_add.promotion.prior_failures==1 and one.advanced_add.promotion.donor_uid==donor.uid and int(ui.profile.inventory.get(d1,0))==original_qty-1 and State.record(ui.profile,d1).is_empty(),"true +13 same main UID, exactly one donor physical mark removed, other ordinary identical-ID copies remain"):finish();return
	if not ck(click("返回人物背包") and select_bag(main) and not bag().wear.disabled,"real wearable new high item"):finish();return
	bag().wear.pressed.emit()
	if not ck(matching_set(main,[150,20,100,60,50]) and model(ui.profile).units.hero1.high_add_set_proof[13].count==1 and model(ui.profile).units.hero1.high_add_recorded_battle_power==1,"true worn +13 activates one actual 御风 set, original high raw gear plus exact combat set values"):finish();return
	# Second pair exercises actual natural purification under isolated short
	# wait setting, never modifies the previously committed default deadline.
	f=FileAccess.open(High.OVER,FileAccess.WRITE);f.store_string(JSON.stringify({"purification_seconds":2}));f.close()
	pg=high_open()
	if not ck(pg!=null and high_pair(pg,m2,d2) and attempt(pg,false),"second actual independent pair fails once under explicit test-only two-second setting"):finish();return
	var t=State.record(disk().profile,m2).advanced_add
	DirAccess.remove_absolute(ProjectSettings.globalize_path(High.OVER))
	ck(int(t.until)-int(t.issued)==2 and High.config().purification_seconds==300 and State.record(ui.profile,d2).rank==12,"new deadline preserved and production time policy restored")
	await real_wait(int(t.until))
	if not ck(click("返回人物背包"),"natural real wait elapsed; return to original current config"):finish();return
	pg=high_open()
	if not ck(pg!=null and high_pair(pg,m2,d2) and pg.system.preview(ui.profile,"fuse",m2,d2).chance_bp==3200 and attempt(pg,true),"actual expired purification retains prayer, second pair reaches real +13"):finish();return
	if not ck(State.record(disk().profile,m2).rank==13 and not ui.profile.inventory.has(d2) and State.record(ui.profile,m2).advanced_add.failures==0,"real second +13 auxiliary available; only its true older donor consumed"):finish();return
	if not ck(high_pair(pg,main,m2) and pg.system.preview(ui.profile,"fuse",main,m2).fee==198 and pg.system.preview(ui.profile,"fuse",main,m2).chance_bp==2500 and attempt(pg,true),"actual two +13 combine to +14 with respective raw fee and explicit local base"):finish();return
	var result=State.record(disk().profile,main)
	if not ck(result.rank==14 and result.uid==6 and result.advanced_add.promotion.from_rank==13 and not ui.profile.inventory.has(m2) and pg.system.preview(ui.profile,"fuse",main,m2).code=="max","actual +14 and strict 5670 limit; previous two physical donors consumed only on success"):finish();return
	if not ck(matching_set(main,[350,40,230,140,110]) and model(ui.profile).units.hero1.high_add_set_proof[13].count==1 and model(ui.profile).units.hero1.high_add_set_proof[14].count==1 and model(ui.profile).units.hero1.high_add_recorded_battle_power==2,"实际御风+镇海向下兼容原套装五维，战力2只记录"):finish();return
	if not ck(click("返回人物背包") and click("返回探索") and await reload_host() and click("进入斗法"),"cold actual battle wearing +14 current chosen charm"):finish();return
	var baseline=model(normal_copy(main)).units.hero1;var live=ui.sim.units.hero1;var diff=delta(live,baseline)
	if not ck(diff[0]==350 and diff[2]==230 and diff[3]==140 and diff[4]==110 and diff[1]>40 and live.high_add_recorded_battle_power==2 and live.socket_weapon_damage==250 and State.record(ui.profile,weapon).rank==12 and State.record(ui.profile,wrist).dragon.rank==14,"cold true battle applies source set + own higher mana gear, old weapon and high dragon unchanged"):finish();return
	if not ck(await auto_win() and click("返回地图") and ui.profile.wins==26 and open_bag(),"actual 26th victory with high set and source receipts"):finish();return
	# After the real win there is enough earned silver for the last native
	# quality upgrade. Test that a historical promotion survives ID change.
	q=open_smith();var dest="110014"
	if not ck(q!=null and mend(q,main,dest) and State.record(disk().profile,dest).rank==14 and State.record(ui.profile,dest).uid==6 and same_native(State.record(ui.profile,dest).advanced_add,result.advanced_add),"actual +14 grade3→4 with same UID and original promotion evidence"):finish();return
	var end=disk().profile
	measures={"actual_initial_fixture_wins":25,"controlled_test_pack_price":1,"production_grade11_price":7500,"actual_native_grade11_packages":8,"actual_initial_failed_prayer_bonus":2,"actual_paid_clear_silver":54,"actual_natural_short_wait":2,"production_purify_local_seconds":300,"native_set13_14_stats":[350,40,230,140,110],"current_limit":14,"rank14_uid":6,"actual_rank14_dest":dest,"wins":end.wins,"actual_final_silver":end.gold}
	finish()
