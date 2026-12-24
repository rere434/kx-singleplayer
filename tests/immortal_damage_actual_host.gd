extends "res://tests/advanced_immortal_actual_host.gd"
const Damage=preload("res://game/school_immortal_damage.gd")
var actions_actual=[]
var preludes=[]
var stage_limit=13
func finish():
	if failures.is_empty() and not result_log.has("final"):ck(false,"requested actual earned source qualification and skill fights not complete")
	if is_instance_valid(ui):ui.free()
	print("IMMORTAL_DAMAGE_ACTUAL ",JSON.stringify({"passed":passed,"errors":failures,"stages":out,"proof":result_log,"home":OS.get_environment("HOME")}));quit(0 if failures.is_empty() else 1)
func save_actions():
	var f=FileAccess.open("user://m73-action-receipts.json",FileAccess.WRITE);f.store_string(JSON.stringify(actions_actual,"",true));f.close()
func return_world()->bool:
	if ui.screen=="world":return true
	if not ck(click("返回飞升") and click("返回资源台"),"actual higher-page return"):return false
	for b in ui.body.find_children("*","Button",true,false):
		if b.text.begins_with("进入地图") and b.is_visible_in_tree() and not b.disabled:
			b.pressed.emit();await process_frame;await process_frame
			return ui.screen=="world"
	return false
func advance_ranks()->bool:
	var p=disk().profile;var initial=Authority.effective_status(p).rank
	for target in range(initial+1,stage_limit+1):
		var before=disk().profile;var cap=Authority.training_cap(before,ui.source)
		if not ck(cap==Record.need_level(target) and Authority.effective_status(before).rank==target-1,"current authentic target original level"):return false
		if Yuan.status(before).data.level<cap and not await ordinary_training(cap):return false
		if not ck(await enter_higher(),"actual advanced UI"):return false
		var page=view_();var pts=ImmortalPoints.status(ui.profile,ui.source)
		if pts.remaining>0:
			page.controls.atk.value=pts.remaining
			if not ck(await choose("确认分配仙阶属性") and ImmortalPoints.status(disk().profile,ui.source).remaining==0,"actual prior-earned independent point spend"):return false
		if not ck(view_().model.eligibility(ui.profile).qualified and not view_().model.open(ui.profile,"green","original").ok,"original missing trial strict lock, explicit local substitute only"):return false
		if not disk().profile.has(Higher.KEY):
			if not ck(await choose("选择绿兽（本机替代）"),"actual local collection choice"):return false
		var state=view_().model.state(ui.profile,view_().model.eligibility(ui.profile))
		var start_wins=int(ui.profile.wins);var silver=int(ui.profile.gold);var battles=state.data.collections.size()
		while state.collected<state.cost:
			if not await fight("开始收石斗法","collect"):return false
			state=view_().model.state(ui.profile,view_().model.eligibility(ui.profile));battles+=1
		if not ck(state.collected==Record.stone_cost(target),"actual exact original stone cost"):return false
		if state.data.phase=="collect" and not ck(await choose("兑换妖魂材料"),"actual material exchange"):return false
		if disk().profile[Higher.KEY].phase=="material" and not ck(await choose("师门换渡劫信物"),"actual token exchange"):return false
		if disk().profile[Higher.KEY].phase=="token" and not ck(await choose("使用渡劫信物"),"actual token consumption"):return false
		if not ck(not view_().model.exchange(ui.profile,"use").ok,"no duplicate token use"):return false
		if disk().profile[Higher.KEY].phase=="ready" and not await fight("开始高级本机渡劫","trial"):return false
		before=disk().profile;var a=GP.authority(before,ui.source);var gp0=GP.ledger(before,a);var pending=before[Higher.KEY]
		if not ck(pending.phase=="pending" and Authority.effective_status(before).rank==target-1 and before.wins==start_wins and before.gold==silver,"real special victory pending no ordinary prizes"):return false
		if not ck(await choose("确认高级本机飞升"),"actual independent promotion"):return false
		var result=disk().profile;var rank=Authority.effective_status(result,ui.source);var au=GP.authority(result,ui.source);var gp1=GP.ledger(result,au)
		if not ck(rank.ok and rank.rank==target and rank.history.size()==target-11 and au.cap==Authority.CAPS[target-11] and gp1.gp==gp0.gp and gp1.spent==gp0.spent and gp1.earned==gp0.earned and not result.has(Higher.KEY) and not view_().model.exchange(result,"ascend").ok,"actual receipt rank and no GP/currency duplication"):return false
		out.append({"rank":target,"hero":result.level,"yuan":Yuan.status(result).data.level,"stones":state.collected,"battles":battles,"cap":au.cap,"sha":FileAccess.get_sha256(SLOT),"local_policy":pending.policy})
		grade_save("m73-school%d-rank%d"%[sid_,target])
		print("M73_RANK ",JSON.stringify(out.back()))
		if target==stage_limit:
			pts=ImmortalPoints.status(ui.profile,ui.source)
			if pts.remaining>0:
				view_().controls.atk.value=pts.remaining
				if not ck(await choose("确认分配仙阶属性"),"actual final original allowance"):return false
			grade_save("m73-qualified")
		if not await return_world():return false
	return ck(Authority.effective_status(disk().profile,ui.source).rank==stage_limit,"actual final adequate original grade")
func record_action(before:Dictionary,z:Dictionary,id:String)->void:
	if z.get("events",[]).any(func(e):return e.get("skill")==id or e.get("active_skill")==id):actions_actual.append({"snapshot":before,"events":z.events.duplicate(true)})
func open_actual_three()->bool:
	if not ui.map_picker.is_visible_in_tree() and not click("地图"):return false
	if not click("本图练功"):return false
	var gate=ui.world_view.get_node_or_null("WildDrillGate")
	if gate==null or gate.formation.is_item_disabled(1):return false
	gate.formation.select(1);gate.formation.item_selected.emit(1)
	var t=Time.get_ticks_msec()+90000
	while gate.plan.phase not in ["ready","failed"] and Time.get_ticks_msec()<t:await process_frame
	if not ck(gate.plan.phase=="ready" and gate.plan.ids.size()==3 and gate.plan.looks.size()==3,"actual three different original source bodies ready; no fake enemy"):return false
	if not click("走到练功点"):return false
	for i in 512:
		if ui.world_view.state().steps_left==0:break
		ui.world_view._process(.08)
	await process_frame
	return ck(gate.can_start() and click("开始本图斗法") and ui.screen=="battle" and ui.sim.units.values().filter(func(v):return v.side=="enemy").size()==3 and not ui.sim.god_context.is_empty(),"actual three-enemy ordinary drill with original source bodies and real GP")
func legal_guard_before_cast(s,target:String)->bool:
	# QA-only scheduling of legal commands for both sides, not a natural enemy AI run.
	# At actual max ordinary enemy setting the earned high-attack player
	# one-shots even 1980 HP. Let the enemy take its real legal DEFEND command,
	# then cast from the player's actual next turn. No HP/damage/guard assignment.
	var steps=0;var start=preludes.size();var until=Time.get_ticks_msec()+90000
	while s.result=="" and steps<40 and Time.get_ticks_msec()<until:
		ui.auto_t.stop();ui.automated=false
		if ui.battle_presentation_blocked():await process_frame;continue
		if s.actor=="hero1" and s.units[target].get("guard",false):
			var f=FileAccess.open("user://m73-prelude-receipts.json",FileAccess.WRITE);f.store_string(JSON.stringify(preludes,"",true));f.close()
			return preludes.slice(start).any(func(x):return x.events.any(func(e):return e.kind=="guard" and e.actor==target))
		var before=s.snapshot();var z=s.act("defend",s.actor)
		if not z.ok:return false
		preludes.append({"snapshot":before,"events":z.events.duplicate(true)})
		ui.handle_turn(z);ui.auto_t.stop();ui.automated=false;steps+=1;await process_frame
	return false
func use_spell(id:String,grade:int)->bool:
	var prior=disk().profile
	var entered=await open_actual_three() if id==Damage.RAINBOW and grade==12 else click("进入斗法")
	if not ck(entered and await yuan_turn(),"actual ordinary source battle and owner turn"):return false
	ui.auto_t.stop();ui.automated=false
	var s=ui.sim;var u=s.units.hero1;var row=s._skill(id);var legal=s.targets(id)
	if not ck(row.rank==grade and not legal.is_empty() and await charge_to(300),"true earned grade and real GP balance"):return false
	var target="hero1" if id==Damage.RAINBOW else legal[0]
	if id==Damage.TIGER:
		legal=s.targets(id);legal.sort_custom(func(a,b):return int(s.units[a].hp)>int(s.units[b].hp));target=legal[0]
		if not ck(await legal_guard_before_cast(s,target),"actual legal enemy guard action, no changed HP, no forced damage"):return false
	var pre=s.snapshot();var mana=int(u.mp);var gp0=int(u.god_power)
	var z=await actual_cmd(id,target);ui.auto_t.stop();ui.automated=false
	record_action(pre,z,id);save_actions()
	var c=z.get("events",[]).filter(func(e):return e.kind=="cast" and e.skill==id);var hits=z.get("events",[]).filter(func(e):return e.kind=="damage" and e.skill==id and e.phase=="initial")
	if not ck(z.get("ok",false) and c.size()==1 and c[0].rank==grade and c[0].gp_before==gp0 and c[0].gp_after==gp0-300 and c[0].mp_before==mana and c[0].mp_after==mana-int(row.cost) and hits.all(func(e):return e.rank==grade and e.target_body==s.units[e.target].source_appearance),"actual source owner exact MP/GP and ranked direct receipts"):return false
	if id==Damage.TIGER:
		var applied=z.events.filter(func(e):return e.kind=="debuff" and e.skill==id)
		if not ck(applied.size()==1 and hits.size()==1 and hits[0].amount>0 and applied[0].max_hp_pct==int(row.max_hp_pct) and applied[0].source_status_group=="NULL" and applied[0].source_event_group=="NULL","actual initial positive surviving enemy receives original independent wound"):
			print("M73_INITIAL_REAL_RECEIPT ",JSON.stringify({"target":target,"before":pre.units.filter(func(v):return v.id==target),"events":z.get("events",[]),"after":s.units[target]}));return false
		var ticks=z.events.filter(func(e):return e.kind=="damage" and e.skill==id and e.phase=="tick")
		var until=Time.get_ticks_msec()+90000
		while not Damage.state(s.units[target]).is_empty() and s.result=="" and Time.get_ticks_msec()<until:
			ui.auto_t.stop();ui.automated=false
			if ui.battle_presentation_blocked():await process_frame;continue
			var before=s.snapshot();var step=s.act("defend",s.actor)
			if not step.ok:return false
			ui.handle_turn(step);ui.auto_t.stop();ui.automated=false
			record_action(before,step,id);save_actions()
			ticks.append_array(step.events.filter(func(e):return e.kind=="damage" and e.skill==id and e.phase=="tick"))
			await process_frame
		if not ck(not ticks.is_empty() and ticks.size()<=3 and (ticks.size()==3 or s.units[target].hp==0) and ticks.all(func(e):return e.rank==grade and e.source_body==u.source_appearance and e.target_body==s.units[target].source_appearance and e.source_event_group=="NULL" and e.raw_max_hp_damage==roundi(float(e.max_hp_basis)*float(row.max_hp_pct)*.01)),"actual maxHP tick source identity, exact original percent, no extra fourth tick"):return false
		result_log["ticks_"+str(grade)]=ticks.map(func(e):return {"amount":e.amount,"requested":e.raw_max_hp_damage,"basis":e.max_hp_basis})
	else:
		var alive=pre.units.filter(func(e):return e.side=="enemy" and e.hp>0).map(func(e):return e.id)
		var picked=c[0].random_enemy_targets
		if not ck(c[0].source_mode=="official_direct" and picked.size()==mini(3,alive.size()) and picked==picked.filter(func(k):return alive.has(k)) and picked.filter(func(k):return picked.count(k)==1).size()==picked.size() and (grade!=12 or picked.size()==3) and hits.all(func(e):return e.target==picked[e.target_index-1] and e.source_visual_beats==3) and not z.events.any(func(e):return e.kind=="debuff" and e.skill==id),"actual random distinct pre-cast surviving enemies, no fabricated burn"):return false
	result_log["cast_"+str(grade)]={"gp_before":gp0,"gp_after":c[0].gp_after,"mp":row.cost,"hits":hits.map(func(e):return {"id":e.target,"hp_loss":e.amount}),"actual_count":c[0].target_count}
	save_actions()
	if not ck(await real_finish() and click("返回地图") and int(disk().profile.wins)==int(prior.wins)+1,"actual ordinary unique reward after skill"):return false
	return true
func restore_claimed_I(p:Dictionary)->bool:
	var fn="";var sha=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--prior-action="):fn=a.trim_prefix("--prior-action=")
		if a.begins_with("--prior-sha="):sha=a.trim_prefix("--prior-sha=")
	if not ck(fn.is_absolute_path() and sha.length()==64 and FileAccess.get_sha256(fn)==sha,"exact existing actual I action receipt bytes"):return false
	var prior=JSON.parse_string(FileAccess.get_file_as_string(fn))
	if not ck(prior is Array and prior.size()==1 and prior[0] is Dictionary and prior[0].has("snapshot") and prior[0].has("events"),"prior actual result envelope"):return false
	var snap=prior[0].snapshot;var ev=prior[0].events;var c=ev.filter(func(e):return e.kind=="cast" and e.skill==Damage.RAINBOW)
	var live=snap.units.filter(func(e):return e.side=="enemy" and e.hp>0).map(func(e):return e.id)
	var hits=ev.filter(func(e):return e.kind=="damage" and e.skill==Damage.RAINBOW and e.phase=="initial")
	if not ck(snap.battle_id in p.claimed and c.size()==1 and c[0].rank==1 and c[0].source_mode=="official_direct" and c[0].gp_before-c[0].gp_after==300 and c[0].mp_before-c[0].mp_after==68 and c[0].random_enemy_targets.size()==mini(3,live.size()) and c[0].random_enemy_targets.all(func(k):return live.has(k) and c[0].random_enemy_targets.count(k)==1) and hits.size()>0 and hits.all(func(e):return e.rank==1 and e.target in c[0].random_enemy_targets and e.target_index>=1 and e.target_index<=c[0].random_enemy_targets.size() and e.target==c[0].random_enemy_targets[e.target_index-1]) and not ev.any(func(e):return e.kind=="debuff" and e.skill==Damage.RAINBOW),"prior true I action and already settled battle, not repeating tuition or combat"):return false
	actions_actual=prior;save_actions()
	result_log.cast_1={"gp_before":c[0].gp_before,"gp_after":c[0].gp_after,"mp":68,"actual_count":c[0].target_count,"hits":hits.map(func(e):return {"id":e.target,"hp_loss":e.amount}),"prior_receipt":sha,"already_settled":true}
	return true
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--school="):sid_=int(a.trim_prefix("--school="))
	var id=Damage.TIGER if sid_==4 else Damage.RAINBOW
	stage_limit=int(Damage.FACT[id].rank)
	if not ck(sid_ in [4,5] and h.get_file().begins_with("kx-m73-immortal-damage-host-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and FileAccess.file_exists(SLOT),"actual same-school previous real archive isolated"):finish();return
	put("user://rules.local.json",{"initial_xp_curve":"flat","level_xp":80,"pet_level_xp":80,"reward_xp":80,"reward_gold":72})
	put("user://presentation.local.json",{"mode":"fast"})
	if sid_==4:put("user://field_encounters.local.json",{"maps":{"bamboo":{"stat_percent":150},"southgate":{"stat_percent":150},"hou-pk01":{"stat_percent":150},"5topure05-01":{"stat_percent":150}}}) # legal isolated stronger ordinary target, not direct HP edits
	else:
		put("user://wild_drill.local.json",{"allow_three_enemies":true})
		# Optional isolated endpoint test. Prior natural I already proves the
		# real opening passive can remove opponents before actual selection.
		# Preserve its paid grade while switching off that independent passive
		# via existing configuration so XII can actually select all 3 bodies.
		if "--resume-after-I" in OS.get_cmdline_user_args():put("user://wangyue_opening.local.json",{"enabled":false})
	put(Yuan.OVERRIDE,{"level_xp":1,"hp":5000,"atk":600,"def":300})
	put(Credit.OVER,{"local_contribution_per_ordinary_win":100});put(GP.OVER,{"recovery_per_action":100})
	put(Damage.OVER,{"rainbow_mode":"official_direct"} if sid_==5 else {})
	put(Higher.OVER,{"allow_local":true,"repeat_same_day":true,"collect_slots":6,"exchange_route":"historical_banner","trial_slots_base":2,"hp_base":600,"hp_step":50,"atk_base":100,"atk_step":8,"def_base":50,"def_step":6})
	if not ck(await start_host(),"actual cold original school character"):finish();return
	var p=disk().profile;result_log.start_sha=FileAccess.get_sha256(SLOT)
	if not ck(p.created_role.school_id==sid_ and p.level>=130 and p.wins>0,"same school actual initial character"):finish();return
	var resume=OS.get_cmdline_user_args().has("--resume-paid-I");var resume_xii=OS.get_cmdline_user_args().has("--resume-paid-XII");var resume_after=OS.get_cmdline_user_args().has("--resume-after-I")
	var pg=null
	if resume or resume_xii or resume_after:
		if not ck(Authority.effective_status(p,ui.source).rank==stage_limit and int(p.martial_lessons.known.get(id,0))==(12 if resume_xii else 1) and gp(p)>=300,"actual prior already paid requested grade and real qualifying ascension; retain original bank"):finish();return
	else:
		if not await prepare():finish();return
		if not await advance_ranks():finish();return
		if not await funded():finish();return
		if not ck(click("本门修习"),"actual original school purchase page"):finish();return
		pg=panel_();var before=disk().profile;var credit_before=Credit.balance(Credit.ledger(before))
		if not ck(pg!=null and pg.model.rank_row(id,1).required_god_rank==stage_limit and enroll(pg,id,1) and Credit.balance(Credit.ledger(disk().profile))==credit_before-180,"actual original fee and 180 earned contribution"):finish();return
		grade_save("m73-paid-I")
		if not ck(click("返回探索"),"return from actual paid I"):finish();return
	if resume_after:
		if not ck(sid_==5 and restore_claimed_I(p),"retain prior original I paid and true claimed receipt"):finish();return
	if not resume_xii:
		if not resume_after and not ck(await use_spell(id,1),"actual original grade I battle"):finish();return
		if gp(disk().profile)<300 and not await funded():finish();return
		if not ck(click("本门修习"),"actual upper-grade tree page"):finish();return
		pg=panel_()
		for n in range(2,13):
			if not ck(enroll(pg,id,n),"actual paid grade "+str(n)):finish();return
		grade_save("m73-paid-XII")
		if not ck(click("返回探索") and await reload_host() and Authority.effective_status(disk().profile,ui.source).rank==stage_limit,"cold true original full grades and qualification"):finish();return
	if not await use_spell(id,12):finish();return
	if sid_==5:
		var before_mode=FileAccess.get_sha256(SLOT)
		put(Damage.OVER,{})
		if not ck(await reload_host() and click("本门修习"),"cold restore strict conflict policy without changing saved paid skill"):finish();return
		pg=panel_()
		if not ck(disk().profile.martial_lessons.known[id]==12 and pg.model.read(ui.profile).known[id]==12 and pg.model.current_row(ui.profile,id).is_empty() and pg.model.rank_row(id,12).is_empty() and not pg.model.check(ui.profile,id).ok,"strict policy retains true paid XII without silently granting alternate old status"):finish();return
		result_log.strict_reload={"before":before_mode,"after":FileAccess.get_sha256(SLOT),"known":12}
	result_log.final={"test_ordinary_enemy_scale":150 if sid_==4 else 100,"qa_controlled_enemy_commands":sid_==4,"qa_opening_disabled_for_three":resume_after,"rank":Authority.effective_status(disk().profile).rank,"gp":gp(disk().profile),"wins":disk().profile.wins,"gold":disk().profile.gold};finish()
