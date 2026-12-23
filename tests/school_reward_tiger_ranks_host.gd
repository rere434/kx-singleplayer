extends "res://tests/school_row_reaction_host.gd"
const M51=preload("res://game/school_reward_tiger_ranks.gd")
const Assistance=preload("res://game/school_assistance.gd")
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("REWARD_TIGER_HOST ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence,"home":OS.get_environment("HOME")}));quit(0 if failures.is_empty() else 1)
func actual_reward(sid:int,id:String)->bool:
	var original=disk().profile
	if not click("进入斗法") or not await hero_turn():return false
	var s=ui.sim
	if id in s.units.hero1.skills:return false
	if sid==1:
		if not action("飞仙剑阵　·　1 法力","100001","hero1"):return false
		if not s.formation_used:return false
	if not await wait_act():return false
	ui.toggle_auto()
	var until=Time.get_ticks_msec()+90000
	while s.result=="" and Time.get_ticks_msec()<until:
		ui.auto_t.timeout.emit();await process_frame
	if s.result!="win":return false
	var after=disk().profile;var proof=s.snapshot().get(Assistance.REWARD_KEY,{})
	var xp=51 if sid in [1,2] else 45;var gold=2130 if sid==1 else 2720 if sid==6 else 2000
	if proof.get("reward_rank")!=12 or proof.get("skill")!=id or int(after.level-original.level)!=xp or int(after.gold-original.gold)!=gold or int(after.wins-original.wins)!=1:return false
	evidence[id]={"reward_rank":12,"actual_xp":xp,"actual_gold":gold,"proof":proof,"before":[original.level,original.gold],"after":[after.level,after.gold]}
	return click("返回地图")
func zen_real(id:String)->bool:
	ui.home();var before=FileAccess.get_file_as_bytes(SLOT)
	if not await fresh_arena():return false
	var s=ui.sim;var u=s.units.hero1;var target=s.units.enemy1;var sk=s._skill(id)
	# Actual original target must survive the earned high-level direct
	# damage long enough for the three authentic personal turns. No HP
	# edit; every unit takes a legal guard action. Isolation guard formula .2.
	var ready=false
	for n in 25:
		if s.actor=="hero1" and target.guard:ready=true;break
		if not await wait_act():return false
		var ev=s.act("defend",s.actor)
		if not ev.ok:return false
		ui.handle_turn(ev)
	if not ready or not await wait_act():return false
	var old=target.hp;var mp=u.mp
	var hud=ui.stage.get_node("BattleHUD")
	if not click("法术") or not click(str(sk.name)+"　·　"+str(sk.cost)+" 法力") or hud.chosen!=id:return false
	var hit=s.act(id,target.id)
	if not hit.ok or u.mp!=mp-sk.cost:return false
	ui.handle_turn(hit)
	var direct=hit.events.filter(func(z):return z.kind=="damage" and z.skill==id and z.get("phase")!="tick")
	if direct.size()!=1 or direct[0].rank!=12 or direct[0].source_body!=u.source_appearance or direct[0].target_body!=target.source_appearance:return false
	var ticks=[]
	if id==M51.TIGER:
		var st=Support.state(target,id)
		if st.is_empty() or st.rank!=12:return false
		var power=int(st.power)
		ticks=hit.events.filter(func(z):return z.kind=="damage" and z.skill==id and z.get("phase")=="tick")
		for n in 64:
			if ticks.size()==3:break
			if not await wait_act():return false
			var ev=s.act("defend",s.actor)
			if not ev.ok:return false
			ticks.append_array(ev.events.filter(func(z):return z.kind=="damage" and z.skill==id and z.get("phase")=="tick"));ui.handle_turn(ev)
		if ticks.size()!=3 or not ticks.all(func(z):return z.rank==12 and z.amount==power and z.source_body==u.source_appearance and z.target_body==target.source_appearance) or not Support.state(target,id).is_empty():printerr("TIGER_TICKS ",ticks);return false
	var total=int(direct[0].amount)
	for v in ticks:total+=int(v.amount)
	if int(old-target.hp)!=total:return false
	evidence[id]={"first":direct,"tick":ticks,"true_hp":[old,target.hp],"mp":[mp,u.mp]}
	return await return_noaward(before)
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME").simplify_path();var sid=0;var resume="--resume-earned" in OS.get_cmdline_user_args()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--school="):sid=int(a.trim_prefix("--school="))
	if not ck(sid in [1,2,4,6] and home.get_file().begins_with("kx-reward-tiger-host-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(home+"/") and FileAccess.file_exists(SLOT)==resume,"actual private isolated slot"):done();return
	var test_rules={"level_xp":1,"reward_gold":2000}
	if sid==4:test_rules.guard_factor=.2
	var settings=FileAccess.open("user://rules.local.json",FileAccess.WRITE);settings.store_string(JSON.stringify(test_rules));settings.close()
	if resume:
		if not ck(await start_host() and int(ui.profile.created_role.school_id)==sid and int(ui.profile.level)>=185 and int(ui.profile.wins)>=4 and click("本门修习"),"prior legally earned private cold test save"):done();return
	else:
		ui=load("res://app/main.tscn").instantiate();root.add_child(ui);var until=Time.get_ticks_msec()+150000
		while ui.scan_result.is_empty() and Time.get_ticks_msec()<until:await process_frame
		if not ck(ui.scan_result.get("ok",false) and click("创建人物 · 选择原生幻兽"),"actual source startup"):done();return
		var frm=form(ui.body);frm.school_buttons[sid].pressed.emit();frm.body_buttons[0].pressed.emit();frm.name_input.text="本门实练";frm.name_input.text_changed.emit("本门实练")
		if not ck(click("冒险开局") and click("核对创建信息") and click("确认新建并保存") and ui.profile.level==13,"actual formal character"):done();return
		for n in 4:
			if not ck(await earn(),"earned ordinary battle "+str(n+1)):done();return
		if not ck(ui.profile.level==193 and ui.profile.gold==8000 and click("本门修习"),"actual earned source silver"):done();return
	var pg=support_page();var store=pg.model.store_key();var pre=["100001"] if sid==1 else ["200022","200640"] if sid==2 else ["400028"] if sid==4 else ["600008","600005"]
	for id in pre:
		if int(disk().profile.get(store,{}).get("known",{}).get(id,0))>0:continue
		if not ck(study_label(pg,id,"治疗系" if id=="200022" else str(pg.model.rows[id].name)),"actual prior "+id):done();return
	var ids=M51.IDS.filter(func(k):return M51.FACT[k].sid==sid)
	for id in ids:
		if not ck(pg.tabs.has(id) and pg.tabs[id].icon!=null,"actual native icon "+id):done();return
		var count=int(disk().profile.get(store,{}).get("known",{}).get(id,0))
		for rk in range(count+1,13):
			if not ck(buy_grade(pg,id,rk,sid),"actual paid tier "+id+"/"+str(rk)):done();return
			if rk==1 or rk==2:
				var f=FileAccess.open("user://m51-"+id+"-rank-"+str(rk)+".json",FileAccess.WRITE);f.store_buffer(FileAccess.get_file_as_bytes(SLOT));f.close()
	if sid==1:
		# Fresh path also acquires actual prior M49 money passive, so test
		# same ticket verifies the two independent rewards concurrently.
		if not disk().profile[store].known.has("100007"):
			if not ck(study_label(pg,"100007",str(pg.model.rows["100007"].name)),"actual money prior"):done();return
		var n=int(disk().profile[store].known.get("100709",0))
		for rk in range(n+1,13):
			if not ck(buy_grade(pg,"100709",rk,sid),"actual money "+str(rk)):done();return
	if not ck(click("返回探索") and await reload_host(),"all actual paid grades cold persisted"):done();return
	evidence.learned=disk().profile[store].known;evidence.isolated=test_rules
	if sid==4:
		for id in ids:
			if not ck(await zen_real(id),"actual legal source combat "+id):done();return
	else:
		if not ck(await actual_reward(sid,ids[0]),"actual ordinary victory and one current rank reward"):done();return
	done()
