extends "res://tests/shura_curse_poison_ranks_host.gd"
const Zen=preload("res://game/zen_conditional_ranks.gd")
func finish():
	if is_instance_valid(ui):ui.free()
	print("ZEN_CONDITIONS_ACTUAL ",JSON.stringify({"passed":passed,"errors":failures,"proof":result_log,"home":OS.get_environment("HOME")}));quit(0 if failures.is_empty() else 1)
func battle(tier:int)->bool:
	if not ck(click("进入斗法") and await yuan_turn(),"original ordinary encounter with actual owner "+str(tier)):return false
	var s=ui.sim;var data={}
	for id in Zen.IDS:
		if not ck(await yuan_turn(),"actual legal owner turn "+id):return false
		var u=s.units.hero1;var sk=s._skill(id);var targets=s.targets(id)
		if not ck(sk.rank==tier and sk.cost==Zen.COST[id][tier-1] and not targets.is_empty(),"earned exact source grade "+id):return false
		var target=targets.back();var v=s.units[target];var hp=v.hp;var mp=u.mp
		var res=await actual_cmd(id,target);var cast=res.get("events",[]).filter(func(e):return e.kind=="cast" and e.skill==id);var hits=res.get("events",[]).filter(func(e):return e.kind=="damage" and e.skill==id)
		if not ck(res.ok and cast.size()==1 and hits.size()==1 and hits[0].amount==hp-v.hp and mp-u.mp==sk.cost and hits[0].rank==tier and hits[0].source_id==u.id and hits[0].target_body==v.source_appearance and cast[0].source_body==u.source_appearance and cast[0].target_body==v.source_appearance and not hits[0].condition_met and hits[0].bonus_pct==0 and hits[0].effective_damage_pct==Zen.PCT[tier-1],"actual ordinary hit, no false sleep/stone in real formal party "+id):return false
		data[id]={"rank":tier,"cost":sk.cost,"actual_damage":hits[0].amount,"condition_awarded":false,"ratio":hits[0].effective_damage_pct,"source":cast[0]}
	result_log[str(tier)]=data
	return ck(await real_finish() and click("返回地图"),"actual win and award at "+str(tier))
func run():
	root.size=Vector2i(1280,800);sid_=4;var h=OS.get_environment("HOME")
	if not ck(h.get_file().begins_with("kx-m62-zen-host-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and FileAccess.file_exists(SLOT),"isolated previously actual earned high-level slot"):finish();return
	put("user://rules.local.json",{"initial_xp_curve":"flat","level_xp":1,"pet_level_xp":1})
	if not ck(await start_host(),"actual native source cold"):finish();return
	var p=disk().profile;result_log.start_sha=FileAccess.get_sha256(SLOT)
	if not ck(p.created_role.school_id==4 and p.level>=180 and p.wins>=5 and p.martial_lessons.known.get("400027",0)>=1 and click("本门修习"),"prior formal actual Zen character and predecessor"):finish();return
	var pg=panel_()
	for id in Zen.IDS:
		if not ck(pg.tabs.has(id) and pg.tabs[id].icon!=null and enroll(pg,id,1),"real source icon, actual first paid course "+id):finish();return
	grade_save("m62-zen-paid-I")
	if not ck(click("返回探索") and await reload_host(),"actual paid I cold"):finish();return
	if not await battle(1):finish();return
	if not ck(click("本门修习"),"actual school return"):finish();return
	pg=panel_();var before=disk().profile.gold
	for id in Zen.IDS:
		for n in range(2,13):
			if not ck(enroll(pg,id,n),"true GUI confirmed grade "+id+":"+str(n)):finish();return
	if not ck(pg.btn.disabled and click("返回探索") and await reload_host() and Zen.IDS.all(func(id):return disk().profile.martial_lessons.known[id]==12),"cold loaded actual paid XII, max cap"):finish();return
	result_log.spent=before-disk().profile.gold;grade_save("m62-zen-paid-XII")
	if not await battle(12):finish();return
	result_log.final={"wins":ui.profile.wins,"gold":ui.profile.gold,"level":ui.profile.level};finish()
