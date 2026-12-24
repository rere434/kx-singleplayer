extends "res://tests/pet_relief_host.gd"
const R=preload("res://quests/fieldlog/route.gd")
var lock=""
var reached=[]
func finish()->void:
	if is_instance_valid(ui):ui.free()
	print("FIELDLOG_HOST ",JSON.stringify({"checks":passed+failures.size(),"errors":failures,"evidence":measures,"visits":reached}));quit(0 if failures.is_empty() else 1)
func book_ui():
	return ui.world_view.get_node_or_null("SouthgateSurvey")
func hike()->bool:
	var w=ui.world_view;var n=0
	while ui.screen=="world" and w.state().steps_left>0 and n<300:
		w._process(.12);n+=1
	await process_frame
	return ui.screen=="battle" or w.state().steps_left==0
func click_primary(g)->bool:
	g.refresh();if g.primary.disabled or not g.primary.is_visible_in_tree():return false
	g.primary.pressed.emit();return true
func swing()->bool:
	if ui.screen!="battle" or not click("自动 / 手动"):return false
	var i=0
	while ui.sim.result=="" and i<350:ui.auto_t.timeout.emit();i+=1;await process_frame
	return ui.sim.result=="win"
func quest_battle(g)->bool:
	g.open();if not click_primary(g):return false
	return await hike() and ui.screen=="battle"
func run()->void:
	root.size=Vector2i(1280,760)
	var home=OS.get_environment("KX_TAMING_TMP")
	if not ck(home.get_file().begins_with("kx-taming-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT),"isolated new slot"):finish();return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):external=arg.trim_prefix("--asset-root=")
	if not ck(await launch_new(),"create an actual named character from login"):finish();return
	await process_frame;await process_frame
	var g=book_ui()
	if not ck(g!=null and not g.toggle.visible and R.phase(ui.profile)==0,"new character has no free survey or bypassed prerequisites"):finish();return
	if not ck(click("接取四境传笺") and click("前往委托坐标") and await hike(),"play normal first letter journey"):finish();return
	ui.track_quest_position(ui.world_view.save_state());ui.sync_journey_ui()
	if not ck(click("领取本站报酬") and R.eligible(disk().profile),"earn actual leaf receipt"):finish();return
	g.sync()
	if not ck(g.toggle.visible and g.toggle.text.contains("新委托") and not g.win.visible,"an offer becomes visible, not forced"):finish();return
	g.toggle.pressed.emit();var proof=g.logic.facts
	if not ck(g.win.visible and not proof.is_empty() and g.logic.fresh_guards(),"read original maps, two NPC flags, four models: "+str(g.logic.issue)):finish();return
	measures=proof.duplicate(true);measures.erase("stamp")
	if not ck(proof.guards==[[30,34],[30,40]] and proof.found==117 and proof.total==207 and g.record.text.contains("背景不完整"),"actual map / explicit partial terrain; distinct original positions"):finish();return
	if not ck(proof.types==[["300800","412600"],["100110","401800"]] and click_primary(g) and R.phase(disk().profile)==1,"accepted explicitly, froze four witnessed enemy types"):finish();return
	if not ck(await reload_host() and R.phase(ui.profile)==1,"cold reload retains accepted notebook"):finish();return
	g=book_ui()
	if not ck(await quest_battle(g) and ui.sim.units.enemy1.source_type=="300800" and ui.sim.units.enemy2.source_type=="412600","actual bamboo portal battle actors"):finish();return
	if not ck(click("返回地图") and R.phase(disk().profile)==1 and disk().profile.get(R.KEY).wins.is_empty(),"retreat is not a record"):finish();return
	g=book_ui();if not ck(await quest_battle(g),"re-enter a fresh battle on foot"):finish();return
	var before=ui.profile.duplicate(true);lock=ProjectSettings.globalize_path(SLOT)+".writing"
	if not ck(DirAccess.make_dir_absolute(lock)==OK and await swing(),"normal town-independent ordinary combat won with real actions"):finish();return
	var snap=ui.sim.snapshot();var next=before.duplicate(true);next.claimed.append(snap.battle_id)
	var unrelated=before.duplicate(true);unrelated[R.KEY].first_guard="wrong"
	ck(R.phase(unrelated)==-1,"reject malformed mark")
	ck(not R.bind_win(before,next,"southgate",snap,true) and not R.bind_win(before,next,"bamboo",snap,false),"neither wrong region nor specific/training/custom mode can stamp")
	var fake=snap.duplicate(true)
	for row in fake.units:
		if row.id=="enemy1":row.source_type="401800"
	ck(not R.bind_win(before,next,"bamboo",fake,true),"unmatched real enemy IDs cannot stamp")
	if not ck(ui.profile==before and disk().profile[R.KEY].wins.is_empty() and R.phase(disk().profile)==1 and ui.stage.find_child("RetryOrdinaryReward",true,false)!=null,"disk lock leaves both loot and first stamp unchanged"):finish();return
	DirAccess.remove_absolute(lock);ui.refresh_battle()
	if not ck(R.phase(disk().profile)==2 and int(ui.profile.wins)==int(before.wins)+1 and ui.profile[R.KEY].wins==[snap.battle_id],"normal reward + notebook stamp persist in a single retry"):finish();return
	var patch=FileAccess.open(R.PATCH,FileAccess.WRITE);patch.store_string('{"enabled":false}');patch.close();var alt=before.duplicate(true);alt.claimed.append(snap.battle_id)
	ck(not R.bind_win(before,alt,"bamboo",snap,true) and alt[R.KEY]==before[R.KEY],"live disabled policy pauses stamp without rewriting due XP")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(R.PATCH))
	var got=disk().profile;ui.refresh_battle();ck(disk().profile==got,"refresh cannot count twice")
	if not ck(click("返回地图"),"return from bamboo"):finish();return
	g=book_ui();g.open()
	var ui_policy="user://interaction_policy.local.json";var policy_writer=FileAccess.open(ui_policy,FileAccess.WRITE);policy_writer.store_string('{"confirm_ordinary":true}');policy_writer.close()
	if not ck(click_primary(g) and g.ask.visible and ui.world_view.state().map=="bamboo","no forced travel: confirm separate from walking"):finish();return
	g.ask.canceled.emit();g.ask.hide();ck(R.phase(disk().profile)==2 and ui.world_view.state().map=="bamboo","cancel keeps map and quest")
	DirAccess.remove_absolute(ui_policy)
	if not ck(click_primary(g) and not g.ask.visible,"default explicit ordinary map choice walks without repeat modal"):finish();return
	if not ck(await hike() and ui.world_view.state().map=="southgate" and ui.world_view.has_viewable_source_terrain() and ui.world_view.state().cell==[30,34],"actual South Gate partial terrain, nonzero walk to 10107: "+str(ui.world_view.state())):finish();return
	var w=ui.world_view;reached.append([w.state().map,w.state().cell,w.state().poi_npc_id]);var orig=g.writer
	var forged=w.state().duplicate(true);forged.known_travel_domain="11330";ck(not g.logic.at(ui.profile,forged,0),"same physical but wrong logical domain blocked")
	forged=w.state().duplicate(true);forged.poi_npc_id="10108";ck(not g.logic.at(ui.profile,forged,0),"other guard cannot receive the first proof")
	var hud=w.get_node("ExplorationHUD");hud._refresh()
	if not ck(w.can_talk_source_quest() and hud.talk_button.is_visible_in_tree() and not hud.talk_button.disabled and not w.can_talk_source_quest(false),"first guard onsite enables clickable HUD action without manufacturing an original dialogue"):finish();return
	hud.talk_button.pressed.emit()
	if not ck(g.win.visible,"physically arrived and clicked the first guard’s live talk button"):finish();return
	g.writer=func(_q):return {"ok":false}
	ck(click_primary(g) and R.phase(ui.profile)==2 and R.phase(disk().profile)==2,"failed guard signing stays at stage2");g.writer=orig
	if not ck(click_primary(g) and R.phase(disk().profile)==3,"first real guard signed once"):finish();return
	if not ck(await quest_battle(g) and ui.sim.units.enemy1.source_type=="100110" and ui.sim.units.enemy2.source_type=="401800","second real battle has the two different native species"):finish();return
	var catch_test="--capture-evidence" in OS.get_cmdline_user_args()
	if catch_test:
		if not ck(await wait_for_owner(),"player turn for southgate survey capture"):finish();return
		var br=ui.stage.get_node("BattleHUD").wild_capture
		if not ck(br!=null and "enemy1" in br.sys.choices() and click("捕捉"),"real licensed sea lion and source-style catch control"):finish();return
		var rng=RandomNumberGenerator.new()
		for i in 400:
			rng.seed=i
			if rng.randi_range(0,9999)<br.sys.chance(ui.sim.units.enemy1):br.sys.rng.seed=i;break
		var event=InputEventMouseButton.new();event.button_index=MOUSE_BUTTON_LEFT;event.pressed=true;event.position=ui.stage._chest("enemy1");ui.stage._gui_input(event)
		if not ck(br.response.get("code")=="caught" and not ui.sim.units.has("enemy1") and ui.sim.units.has("enemy2") and R.phase(disk().profile)==3 and int(disk().profile.wins)==1,"physically captured first foe alive; no new victory or notebook entry yet"):finish();return
		var backed=ui.profile.duplicate(true);var c=br.response.pet_id
		var fake_snap=ui.sim.snapshot();fake_snap.result="win"
		for u in fake_snap.units:
			if u.id=="enemy2":u.hp=0
		var prior_snap=fake_snap.duplicate(true);prior_snap.battle_id+="-different"
		var prior=backed.duplicate(true);prior.claimed.append(prior_snap.battle_id)
		ck(not R.bind_win(backed,prior,"southgate",prior_snap,true),"previous fight's same-species real cage cannot attest a different win")
		var wrong=backed.duplicate(true);wrong.capture.cages[c].pet.birth6.acquired.receipt+="x"
		var changed=wrong.duplicate(true);changed.claimed.append(fake_snap.battle_id)
		ck(not R.bind_win(wrong,changed,"southgate",fake_snap,true),"mismatching the pet individual proof fails closed")
		measures.caught_live=disk().profile.capture.cages[c].pet.name
	if not ck(await swing(),"actually won the remainder under ordinary rules"):finish();return
	if catch_test:
		var after=disk().profile;var cages=after.capture.cages.size()
		ui.refresh_battle();ck(int(after.wins)==2 and cages==1 and disk().profile==after and R.phase(after)==4,"one native cage, one victory and one record; refreshing does not pay twice")
	if not ck(R.phase(disk().profile)==4 and ui.profile[R.KEY].wins.size()==2 and ui.profile[R.KEY].wins[0]!=ui.profile[R.KEY].wins[1],"two different persisted battle receipts"):finish();return
	if not ck(click("返回地图") and await reload_host(),"restart with both records before payment"):finish();return
	g=book_ui();g.open();w=ui.world_view
	if not ck(click_primary(g) and await hike() and w.state().cell==[30,40] and w.request_source_quest() and g.win.visible,"walk to 10108, F, restores interactive handoff"):finish();return
	reached.append([w.state().map,w.state().cell,w.state().poi_npc_id])
	var a=disk().profile;var t=int(ui.book.values.level_xp)
	if not ck(click_primary(g) and R.phase(disk().profile)==5,"hand in complete notebook"):finish();return
	var b=disk().profile;ck(int(b.level)*t+int(b.xp)-int(a.level)*t-int(a.xp)==85 and b.inventory==a.inventory and b.gold==a.gold and b.wins==a.wins,"exactly configured 85 character XP, no fake item/silver/win")
	g.primary.pressed.emit();ck(disk().profile==b,"duplicate completion no extraneous reward")
	if not ck(await reload_host() and R.phase(ui.profile)==5 and ui.world_view.state().cell==[30,40],"completed route survives actual restart"):finish();return
	g=book_ui();g.open();ck(g.primary.disabled and not g.talk_here() and disk().profile==b,"after reload no repeated NPC handoff or reward")
	measures.total_wins=b.wins;measures.quest_xp=85;finish()
