extends "res://tests/shura_curse_poison_ranks_host.gd"
const Disarm=preload("res://game/shura_disarm_state.gd")
const TC=preload("res://game/zen_thunder_charge_ranks.gd")
const C=preload("res://game/trio_followup_lessons.gd")
var original_actions={}
func finish():
	if is_instance_valid(ui):ui.free()
	print("DISARM_THUNDER_ACTUAL ",JSON.stringify({"sid":sid_,"passed":passed,"errors":failures,"proof":result_log,"home":OS.get_environment("HOME")}));quit(0 if failures.is_empty() else 1)
func record_action(key:String,snapshot:Dictionary,ev:Array):
	original_actions[key]={"snapshot":snapshot,"events":ev.duplicate(true)}
	var f=FileAccess.open("user://m64-action-receipts.json",FileAccess.WRITE);f.store_string(JSON.stringify(original_actions));f.close()
	print("M64_ACTION ",key," ",ProjectSettings.globalize_path("user://m64-action-receipts.json")," ",FileAccess.get_sha256("user://m64-action-receipts.json"))
func disarm_xii()->bool:
	if not ck(click("进入斗法") and await yuan_turn(),"true ordinary native battle and self turn"):return false
	ui.auto_t.stop();var s=ui.sim;var u=s.units.hero1;var sk=s._skill(Disarm.ID);var legal=s.targets(Disarm.ID);var chosen=legal.back();var original=s.units[chosen].hp
	var mp=u.mp
	if not ck(sk.rank==12 and sk.cost==105 and sk.targets==5 and sk.turns==5 and mp>=sk.cost and not s.act(Disarm.ID,"hero2").ok and u.mp==mp,"actual cold XII source, wrong receiver refused"):return false
	var snap=s.snapshot().duplicate(true);var r=await actual_cmd(Disarm.ID,chosen);ui.auto_t.stop()
	var c=r.events.filter(func(e):return e.kind=="cast" and e.skill==Disarm.ID)
	var buffs=r.events.filter(func(e):return e.kind=="debuff" and e.skill==Disarm.ID)
	if not ck(r.ok and c.size()==1 and c[0].rank==12 and c[0].disarm_targets.size()==mini(5,legal.size()) and c[0].disarm_targets[0]==chosen and buffs.size()==c[0].target_count and mp-u.mp==105 and original==s.units[chosen].hp and buffs.all(func(x):return x.rank==12 and x.percent==25 and x.amount==5 and x.target_body==s.units[x.target].source_appearance and x.source_status_group=="magic505_2"),"actual two original recipients reduced 25% with no false hit"):return false
	record_action("300005-XII",snap,r.events)
	# Observe the first true targeted enemy's actual attack. All interim
	# turns are real defend actions; no actor reassignment or RNG edit.
	if not ck(await actual_enemy_turn(chosen),"actual affected enemy's native turn"):return false
	var victim=s.units[chosen];var raw=mirror_damage(s,victim,u);var hp=u.hp
	var expect=mini(int(hp),maxi(1,roundi(raw*.75)))
	r=await actual_cmd("attack","hero1");ui.auto_t.stop()
	var hits=r.events.filter(func(e):return e.kind=="damage" and e.actor==chosen and e.target=="hero1" and e.skill=="attack")
	if not ck(r.ok and hits.size()==1 and hits[0].amount==expect and hp-u.hp==expect,"actual reduced direct hit vs independently copied RNG "+str([raw,expect,hp-u.hp])):return false
	result_log.disarm={"rank":12,"mp":105,"targets":c[0].disarm_targets,"duration":5,"raw":raw,"hp_loss":expect}
	return ck(await real_finish() and click("返回地图"),"ordinary actual victory/claim after disarm")
func thunder(tier:int)->bool:
	if not ck(click("进入斗法") and await yuan_turn(),"true ordinary Zen battle and native own turn"):return false
	var s=ui.sim;var u=s.units.hero1;ui.auto_t.stop();var sk=s._skill(TC.ID);var mp=u.mp
	if not ck(sk.rank==tier and sk.cost==TC.MP[tier-1] and s.targets(TC.ID)==["hero1"] and not s.act(TC.ID,"enemy1").ok and u.mp==mp,"only actual self charge, enemy rejected"):return false
	var snap=s.snapshot().duplicate(true);var charge=await actual_cmd(TC.ID,"hero1");ui.auto_t.stop()
	var ce=charge.events.filter(func(e):return e.kind=="charge" and e.skill==TC.ID)
	if not ck(charge.ok and ce.size()==1 and ce[0].rank==tier and ce[0].source_body==u.source_appearance and ce[0].percent==TC.SPD[tier-1] and u.mp==mp-sk.cost and C.pending(u) and u[C.CHARGE].rank==tier and not charge.events.any(func(e):return e.kind=="damage" and e.skill==TC.ID),"genuine paid rank charge, stored state and no direct attack"):return false
	record_action("400020-"+str(tier)+"-charge",snap,charge.events)
	var round_ready=int(u[C.CHARGE].ready)
	# Move to the genuine next available owner's turn by accepted defend
	# actions only; the actual original actor order resolves each command.
	if not ck(await actual_enemy_turn("hero1") and s.round_no==round_ready and C.ready_release(u,s.round_no),"actual next own turn initiative, charge not reassigned"):return false
	sk=s._skill(TC.ID);var target=s.targets(TC.ID).back();var v=s.units[target];var hp=v.hp;var before_mp=u.mp
	var base=mirror_damage(s,u,v)
	var flat=roundi(TC.VALUE[tier-1]*s._v.guard_factor) if v.guard else TC.VALUE[tier-1]
	var expected_uncapped=base+flat if tier<=4 else maxi(1,roundi(base*TC.VALUE[tier-1]*.01))
	snap=s.snapshot().duplicate(true)
	var release=await actual_cmd(TC.ID,target);ui.auto_t.stop()
	var hit=release.events.filter(func(e):return e.kind=="damage" and e.skill==TC.ID)
	var cast=release.events.filter(func(e):return e.kind=="cast" and e.skill==TC.ID)
	if not ck(release.ok and hit.size()==1 and cast.size()==1 and cast[0].phase=="release" and not cast[0].has("source_route") and cast[0].rank==tier and hit[0].rank==tier and hit[0].source_body==u.source_appearance and hit[0].target_body==v.source_appearance and hit[0].amount==hp-v.hp and u.mp==before_mp and not C.pending(u),"one true HP loss, exact stored grade, no charge-route replay or second fee"):return false
	record_action("400020-"+str(tier)+"-release",snap,release.events)
	result_log[str(tier)]={"mp":TC.MP[tier-1],"rank":tier,"initiative_pct":TC.SPD[tier-1],"charge_ready_round":round_ready,"actual_target":target,"raw_base":base,"uncapped_before_pipeline":expected_uncapped,"before_target_hp":hp,"actual_loss":hit[0].amount}
	return ck(await real_finish() and click("返回地图"),"actual ordinary victory and once-only reward")
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--school="):sid_=int(a.trim_prefix("--school="))
	if not ck(sid_ in [3,4] and home.get_file().begins_with("kx-m64-rank-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"isolated previous actual earned slot"):finish();return
	put("user://rules.local.json",{"initial_xp_curve":"flat","level_xp":1,"pet_level_xp":1})
	if not ck(await start_host() and ui.profile.created_role.school_id==sid_,"native source cold actual same-school"):finish();return
	var p=disk().profile;result_log.start_sha=FileAccess.get_sha256(SLOT)
	var id=Disarm.ID if sid_==3 else TC.ID
	if not ck(p.level>=143 and p.wins>=7 and click("本门修习"),"actual preexisting high level and victories"):finish();return
	var pg=panel_()
	if not ck(pg.tabs.has(id) and pg.tabs[id].icon!=null,"real source skill node/icon"):finish();return
	if sid_==3:
		if not ck(p.martial_lessons.known[id]==1,"existing legally learned I preserved"):finish();return
	else:
		if not ck(p.martial_lessons.known.get(id,0)==0 and enroll(pg,id,1),"new authentic charge I paid in actual UI"):finish();return
	grade_save("m64-paid-I")
	if sid_==4:
		if not ck(click("返回探索"),"close actual course UI"):finish();return
		if not await thunder(1):finish();return
		if not ck(click("本门修习"),"actual return to courses"):finish();return
		pg=panel_()
	var fee_before=disk().profile.gold
	for n in range(2,13):
		if not ck(enroll(pg,id,n),"actual individual taught and saved "+str(n)):finish();return
	if not ck(pg.btn.disabled and click("返回探索") and await reload_host() and disk().profile.martial_lessons.known[id]==12,"real XII cold restored without save edits"):finish();return
	result_log.spent=fee_before-disk().profile.gold;grade_save("m64-paid-XII")
	if sid_==3:
		if not await disarm_xii():finish();return
	else:
		if not await thunder(12):finish();return
	result_log.final={"wins":ui.profile.wins,"silver":ui.profile.gold,"level":ui.profile.level};finish()
