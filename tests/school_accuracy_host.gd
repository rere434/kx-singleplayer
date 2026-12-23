extends "res://tests/school_healing_ranks_host.gd"
const Accuracy=preload("res://game/school_accuracy.gd")
const AttributeSkills=preload("res://game/school_accuracy_skills.gd")
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("SCHOOL_ACCURACY_HOST ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence}));quit(0 if failures.is_empty() else 1)
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME").simplify_path();var sid=0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--school="):sid=int(a.trim_prefix("--school="))
	if not ck(sid in [2,3] and h.get_file().begins_with("kx-school-accuracy-host-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(h+"/") and not FileAccess.file_exists(SLOT),"isolated genuine new named slot"):done();return
	var f=FileAccess.open("user://rules.local.json",FileAccess.WRITE);f.store_string('{"level_xp":1,"reward_gold":2000}');f.close()
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui);var until=Time.get_ticks_msec()+150000
	while ui.scan_result.is_empty() and Time.get_ticks_msec()<until:await process_frame
	if not ck(ui.scan_result.get("ok",false) and click("创建人物 · 选择原生幻兽"),"actual source initial startup"):done();return
	var frm=form(ui.body);frm.school_buttons[sid].pressed.emit();frm.body_buttons[0].pressed.emit();frm.name_input.text="属性精修";frm.name_input.text_changed.emit("属性精修")
	if not ck(click("冒险开局") and click("核对创建信息") and click("确认新建并保存") and ui.profile.level==13,"new formal profile"):done();return
	var wins=3 if sid==2 else 2
	for i in wins:
		if not ck(await earn(),"real ordinary earned victory "+str(i+1)):done();return
	if not ck(ui.profile.level==(148 if sid==2 else 103) and ui.profile.gold==wins*2000 and click("本门修习"),"natural legitimate earned level and silver"):done();return
	var pg=support_page();var ids=AttributeSkills.COURSE_IDS[sid]
	if not ck(pg!=null and ids.all(func(id):return pg.tabs.has(id) and pg.tabs[id].icon!=null) and click(str(pg.model.rows[ids[0]].name)) and pg.btn.disabled,"all true original source icons and prerequisite lock"):done();return
	for id in (["200005","200007"] if sid==2 else ["300005","300067"])+ids:
		if not ck(study_label(pg,id,"辅助系" if id=="200005" else str(pg.model.rows[id].name)),"actual individually paid "+id):done();return
	var p=disk().profile
	if not ck(click("返回探索") and await reload_host(),"true legal earned cold profile"):done();return
	await verify_accuracy(p,sid)
func actual_miss(s,id:String,who:String)->Dictionary:
	var attempts=0;var outcome=[];var limit=Time.get_ticks_msec()+180000
	# All actual active enemies get legal attack opportunities against the
	# correct original body; we don't inject RNG/HP/skills to force a miss.
	while s.result=="" and Time.get_ticks_msec()<limit:
		var affected=s.units[who]
		if Accuracy.state(affected,id).is_empty() or affected.hp<=0:break
		if not await wait_act():break
		var cast_it=s.actor.begins_with("enemy") and (id=="200011" or not Accuracy.state(s.units[s.actor],id).is_empty())
		var target=who if id=="200011" else "hero2"
		if cast_it and not target in s.targets("attack"):cast_it=false
		var a=s.act("attack",target) if cast_it else s.act("defend",s.actor)
		if not a.ok:break
		if cast_it:
			attempts+=1
			for e in a.events:
				if e.kind=="evade" and id in e.get("hit_statuses",[]):outcome.append(e)
		ui.handle_turn(a)
		if not outcome.is_empty():break
	return {"attempts":attempts,"evades":outcome}
func verify_accuracy(p:Dictionary,sid:int):
	ui.home();var original=FileAccess.get_file_as_bytes(SLOT)
	if not ck(await fresh_arena(),"actual original three loaded opponent models and field"):done();return
	var s=ui.sim;var owner=s.units.hero1;var ids=AttributeSkills.COURSE_IDS[sid]
	var picks=["pet1","hero2"] if sid==2 else ["enemy2","enemy1"]
	var speed_before={}
	for id in ids:
		if not ck(await drive_to("hero1"),"legal actual owner action"):done();return
		var sk=s._skill(id);var mp=owner.mp
		var round_=s.round_no;var order=s.order.duplicate()
		for k in picks:speed_before[k]=int(s.units[k].spd)
		if not ck(action(str(sk.name)+"　·　"+str(sk.cost)+" 法力",id,picks[0]) and owner.mp==mp-sk.cost,"actual skill menu cast and mana "+id):done();return
		var observed={}
		for k in picks:
			var v=s.units[k];var st=Accuracy.state(v,id)
			if not ck(not st.is_empty() and st.source_body==owner.source_appearance and int(st.rank)==1 and int(st.percent)==int(sk.percent) and st.turns==2,"correct living actual target/status "+id+"/"+k):done();return
			if id in Accuracy.SPEED:
				var change=roundi(speed_before[k]*.05)*(1 if sid==2 else -1)
				ck(int(v.spd)==speed_before[k]+change,"actual original speed percent")
				observed[k]=[speed_before[k],v.spd]
			else:
				var terms=Accuracy.chance_terms(s.units.enemy3 if sid==2 else s.units.hero1,v,"attack") if Accuracy.STAT[id]=="dodge_pct" else Accuracy.chance_terms(v,s.units.hero1,"attack") if sid==3 else Accuracy.chance_terms(v,s.units.enemy3,"attack")
				var delta=terms.dodge if Accuracy.STAT[id]=="dodge_pct" else terms.accuracy
				ck(delta==float(sk.percent),"actual hit chance uses same state")
				observed[k]={"delta":delta,"chance":terms.chance}
		if s.round_no==round_:ck(s.order==order,"same-round order remains unchanged")
		evidence[id]=observed
		if id in ["200011","300010"]:
			var r=await actual_miss(s,id,picks[0])
			ck(r.attempts>0,"real legal enemy attacks with modifier")
			evidence[id+"_actual"]=r
		if id in Accuracy.SPEED:
			var round_start=s.round_no;var expected=s.order.duplicate()
			expected.sort_custom(func(a,b):return s.units[a].spd>s.units[b].spd if s.units[a].spd!=s.units[b].spd else str(a)<str(b))
			for i in 20:
				if s.round_no>round_start or s.result!="":break
				if not await wait_act():break
				var result=s.act("defend",s.actor);if not result.ok:break
				ui.handle_turn(result)
			ck(s.round_no>round_start and s.order==expected,"next full round sorted by actual new agility")
	var deadline=Time.get_ticks_msec()+180000
	while s.result=="" and Time.get_ticks_msec()<deadline:
		if picks.all(func(k):return ids.all(func(id):return Accuracy.state(s.units[k],id).is_empty())):break
		if not await wait_act():break
		var result=s.act("defend",s.actor);if not result.ok:break
		ui.handle_turn(result)
	for k in picks:
		ck(ids.all(func(id):return Accuracy.state(s.units[k],id).is_empty()) and s.units[k].spd==speed_before[k],"all three actual attributes have expired; exact permanent speed")
	ck(await return_noaward(original),"no award battle leaves actual slot unchanged")
	evidence.level=p.level;evidence.wins=p.wins;evidence.silver=p.gold;evidence.isolated={"level_xp":1,"reward_gold":2000};done()
