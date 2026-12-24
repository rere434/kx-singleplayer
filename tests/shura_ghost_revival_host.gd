extends "res://tests/original_vital_earned_host.gd"
const Spirit=preload("res://game/shura_ghost_revival.gd")
func finish():
	if failures.is_empty() and not result_log.has("final"):ck(false,"all requested cold learning and refusal")
	if is_instance_valid(ui):ui.free()
	print("GHOST_REVIVAL_HOST ",JSON.stringify({"passed":passed,"errors":failures,"proof":result_log}));quit(0 if failures.is_empty() else 1)
func run():
	root.size=Vector2i(1150,780);sid_=3
	var h=OS.get_environment("HOME")
	if not ck(h.get_file().begins_with("kx-m56-ghost-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and FileAccess.file_exists(SLOT),"isolated earned Shura slot"):finish();return
	if not ck(await start_host(),"actual host opens"):finish();return
	var p=ui.profile;var before=int(p.gold);result_log.start_sha=FileAccess.get_sha256(SLOT)
	if not ck(p.created_role.school_id==3 and p.created_role.opening_mode=="adventure" and p.level>=70 and p.wins>0 and p.has("martial_lessons"),"true ordinary saved Shura"):finish();return
	if not ck(click("本门修习"),"actual Shura desk"):finish();return
	var pg=panel_()
	var old_tier=int(pg.model.read(p).known.get(Spirit.ID,0));result_log.start_tier=old_tier
	for t in range(old_tier+1,10):
		if not ck(enroll(pg,Spirit.ID,t),"confirmed, paid, disk tier "+str(t)):finish();return
		if not ck(pg.board.texture==null and str(pg.board_caption.text).contains("不伪造") and not pg.board_nodes.has(Spirit.ID),"no invented tree or false original cost"):finish();return
	if not ck(click("返回探索") and await reload_host() and int(disk().profile.martial_lessons.known.get(Spirit.ID,0))==9,"cold paid IX"):finish();return
	grade_save("m56-earned-shura-ghost-ix");result_log.paid_sha=FileAccess.get_sha256(SLOT);result_log.spent=before-int(ui.profile.gold);print("GHOST_PAID_IX ",result_log.paid_sha)
	if not ck(click("进入斗法") and await yuan_turn(),"ordinary battle on caster turn"):finish();return
	var s=ui.sim;var row=s._skill(Spirit.ID);var mp=int(s.units.hero1.mp);var allowed=s.targets(Spirit.ID);var old_wins=ui.profile.wins
	if not ck(Spirit.ID in s.units.hero1.skills and row.rank==9 and row.cost==400,"paid original IX on current caster"):finish();return
	if "--require-natural-revive" in OS.get_cmdline_user_args():
		if not ck(s.units.values().any(func(v):return v.has("shura_revival_individual")),"real verified participant of admitted species; never inject or substitute a body"):finish();return
		var receipt={}
		for turn in 80:
			if s.result!="" or not await yuan_turn():break
			var legal=s.targets(Spirit.ID)
			if not legal.is_empty():
				var seat=legal[0];var unit=s.units[seat];var old_uid=str(unit.get("assist_uid",""));var old_mana=int(s.units.hero1.mp)
				var old_type=unit.source_type;var old_body=unit.source_appearance;var old_pet=unit.source_pet_id;var was_dead=int(unit.hp)==0
				var res=await actual_cmd(Spirit.ID,seat)
				if not ck(res.get("ok",false) and old_mana-int(s.units.hero1.mp)==row.cost,"source spell actual mana paid"):finish();return
				for e in res.events:
					if e.kind=="revive" and e.skill==Spirit.ID and e.uid==old_uid and e.rank==9 and e.target==seat and e.amount>0 and was_dead and e.before_hp==0 and e.after_hp==e.amount and e.target_type==old_type and e.target_body==old_body and e.source_pet_id==old_pet:receipt=e.duplicate()
				break
			if not (await actual_cmd("defend","hero1")).get("ok",false):break
		if not ck(not receipt.is_empty(),"natural same-unit revive receipt required; absent is not a pass"):finish();return
		result_log.actual_revive=receipt
		if not ck(await real_finish() and click("返回地图"),"actual revived battle victory/settlement"):finish();return
		result_log.final={"wins":ui.profile.wins,"actual_revive_proved":true};finish();return
	if not ck(allowed.is_empty(),"no proven dead ghost in refusal fixture"):finish();return
	var can=s.actions().filter(func(a):return a.id==Spirit.ID)
	if not ck(can.size()==1 and not can[0].enabled and "不消耗法力" in can[0].description and not s.act(Spirit.ID,"pet1").ok and s.units.hero1.mp==mp,"actual wrong source refuses, MP untouched"):finish();return
	if not ck(await real_finish() and click("返回地图") and ui.profile.wins==old_wins+1 and ui.profile.martial_lessons.known[Spirit.ID]==9,"win, return retains paid IX"):finish();return
	result_log.final={"wins":int(ui.profile.wins),"gold":int(ui.profile.gold),"refused_target":"pet1","actual_revive_proved":false,"mp_at_refusal":mp};finish()
