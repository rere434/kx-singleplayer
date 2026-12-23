extends "res://tests/adventure_first_pet.gd"
const Q=preload("res://quests/glowcat/quest.gd")
const Follow=preload("res://quests/glowcat/followup.gd")
const XP=preload("res://game/experience_progression.gd")
func finish():
	if is_instance_valid(ui):ui.free()
	print("GLOWCAT_HANDOFF_FIXTURE "+JSON.stringify({"passed":passed,"errors":failures,"actual":measures,"authored_desert_only":true,"verified_original_desert":false}));quit(0 if failures.is_empty() else 1)
func host():return ui.world_view.find_child("QuestJournalHost",true,false).glowcat
func walk()->bool:
	for i in 4000:
		if ui.world_view.state().steps_left==0:return true
		ui.world_view._process(.05)
	return false
func press_f():
	var e=InputEventKey.new();e.keycode=KEY_F;e.pressed=true;ui.world_view._unhandled_key_input(e)
func open_ready():
	var g=host();g.open()
	var end=Time.get_ticks_msec()+45000
	while g.follow!=null and g.follow.readiness=="checking" and Time.get_ticks_msec()<end:
		g.follow.step(512);g.refresh();await process_frame
	return g
func run():
	root.size=Vector2i(1280,800)
	var h=OS.get_environment("HOME")
	if not ck(h.get_file().begins_with("kx-glowcat-fixture-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and FileAccess.file_exists(SLOT),"new isolated fixture save from naturally earned M45A bottle"):finish();return
	if not ck(await start_host(),"cold actual earned source curve save in real cave with authored green desert fixture"):finish();return
	var g=await open_ready()
	if not ck(g.follow!=null and g.follow.readiness=="ready" and g.q.state(ui.profile).phase==2 and g.follow.maps["10089"].terrain.phase=="ready" and g.follow.maps["2080"].terrain.phase=="ready" and not g.follow.gate.proof.proof("10089-0").ok,"both real source cave and explicitly authored desert fixture decoded; local link not native gate: "+str(g.follow.why)):finish();return
	# Route to local cave station, then explicitly click transfer. Disk lock test.
	var b=disk().profile;var gold=b.gold;var wins=b.wins;var level=b.level;var xp=b.xp
	g.go.pressed.emit()
	if not ck(walk() and g.follow.at_station(ui.world_view,ui.profile),"actual cave walk to chosen visible local station"):finish();return
	g=await open_ready()
	if not ck(not g.action.disabled and g.action.text.contains("非原门"),"explicit local route confirmation only, not claimed original gate"):finish();return
	var lock=FileAccess.open(SLOT+".next",FileAccess.WRITE);lock.store_string("test lock");lock.close()
	g.action.pressed.emit()
	ck(ui.world_view.state().map==Q.PHYSICAL and disk().profile[Q.KEY].bag[Q.ITEM]==1,"locked transfer no map move or item loss")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SLOT+".next"))
	g.action.pressed.emit()
	if not ck(ui.world_view.state().map==Follow.DESERT and ui.world_view.state().known_travel_domain==Follow.D and disk().world.logical_arrival=="2080" and disk().profile[Q.KEY].bag[Q.ITEM]==1,"actual map install of AUTHORED desert, exact admitted logical 2080 saved, still holds bottle"):finish();return
	# Real route + F at configured original NPC coordinates, on the authored terrain ONLY.
	for phase in range(5):
		g=await open_ready()
		var s=g.follow.status(ui.profile)
		if not ck(s.ok and s.phase==phase and s.blocked=="","followup phase "+str(phase)+": "+str(s)):finish();return
		if phase==2:
			g.go.pressed.emit()
			if not ck(walk() and g.follow.at_station(ui.world_view,ui.profile),"authored desert walk back to local route station"):finish();return
			g=await open_ready();g.action.pressed.emit()
			if not ck(ui.world_view.state().map==Q.PHYSICAL and ui.world_view.state().known_travel_domain==Q.MAP,"actual original cave return stored at legitimate visible point"):finish();return
			g=await open_ready()
		if not ck(g.action.disabled and not g.go.disabled,"cannot remotely confirm original NPC "+str(phase)):finish();return
		g.go.pressed.emit()
		if not ck(walk() and ui.world_view.can_talk_source_quest(),"physical path to source NPC "+str(phase)):finish();return
		press_f()
		if not ck(g.win.visible and not g.action.disabled and g.contacted,"actual F contact and explicit commit "+str(phase)):finish();return
		var before=disk().profile;var amount=int(g.follow.records[["3551","3552","3553"][floori(phase*.5)]].prize) if phase in [0,2,4] else 0
		var expected=XP.preview(before,"hero",int(before.level),int(before.xp),amount,100,250)
		if phase==0:
			lock=FileAccess.open(SLOT+".next",FileAccess.WRITE);lock.store_string("test lock");lock.close()
			g.action.pressed.emit();ck(disk().profile==before,"locked turnin preserves one bottle and XP")
			DirAccess.remove_absolute(ProjectSettings.globalize_path(SLOT+".next"))
		g.action.pressed.emit()
		var v=disk().profile
		if not ck(v[Follow.KEY].phase==phase+1 and v[Q.KEY].phase==3 and v[Q.KEY].bag.is_empty() and int(v.level)==expected.level and int(v.xp)==expected.xp and v.gold==gold and v.wins==wins,"only exact original local XP/receipt sequence "+str(phase)):finish();return
		if phase==1 and not ck(v[Follow.KEY].bag.size()==1 and v[Follow.KEY].bag.get("2011202")==1,"explicit genuine next acceptance gets exactly one original garment"):finish();return
		if phase!=1 and not ck(v[Follow.KEY].bag.is_empty(),"actual turnover or oral message never grants extra item"):finish();return
		g.action.pressed.emit()
		ck(disk().profile[Follow.KEY].phase==phase+1,"stale repeat ignored "+str(phase))
		g.win.hide()
		if phase==1:
			if not ck(await reload_host() and ui.world_view.state().known_travel_domain=="2080" and disk().profile[Follow.KEY].bag.get("2011202")==1,"fixture cold resume with original garment, alias not switched"):finish();return
	g=await open_ready()
	if not ck(g.follow.status(ui.profile).done and g.action.disabled and g.go.disabled and disk().profile[Follow.KEY].receipts.size()==3,"done, no repeat"):finish();return
	measures={"start_level":level,"start_xp":xp,"final_level":ui.profile.level,"final_xp":ui.profile.xp,"receipts":disk().profile[Follow.KEY].receipts,"original_cave_map":true,"authored_desert":true,"ordinary_wins":wins,"silver":gold}
	finish()
