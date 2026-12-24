extends "res://tests/original_vital_earned_host.gd"
const Positive=preload("res://game/penglai_positive_caps.gd")
func finish():
	if failures.is_empty() and not result_log.has("final"):ck(false,"all requested paid casts completed")
	if is_instance_valid(ui):ui.free()
	print("PENGLAI_POSITIVE_HOST ",JSON.stringify({"passed":passed,"errors":failures,"proof":result_log,"home":OS.get_environment("HOME")}));quit(0 if failures.is_empty() else 1)
func test_cast(id:String,tier:int)->bool:
	if not ck(click("进入斗法") and await yuan_turn(),"ordinary hero turn"):return false
	var s=ui.sim;var u=s.units.hero1;var row=s._skill(id);var legal=s.targets(id);var mp=int(u.mp)
	if not ck(s.god_context.is_empty() and not u.has("god_power") and row.get("rank")==tier and row.get("gp_cost")==0 and legal.size()>=2,"unascended true eligible owner without god bar"):return false
	var v=await actual_cmd(id,str(legal.back()));var e=v.get("events",[]);var cast=e.filter(func(x):return x.kind=="cast" and x.skill==id);var buffs=e.filter(func(x):return x.kind=="buff" and x.skill==id)
	if not ck(v.get("ok",false) and cast.size()==1 and cast[0].rank==tier and mp-int(u.mp)==row.cost and buffs.size()==mini(int(row.targets),legal.size()),"actual spell + cap targets and MP"):return false
	if not ck(buffs.all(func(x):return x.rank==tier and x.percent==row.percent and x.amount==row.turns and x.source_body==u.source_appearance and x.target_body==s.units[x.target].source_appearance and x.after_max>x.before_max and x.after_current==x.before_current and LayerProof.states(s.units[x.target])[id].rank==tier),"reversible HP or MP cap, no free healing"):return false
	result_log[id+":"+str(tier)]={"mp":mp-int(u.mp),"gp":0,"accepted":buffs.size(),"maximum":row.targets,"turns":row.turns,"percent":row.percent,"targets":buffs}
	if not ck(await real_finish() and click("返回地图") and not disk().profile.has(GP.KEY),"ordinary win, no god ledger minted"):return false
	return true
func run():
	root.size=Vector2i(1150,780);var h=OS.get_environment("HOME");sid_=2
	if not ck(h.get_file().begins_with("kx-m55-caps-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and FileAccess.file_exists(SLOT),"isolated earned bytes"):finish();return
	put("user://rules.local.json",{"initial_xp_curve":"flat","level_xp":1,"reward_xp":45,"reward_gold":2000})
	if not ck(await start_host(),"real cold-load earlier legacy healer adventure"):finish();return
	var p=ui.profile
	if not ck(p.created_role.school_id==2 and p.level>=180 and p.wins>0 and p.penglai_lessons.known.has("200007") and not p.has(Rise.KEY) and not p.has(GP.KEY),"original unascended ordinary prior; no GP seed"):finish();return
	result_log.start_sha=FileAccess.get_sha256(SLOT)
	for grade in [1,12]:
		if not ck(click("本门修习"),"actual school desk"):finish();return
		var pg=panel_()
		if not ck(pg!=null,"actual skill control"):finish();return
		for id in Positive.POSITIVE:
			var first=int(pg.model.read(ui.profile).known.get(id,0))+1
			for t in range(first,grade+1):
				if not ck(enroll(pg,id,t),"real paid and saved "+id+":"+str(t)):finish();return
		if not ck(click("返回探索") and await reload_host() and Positive.POSITIVE.all(func(id):return int(disk().profile.penglai_lessons.known[id])==grade),"both paid exact ranks survive restart"):finish();return
		grade_save("m55-penglai-cap-"+str(grade));print("POSITIVE_CHECKPOINT ",grade," ",FileAccess.get_sha256(SLOT))
		for id in Positive.POSITIVE:
			if not await test_cast(id,grade):finish();return
	result_log.final={"wins":ui.profile.wins,"gold":ui.profile.gold,"GP_record":ui.profile.has(GP.KEY)};finish()
