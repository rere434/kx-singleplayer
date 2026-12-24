extends "res://tests/original_vital_earned_host.gd"
const Attributes=preload("res://game/school_accuracy.gd")
const AttrRanks=preload("res://game/school_accuracy_ranks.gd")
const AttrSkills=preload("res://game/school_accuracy_skills.gd")
func finish():
	if is_instance_valid(ui):ui.free()
	print("ATTRIBUTE_RANKS_ACTUAL ",JSON.stringify({"sid":sid_,"passed":passed,"errors":failures,"proof":result_log,"home":OS.get_environment("HOME")}))
	quit(0 if failures.is_empty() else 1)
func battle_at(tier:int)->bool:
	if not ck(click("进入斗法") and await yuan_turn(),"ordinary original enemy fight and actual legal actor %d"%tier):return false
	var s=ui.sim;var data={}
	for id in AttrSkills.COURSE_IDS[sid_]:
		if not ck(await yuan_turn(),"valid turn for "+id):return false
		var sk=s._skill(id);var u=s.units.hero1
		var targets=s.targets(id)
		if not ck(not sk.is_empty() and sk.rank==tier and not targets.is_empty() and sk.targets==AttrRanks.CAP[tier-1] and sk.turns==AttrRanks.CAP[tier-1] and u.mp>=sk.cost,"actual earned grade and legal targets "+id):return false
		var wrong=s.units.keys().filter(func(k):return s.units[k].side!=s.units[targets[0]].side and s.units[k].hp>0)
		var mp=u.mp
		if not ck(not wrong.is_empty() and not s.act(id,wrong[0]).ok and s.units.hero1.mp==mp,"wrong target refused with zero mana "+id):return false
		var prev={};for k in targets:prev[k]=s.units[k].spd
		var pick=targets.back()
		var r=await actual_cmd(id,pick)
		var casts=r.get("events",[]).filter(func(e):return e.kind=="cast" and e.skill==id)
		var changes=r.get("events",[]).filter(func(e):return e.kind==("buff" if sid_==2 else "debuff") and e.skill==id)
		if not ck(r.ok and casts.size()==1 and casts[0].rank==tier and casts[0].source_body==u.source_appearance and casts[0].target_count==mini(targets.size(),sk.targets) and casts[0].attribute_targets[0]==pick and changes.size()==casts[0].target_count and mp-u.mp==sk.cost,"real selected targets, exact MP and rank "+id+" "+str([casts.size(),changes.size(),mp-u.mp,sk.cost])):return false
		for e in changes:
			var v=s.units[e.target];var st=Attributes.state(v,id)
			if not ck(e.target in casts[0].attribute_targets and e.rank==tier and e.attempt_rank==tier and e.source_body==u.source_appearance and e.target_body==v.source_appearance and st.rank==tier and st.percent==sk.percent and st.turns==sk.turns,"actual unique source/recipient effect "+id+"/"+e.target):return false
			if id in Attributes.SPEED and not ck(v.spd==maxi(1,int(prev[e.target])+roundi(float(prev[e.target])*sk.percent*.01)) and e.next_round_only,"real speed using original ratio; next round "+e.target):return false
		data[id]={"mana":sk.cost,"rank":tier,"percent":sk.percent,"actual_targets":changes.map(func(e):return e.target),"turns":sk.turns,"cast":casts[0],"receipt":changes}
	# No forged victories: previous host helper automatically performs valid actions and persists ordinary battle reward.
	if not ck(await real_finish() and click("返回地图"),"real won and returned at %d"%tier):return false
	result_log[str(tier)]=data
	return true
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--school="):sid_=int(a.trim_prefix("--school="))
	if not ck(sid_ in [2,3] and h.get_file().begins_with("kx-m59-attribute-host-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and FileAccess.file_exists(SLOT),"isolated actual prior earned slot"):finish();return
	put("user://rules.local.json",{"initial_xp_curve":"flat","level_xp":1,"pet_level_xp":1})
	if not ck(await start_host(),"actual cold previous earned same-school slot"):finish();return
	var p=disk().profile;result_log.start_sha=FileAccess.get_sha256(SLOT)
	if not ck(p.created_role.school_id==sid_ and p.level>=180 and p.wins>=9 and p.gold>=5000 and click("本门修习"),"previous actual school, level, earned wins and tuition"):finish();return
	var pg=panel_();var ids=AttrSkills.COURSE_IDS[sid_]
	if not ck(pg!=null and ids.all(func(id):return pg.tabs.has(id) and pg.tabs[id].icon!=null and pg.model.rank_row(id,12).rank==12),"true original school board and all XII source rows"):finish();return
	for id in ids:
		if not ck(enroll(pg,id,1),"actual paid I "+id):finish();return
	grade_save("m59-school%d-paid-I"%sid_);result_log.I_sha=FileAccess.get_sha256(SLOT)
	if not ck(click("返回探索") and await reload_host(),"actual paid I cold load"):finish();return
	if not await battle_at(1):finish();return
	if not ck(click("本门修习"),"return formal school after real victory"):finish();return
	pg=panel_();var paid_before=disk().profile.gold
	for id in ids:
		for tier in range(2,13):
			if not ck(enroll(pg,id,tier),"actual paid and persisted %s:%d"%[id,tier]):finish();return
		print("ATTRIBUTE_PAID ",id," XII silver=",disk().profile.gold)
	if not ck(pg.btn.disabled and click("返回探索") and await reload_host() and ids.all(func(id):return disk().profile.get("penglai_lessons" if sid_==2 else "martial_lessons",{}).known[id]==12),"actual cold XII and no higher tier"):finish();return
	result_log.upgrade_payment=paid_before-disk().profile.gold
	grade_save("m59-school%d-paid-XII"%sid_);result_log.XII_sha=FileAccess.get_sha256(SLOT)
	if not await battle_at(12):finish();return
	result_log.final={"wins":ui.profile.wins,"gold":ui.profile.gold,"level":ui.profile.level}
	finish()
