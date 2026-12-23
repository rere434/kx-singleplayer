extends "res://tests/school_healing_ranks_host.gd"
const Extra=preload("res://game/school_control_followups.gd")
const Seal=preload("res://game/school_control.gd")
const Sleep=preload("res://game/trio_branch_lessons.gd")
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("CONTROL_FOLLOWUPS_HOST ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence}));quit(0 if failures.is_empty() else 1)
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME").simplify_path();var sid=0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--school="):sid=int(a.trim_prefix("--school="))
	if not ck(sid in [3,4] and h.get_file().begins_with("kx-control-followups-host-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(h+"/") and not FileAccess.file_exists(SLOT),"isolated real new named slot"):done();return
	var f=FileAccess.open("user://rules.local.json",FileAccess.WRITE);f.store_string('{"level_xp":1,"reward_gold":2000}');f.close()
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui);var t=Time.get_ticks_msec()+150000
	while ui.scan_result.is_empty() and Time.get_ticks_msec()<t:await process_frame
	if not ck(ui.scan_result.get("ok",false) and click("创建人物 · 选择原生幻兽"),"actual original startup"):done();return
	var frm=form(ui.body);frm.school_buttons[sid].pressed.emit();frm.body_buttons[0].pressed.emit();frm.name_input.text="续术真修";frm.name_input.text_changed.emit("续术真修")
	if not ck(click("冒险开局") and click("核对创建信息") and click("确认新建并保存") and ui.profile.level==13,"actual formal character"):done();return
	for i in 2:
		if not ck(await earn(),"ordinary actual earned victory "+str(i+1)):done();return
	if not ck(ui.profile.level==103 and ui.profile.gold==4000 and click("本门修习"),"actual ordinary earned level and silver"):done();return
	var pg=support_page();var ids=Extra.COURSE_IDS[sid]
	if not ck(pg!=null and ids.all(func(id):return pg.tabs.has(id) and pg.tabs[id].icon!=null) and click(str(pg.model.rows[ids[0]].name)) and pg.btn.disabled,"original source icons, exact root initially blocked"):done();return
	for id in (["300526","300027","300028"] if sid==3 else ["400028","400027"])+ids:
		if not ck(study_label(pg,id,str(pg.model.rows[id].name)),"actual individually paid "+id):done();return
	var p=disk().profile
	if not ck(click("返回探索") and await reload_host(),"cold actual learned formal save"):done();return
	for id in ids:
		ui.home();var before=FileAccess.get_file_as_bytes(SLOT)
		if not ck(await fresh_arena(),"real original three opponents and bodies "+id):done();return
		var s=ui.sim;var u=s.units.hero1;var v=s.units.enemy2;var sk=s._skill(id)
		if not ck(v.get("original_monster_target",false) and id in u.skills and v.id in s.targets(id),"actually living original wild target and learned legal command"):done();return
		var hud=ui.stage.get_node("BattleHUD")
		if not ck(click("法术") and click(str(sk.name)+"　·　"+str(sk.cost)+" 法力") and hud.chosen==id,"actual original ability button selected"):done();return
		var before_hp=v.hp;var before_mp=u.mp;var result=s.act(id,v.id)
		if not ck(result.ok and u.mp==before_mp-sk.cost and result.events[0].source_route==sk.route_proof and result.events[0].rank==1,"actual single original skill selected, source route and exact mana"):done();return
		ui.handle_turn(result)
		if sid==3:
			var kind=str(sk.kind);var initial=result.events.filter(func(x):return x.kind==kind and x.skill==id)
			if not ck(initial.size()==1 and initial[0].target==v.id and initial[0].amount==sk.turns and initial[0].chance_pct==100 and initial[0].active_skill==id and v.hp==before_hp,"actual wild control only one target, no direct fake damage"):done();return
			var receipts=[];var t_end=Time.get_ticks_msec()+170000
			for e in result.events:
				if e.skill==id and e.kind in ["skip","confusion_attack","resist"]:receipts.append(e)
			while s.result=="" and Time.get_ticks_msec()<t_end and (int(v.get("shura_sleep",0))>0 if kind=="sleep" else not Seal.state(v,id).is_empty()):
				if not await wait_act():break
				var next=s.act("defend",s.actor)
				if not next.ok:break
				for e in next.events:
					if e.skill==id and e.kind in ["skip","confusion_attack","resist"]:receipts.append(e)
				ui.handle_turn(next)
			# Natural resistance/escape may occur. Never force RNG in real host
			# or demand specific number of skips after a true early escape.
			ck(not receipts.is_empty() and (int(v.get("shura_sleep",0))==0 if kind=="sleep" else Seal.state(v,id).is_empty()),"real consumed control turns or actual early escape, current state cleared")
			evidence[id]={"mp":sk.cost,"initial":initial[0],"actual_turns":receipts,"body":v.source_appearance}
		else:
			var hit=result.events.filter(func(x):return x.kind=="damage" and x.skill==id)
			if not ck(hit.size()==1 and hit[0].target==v.id and hit[0].amount==before_hp-v.hp and not hit[0].condition_met and hit[0].effective_damage_pct==110. and hit[0].bonus_pct==0,"actual ordinary base strike, no false condition in formal party"):done();return
			evidence[id]={"mp":sk.cost,"actual_loss":before_hp-v.hp,"body":v.source_appearance,"event":hit[0]}
		if not ck(await return_noaward(before),"actual arena no-award preserves formal save"):done();return
	evidence.level=p.level;evidence.silver=p.gold;evidence.wins=p.wins;evidence.isolated={"level_xp":1,"reward_gold":2000};done()
