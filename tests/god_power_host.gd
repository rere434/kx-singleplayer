extends "res://tests/local_ascension_host.gd"
const GP=preload("res://game/god_power.gd")
const Thunder=preload("res://game/school_immortal_thunder.gd")
const Credit=preload("res://game/equipment_seal_credit.gd")
var result_log={}
func finish():
	if is_instance_valid(ui):ui.free()
	print("GOD_POWER_HOST ",JSON.stringify({"passed":passed,"failed":failures,"actual":result_log,"home":OS.get_environment("HOME")}));quit(0 if failures.is_empty() else 1)
func lesson_panel():
	for n in ui.body.find_children("*","Control",true,false):
		if n.has_method("tree_point"):return n
	return null
func learn(pg,id:String,tier:int)->bool:
	var name_=str(pg.model.rows[id].name)
	if not click(name_) or pg.pick!=id:return false
	var before=disk().profile;var fee=int(pg.model.cfg.fees[id]) if tier==1 else pg.model.rank_for(id).fee(id,tier)
	if not preload("res://tests/school_ui_actions.gd").pay(ui):return false
	var p=disk().profile
	return int(p.martial_lessons.known.get(id,0))==tier and int(p.gold)==int(before.gold)-fee
func gp(p:Dictionary)->int:
	var a=GP.authority(p,ui.source);var l=GP.ledger(p,a)
	return int(l.get("gp",-1))
func actual_cmd(id:String,target:String)->Dictionary:
	var until=Time.get_ticks_msec()+30000
	while ui.battle_presentation_blocked() and Time.get_ticks_msec()<until:await process_frame
	if ui.battle_presentation_blocked():return {}
	var r=ui.sim.act(id,target)
	if r.ok:ui.handle_turn(r)
	return r
func real_finish()->bool:
	if not await origin_win():return false
	var b=ui.sim.battle_id;var until=Time.get_ticks_msec()+30000
	while not b in disk().profile.claimed and Time.get_ticks_msec()<until:
		await process_frame;ui.refresh_battle()
	return b in disk().profile.claimed
func grade_save(n:String):
	print("GP_CHECKPOINT ",n," ",ProjectSettings.globalize_path(SLOT)," ",FileAccess.get_sha256(SLOT)," GP=",gp(disk().profile))
	var f=FileAccess.open("user://"+n+".json",FileAccess.WRITE);f.store_buffer(FileAccess.get_file_as_bytes(SLOT));f.close()
func charge_to(need:int)->bool:
	var until=Time.get_ticks_msec()+210000
	while ui.sim.result=="" and Time.get_ticks_msec()<until:
		if not await yuan_turn():return false
		var u=ui.sim.units.hero1
		if int(u.god_power)>=need:return true
		var old=int(u.god_power)
		var step=await actual_cmd("defend","hero1")
		if not step.get("ok",false):return false
		var gains=step.events.filter(func(e):return e.kind=="god_power_gain")
		if gains.size()!=1 or gains[0].gp_before!=old or gains[0].gp_after!=u.god_power:return false
	return false
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-god-power-host-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and FileAccess.file_exists(SLOT),"isolated copy of actually earned M52 rank11"):finish();return
	# Real ordinary silver and contribution awards, not injected balances.
	put("user://rules.local.json",{"initial_xp_curve":"flat","level_xp":1,"reward_xp":45,"reward_gold":2000})
	put(Yuan.OVERRIDE,{"level_xp":1,"hp":5000,"atk":600,"def":300})
	var resume="--resume-earned-I" in OS.get_cmdline_user_args()
	if resume:
		put(Credit.OVER,{"local_contribution_per_ordinary_win":100})
		put(GP.OVER,{"recovery_per_action":100})
	if not ck(await start_host(), "actual earned ascended cold host"):finish();return
	var p=ui.profile
	if resume:
		if not ck(Rise.status(p).rank==11 and int(p.martial_lessons.known.get(Thunder.ID,0))==1 and gp(p)>=300 and gp(p)<=1000 and GP.ledger(p,GP.authority(p,ui.source)).earned>=gp(p),"resume only an actual qualified, previously learned and funded grade I"):finish();return
		result_log.resume_sha=FileAccess.get_sha256(SLOT)
		await test_paid_chain()
		return
	print("GP_INITIAL ",JSON.stringify({"status":Rise.status(p),"yuan":Yuan.status(p),"level":p.level,"authority":GP.authority(p,ui.source),"gp":gp(p),"GP_settings":GP.settings(),"owned_credit":Credit.ledger(p),"hash":Credit.ownership(p),"raw_credit":p.get(Credit.KEY)}))
	if not ck(Rise.status(p).rank==11 and int(p.level)>=130 and Yuan.status(p).data.level==130 and not p.has(GP.KEY) and gp(p)==0 and GP.settings().recovery_per_action==10 and Credit.balance(Credit.ledger(p))==6,"real M52 qualification no free GP or contribution"):finish();return
	# Learn only original prerequisites first; actual contribution inadequate.
	if not ck(click("本门修习"),"actual skill page"):finish();return
	var pg=lesson_panel()
	if not ck(pg!=null and pg.tabs.has(Thunder.ID) and pg.tabs[Thunder.ID].icon!=null and pg.model.rank_for(Thunder.ID).limit.get(Thunder.ID)==12 and click("雷霆之刃") and pg.btn.disabled,"true original icon and unlearned gate"):finish();return
	for id in ["600008","600005","600007"]:
		if not ck(learn(pg,id,1),"actual paid precursor "+id):finish();return
	if not ck(click("雷霆之刃") and pg.btn.disabled and pg.status.text.contains("贡献180") and click("返回探索"),"real contribution6 insufficient despite actual ascension and prerequisite"):finish();return
	# One actual default-rate action; Yuan swap never borrows GP.
	if not ck(click("进入斗法") and await yuan_turn(),"true ordinary legal hero turn"):finish();return
	var s=ui.sim;var u=s.units.hero1;var before=FileAccess.get_file_as_bytes(SLOT)
	if not ck(u.god_rank==11 and u.god_power==0 and u.max_god_power==1000 and not s.yuan_reserve.has("god_power") and not Thunder.ID in u.skills,"real own rank power initially zero; unlearned spell absent"):finish();return
	if not ck(click("辅助") and click("元婴参战") and s.yuan_active=="yuan" and not s.units.hero1.has("god_power") and not Thunder.ID in s.units.hero1.skills and s.yuan_reserve.god_power==0,"actual free alternate-body swap no GP copy"):finish();return
	if not ck(click("辅助") and click("人物参战") and s.units.hero1.god_power==0,"actual same original body switched back without adding GP"):finish();return
	var def=await actual_cmd("defend","hero1");var gain=def.get("events",[]).filter(func(e):return e.kind=="god_power_gain")
	if not ck(def.get("ok",false) and gain.size()==1 and gain[0].gp_before==0 and gain[0].gp_after==10 and gain[0].amount==10 and u.god_power==10 and FileAccess.get_file_as_bytes(SLOT)==before,"default actual own valid action +10; no mid-fight persistence"):finish();return
	if not ck(await real_finish() and gp(disk().profile)>=10 and click("返回地图"),"actual first ordinary victory persists only earned GP"):finish();return
	result_log.default_gain=gp(disk().profile)
	# Accelerate *earned* contribution and GP only in test config; source
	# 180 and 300 requirements stay unchanged.
	put(Credit.OVER,{"local_contribution_per_ordinary_win":100})
	put(GP.OVER,{"recovery_per_action":100})
	for i in 2:
		if not ck(click("进入斗法") and await yuan_turn(),"real ordinary contribution battle "+str(i+1)):finish();return
		if i==0 and not ck(await charge_to(300),"real own accepted actions accumulate sufficient GP"):finish();return
		if not ck(await real_finish() and click("返回地图"),"actual ordinary contribution settlement "+str(i+1)):finish();return
	var q=disk().profile;var balance=Credit.balance(Credit.ledger(q))
	if not ck(balance>=180 and gp(q)>=300,"actual normal tickets earned shared contribution≥180 and GP≥300"):finish();return
	result_log.earned={"gp":gp(q),"credit":balance,"wins":q.wins}
	# Actual historical mode strict rank17 must reject a genuine rank11.
	put(GP.OVER,{"recovery_per_action":100,"needgod_mode":"historical_rank17"})
	if not ck(click("本门修习") and click("雷霆之刃"),"actual historical gate page"):finish();return
	pg=lesson_panel()
	if not ck(pg.btn.disabled and pg.model.rank_row(Thunder.ID,1).required_god_rank==17 and click("返回探索"),"strict historical rank17 cannot be skipped"):finish();return
	put(GP.OVER,{"recovery_per_action":100})
	if not ck(click("本门修习") and click("雷霆之刃"),"return explicit client rank11 policy"):finish();return
	pg=lesson_panel()
	var raw=FileAccess.get_file_as_bytes(SLOT);var previous=disk().profile
	if not ck(not pg.btn.disabled and preload("res://tests/school_ui_actions.gd").open_risk(ui) and preload("res://tests/school_ui_actions.gd").cancel_risk(ui) and FileAccess.get_file_as_bytes(SLOT)==raw,"actual learn cancellation no GP/credit or coins"):finish();return
	var lock=ProjectSettings.globalize_path(SLOT)+".writing"
	if not ck(preload("res://tests/school_ui_actions.gd").open_risk(ui) and DirAccess.make_dir_absolute(lock)==OK,"actual save contention before learning"):finish();return
	var did=preload("res://tests/school_ui_actions.gd").confirm_risk(ui);DirAccess.remove_absolute(lock)
	if not ck(did and FileAccess.get_file_as_bytes(SLOT)==raw and ui.profile.gold==previous.gold,"actual failed learn writes neither skill nor contribution"):finish();return
	if not ck(learn(pg,Thunder.ID,1) and Credit.balance(Credit.ledger(disk().profile))==balance-180 and gp(disk().profile)==gp(previous),"real I source learning consumes exactly180 shared contribution; GP unaffected"):finish();return
	if not ck(click("返回探索") and await reload_host(),"cold real earned I before first cast"):finish();return
	await test_paid_chain()
func test_paid_chain():
	var pg
	grade_save("m53-earned-thunder-I")
	if not await cast_grade(1):finish();return
	if not ck(click("本门修习"),"actual return school after I battle"):finish();return
	pg=lesson_panel();var after_i=Credit.balance(Credit.ledger(disk().profile))
	for tier in range(2,13):
		if not ck(learn(pg,Thunder.ID,tier) and Credit.balance(Credit.ledger(disk().profile))==after_i,"real paid grade "+str(tier)+" (raw contribution0)"):finish();return
	if not ck(pg.btn.disabled and click("返回探索") and await reload_host(),"rank XII cold actual paid chain"):finish();return
	# Gain after the first official cast can be below 300; charge through
	# real regular actions before making a source-file witness for FX.
	if gp(disk().profile)<300:
		if not ck(click("进入斗法") and await yuan_turn() and await charge_to(300) and await real_finish() and click("返回地图"),"actual recharge after spending I, persistent GP"):finish();return
	grade_save("m53-earned-thunder-XII")
	if not await cast_grade(12):finish();return
	result_log.final={"rank":12,"gp":gp(disk().profile),"credit":Credit.balance(Credit.ledger(disk().profile)),"gold":disk().profile.gold,"wins":disk().profile.wins}
	finish()
func cast_grade(tier:int)->bool:
	# No-award equivalent battle start never binds formal power, even with
	# actual cold learned row.
	var proof_before=FileAccess.get_file_as_bytes(SLOT)
	if not ck(click("资源台") and click("自选演武 · 无奖励"),"actual no-award distinct entrance exists"):return false
	# No need to invent a roster: test detached actual source simulation
	# independently from same real learned profile and return intact.
	var detached=ui.sim.get_script().new().setup(ui.book);detached.start(ui.profile,55);detached.battle_id=""
	if not ck(detached.god_context.is_empty() and not detached.units.hero1.has("god_power") and not Thunder.ID in detached.units.hero1.skills and FileAccess.get_file_as_bytes(SLOT)==proof_before,"unbound preview cannot receive or spend formal GP"):return false
	ui.home()
	var back=false
	for b in ui.body.find_children("*","Button",true,false):
		if b.text.begins_with("进入地图") and not b.disabled and b.is_visible_in_tree():
			b.pressed.emit();await process_frame;await process_frame;back=ui.screen=="world";break
	if not ck(back and click("进入斗法") and await yuan_turn(),"actual ordinary caster turn rank "+str(tier)):return false
	var s=ui.sim;var u=s.units.hero1;var row=s._skill(Thunder.ID)
	if not ck(row.rank==tier and row.gp_cost==300 and row.cost==70 and row.percent==Thunder.PCT[tier-1] and s.targets(Thunder.ID).size()==2,"actual legal two targets and raw costs"):return false
	var initial=int(u.god_power);var mp=int(u.mp);var ends={};var prev={}
	for id in ["enemy1","enemy2"]:prev[id]=int(s.units[id].hp)
	var raw=FileAccess.get_file_as_bytes(SLOT)
	if not ck(not s.act(Thunder.ID,"hero2").ok and u.god_power==initial and u.mp==mp and FileAccess.get_file_as_bytes(SLOT)==raw,"illegal friendly target no charge"):return false
	var r=await actual_cmd(Thunder.ID,"enemy2");var hits=r.get("events",[]).filter(func(e):return e.kind=="damage" and e.skill==Thunder.ID)
	var casts=r.get("events",[]).filter(func(e):return e.kind=="cast" and e.skill==Thunder.ID)
	var gains=r.get("events",[]).filter(func(e):return e.kind=="god_power_gain")
	if not ck(r.get("ok",false) and casts.size()==1 and casts[0].rank==tier and casts[0].gp_before==initial and casts[0].gp_after==initial-300 and casts[0].source_route==row.route_proof and casts[0].learned_immortal and u.mp==mp-70 and hits.size()==2 and hits.map(func(e):return e.target)==["enemy2","enemy1"] and hits.all(func(e):return e.rank==tier and e.learned_immortal and e.source_body==u.source_appearance) and gains.size()==1 and gains[0].gp_before==initial-300 and u.god_power==initial-200,"true original double target, only once GP300 and MP70, actual later +100 independent"):return false
	for id in prev:
		var one=hits.filter(func(e):return e.target==id)[0]
		ends[id]=prev[id]-int(s.units[id].hp)
		if not ck(ends[id]==int(one.amount),"true HP no extra presentation damage "+id):return false
	var c=s.god_context;result_log[str(tier)]={"initial_gp":initial,"after_cast":u.god_power,"mp_loss":mp-u.mp,"actual_hp_loss":ends,"source_body":u.source_appearance}
	# Finish same actual battle; if remaining target survived, use actual
	# standard actions rather than reusing skill or changing the RNG.
	var until=Time.get_ticks_msec()+150000
	while s.result=="" and Time.get_ticks_msec()<until:
		if ui.battle_presentation_blocked():await process_frame;continue
		var id=s.actor;var legal=s.targets("attack");var action=await actual_cmd("attack",legal[0]) if not legal.is_empty() else await actual_cmd("defend",id)
		if not action.get("ok",false):return false
	if not ck(s.result=="win" and await real_finish() and gp(disk().profile)==int(c.ledger.gp)+int(c.gain)-int(c.spend) and int(c.spend)==300 and click("返回地图"),"actual same ordinary victory persists exact spend/gain once"):return false
	return true
