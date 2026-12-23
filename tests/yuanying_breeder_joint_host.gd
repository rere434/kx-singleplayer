extends "res://tests/breeder_drill_host.gd"
## Integrated ordinary/drill receipts, same real character and two progression paths.
const Yuan=preload("res://game/yuan_ying.gd")
var evidence=[]
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("YUAN_BREEDER_JOINT ",JSON.stringify({"pass":passed,"fail":failures,"evidence":evidence}))
	quit(0 if failures.is_empty() else 1)
func hero_turn()->bool:
	var deadline=Time.get_ticks_msec()+45000
	while ui.sim.result=="" and Time.get_ticks_msec()<deadline:
		await process_frame
		var hud_=ui.stage.get_node("BattleHUD")
		if ui.sim.actor=="hero1" and not hud_.cast_lock:return true
		if ui.sim.actor.begins_with("enemy"):ui.auto_t.timeout.emit()
		elif not hud_.cast_lock and not click("防御"):return false
	return false
func actual_win()->bool:
	if not click("自动 / 手动"):return false
	for i in 450:
		if ui.sim.result!="":break
		ui.auto_t.timeout.emit();await process_frame
	return ui.sim.result=="win"
func yuan_award(before:Dictionary,base:int,kind:String)->bool:
	var won=disk().profile;var s=ui.sim.snapshot();var y=s.yuanying
	var parsed=Yuan.split(before,s,base)
	if not ck(parsed.ok and parsed.bound and B.state(won)==B.state(before),"only Yuan split after breeder exit: "+kind):return false
	var expected=before.duplicate(true);Yuan.apply(expected,parsed,int(ui.book.values.level_xp))
	var actual=won[Yuan.KEY]
	evidence.append({"kind":kind,"body":y.active,"hero_gain":parsed.hero,"yuan_gain":parsed.yuan,"yuan_level":actual.level,"yuan_xp":actual.xp,"breeder":B.state(won),"gold":won.gold})
	return ck(won.xp==expected.xp and won.level==expected.level and Compare.same_data(actual,expected[Yuan.KEY]) and won.gold==before.gold+int(ui.book.values.reward_gold) and won.wins==before.wins+1 and won.claimed.count(s.battle_id)==1,"single legal exact split receipt: "+kind)
func run():
	root.size=Vector2i(1280,800)
	var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-yuan-breeder-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and not FileAccess.file_exists(SLOT),"fresh isolated authentic adventure"):done();return
	var cfg=FileAccess.open(Yuan.OVERRIDE,FileAccess.WRITE);cfg.store_string(JSON.stringify({"unlock_level":13,"level_xp":10}));cfg.close()
	if not ck(await boot() and ui.screen=="creation","real source scene reaches character creation"):done();return
	var frm=form(ui.body);if frm==null:done();return
	frm.school_buttons[4].pressed.emit();frm.body_buttons[0].pressed.emit();frm.name_input.text="元婴育师";frm.name_input.text_changed.emit("元婴育师")
	if not ck(click("核对创建信息") and click("确认新建并保存") and R.opening_mode(ui.profile)=="adventure","authentic adventure create"):done();return
	if not ck(equipment() and click("元婴") and ui.screen=="yuanying" and click("凝结元婴"),"activate through original panel"):done();return
	var ypage=ui.body.find_child("*",true,false)
	for n in ui.body.get_children():
		if n.has_signal("back_requested"):ypage=n;break
	if not ck(is_instance_valid(ypage) and ypage.confirm.visible,"actual original skin confirmation"):done();return
	ypage.confirm.get_ok_button().pressed.emit();await process_frame
	if not ck(disk().profile.has(Yuan.KEY) and click("返回人物") and press(ui.body.find_child("BreederOpen",true,false)),"same saved Yuan formal player enters cultivation"):done();return
	var pg=breeder()
	if not ck(pg!=null and press(pg.request) and press(pg.approve) and B.active(ui.profile) and click("返回人物装备") and click("返回探索"),"actual user enters breeder"):done();return
	var before=ui.profile.duplicate(true);var base=int(ui.book.values.reward_xp)
	if not ck(click("进入斗法") and not ui.sim.snapshot().has("yuanying") and await hero_turn() and click("辅助") and not click("元婴参战"),"active breeder cannot choose Yuan on ordinary battle UI"):done();return
	if not ck(await actual_win(),"actual breeder ordinary win"):done();return
	var won=disk().profile
	if not ck(B.state(won).xp==base and won.xp==before.xp and won.level==before.level and Compare.same_data(won[Yuan.KEY],before[Yuan.KEY]) and won.gold==before.gold+72 and int(won.pets.starter.xp)==int(before.pets.starter.xp)+int(ui.book.values.pet_xp),"breeder exactly45, hero and Yuan unchanged; pet XP usual"):done();return
	evidence.append({"kind":"breeder","hero_xp":won.xp,"yuan_xp":won[Yuan.KEY].xp,"breeder":B.state(won),"pet_xp":won.pets.starter.xp})
	if not ck(click("返回地图") and await boot() and B.active(ui.profile) and await wait_until(func():return hud()!=null and hud().breeder_exit.visible,3000) and press(hud().breeder_exit),"real cold persistence and HUD exit"):done();return
	var dialog=ui.world_view.get_node("BreederExitConfirm");dialog.get_ok_button().pressed.emit();await process_frame
	if not ck(not B.active(ui.profile) and B.state(ui.profile).xp==base,"exit retains earned breeder XP"):done();return
	before=ui.profile.duplicate(true)
	if not ck(click("进入斗法") and await hero_turn() and click("辅助") and click("元婴参战") and ui.sim.units.hero1.source_appearance==Yuan.FACE and await actual_win(),"real ordinary combat can choose Yuan after exiting"):done();return
	if not yuan_award(before,base,"normal_after_exit"):done();return
	if not ck(click("返回地图") and choose_cave(),"real cave map reached"):done();return
	var gate=await opened_gate()
	if not ck(gate!=null and gate.plan.phase=="ready" and gate.plan.looks.size()==2 and gate.plan.looks[0]!=gate.plan.looks[1],"native cave and real verified distinct enemies"):done();return
	var cell=gate.plan.site.cell;var pos=[cell.x,cell.y]
	if not ck(click("走到练功点") and await wait_until(func():return is_instance_valid(gate) and gate.can_start() and not gate.fight.disabled,45000) and ui.world_view.state().cell==pos,"walk actual cave to exact legitimate training spot"):done();return
	before=ui.profile.duplicate(true)
	if not ck(press(gate.fight) and ui.screen=="battle" and ui.field_previous.drill and await hero_turn() and click("辅助") and click("元婴参战") and ui.sim.units.hero1.source_appearance==Yuan.FACE,"true native drill also accepts separate Yuan actor"):done();return
	if not ck(await actual_win(),"win in actual cave training"):done();return
	if not yuan_award(before,base,"genuine_cave_drill"):done();return
	# Test opposite stale binding/conflicting mode; no writes.
	var collision=before.duplicate(true);collision[B.KEY].active=true
	var baseline=collision.duplicate(true)
	ck(not ui.growth.claim_reward(collision,ui.sim.snapshot(),true).ok and Compare.same_data(collision,baseline),"simultaneously active receipts refuse entire payout")
	# Old ordinary receipt without Yuan data follows unchanged old character growth.
	var legacy=before.duplicate(true);legacy.erase(Yuan.KEY);legacy.erase(B.KEY)
	var initial=int(legacy.level)*int(ui.book.values.level_xp)+int(legacy.xp)
	var lr=ui.growth.claim_reward(legacy,{"result":"win","battle_id":"fixture-legacy-unbound","units":[]},true)
	ck(lr.ok and not legacy.has(Yuan.KEY) and not legacy.has(B.KEY) and int(legacy.level)*int(ui.book.values.level_xp)+int(legacy.xp)==initial+base,"legacy ordinary full 45 XP unchanged (isolated comparator)")
	done()
