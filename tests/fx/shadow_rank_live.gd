extends "res://tests/ordinary_capture_host.gd"
## An earned profile already owns a captured/deployed real Firecloud.
## The test opens a normal UI host and performs its ordinary action handler.
const SK="500052"
func finish():
	if is_instance_valid(ui):ui.free()
	print("SHADOW_RANK_REAL_MEDIA ",JSON.stringify({"passed":passed,"errors":failures,"proof":measures}));quit(0 if failures.is_empty() else 1)
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME").simplify_path();var tier=0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--verify-rank="):tier=int(a.trim_prefix("--verify-rank="))
	if not ck(tier in [1,12] and h.get_file().begins_with("kx-shadow-native-rank-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and FileAccess.file_exists(SLOT),"isolated copy of a truly earned profile"):finish();return
	if not ck(await start_host(),"actual cold game host"):finish();return
	var p=ui.profile
	if not ck(p.created_role.school_id==5 and p.get("wins",0)>0 and p.get("martial_lessons",{}).get("known",{}).get(SK)==tier,"actual stored learned rank and ordinary victories"):finish();return
	if not ck(choose_map("bamboo") and click("进入斗法") and await wait_for_owner(),"actual ordinary battle and owner turn"):finish();return
	var s=ui.sim;var a=ui.stage;var fx=a.sk_fx;var pet=s.units.pet1;var u=s.units.hero1;var exact_route=fx.describe(SK,tier)
	if not ck(pet.get("source_pet_id")=="captured_1" and pet.get("source_appearance")=="monster_101" and a.loaded.pet1 and a.actors.pet1.has_source_action(401),"actual original captured main body and own motion"):finish();return
	var cost=int(s._skill(SK).cost)
	if not ck(cost==(18 if tier==1 else 180) and s._skill(SK).rank==tier and SK in u.skills and s.targets(SK).has("enemy2") and not exact_route.is_empty(),"actual rank, mana and exact-key presentation route"):finish();return
	var before_mp=int(u.mp);var before_pmp=int(pet.mp);var initial=[int(s.units.enemy1.hp),int(s.units.enemy2.hp)]
	var audio0=int(fx.issued_sounds);var fx0=int(fx.issued_fx);var initial_slot=FileAccess.get_file_as_bytes(SLOT)
	# Real simulator action (same method as the UI) and normal main scene handling.
	var r=s.act(SK,"enemy2")
	if not ck(r.ok,"accepted the actual learned skill"):finish();return
	var casts=r.events.filter(func(e):return e.kind=="cast" and e.get("skill")==SK);var hits=r.events.filter(func(e):return e.kind=="damage" and e.get("skill")==SK)
	if not ck(casts.size()==1 and casts[0].rank==tier and casts[0].source_route==exact_route and hits.size()==2 and hits.all(func(e):return e.rank==tier and e.source_pet_key=="captured_1" and e.source_pet_uid==pet.assist_uid and e.source_body=="monster_101" and e.target_body==s.units[e.target].source_appearance),"exact tier real source receipt and two actual same-individual damage outcomes"):finish();return
	var hit_actual=[initial[0]-int(s.units.enemy1.hp),initial[1]-int(s.units.enemy2.hp)]
	if not ck(hit_actual.all(func(x):return x>0) and before_mp-int(u.mp)==cost and before_pmp==int(pet.mp),"one paid owner action and only actual HP loss on two foes"):finish();return
	ui.handle_turn(r);ui.auto_t.stop()
	var queue=fx._queue.filter(func(v):return str(v.id)==SK and v.ph=="hit")
	var factor=float(a.last_presentation.get("scale",1.))
	var summary=[]
	for x in queue:
		var targets=x.get("impact",{}).get("contacts",[]).map(func(c):return c.id);targets.sort()
		summary.append({"level":int(x.level),"raw_time":float(x.time)/maxf(factor,.001),"targets":targets})
	if not ck(queue.size()==3 and summary.map(func(q):return q.level)==[tier,tier,tier] and is_equal_approx(summary[0].raw_time,2.) and is_equal_approx(summary[1].raw_time,3.8) and is_equal_approx(summary[2].raw_time,5.6) and summary.all(func(q):return q.targets==["enemy1","enemy2"]),"three exact original timed contacts at actual learned rank"):finish();return
	if not ck(exact_route.sounds.is_empty() and fx.issued_sounds==audio0 and fx.issued_fx==fx0 and a.toast.contains("缺5组原演出") and a.toast.contains("原组合") and a.toast.contains("原飞行组未接") and a.toast.contains("主将自身攻击动作"),"actual original table has no cast audio, five direct groups absent and the source compound unresolved; no borrowed media"):finish();return
	var hp=[int(s.units.enemy1.hp),int(s.units.enemy2.hp)];var deadline=Time.get_ticks_msec()+16000;var saw=false;var motion=""
	while Time.get_ticks_msec()<deadline:
		if a.actors.pet1.action=="source:401":
			motion=str(a.actors.pet1.info().path)
			saw=saw or motion.ends_with("monster/101/401.c3")
		if not a.presentation_blocked():break
		await process_frame
	if not ck(saw,"actual original captured pet motion401 during original presentation"):finish();return
	if not ck([int(s.units.enemy1.hp),int(s.units.enemy2.hp)]==hp and fx.issued_sounds==audio0 and fx.issued_fx==fx0 and FileAccess.get_file_as_bytes(SLOT)==initial_slot,"no damage on extra visual beats, no fake sound/art and original input copy unchanged"):finish();return
	measures={"rank":tier,"mp_cost":cost,"hp_losses":hit_actual,"queue":summary,"own_motion":motion,"native_group_requests":int(fx.issued_fx)-fx0,"native_sound_requests":int(fx.issued_sounds)-audio0,"material_notice":fx.material_notice(SK,tier),"settlement":"ordinary battle action, no victory or original-client pixel claim"};finish()
