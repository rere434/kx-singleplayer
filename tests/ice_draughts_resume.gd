extends "res://tests/ice_draughts_host.gd"
## Continuation from a byte-for-byte isolated copy of a prior actual host run
## which already crafted the whole chain, paid 3 real medicines, and ended
## before checking ten full rounds. Never writes its original input save.
func run():
	root.size=Vector2i(1000,600)
	var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-ice-draughts-resume-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"isolated copy of prior actual earned/paid slot"):finish();return
	var initial=disk().profile.duplicate(true)
	if not ck(initial.wins==9 and initial.gold==440 and initial.inventory.get("1100071",0)==1 and not initial.inventory.has("1100076") and not initial.inventory.has("1100060") and initial.pets.hatched_1.deployed and initial.get(Med.KEY,{}).get("last_turn","")!="","actual prior ordinary receipts, one real remaining low dose and three previous paid transactions"):finish();return
	put("user://rules.local.json",{"guard_factor":0.05});put("user://presentation.local.json",{"mode":"fast","fast_ms":240})
	if not ck(await start_host() and Compare.same_data(initial,ui.profile) and click("进入斗法") and ui.stage.loaded.pet2,"cold actual previous earned slot and native sea lion"):finish();return
	for u in ui.sim.units.values():
		if not ck(not u.has(Resist.unit_key(Resist.ICE)) and not u.has("ice_draught_owner_uid") and not u.has(Resist.UNIT),"previous consumed temporary statuses do not persist in a new actual fight"):finish();return
	if not await dose_group("1100071","pet2",3):finish();return
	var sim=ui.sim;var due=int(treated["pet2/"+Resist.ICE].expires);var bytes=FileAccess.get_file_as_bytes(SLOT);var before=ui.profile.duplicate(true)
	var visited=[]
	for _i in 150:
		if sim.round_no>=due:break
		if sim.result!="" or sim.units.pet2.hp<=0:break
		if not ck(await play_one(),"actual gated normal player defend/enemy actions through complete rounds"):finish();return
		if visited.is_empty() or visited[-1]!=sim.round_no:visited.append(sim.round_no)
		if not ck(Resist.bonus_pct(sim.units.pet2,sim.round_no,Resist.ICE)==(3 if sim.round_no<due else 0),"exact remaining ice resistance at actual round "+str(sim.round_no)):finish();return
	if not ck(sim.round_no>=due and sim.units.pet2.hp>0 and not sim.units.pet2.has(Resist.unit_key(Resist.ICE)) and not sim.units.pet2.has("ice_draught_owner_uid") and FileAccess.get_file_as_bytes(SLOT)==bytes and Compare.same_data(before,ui.profile),"full ten real rounds, marker and UID cleared, no silent payment/state save"):finish();return
	audit.rounds=visited;audit.last_expiry=sim.round_no
	if not ck(await auto_win() and ui.profile.wins==10 and ui.profile.gold==512 and click("返回地图") and await reload_host(),"actual same battle victory, normal reward only and cold restart"):finish();return
	if not ck(click("进入斗法") and ui.sim.units.pet2.source_pet_id=="hatched_1" and not ui.profile.inventory.has("1100071") and not ui.profile.inventory.has("1100076"),"all real paid ice stock remains consumed, same pet retained"):finish();return
	for u in ui.sim.units.values():
		if not ck(not u.has(Resist.unit_key(Resist.ICE)) and not u.has("ice_draught_owner_uid"),"expired ice status never carried across battle "+u.id):finish();return
	audit.final={"gold":ui.profile.gold,"wins":ui.profile.wins,"continuation":true};finish()
