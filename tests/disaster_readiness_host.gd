extends "res://tests/yuanying_breeder_joint_host.gd"
const D=preload("res://game/disaster_readiness.gd")
const Source=preload("res://game/disaster_source.gd")
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("DISASTER_READINESS_HOST ",JSON.stringify({"pass":passed,"fail":failures,"evidence":evidence}))
	quit(0 if failures.is_empty() else 1)

func panel():
	for n in ui.body.get_children():
		if n.has_signal("back_requested"):return n
	return null

func prep_panel():
	if not equipment() or not click("元婴") or ui.screen!="yuanying":return null
	var pg=panel()
	if not is_instance_valid(pg):return null
	var b=pg.find_child("OpenDisasterPreparation",true,false)
	if not press(b):return null
	var d=pg.get_node_or_null("DisasterReadinessReport")
	await process_frame
	if not is_instance_valid(d) or d.get_node_or_null("DisasterBeginDisabled")!=null:return null
	return d

func visit_report(expected:int,goals:bool,source_check:bool=false)->bool:
	var raw=FileAccess.get_file_as_bytes(SLOT)
	var dlg=await prep_panel()
	if not ck(dlg!=null and dlg.visible and dlg.eligibility.practice_count==expected and dlg.eligibility.local_ready==goals and not dlg.eligibility.official_levels_met and not dlg.eligibility.can_begin,"local readiness UI with genuine persisted count %d"%expected):return false
	if source_check:
		var begin=dlg.find_child("DisasterBeginDisabled",true,false)
		if not ck(begin!=null and begin.disabled and press(dlg.check_btn) and dlg.result.ok and dlg.result.quest_rows.size()==19 and not dlg.result.startable and dlg.report.text.contains("map/map/taken03.dmap"),"actual report button, original source rows but disabled challenge"):return false
		evidence.append({"maps":dlg.result.maps,"quest_rows":dlg.result.quest_rows.size(),"real_icon":panel().find_child("OpenDisasterPreparation",true,false).icon!=null})
	if not ck(raw==FileAccess.get_file_as_bytes(SLOT),"readiness inspection is read only"):return false
	dlg.get_ok_button().pressed.emit();await process_frame
	return ck(click("返回人物") and click("返回探索"),"leave readiness and return actual map")

func receipt(before:Dictionary,expected:int,kind:String)->bool:
	var after=disk().profile;var r=D.state(after);var base=int(ui.book.values.reward_xp)
	if not ck(r.ok and r.receipts.size()==expected and after.gold==before.gold+int(ui.book.values.reward_gold) and after.wins==before.wins+1,"actual committed ordinary reward with local count "+kind):return false
	var q=Yuan.split(before,ui.sim.snapshot(),base)
	var check=before.duplicate(true);Yuan.apply(check,q,int(ui.book.values.level_xp))
	if not ck(q.ok and q.bound and Compare.same_data(check[Yuan.KEY],after[Yuan.KEY]) and check.xp==after.xp and check.level==after.level,"readiness grants no extra owner or yuan XP "+kind):return false
	evidence.append({"kind":kind,"count":r.receipts.size(),"winner_body":ui.sim.snapshot().yuanying.active,"owner_xp":q.hero,"yuan_xp":q.yuan,"gold":after.gold})
	return true

func run():
	root.size=Vector2i(1280,800)
	var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-disaster-host-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and not FileAccess.file_exists(SLOT),"fresh isolated profile"):done();return
	# Test only: lower Yuan activation and use a durable Yuan so real runtime can
	# reach the end of ordinary + native training. No claim of normal balance or lv130.
	var f=FileAccess.open(Yuan.OVERRIDE,FileAccess.WRITE);f.store_string(JSON.stringify({"unlock_level":13,"initial_level":12,"level_xp":10,"hp":5000,"atk":600,"def":300}));f.close()
	f=FileAccess.open(D.OVERRIDE,FileAccess.WRITE);f.store_string(JSON.stringify({"hero_level":13,"yuan_level":12,"practice_wins":2}));f.close()
	if not ck(await boot() and ui.screen=="creation","real source scene"):done();return
	var frm=form(ui.body)
	if frm==null:done();return
	frm.school_buttons[4].pressed.emit();frm.body_buttons[0].pressed.emit();frm.name_input.text="渡劫研修";frm.name_input.text_changed.emit("渡劫研修")
	if not ck(click("核对创建信息") and click("确认新建并保存") and R.opening_mode(ui.profile)=="adventure","real created role"):done();return
	if not ck(equipment() and click("元婴") and click("凝结元婴"),"actual Yuan activation"):done();return
	var pg=panel();pg.confirm.get_ok_button().pressed.emit();await process_frame
	if not ck(click("返回人物") and click("返回探索") and not ui.profile.has(D.KEY),"creation alone does not fabricate readiness"):done();return
	if not await visit_report(0,false,true):done();return
	# Real victory with character active does not count as active Yuan training.
	var before=ui.profile.duplicate(true)
	if not ck(click("进入斗法") and await actual_win() and ui.sim.snapshot().yuanying.active=="hero","real owner-only victory"):done();return
	if not receipt(before,0,"owner_only"):done();return
	if not ck(not disk().profile.has(D.KEY) and click("返回地图"),"no ledger fabricated for owner alone"):done();return
	before=ui.profile.duplicate(true)
	if not ck(click("进入斗法") and await hero_turn() and click("辅助") and click("元婴参战") and await actual_win() and ui.sim.snapshot().yuanying.active=="yuan","ordinary real Yuan surviving victory"):done();return
	if not receipt(before,1,"yuan_ordinary"):done();return
	var snap=ui.sim.snapshot();var current=ui.profile.duplicate(true);var probe=current.duplicate(true)
	ck(not D.stage_win(current,probe,snap,true,int(ui.book.values.reward_xp)) and Compare.same_data(current,probe),"replay cannot add a practice record")
	if not ck(click("返回地图") and await boot(),"reload actual slot"):done();return
	if not await visit_report(1,false):done();return
	if not ck(choose_cave(),"enter true cave"):done();return
	var gate=await opened_gate()
	if not ck(gate!=null and gate.plan.phase=="ready" and click("走到练功点") and await wait_until(func():return is_instance_valid(gate) and gate.can_start(),45000),"walk to original training point"):done();return
	before=ui.profile.duplicate(true)
	if not ck(press(gate.fight) and ui.screen=="battle" and ui.field_previous.drill and await hero_turn() and click("辅助") and click("元婴参战") and await actual_win() and ui.sim.snapshot().yuanying.active=="yuan","real native-drill Yuan survives"):done();return
	if not receipt(before,2,"native_drill"):done();return
	var won=disk().profile
	if not ck(click("返回地图") and await boot() and Compare.same_data(ui.profile[D.KEY],won[D.KEY]),"cold start keeps both unique practice tickets"):done();return
	if not await visit_report(2,true):done();return
	# With default policy restored and synthetic level-only comparison, both
	# original levels are necessary but cannot establish full cultivation.
	f=FileAccess.open(D.OVERRIDE,FileAccess.WRITE);f.store_string("{}");f.close()
	var original=D.status(ui.profile)
	ck(not original.local_ready and not original.official_levels_met and original.practice_count==2,"default double130 still blocks lower-level test profile")
	var hi=ui.profile.duplicate(true);hi.level=130
	ck(not D.status(hi).official_levels_met,"owner130 alone insufficient")
	hi[Yuan.KEY].level=130
	var full=D.status(hi)
	ck(full.official_levels_met and not full.cultivation_verified and not full.can_begin and full.original_attempt_cap==1,"even both130 do not fabricate cultivation or unlock a fake attempt")
	var bad=ui.profile.duplicate(true);bad[D.KEY].receipts.append(bad[D.KEY].receipts[0])
	var before_bad=bad.duplicate(true)
	ck(not D.state(bad).ok and not D.status(bad).ok and Compare.same_data(bad,before_bad),"corrupt/replayed readiness save retained")
	# Re-open a real battle and abandon: no additional candidate written.
	var raw=FileAccess.get_file_as_bytes(SLOT)
	ck(click("进入斗法") and click("返回地图") and FileAccess.get_file_as_bytes(SLOT)==raw,"abandon does not award practice")
	done()
