extends "res://tests/shura_curse_poison_ranks_host.gd"
const Compound=preload("res://game/school_penglai_immortal_compound.gd")
const High=preload("res://game/ascension_authority.gd")
var receipts={}
func finish():
	if is_instance_valid(ui):ui.free()
	print("PENGLAI_IMMORTAL_COMPOUND_ACTUAL ",JSON.stringify({"passed":passed,"errors":failures,"proof":result_log,"home":OS.get_environment("HOME")}));quit(0 if failures.is_empty() else 1)
func wait_own_charge(need:int)->bool:
	var s=ui.sim;ui.auto_t.stop();ui.automated=false
	for i in 250:
		if s.result!="":return false
		if s.actor=="hero1" and int(s.units.hero1.god_power)>=need:
			ui.refresh_battle();await process_frame;return true
		# Actual accepted defense by allies, actual original AI for enemies.
		# No profile edits, grants or GP injection; actual own recover receipts.
		var r=s.auto_step() if s.actor.begins_with("enemy") else s.act("defend",s.actor)
		if not r.ok:return false
		if i%20==19:await process_frame
	return false
func settle()->bool:
	var s=ui.sim;ui.auto_t.stop();ui.automated=false
	var until=Time.get_ticks_msec()+30000
	while ui.battle_presentation_blocked() and Time.get_ticks_msec()<until:await process_frame
	if ui.battle_presentation_blocked():return false
	for i in 300:
		if s.result!="":break
		var r=s.auto_step()
		if not r.ok:return false
		if i%20==19:await process_frame
	if s.result!="win":return false
	ui.refresh_battle();until=Time.get_ticks_msec()+30000
	while not s.battle_id in disk().profile.claimed and Time.get_ticks_msec()<until:await process_frame;ui.refresh_battle()
	return s.battle_id in disk().profile.claimed
func actual_cast(id:String,grade:int)->bool:
	var before=disk().profile;var old_gp=gp(before);var old_wins=int(before.wins)
	var need=1000 if id=="200113" and grade==1 else 500
	if not ck(click("进入斗法") and await wait_own_charge(need),"actual ordinary original encounter, own turn and earned GP "+id):return false
	var s=ui.sim;var u=s.units.hero1;var sk=s._skill(id);var legal=s.targets(id);var target="hero1";var prior_mp=int(u.mp);var prior_gp=int(u.god_power)
	if not ck(sk.rank==grade and sk.required_god_rank==16 and prior_gp>=need and u.god_rank==16 and not s.act(id,"enemy1").ok and int(u.mp)==prior_mp and int(u.god_power)==prior_gp,"actual strict rank and wrong side rejected"):return false
	var snap=s.snapshot().duplicate(true);var r=await actual_cmd(id,target);ui.auto_t.stop()
	var cast=r.get("events",[]).filter(func(x):return x.kind=="cast" and x.skill==id);var applied=r.get("events",[]).filter(func(x):return x.kind=="buff" and x.skill==id)
	if not ck(r.ok and cast.size()==1 and cast[0].rank==grade and cast[0].source_body==u.source_appearance and cast[0].gp_before==prior_gp and cast[0].gp_after==prior_gp-need and cast[0].gp_cost==need and cast[0].source_mode=="actual_5670" and cast[0].target_count==mini(sk.targets,legal.size()) and applied.size()==cast[0].target_count and prior_mp-int(u.mp)==sk.cost,"actual one source cast, one GP+MP debit and distinct live recipients"):return false
	if not ck(applied.all(func(x):return x.rank==grade and x.target in cast[0].immortal_compound_targets and x.source_body==u.source_appearance and x.target_body==s.units[x.target].source_appearance and x.compound_stats==sk.compound_stats and x.source_status_group=="NULL" and x.source_mode=="actual_5670" and x.source_event_group=="NULL") and preload("res://game/school_support.gd").state(u,id).turns==3 and not r.events.any(func(x):return x.kind in ["damage","defeat"] and x.skill==id),"actual identified dual positive states, no hidden wound"):return false
	receipts[id+":"+str(grade)]={"snapshot":snap,"events":r.events.duplicate(true)}
	var f=FileAccess.open("user://m70-action-receipts.json",FileAccess.WRITE);f.store_string(JSON.stringify(receipts));f.close()
	print("M70_ACTION ",id,":",grade," ",ProjectSettings.globalize_path("user://m70-action-receipts.json")," ",FileAccess.get_sha256("user://m70-action-receipts.json"))
	if not ck(await settle() and int(disk().profile.wins)==old_wins+1 and click("返回地图"),"actual single ordinary win/claim after spell"):return false
	var post=disk().profile;var ledger=GP.ledger(post,GP.authority(post,ui.source));var old_ledger=GP.ledger(before,GP.authority(before,ui.source))
	if not ck(int(ledger.spent)==int(old_ledger.spent)+need and int(ledger.earned)-int(old_ledger.earned)>=0 and int(ledger.gp)==old_gp+int(ledger.earned)-int(old_ledger.earned)-need,"actual persisted one GP spending and earned recovery conservation"):return false
	result_log[id+":"+str(grade)]={"mp":sk.cost,"gp":need,"targets":applied.size(),"percent":sk.percent,"balance":ledger.gp,"wins":post.wins}
	return true
func run():
	root.size=Vector2i(1280,800);sid_=2;var home=OS.get_environment("HOME")
	if not ck(home.get_file().begins_with("kx-m70-penglai-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"isolated actual rank16 earned body, no fabricated save"):finish();return
	put("user://rules.local.json",{"initial_xp_curve":"flat","level_xp":1,"pet_level_xp":1})
	put(GP.OVER,{"recovery_per_action":100}) # Explicit test-only earned action acceleration.
	put("user://presentation.local.json",{"mode":"fast"})
	if not ck(await start_host(),"true source cold host"):finish();return
	var p=disk().profile;var credit=Credit.balance(Credit.ledger(p));var old_gp=gp(p)
	result_log.start_sha=FileAccess.get_sha256(SLOT)
	if not ck(p.created_role.school_id==2 and High.effective_status(p,ui.source).rank==16 and p.wins>=16 and credit>=360 and Compound.IDS.all(func(id):return not p[preload("res://game/school_training.gd").KEY].known.has(id)) and click("本门修习"),"actual qualified sixth grade, enough already earned original contribution"):finish();return
	var pg=panel_()
	for id in Compound.IDS:
		var a=Credit.balance(Credit.ledger(disk().profile))
		if not ck(pg.tabs.has(id) and enroll(pg,id,1) and Credit.balance(Credit.ledger(disk().profile))==a-180 and gp(disk().profile)==old_gp,"actual source I paid original180 once, no GP learning "+id):finish();return
	grade_save("m70-paid-I")
	if not ck(click("返回探索"),"actual return after two I payments"):finish();return
	for id in Compound.IDS:
		if not await actual_cast(id,1):finish();return
	if not ck(click("本门修习"),"actual school return after two I real fights"):finish();return
	pg=panel_()
	for id in Compound.IDS:
		var a=Credit.balance(Credit.ledger(disk().profile))
		for n in range(2,13):
			if not ck(enroll(pg,id,n) and Credit.balance(Credit.ledger(disk().profile))==a,"actual paid original grade "+id+":"+str(n)+", zero additional original credit"):finish();return
	if not ck(click("返回探索") and await reload_host() and Compound.IDS.all(func(id):return disk().profile[preload("res://game/school_training.gd").KEY].known[id]==12) and High.effective_status(disk().profile,ui.source).rank==16,"cold actual paid XII/strict rank16"):finish();return
	grade_save("m70-paid-XII")
	for id in Compound.IDS:
		if not await actual_cast(id,12):finish();return
	result_log.final={"wins":ui.profile.wins,"gp":gp(disk().profile),"silver":ui.profile.gold,"credit":Credit.balance(Credit.ledger(ui.profile))};finish()
