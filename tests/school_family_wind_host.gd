extends "res://tests/original_vital_earned_host.gd"
const Kin=preload("res://game/school_family_passives.gd")
const FW=preload("res://game/school_family_wind_ranks.gd")
const Vis=preload("res://fx/secondary_school.gd")
func finish():
	if is_instance_valid(ui):ui.free()
	print("FAMILY_WIND_ACTUAL ",JSON.stringify({"sid":sid_,"passed":passed,"errors":failures,"proof":result_log,"home":OS.get_environment("HOME")}));quit(0 if failures.is_empty() else 1)
func actual_enemy_turn(who:String)->bool:
	var till=Time.get_ticks_msec()+90000
	while ui.sim.result=="" and Time.get_ticks_msec()<till:
		ui.auto_t.stop()
		if ui.battle_presentation_blocked():await process_frame;continue
		if ui.sim.actor==who:return true
		var accepted=ui.sim.act("defend",ui.sim.actor)
		if not accepted.ok:return false
		ui.handle_turn(accepted);ui.auto_t.stop();await process_frame
	return false
func mirror_damage(s,u,v)->int:
	# Copy, do not alter actual run RNG. This mirrors original damage
	# kernel only to independently compare the actual sole family factor.
	var rng=RandomNumberGenerator.new();rng.state=s.rng.state
	var raw=maxf(1.,u.atk-v.def*s._v.defense_weight)
	if rng.randf()<s._v.crit_chance:raw*=s._v.crit_multiplier
	raw*=rng.randf_range(1.-s._v.damage_variation,1.+s._v.damage_variation)
	if u.formation>0:raw*=1.+u.get("formation_rate",s._v.formation_bonus)
	if v.weak>0:raw*=1.+s._v.weak_bonus
	if v.formation>0:raw*=1.+v.get("formation_rate",s._v.formation_bonus)
	if v.guard:raw*=s._v.guard_factor
	return maxi(1,roundi(raw))
func sea_test(tier:int,key:String,uid:String)->bool:
	if not ck(click("进入斗法"),"actual ordinary fight with prior legally captured body"):return false
	ui.auto_t.stop()
	var s=ui.sim;var pets=s.units.values().filter(func(v):return v.get("source_pet_id")==key)
	if not ck(pets.size()==1 and pets[0].source_type=="100110" and pets[0].assist_uid==uid and ui.stage.loaded.get(pets[0].id,false),"actual captured sea lion and original loaded body"):return false
	var sea=pets[0];var state=sea.get(Kin.KEY,{})
	if not ck(state.get("rank")==tier and state.get("percent")==tier+1 and state.get("uid")==uid and Vis.family_label(sea)=="海护%d%%"%(tier+1) and not Kin.SEA in s.units.hero1.skills and s._skill(Kin.SEA).is_empty() and s.units.values().filter(func(v):return v.has(Kin.KEY)).size()==1,"only matching deployed native original body; no active cast route"):return false
	if not ck(await actual_enemy_turn("enemy1"),"actual legal enemy turn; no actor/RNG assignment"):return false
	var enemy=s.units.enemy1;var raw=mirror_damage(s,enemy,sea);var hp=int(sea.hp);var expected=mini(hp,maxi(1,roundi(raw*(1.-.01*(tier+1)))))
	var r=await actual_cmd("attack",sea.id);ui.auto_t.stop();var hits=r.get("events",[]).filter(func(e):return e.kind=="damage" and e.actor==enemy.id and e.target==sea.id)
	if not ck(r.ok and hits.size()==1 and int(hits[0].amount)==expected and hp-int(sea.hp)==expected and raw>=expected and Kin.incoming(sea,100)==100-tier-1,"actual real enemy single hit and independent copied-RNG expectation "+str([raw,expected,hp-int(sea.hp)])):return false
	result_log[str(tier)]={"key":key,"uid":uid,"raw":raw,"actual":expected,"body":sea.source_appearance,"label":Vis.family_label(sea)}
	return ck(await real_finish() and click("返回地图"),"actual victory and award at tier "+str(tier))
func shura_test(tier:int)->bool:
	if not ck(click("进入斗法") and await yuan_turn(),"actual original shura battle"):return false
	var s=ui.sim;var u=s.units.hero1;var sk=s._skill(FW.WIND);var legal=s.targets(FW.WIND)
	if not ck(s._school_rows.get(Kin.GHOST,{}).rank==tier and not Kin.GHOST in u.skills and s._skill(Kin.GHOST).is_empty() and s.units.values().all(func(v):return not v.has(Kin.KEY)),"actual Shura knows passive but no reviewed live ghost; cannot use or invent bonus"):return false
	if not ck(sk.rank==tier and sk.cost==FW.COST[tier-1] and not legal.is_empty(),"native wind exact learned grade"):return false
	var mp=u.mp;var hp={};for k in legal:hp[k]=s.units[k].hp
	var r=await actual_cmd(FW.WIND,legal.back());var events=r.get("events",[])
	var cast=events.filter(func(e):return e.kind=="cast" and e.skill==FW.WIND);var hits=events.filter(func(e):return e.kind=="damage" and e.skill==FW.WIND)
	if not ck(r.ok and cast.size()==1 and cast[0].rank==tier and cast[0].target_count==mini(legal.size(),sk.targets) and mp-u.mp==sk.cost and hits.size()==cast[0].target_count and hits.all(func(e):return e.rank==tier and e.target in cast[0].wind_targets and e.source_body==u.source_appearance and e.target_body==s.units[e.target].source_appearance and int(e.amount)==hp[e.target]-s.units[e.target].hp),"real wind one result per original actor/target, no doubled visual beat"):return false
	result_log[str(tier)]={"rank":tier,"cost":sk.cost,"damage_percent":sk.percent,"actual_target_count":hits.size(),"hits":hits,"source_route":cast[0].source_route}
	return ck(await real_finish() and click("返回地图"),"actual win and settlement")
func start_host()->bool:
	# Source scanning can be slower under concurrent cloud load. This test
	# still observes the actual UI and never assigns scan success.
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui)
	var until=Time.get_ticks_msec()+300000
	while ui.scan_result.is_empty() and Time.get_ticks_msec()<until:await process_frame
	if not ui.scan_result.get("ok",false) or ui.sim==null or ui.block_save:return false
	for btn_ in ui.body.find_children("*","Button",true,false):
		if (btn_.text.begins_with("进入地图") or btn_.text.begins_with("以示范队进图")) and not btn_.disabled and btn_.is_visible_in_tree():
			btn_.pressed.emit();await process_frame;await process_frame
			return ui.screen=="world" and is_instance_valid(ui.map_picker)
	return false
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME");var resume=false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--school="):sid_=int(a.trim_prefix("--school="))
		if a=="--resume-paid-xii":resume=true
	if not ck(sid_ in [2,3] and h.get_file().begins_with("kx-m60-family-wind-host-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and FileAccess.file_exists(SLOT),"isolated prior actual profile"):finish();return
	put("user://rules.local.json",{"initial_xp_curve":"flat","level_xp":1,"pet_level_xp":1,"reward_gold":2000})
	if not ck(await start_host() and ui.profile.created_role.school_id==sid_,"cold loaded actual origin and source"):finish();return
	var p=disk().profile;result_log.start_sha=FileAccess.get_sha256(SLOT)
	var key="";var uid=""
	if resume:
		if sid_==2:
			key="captured_1"
			if not ck(p.pets.has(key) and p.pets[key].type_id=="100110" and p.pets[key].origin=="ordinary_local" and p.pets[key].deployed and p.penglai_lessons.known[Kin.SEA]==12 and p.wins>=3,"exact actual previously paid sea XII and same captured individual"):finish();return
			uid=p.pets[key].birth6.uid
			grade_save("m60-sea-paid-XII-cold")
			if not await sea_test(12,key,uid):finish();return
		else:
			if not ck(FW.SCHOOLS[3].all(func(id):return p.martial_lessons.known.get(id,0)==12),"previous actual paid XII"):finish();return
			grade_save("m60-shura-paid-XII-cold")
			if not await shura_test(12):finish();return
		result_log.final={"wins":ui.profile.wins,"level":ui.profile.level,"gold":ui.profile.gold};finish();return
	if sid_==2:
		key="captured_1"
		if not ck(p.pets.has(key) and p.pets[key].type_id=="100110" and p.pets[key].origin=="ordinary_local" and p.pets[key].deployed and p.penglai_lessons.known[Kin.SEA]==1,"genuine older natural capture, not reassigned species/identity"):finish();return
		uid=p.pets[key].birth6.uid
		grade_save("m60-sea-paid-I")
		if not await sea_test(1,key,uid):finish();return
		if not ck(ui.profile.level>=125 and ui.profile.gold>198,"real ordinary win earned required level and silver, no gifted profile edit"):finish();return
	else:
		if not ck(click("本门修习"),"actual Shura lessons"):finish();return
		var pg1=panel_()
		for id in FW.SCHOOLS[3]:
			var already=int(disk().profile.martial_lessons.known.get(id,0))
			if already==0:
				if not ck(enroll(pg1,id,1),"natural individually paid I "+id):finish();return
			elif not ck(already==1 and pg1.model.rank_row(id,1).rank==1,"actual previously earned paid I "+id):finish();return
		grade_save("m60-shura-paid-I")
		if not ck(click("返回探索") and await reload_host(),"paid I cold"):finish();return
		if not await shura_test(1):finish();return
	if not ck(click("本门修习"),"actual return to school"):finish();return
	var pg=panel_();var total_before=disk().profile.gold
	for id in FW.SCHOOLS[sid_]:
		for n in range(2,13):
			if not ck(enroll(pg,id,n),"actual confirmed and saved "+id+":"+str(n)):finish();return
	if not ck(pg.btn.disabled and click("返回探索") and await reload_host(),"actual cold read XII"):finish();return
	result_log.spent=total_before-disk().profile.gold
	grade_save("m60-sea-paid-XII" if sid_==2 else "m60-shura-paid-XII")
	if sid_==2:
		if not ck(disk().profile.pets[key].birth6.uid==uid,"same genuine UID after lessons") or not await sea_test(12,key,uid):finish();return
	else:
		if not await shura_test(12):finish();return
	result_log.final={"wins":ui.profile.wins,"level":ui.profile.level,"gold":ui.profile.gold};finish()
