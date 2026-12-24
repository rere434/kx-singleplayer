extends "res://tests/shura_curse_poison_ranks_host.gd"
const CR=preload("res://game/shura_control_ranks.gd")
const Sl=preload("res://game/trio_branch_lessons.gd")
const Se=preload("res://game/school_control.gd")
var receipts={}
func finish():
	if is_instance_valid(ui):ui.free()
	print("SHURA_CONTROLS_ACTUAL ",JSON.stringify({"passed":passed,"errors":failures,"proof":result_log,"home":OS.get_environment("HOME")}));quit(0 if failures.is_empty() else 1)
func use_control(id:String)->bool:
	if not ck(click("进入斗法") and await yuan_turn(),"actual ordinary native enemy and legal owner "+id):return false
	var s=ui.sim;ui.auto_t.stop();var u=s.units.hero1;var row=s._skill(id);var targets=s.targets(id)
	if not ck(row.rank==12 and not targets.is_empty() and row.cost==CR.RAW_MP[id][11] and row.targets==(5 if id in CR.MANY else 1),"actual cold exact rank XII and native MP "+id):return false
	var target=targets.back();var mp=u.mp
	if mp<row.cost:
		var fail_=s.act(id,target)
		if not ck(not fail_.ok and u.mp==mp,"actual high mana requirement refuses without charge; reported not cast "+id):return false
		result_log[id]={"status":"actual_mana_insufficient","available":mp,"required":row.cost,"rank":12}
		return ck(await real_finish() and click("返回地图"),"actual ordinary victory after valid insufficient-MP refusal")
	var wrong=s.units.keys().filter(func(k):return s.units[k].side=="ally" and s.units[k].hp>0)
	if not ck(not wrong.is_empty() and not s.act(id,wrong[0]).ok and u.mp==mp,"wrong side refuses with no MP debit "+id):return false
	var before=s.snapshot().duplicate(true)
	var result=await actual_cmd(id,target);ui.auto_t.stop()
	var events=result.get("events",[]);var cast=events.filter(func(e):return e.kind=="cast" and e.skill==id)
	var kind="sleep" if id in ["300526","300026"] else Se.family(id)
	var accepted=events.filter(func(e):return e.kind==kind and e.skill==id and e.actor==u.id);var refused=events.filter(func(e):return e.kind=="resist" and e.skill==id and e.actor==u.id)
	if not ck(result.ok and cast.size()==1 and cast[0].rank==12 and cast[0].source_id==u.id and cast[0].target_body==s.units[target].source_appearance and cast[0].target_count==mini(row.targets,targets.size()) and cast[0].control_targets[0]==target and mp-u.mp==row.cost and accepted.size()+refused.size()==cast[0].target_count,"actual paid full grade and accepted-plus-resisted recipient count "+id):return false
	for e in accepted+refused:
		var v=s.units[e.target]
		var is_real_wild=Sl.wild_target(v)
		if not ck(e.rank==12 and e.attempt_rank==12 and e.source_body==u.source_appearance and e.target_body==v.source_appearance and e.chance_pct==(row.monster_pct if is_real_wild else row.person_pct),"actual verified source type and true odds "+id+"/"+e.target):return false
	for e in accepted:
		if not ck(e.active_skill==id and e.refreshed and e.amount==row.turns and e.source_event_group=="NULL","actual authentic status lifetime/group and no false tick "+id+"/"+e.target):return false
	ck(not events.any(func(e):return e.kind=="damage" and e.skill==id),"pure real control no invented direct skill damage")
	receipts[id]={"snapshot":before,"events":events.duplicate(true),"source":row.route_proof,"rank":12,"cost":row.cost}
	var f=FileAccess.open("user://m63-action-receipts.json",FileAccess.WRITE);f.store_string(JSON.stringify(receipts));f.close()
	print("M63_RECEIPT ",id," ",ProjectSettings.globalize_path("user://m63-action-receipts.json")," ",FileAccess.get_sha256("user://m63-action-receipts.json"))
	result_log[id]={"status":"actual_cast","rank":12,"available":mp,"cost":row.cost,"actual_accepted":accepted.size(),"actual_resisted":refused.size(),"targets":cast[0].control_targets,"duration":row.turns,"person_pct":row.person_pct,"monster_pct":row.monster_pct}
	return ck(await real_finish() and click("返回地图"),"real ordinary victory after "+id)
func run():
	root.size=Vector2i(1280,800);sid_=3;var h=OS.get_environment("HOME")
	if not ck(h.get_file().begins_with("kx-m63-shura-controls-host-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and FileAccess.file_exists(SLOT),"isolated previously actual earned same-school slot"):finish();return
	put("user://rules.local.json",{"initial_xp_curve":"flat","level_xp":1,"pet_level_xp":1})
	if not ck(await start_host(),"actual native source cold"):finish();return
	var p=disk().profile;result_log.start_sha=FileAccess.get_sha256(SLOT)
	if not ck(p.created_role.school_id==3 and p.level>=180 and p.wins>=15 and p.martial_lessons.known.get("300526")==1 and click("本门修习"),"actual previously paid group sleep and legal prior wins"):finish();return
	var pg=panel_()
	for id in CR.IDS:
		if not ck(pg.tabs.has(id) and pg.tabs[id].icon!=null,"true native tree icon "+id):finish();return
		var prior=int(disk().profile.martial_lessons.known.get(id,0))
		if prior==0:
			if not ck(enroll(pg,id,1),"actual paid I "+id):finish();return
		elif not ck(prior==1,"existing true I retained "+id):finish();return
	grade_save("m63-shura-paid-I")
	var fee_before=disk().profile.gold
	for id in CR.IDS:
		for n in range(2,13):
			if not ck(enroll(pg,id,n),"real individual confirmed/saved "+id+":"+str(n)):finish();return
		print("M63_PAID ",id," XIII-limit XII ",disk().profile.gold)
	if not ck(pg.btn.disabled and click("返回探索") and await reload_host() and CR.IDS.all(func(id):return disk().profile.martial_lessons.known[id]==12),"actual all XII paid and cold native source loaded"):finish();return
	result_log.spent=fee_before-disk().profile.gold;grade_save("m63-shura-paid-XII")
	for id in CR.IDS:
		if not await use_control(id):finish();return
	result_log.final={"wins":ui.profile.wins,"silver":ui.profile.gold,"level":ui.profile.level,"receipt_sha":FileAccess.get_sha256("user://m63-action-receipts.json")};finish()
