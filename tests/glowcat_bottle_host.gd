extends "res://tests/adventure_first_pet.gd"
const Q=preload("res://quests/glowcat/quest.gd")
const XP=preload("res://game/experience_progression.gd")
const Story=preload("res://game/story_contract.gd")
func finish():
	if is_instance_valid(ui):ui.free()
	print("GLOWCAT_BOTTLE "+JSON.stringify({"passed":passed,"errors":failures,"actual":measures}));quit(0 if failures.is_empty() else 1)
func journal():return ui.world_view.find_child("QuestJournalHost",true,false)
func walk()->bool:
	for i in 1400:
		if ui.world_view.state().steps_left==0:return true
		ui.world_view._process(.05)
	return false
func f_key():
	var e=InputEventKey.new();e.keycode=KEY_F;e.pressed=true;ui.world_view._unhandled_key_input(e)
func run():
	root.size=Vector2i(1280,800)
	var home=OS.get_environment("HOME")
	if not ck(home.get_file().begins_with("kx-glowcat-bottle-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT),"fresh formal isolated save"):finish();return
	var f=FileAccess.open("user://rules.local.json",FileAccess.WRITE);f.store_string('{"initial_xp_curve":"interpreted_source","source_xp_numerator":1,"source_xp_denominator":20}');f.close()
	if not ck(await new_adventure() and ui.profile.has(XP.KEY) and not ui.profile.has(Story.KEY) and not ui.profile.has(Q.KEY),"actual fresh original adventure, no materials or injected predecessor"):finish();return
	if not ck(pick_map(Q.PHYSICAL),"actual original cave with terrain and NPCs"):finish();return
	var j=journal();var g=j.glowcat
	g.open()
	if not ck(not g.q.facts.is_empty() and g.q.status(ui.profile).blocked.contains("3550") and g.action.disabled and g.go.disabled and not ui.profile.has(Q.KEY),"actual original source admission; no free bottle or skipping previous paid quests: "+g.q.error):finish();return
	g.win.hide()
	for i in 6:
		j.open_story_journal()
		var p=j.story_page;var s=j.story.status(ui.profile)
		if not ck(s.ok and s.stage==i and p.visible and p.act.disabled and not p.nav.disabled,"actual original paid story stage "+str(i)):finish();return
		p.nav.pressed.emit()
		if not ck(walk() and ui.world_view.can_talk_source_quest(),"walk to exact original predecessor NPC "+str(i)):finish();return
		f_key()
		if not ck(p.visible and not p.act.disabled,"F and confirm previous story "+str(i)):finish();return
		p.act.pressed.emit()
		if not ck(disk().profile[Story.KEY].stage==i+1,"durable original predecessor receipt "+str(i)):finish();return
		p.hide()
	var base=disk().profile
	if not ck(base[Story.KEY].receipts.size()==3 and g.q.predecessor(base) and not base.has(Q.KEY),"natural 3550 completion only now allows 3551"):finish();return
	j.overview.open();j.overview.hide();g.open()
	if not ck(g.win.visible and not g.go.disabled and g.action.disabled and g.q.facts.row.prequest=="3550","actual notebook still cannot accept remotely even after predecessor"):finish();return
	g.go.pressed.emit()
	if not ck(walk() and ui.world_view.can_talk_source_quest() and not disk().profile.has(Q.KEY),"actual original strong robber contact path; navigation doesn't accept"):finish();return
	f_key()
	if not ck(g.win.visible and g.contacted and not g.action.disabled,"actual F opens chosen 3551 at original robber"):finish();return
	var lock=FileAccess.open(SLOT+".next",FileAccess.WRITE);lock.store_string("test lock");lock.close()
	g.action.pressed.emit()
	ck(not disk().profile.has(Q.KEY) and not ui.profile.has(Q.KEY),"acceptance write lock no free task or materials")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SLOT+".next"))
	g.action.pressed.emit()
	if not ck(disk().profile[Q.KEY].phase==1 and disk().profile[Q.KEY].bag.is_empty() and g.action.disabled,"true source acceptance, no free bottle or XP"):finish();return
	g.go.pressed.emit()
	if not ck(walk() and g.q.at_target(ui.world_view.state()),"walk to genuine original cat-site from 3556 evidence"):finish();return
	g.open()
	if not ck(not g.action.disabled and (g.q.facts.native or g.q.src.face!=null),"actual original cat portrait, not fabricated model; no original bottle sprite sample"):finish();return
	g.action.pressed.emit()
	if not ck(ui.screen=="battle" and not ui.hunt_session.is_empty() and ui.sim.units.enemy1.source_type==Q.TYPE and ui.sim.units.enemy2.source_type==Q.TYPE and ((g.q.facts.native and ui.sim.units.enemy1.source_appearance=="monster_468" and ui.stage.loaded.enemy1) or (not g.q.facts.native and ui.sim.units.enemy1.source_appearance=="face_468" and ui.stage.get_meta("hunt_portrait",null)!=null)) and ui.stage.get_node("BattleHUD").wild_capture==null,"actual isolated 3551 battle with both original cat identities/portrait"):finish();return
	ui.stage.get_node("BattleHUD").leave_btn.pressed.emit()
	if not ck(ui.screen=="world" and disk().profile[Q.KEY].phase==1 and disk().profile[Q.KEY].wins==0 and disk().profile[Q.KEY].bag.is_empty(),"abandon cannot grant bottle or ordinary reward"):finish();return
	g=journal().glowcat;g.open();g.go.pressed.emit()
	if not ck(walk(),"resume actual hunt path after abandon"):finish();return
	g.open();g.action.pressed.emit()
	if not ck(ui.screen=="battle","start true second hunt, no synthetic HP or result"):finish();return
	lock=FileAccess.open(SLOT+".next",FileAccess.WRITE);lock.store_string("test lock");lock.close()
	if not ck(await auto_win(),"genuine task win through actual combat UI"):finish();return
	if not ck(disk().profile[Q.KEY].phase==1 and ui.profile[Q.KEY].bag.is_empty(),"locked winner has no bottle yet"):finish();return
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SLOT+".next"))
	var retry=ui.stage.get_node("BattleHUD").ftr.get_node_or_null("RetryHuntReceipt")
	if not ck(retry!=null and retry.visible,"actual retry for original quest receipt"):finish();return
	retry.pressed.emit()
	var after=disk().profile
	if not ck(after[Q.KEY].phase==2 and after[Q.KEY].bag[Q.ITEM]==1 and after[Q.KEY].wins==1 and after.wins==base.wins and after.gold==base.gold and after.level==base.level and after.xp==base.xp and after.pets==base.pets and after.inventory==base.inventory,"one true original quest bottle, no ordinary win, no XP, no fabricated followup item"):finish();return
	ui.refresh_battle();ck(disk().profile[Q.KEY].bag[Q.ITEM]==1,"refresh cannot duplicate")
	ui.stage.get_node("BattleHUD").leave_btn.pressed.emit()
	if not ck(await reload_host(),"cold resume genuine original cave after bottle earned"):finish();return
	g=journal().glowcat;g.open()
	var s=g.q.status(ui.profile)
	if not ck(s.ok and s.phase==2 and s.bag[Q.ITEM]==1 and g.go.disabled and g.action.disabled and g.text.text.contains("金镶玉") and not ui.profile.has("native_handoff_v1"),"saved bottle persists, missing original destination still locked and no false 3552 completion"):finish();return
	measures={"predecessor_receipts":3,"native_curve":ui.profile.has(XP.KEY),"actual_kills":2,"original_item":Q.ITEM,"original_cat_template":"23847","cat_native_model":g.q.facts.native,"bottle_count":s.bag[Q.ITEM],"actual_xp_unchanged":after.xp,"actual_level":after.level,"ordinary_wins":after.wins,"followup_reward":false}
	finish()
