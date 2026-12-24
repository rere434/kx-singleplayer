extends "res://tests/earned_accessory_pair_batch.gd"
const D=preload("res://game/equipment_downgrade.gd")
func finish():
	if is_instance_valid(ui):ui.free()
	print("CONVERTED_LEVEL_HOST ",JSON.stringify({"passed":passed,"errors":failures,"actual":measures}));quit(0 if failures.is_empty() else 1)
func actual_lower(pg,id:String,b:Button)->bool:
	if id!="":
		var index=pg.ids.find(id)
		if index<0:return false
		pg.item_list.select(index+1);pg.item_list.item_selected.emit(index+1)
	if b.disabled:return false
	b.pressed.emit()
	if not pg.confirm.visible:return false
	pg.confirm.pressed.emit();return pg.last.get("ok",false)
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME")
	if not ck(h.get_file().begins_with("kx-converted-level-host-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and FileAccess.file_exists(SLOT),"isolated previous finalized 18-win slot"):finish();return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):external=arg.trim_prefix("--asset-root=")
	var p=disk().profile
	if not ck(p.wins==18 and State.record(p,"140034").uid==5 and State.record(p,"150044").uid==4 and State.protected_id(p,"140034") and D.Wallet.ledger(p).spent==380,"previous real two UIDs and binding, real wallet debit"):finish();return
	if not ck(await start_host() and open_bag(),"actual game entry"):finish();return
	var pg=convert_open()
	if not ck(pg!=null and swap(pg,"140034","141034","ring") and swap(pg,"150044","151044","ear") and click("返回人物背包"),"earned actual alternate ring and ear via two paid original conversions (no invented stock)"):finish();return
	var left=model(ui.profile).units.hero1;var xs=[left.atk,left.spd,left.max_hp,left.max_mp];var m0=int(ui.profile.gold)
	var f=open_forge()
	if not ck(f!=null and f.system.paired_levels.size()==25 and f.system.paired_high.size()==24 and f.system.needs_stone("141034") and not f.system.needs_stone("151024") and not f.system.goods.has("151023"),"25 exact paired same-grade edges; 24 high, 1 low; no lower-grade alternates fabricated"):finish();return
	if not ck(step(f,"141034","141044","ring") and step(f,"151044","151054","ear") and int(ui.profile.gold)==m0-240 and State.protected_id(ui.profile,"141044"),"two original owned alternate items upgraded directly without reverting; earned two strong stones 240 silver"):finish();return
	if not ck(click("返回人物背包") and click("返回探索") and await reload_host() and click("进入斗法"),"cold actual upgraded pair enters battle"):finish();return
	var live=ui.sim.units.hero1;var y=[live.atk,live.spd,live.max_hp,live.max_mp];print("M63_STATS ",xs," -> ",y)
	if not ck(y[0]==xs[0] and y[1]>xs[1] and y[2]==xs[2] and y[3]>xs[3] and State.record(ui.profile,"141044").socket.gem==State.MANA_GEM and State.record(ui.profile,"151054").uid==4,"real speed and mana increase independently while HP and attack do not"):finish();return
	# One test-only ordinary payout replaces hundreds of repeats; actual wallet, price
	# and qualified settlement remain production code. Do not alter the player slot.
	var over=D.Wallet.LOCAL
	if not ck(not FileAccess.file_exists(over),"no persistent wallet tuning allowed in the isolated QA home"):finish();return
	var cash=D.Wallet.ledger(ui.profile).balance;var ff=FileAccess.open(over,FileAccess.WRITE);ff.store_string(JSON.stringify({"award":380,"chance_pct":100,"daily_cap":2000}));ff.close()
	var won=await auto_win() and click("返回地图");DirAccess.remove_absolute(ProjectSettings.globalize_path(over))
	if not ck(won and ui.profile.wins==19 and D.Wallet.ledger(ui.profile).balance==cash+380 and D.Wallet.config().award==12 and open_bag(),"19th genuine ordinary victory with earned drop and restored defaults"):finish();return
	if not ck(click("装备修理 · 耐久"),"real durability service"):finish();return
	var rep=ui.body.find_child("RepairSmith",true,false)
	if not ck(rep!=null and choose(rep,"141044") and perform(rep,rep.normal_button) and State.wear_lost(ui.profile,"141044")==0 and click("返回人物背包") and click("装备降级 · 童小灵"),"original alternate repaired to full, then enter independent lower-tier service"):finish();return
	var before_lower=model(ui.profile).units.hero1;var lows=[before_lower.atk,before_lower.spd,before_lower.max_hp,before_lower.max_mp]
	var low=ui.body.find_child("EquipmentDowngrade",true,false);var mark=State.record(ui.profile,"141044").duplicate(true);var companion=State.record(ui.profile,"151054").duplicate(true)
	var lp=low.find_child("LowerWindow",true,false) if low!=null else null;var sp=low.find_child("StoneWindow",true,false) if low!=null else null
	if not ck(lp!=null and sp!=null and (lp.position-sp.position).is_equal_approx(Vector2(160,-42)*low.S),"actual original auxiliary window lies 160 source pixels left and 42 below main"):finish();return
	if not ck(low!=null and low.system.routes.get("141044")=="141034" and actual_lower(low,"",low.buy) and actual_lower(low,"141044",low.use) and D.Wallet.ledger(ui.profile).spent==760 and Gear.worn(ui.profile,"ring")=="141034" and same_native(mark,State.record(ui.profile,"141034")) and same_native(companion,State.record(ui.profile,"151054")),"bare original stone 380, direct lower with unchanged bound UID5; adjacent ear unaffected"):finish();return
	if not ck(click("返回人物背包") and click("返回探索") and await reload_host() and click("进入斗法") and State.protected_id(ui.profile,"141034") and ui.sim.units.hero1.spd<lows[1] and ui.sim.units.hero1.spd==model(ui.profile).units.hero1.spd and ui.sim.units.hero1.max_mp==lows[3] and ui.sim.units.hero1.atk==lows[0] and ui.sim.units.hero1.max_hp==lows[2] and await auto_win() and click("返回地图") and disk().profile.wins==20,"cold genuine 20th victory after directional retiering of original converted equipment"):finish();return
	measures={"src_ring":"141034","to_ring":"141044","src_ear":"151044","to_ear":"151054","before":xs,"upgraded":y,"same_level_before_lower":lows,"actual_wins":20,"upgrade_stones_silver":240,"lower_stone_spirit":380,"bound_uid":State.record(ui.profile,"141034").uid};finish()
