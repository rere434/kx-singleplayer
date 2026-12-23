extends "res://tests/school_reward_tiger_ranks_host.gd"
var mode_rank=12
func observe_receipts(stage,old:Array)->Dictionary:
	var out:Array=[];var seen:Array=[];var active_groups={};var end=Time.get_ticks_msec()+22000
	while is_instance_valid(stage) and Time.get_ticks_msec()<end:
		ui.auto_t.stop()
		for node in stage.sk_fx.active:active_groups[node.source_group]=true
		for t in stage.tips:
			if old.any(func(x):return is_same(x,t)) or seen.any(func(x):return is_same(x,t)):continue
			seen.append(t);out.append([t.id,t.text])
		if not stage.present_gate.active:break
		await process_frame
	return {"tips":out,"actual_groups":active_groups.keys()}
func bad(tag:String,info={})->bool:
	printerr("TIGER_RANK_FX_HOST_STEP ",tag," ",JSON.stringify(info));return false
func visual_real(id:String)->bool:
	# Fast traversal of actual defensive turns; low-rank real source show
	# uses native pace. Explicit isolated .2 guard allows all periods.
	OS.set_environment("KX_PRESENTATION_MODE","fast")
	ui.home();await process_frame;await process_frame;var before=FileAccess.get_file_as_bytes(SLOT)
	if not await fresh_arena():return bad("original real arena")
	var s=ui.sim;var stage=ui.stage;var fx=stage.sk_fx;var u=s.units.hero1;var victim=s.units.enemy1;var sk=s._skill(id)
	for n in 30:
		if s.actor=="hero1" and victim.guard:break
		if not await wait_act():return bad("true legal guard action wait")
		var ev=s.act("defend",s.actor)
		if not ev.ok:return bad("guard real action",ev)
		ui.handle_turn(ev)
	if s.actor!="hero1" or not victim.guard or not await wait_act():return bad("true guard and actor")
	var until=Time.get_ticks_msec()+10000
	while stage.size.x<160 and Time.get_ticks_msec()<until:ui.auto_t.stop();await process_frame
	var grade=int(sk.rank);var hud=stage.get_node("BattleHUD")
	if grade!=mode_rank or not click("法术") or not click(str(sk.name)+"　·　"+str(sk.cost)+" 法力") or hud.chosen!=id or stage._target_at(stage._foot(victim.id))!=victim.id:return bad("actual learned target menu",{"grade":grade,"want":mode_rank,"stage":str(stage.size)})
	var old_hp=int(victim.hp);var old_mp=int(u.mp);var old_fx=int(fx.issued_fx);var old_audio=int(fx.issued_sounds);var old=stage.tips.duplicate();var cues=[];var misses=[]
	fx.action_cue.connect(func(x,ph,code):
		if x==id:cues.append([ph,code]))
	fx.asset_missing.connect(func(x,field,key,_why):
		if x==id:misses.append([field,key]))
	var low=id==M51.TIGER and grade<=2
	if low:OS.set_environment("KX_PRESENTATION_MODE","native")
	var hit=s.act(id,victim.id)
	if not hit.ok or int(u.mp)!=old_mp-int(sk.cost):return bad("actual paid action",hit)
	var direct=hit.events.filter(func(z):return z.kind=="damage" and z.skill==id and z.get("phase")!="tick")
	if direct.size()!=1 or int(direct[0].rank)!=grade or direct[0].source_body!=u.source_appearance or direct[0].target_body!=victim.source_appearance:return bad("single actual source receipt",hit)
	var first=int(direct[0].amount)
	ui.handle_turn(hit)
	var queue=fx._queue.filter(func(q):return str(q.id)==id and q.ph=="hit")
	var expected_group=("beat_301" if low else "beat_301_5") if id==M51.TIGER else "beat_300_5"
	var route=fx.describe(id,grade)
	if not ck(queue.size()==1 and int(queue[0].level)==grade and queue[0].impact.contacts.map(func(q):return q.id)==[victim.id] and route.groups.map(func(q):return q.name)==[expected_group] and stage.toast.contains("缺原音"),"actual original exact source grade and only real target "+id):return false
	if id==M51.TIGER and not ck(stage.toast.contains("原内伤周期组缺") and stage.toast.contains("缺原持续状态组") and (not stage.toast.contains("缺1组原演出") if low else stage.toast.contains("缺1组原演出")),"honest original I–II vs XII media, exact absent periodic state "+id):return false
	var render=await observe_receipts(stage,old)
	if not ck(render.tips.count([victim.id,"−%d"%first])==1 and cues.filter(func(q):return q[0]=="hit").size()==1 and fx.issued_sounds==old_audio and (expected_group in render.actual_groups and fx.issued_fx==old_fx+1 if low else not expected_group in render.actual_groups and fx.issued_fx==old_fx),"one actual HP receipt and real source atlas only in actual low grade"):return false
	var ticks=[];var periodic_tips=[]
	if id==M51.TIGER:
		var state=Support.state(victim,id)
		if state.is_empty() or int(state.rank)!=grade:return bad("actual initial survived state",{"state":state,"hit":hit.events})
		var power=int(state.power)
		OS.set_environment("KX_PRESENTATION_MODE","fast")
		for z in hit.events:
			if z.kind=="damage" and z.skill==id and z.get("phase")=="tick":
				if render.tips.count([victim.id,"内伤 −%d"%int(z.amount)])!=1:return bad("actual same-turn periodic receipt",render)
				ticks.append(z)
		var cue_n=cues.size()
		for n in 65:
			if ticks.size()==3:break
			if not await wait_act():return bad("real individual turn wait")
			old=stage.tips.duplicate();var ev=s.act("defend",s.actor)
			if not ev.ok:return bad("actual personal guard",ev)
			var period=ev.events.filter(func(z):return z.kind=="damage" and z.skill==id and z.get("phase")=="tick")
			ui.handle_turn(ev)
			var seen=await observe_receipts(stage,old)
			for z in period:
				if z.get("rank")!=grade or int(z.amount)!=power or z.get("source_event_group")!="beat_300" or z.get("source_body")!=u.source_appearance or z.get("target_body")!=victim.source_appearance or seen.tips.count([victim.id,"内伤 −%d"%int(z.amount)])!=1:return bad("actual precise historical periodic source",{"receipt":z,"render":seen})
				ticks.append(z);periodic_tips.append(seen.tips)
		if not ck(ticks.size()==3 and cues.size()==cue_n and Support.state(victim,id).is_empty() and int(old_hp-victim.hp)==first+3*power,"actual three independently matched historical grade periods, same once HP and no recast"):return false
	elif int(old_hp-victim.hp)!=first:return bad("actual one hit numeric",direct)
	evidence[id]={"grade":grade,"direct":direct,"true_source_group":expected_group,"actual_group_pixels_requested":render.actual_groups,"initial_tips":render.tips,"raw_actions":cues,"missed_source":misses,"periodic":ticks,"periodic_tips":periodic_tips,"isolated_guard_factor":.2}
	return await return_noaward(before)
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME").simplify_path()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--rank="):mode_rank=int(a.trim_prefix("--rank="))
	if not ck(mode_rank in [1,2,12] and h.get_file().begins_with("kx-reward-tiger-host-fx-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(h+"/") and FileAccess.file_exists(SLOT),"private genuine rank fixture"):done();return
	var cfg=FileAccess.open("user://rules.local.json",FileAccess.WRITE);cfg.store_string('{"guard_factor":0.2}');cfg.close()
	var p=disk().profile
	if not ck(p.created_role.school_id==4 and int(p.wins)>=4 and int(p.martial_lessons.known.get("400001",0))==mode_rank and await start_host(),"actual licensed role and actual learned grade cold read"):done();return
	await create_timer(.2).timeout
	if not ck(await visual_real("400001"),"actual injury rank preserves formal bytes and true source receipts"):done();return
	if mode_rank==12 and not ck(await visual_real("400027"),"actual tiger strike rank XII single hit and no-award untouched"):done();return
	done()
