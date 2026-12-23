extends "res://tests/school_healing_ranks_host.gd"
const L=preload("res://game/school_advanced_dot_lessons.gd")
const D=preload("res://game/school_advanced_dots.gd")
const Aid=preload("res://game/school_assistance.gd")
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("ADVANCED_DOTS_HOST ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence,"home":OS.get_environment("HOME")}));quit(0 if failures.is_empty() else 1)
func grade_dot(pg,id:String,tier:int)->bool:
	if not click(str(pg.model.rows[id].name)) or pg.pick!=id:return false
	var old=int(disk().profile.gold);var fee=int(pg.model.cfg.fees[id]) if tier==1 else int(pg.model.rank_for(id).fee(id,tier))
	if not click("预览修习" if tier==1 else "预览升阶") or not click("确认修习" if tier==1 else "确认升阶"):return false
	var p=disk().profile
	return p.gold==old-fee and int(p.martial_lessons.known.get(id,0))==tier
func actual_dot(id:String)->bool:
	ui.home();var saved=FileAccess.get_file_as_bytes(SLOT)
	if not await fresh_arena():return false
	var s=ui.sim;var target=s.units.enemy1
	if id==L.ARROW:
		# A genuine enemy may otherwise be one-shot by the trained character.
		# Legal guard, never alter actual body HP, attack or RNG.
		var guarded=false
		for i in 24:
			if s.actor=="hero1" and target.guard:guarded=true;break
			if not await wait_act():return false
			var next=s.act("defend",s.actor)
			if not next.ok:return false
			ui.handle_turn(next)
		if not guarded or not await wait_act():return false
	var h=s.units.hero1;var mp=h.mp;var legal=s.targets(id);var hp={}
	for k in legal:hp[k]=s.units[k].hp
	var hud=ui.stage.get_node("BattleHUD");var sk=s._skill(id)
	if not click("法术") or not click(str(sk.name)+"　·　"+str(sk.cost)+" 法力") or hud.chosen!=id:return false
	var r=s.act(id,target.id)
	if not r.ok or h.mp!=mp-sk.cost:return false
	ui.handle_turn(r)
	var hits=r.events.filter(func(z):return z.kind=="damage" and z.skill==id and z.get("phase")=="initial")
	var states=r.events.filter(func(z):return z.kind=="debuff" and z.skill==id)
	if hits.size()!=(3 if id==L.POISON else 1) or states.size()!=hits.size():printerr("HOST_DOT_INITIAL ",JSON.stringify(r.events));return false
	var counts={};var sums={};var power={};var losses={}
	for hit in hits:
		counts[hit.target]=0;sums[hit.target]=0;losses[hit.target]=int(hit.amount)
		var v=s.units[hit.target]
		var st=Support.state(v,id)
		if st.is_empty() or st.rank!=12:return false
		power[hit.target]=int(st.power)
	for z in r.events:
		if z.kind=="damage" and z.skill==id and z.get("phase")=="tick" and counts.has(z.target):counts[z.target]+=1;sums[z.target]+=int(z.amount)
	var observed=[]
	for n in 100:
		if counts.values().all(func(x):return x==int(sk.turns)):break
		if not await wait_act():return false
		var ev=s.act("defend",s.actor)
		if not ev.ok:return false
		for z in ev.events:
			if z.kind=="damage" and z.skill==id and z.get("phase")=="tick" and counts.has(z.target):
				counts[z.target]+=1;sums[z.target]+=int(z.amount);observed.append(z)
		ui.handle_turn(ev)
	for k in counts:
		if counts[k]!=int(sk.turns) or sums[k]!=counts[k]*power[k] or hp[k]-s.units[k].hp!=losses[k]+sums[k] or not Support.state(s.units[k],id).is_empty():printerr("HOST_DOT_TICKS ",str(counts)," ",str(sums)," ",str(power));return false
	evidence[id]={"initial":hits,"states":states,"counts":counts,"sums":sums,"ticks":observed}
	return await return_noaward(saved)
func actual_money()->bool:
	var before=disk().profile
	if not click("进入斗法") or not await hero_turn():return false
	var s=ui.sim;var sk=s._skill("100001");var h=s.units.hero1
	if L.MONEY in h.skills or not click("法术") or not click(str(sk.name)+"　·　"+str(sk.cost)+" 法力"):return false
	var targets=s.targets("100001")
	if targets.is_empty():return false
	var r=s.act("100001",targets[0])
	if not r.ok or not s.formation_used or not s.money_formation_used:return false
	ui.handle_turn(r)
	if not await wait_act():return false
	ui.toggle_auto()
	var limit=Time.get_ticks_msec()+90000
	while s.result=="" and Time.get_ticks_msec()<limit:
		ui.auto_t.timeout.emit();await process_frame
	if s.result!="win":return false
	var actual=disk().profile;var ticket=s.snapshot().get(Aid.REWARD_KEY,{})
	var expected_gold=2000+130
	if ticket.get("money_skill")!=L.MONEY or ticket.get("money_rank")!=12 or ticket.get("skill")!="100708" or int(actual.gold-before.gold)!=expected_gold or int(actual.level-before.level)!=46 or int(actual.wins-before.wins)!=1 or not click("返回地图"):return false
	evidence.money={"xp":46,"gold":expected_gold,"ticket":ticket,"after":actual.gold}
	return true
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME").simplify_path();var sid=0;var resume="--resume-earned" in OS.get_cmdline_user_args()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--school="):sid=int(a.trim_prefix("--school="))
	if not ck(sid in [1,3,5] and h.get_file().begins_with("kx-advanced-dots-host-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(h+"/") and FileAccess.file_exists(SLOT)==resume,"actual isolated formal source slot"):done();return
	var id=L.MONEY if sid==1 else L.POISON if sid==3 else L.ARROW
	# Source arrows at the legitimately earned high level can kill the
	# small sample target on the second tick. For the full-period fixture
	# choose explicitly a legal guard configuration in this isolated HOME.
	# Production guard and source skill values remain untouched.
	var test_rules={"level_xp":1,"reward_gold":2000}
	if sid==5:test_rules.guard_factor=.3
	var settings=FileAccess.open("user://rules.local.json",FileAccess.WRITE);settings.store_string(JSON.stringify(test_rules));settings.close()
	var prev=["100001","100708","100007"] if sid==1 else ["300526","300054","300072","300042"] if sid==3 else ["501001","501003"]
	if resume:
		if not ck(await start_host() and ui.profile.created_role.school_id==sid and ui.profile.level==193 and int(ui.profile.wins)==4 and click("本门修习"),"actual genuine earned source cold slot"):done();return
	else:
		ui=load("res://app/main.tscn").instantiate();root.add_child(ui);var t=Time.get_ticks_msec()+150000
		while ui.scan_result.is_empty() and Time.get_ticks_msec()<t:await process_frame
		if not ck(ui.scan_result.get("ok",false) and click("创建人物 · 选择原生幻兽"),"actual original startup"):done();return
		var frm=form(ui.body);frm.school_buttons[sid].pressed.emit();frm.body_buttons[0].pressed.emit();frm.name_input.text="门派真修";frm.name_input.text_changed.emit("门派真修")
		if not ck(click("冒险开局") and click("核对创建信息") and click("确认新建并保存") and ui.profile.level==13,"actual formal created"):done();return
		for i in 4:
			if not ck(await earn(),"ordinary actual earned victory "+str(i+1)):done();return
		if not ck(ui.profile.level==193 and ui.profile.gold==8000 and click("本门修习"),"actual source legal earned silver"):done();return
	var pg=support_page()
	if not ck(pg!=null and pg.tabs.has(id) and pg.tabs[id].icon!=null,"actual original source icon"):done();return
	for pre in prev:
		if int(disk().profile.get("martial_lessons",{}).get("known",{}).get(pre,0))>0:continue
		if not ck(study_label(pg,pre,str(pg.model.rows[pre].name)),"actual required prior source "+pre):done();return
	var rank=int(disk().profile.martial_lessons.known.get(id,0))
	for i in range(rank+1,13):
		if not ck(grade_dot(pg,id,i),"actual twelve rank purchase "+str(i)):done();return
	if not ck(click("返回探索") and await reload_host(),"true paid source cold save"):done();return
	evidence.learned=disk().profile.martial_lessons.known
	var verified=false
	if sid==1:verified=await actual_money()
	else:verified=await actual_dot(id)
	if not ck(verified,"actual source ordinary reward/damage and per-body rounds"):done();return
	evidence.isolated=test_rules;done()
