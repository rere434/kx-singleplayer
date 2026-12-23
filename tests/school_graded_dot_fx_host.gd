extends "res://tests/school_advanced_dots_host.gd"
const SourceDot=preload("res://fx/secondary_school.gd")
func fresh_tips(stage,prior:Array)->Dictionary:
	var found={};var observed:Array=[];var until=Time.get_ticks_msec()+15000
	while is_instance_valid(stage) and Time.get_ticks_msec()<until:
		ui.auto_t.stop()
		for tip in stage.tips:
			if prior.any(func(x):return is_same(x,tip)) or observed.any(func(x):return is_same(x,tip)):continue
			observed.append(tip)
			var key=str(tip.id)+"|"+str(tip.text);found[key]=int(found.get(key,0))+1
		if not stage.present_gate.active:break
		await process_frame
	return found
func fail_at(tag:String,extra={})->bool:
	printerr("GRADED_DOT_HOST_STEP ",tag," ",JSON.stringify(extra));return false
func contacts_match(contacts:Array,targets:Array)->bool:
	for xs in contacts:
		var x=xs.duplicate();x.sort()
		if x!=targets:return false
	return true
func actual_visual(id:String)->bool:
	ui.home();await process_frame;await process_frame;var saved=FileAccess.get_file_as_bytes(SLOT)
	if not await fresh_arena():return fail_at("fresh original arena")
	var s=ui.sim;var stage=ui.stage;var fx=stage.sk_fx;var target=s.units.enemy1
	var until=Time.get_ticks_msec()+10000
	while stage.size.x<160 and Time.get_ticks_msec()<until:ui.auto_t.stop();await process_frame
	if id==L.ARROW:
		# Raise actual enemy guard via legal original turn, not by changing HP.
		for n in 35:
			if s.actor=="hero1" and target.guard:break
			if not await wait_act():return fail_at("guard turn wait")
			var turn=s.act("defend",s.actor)
			if not turn.ok:return fail_at("real guard turn",turn)
			ui.handle_turn(turn)
		if s.actor!="hero1" or not target.guard:return fail_at("actual guard missing",{"actor":s.actor,"guard":target.guard})
	if not await wait_act():return fail_at("actual turn ready")
	var h=s.units.hero1;var mp=int(h.mp);var sk=s._skill(id);var legal=s.targets(id);var hp={}
	for k in legal:hp[k]=int(s.units[k].hp)
	var route=fx.describe(id,12);var hits_count=0;var cues=[];var misses=[]
	fx.action_cue.connect(func(x,phase,code):
		if x==id:cues.append([phase,code]))
	fx.asset_missing.connect(func(x,field,group,_why):
		if x==id:misses.append([field,group]))
	var hud=stage.get_node("BattleHUD")
	if not click("法术") or not click(str(sk.name)+"　·　"+str(sk.cost)+" 法力") or hud.chosen!=id or stage._target_at(stage._foot(target.id))!=target.id:return fail_at("real UI target selection",{"id":id,"stage":str(stage.size),"legal":legal})
	var prior=stage.tips.duplicate();var old_sounds=fx.issued_sounds
	var result=s.act(id,target.id)
	if not result.ok or int(h.mp)!=mp-int(sk.cost):return fail_at("actual paid action",result)
	var initial=result.events.filter(func(z):return z.kind=="damage" and z.skill==id and z.get("phase")=="initial")
	var statuses=result.events.filter(func(z):return z.kind=="debuff" and z.skill==id and z.get("stat")==SourceDot.DOT_KINDS[id])
	if initial.size()!=(3 if id==L.POISON else 1):return fail_at("truthful actual initial target count",result.events)
	ui.handle_turn(result)
	var assigned=fx._queue.filter(func(z):return str(z.id)==id and z.ph=="hit")
	var contacts=assigned.map(func(z):return z.impact.contacts.map(func(q):return q.id))
	var expected_targets=initial.map(func(z):return z.target);expected_targets.sort()
	if not ck(stage.toast.contains("缺原音") and stage.toast.contains("原周期事件组空") and stage.toast.contains("12阶") and stage.toast.contains("缺原持续状态组") and assigned.size()==(1 if id==L.POISON else 3) and contacts_match(contacts,expected_targets),"exact actual grade XII source and original schedule, honest missing groups"):return false
	var real=await fresh_tips(stage,prior)
	for z in initial:
		if int(real.get(str(z.target)+"|−%d"%int(z.amount),0))!=1:return fail_at("single actual initial HP receipt",{"tips":real,"events":result.events})
	for z in statuses:
		if int(real.get(str(z.target)+"|"+SourceDot.DOT_NAMES[id]+" · 每回合 −%d · %d回合"%[int(z.damage_per_turn),int(z.amount)],0))!=1:return fail_at("actual newly applied state receipt",{"tips":real,"event":z})
	if not ck(fx.issued_sounds==old_sounds and cues.filter(func(z):return z[0]=="hit").size()==(1 if id==L.POISON else 3) and statuses.size()==initial.size(),"only actual original visual beats and real applied status; missing exact audio silent"):return false
	var counts={};var losses={};var sums={};var ticks=[];var snapshots={}
	for z in initial:losses[z.target]=int(z.amount);counts[z.target]=0;sums[z.target]=0
	for z in result.events:
		if z.kind=="damage" and z.skill==id and z.get("phase")=="tick":
			if not counts.has(z.target):return fail_at("unexpected same-action tick",z)
			if int(real.get(str(z.target)+"|"+SourceDot.DOT_NAMES[id]+" −%d"%int(z.amount),0))!=1:return fail_at("same-action actual tick receipt",real)
			counts[z.target]+=1;sums[z.target]+=int(z.amount);ticks.append(z)
	var cast_cue_count=cues.size()
	for n in 100:
		if not statuses.any(func(z):return not Support.state(s.units[z.target],id).is_empty()):break
		if not await wait_act():return fail_at("true periodic actor wait",{"actor":s.actor})
		prior=stage.tips.duplicate()
		var actual=s.act("defend",s.actor)
		if not actual.ok:return fail_at("actual defend",actual)
		var period=actual.events.filter(func(z):return z.kind=="damage" and z.skill==id and z.get("phase")=="tick")
		var truth={}
		for z in period:
			if not counts.has(z.target):return fail_at("unassigned tick",z)
			var expected=str(z.target)+"|"+SourceDot.DOT_NAMES[id]+" −%d"%int(z.amount)
			truth[expected]=int(truth.get(expected,0))+1
			counts[z.target]+=1;sums[z.target]+=int(z.amount);ticks.append(z)
		ui.handle_turn(actual)
		var got=await fresh_tips(stage,prior)
		if not truth.keys().all(func(k):return got.get(k)==truth[k]):return fail_at("true periodic single new cue",{"expected":truth,"actual":got,"events":actual.events})
		if not period.is_empty():snapshots[str(n)]=got
	for k in losses:
		if hp[k]-int(s.units[k].hp)!=int(losses[k])+int(sums[k]) or not Support.state(s.units[k],id).is_empty() or int(counts[k])<1:return fail_at("real actual final HP/lifetime",{"hp":hp,"losses":losses,"sums":sums,"target":s.units[k],"counts":counts})
	var full_period="--full-period" in OS.get_cmdline_user_args()
	if full_period and not ck(counts.values().all(func(x):return int(x)==int(sk.turns)),"actual configured guard preserves real victim for every source personal tick"):return false
	if not ck(cues.size()==cast_cue_count and ticks.size()>0,"actual periodic losses no fake recast, complete true state lifetime"):return false
	evidence={"id":id,"source_grade":12,"actual_initial":initial,"true_states":statuses,"true_initial_tips":real,"cues":cues,"actual_periodic":ticks,"actual_counts":counts,"actual_HP":sums,"actual_periodic_tips":snapshots,"missing":misses,"source_timing":route.actions,"isolated_guard_factor":.3 if full_period else null}
	return await return_noaward(saved)
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME").simplify_path();var sid=0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--school="):sid=int(a.trim_prefix("--school="))
	if not ck(sid in [3,5] and h.get_file().begins_with("kx-advanced-dots-host-fx-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(h+"/") and FileAccess.file_exists(SLOT),"isolated copy of genuine trained source slot"):done();return
	var id=L.POISON if sid==3 else L.ARROW;var p=disk().profile
	if "--full-period" in OS.get_cmdline_user_args():
		# Explicit local developmental parameter, never alter actual HP or
		# runtime RNG to force a longer lifespan. Default short-death case
		# verified separately.
		var cfg=FileAccess.open("user://rules.local.json",FileAccess.WRITE);cfg.store_string('{"guard_factor":0.3}');cfg.close()
	if not ck(p.created_role.school_id==sid and p.level==193 and p.wins==4 and p.martial_lessons.known.get(id,0)==12 and await start_host(),"actual source trained profile cold startup"):done();return
	await create_timer(.2).timeout
	ck(await actual_visual(id),"real exact rank source presentation and no-award formal byte preservation")
	done()
