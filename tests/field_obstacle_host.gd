extends "res://tests/school_healing_ranks_host.gd"
const O=preload("res://game/field_obstacle.gd")
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("FIELD_OBSTACLE_HOST ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence,"slot":ProjectSettings.globalize_path(SLOT)}));quit(0 if failures.is_empty() else 1)
func gate()->bool:
	var limit=Time.get_ticks_msec()+25000
	while Time.get_ticks_msec()<limit:
		ui.auto_t.stop()
		if not ui.battle_presentation_blocked() and not ui.stage.get_node("BattleHUD").cast_lock:return true
		await process_frame
	return false
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME")
	if not ck(home.get_file().begins_with("kx-field-obstacle-play-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"private cold clone of actual three-win slot"):done();return
	var original=disk().profile
	if not ck(original.created_role.name=="双轮" and original.wins==3 and original.gold==30 and await start_host(),"normal native host opens real character and source map"):done();return
	ui.home();var before=FileAccess.get_file_as_bytes(SLOT);var normal=ui.sim
	if not ck(click("自选演武 · 无奖励") and ui.screen=="sparring","actual resource desk encounter picker"):done();return
	var f=find_picker(ui.body);var ids=f._ids() if f!=null else []
	if not ck(ids.size()==2 and ids[0]!=ids[1] and click("单格破障演武") and ui.screen=="battle","enter original two-model fight via distinct optional visible button"):evidence={"ids":ids,"screen":ui.screen,"native_hand":str(original.get("singleplayer_right_hand","")),"note":ui.session_notice};done();return
	var s=ui.sim;var r=s.field_obstacle;var amt=int(r.hp);var target=str(r.protected_at_start)
	var hud=ui.stage.get_node("BattleHUD");var btn=hud.ftr.get_node_or_null("StrikeFieldObstacle")
	if not ck(s!=normal and s.battle_id=="" and r.source_type_id=="998" and r.name=="树桩" and r.from_at_start=="hero1" and r.hp==180 and r.source_max==99999 and not r.appearance_verified and ui.stage.loaded.get("enemy1",false) and ui.stage.loaded.get("enemy2",false) and is_instance_valid(btn),"actual native opponents, explicit one-cell local marker, no invented obstacle mesh/HP or settlement ticket"):evidence={"row":r,"ids":ids};done();return
	if not ck(await drive_to("hero1") and await gate() and s.units.hero1.get(O.Counter.MELEE)==true and target not in s.targets("attack") and not btn.disabled and ui.stage.source_state.local_field_obstacle.cell==r.cell,"actual owner's normal melee selector excludes opponent behind the same visible current cell"):done();return
	var foe=s.units[target];var initial_hp=int(foe.hp);var blocked=s.act("attack",target)
	if not ck(not blocked.ok and s.actor=="hero1" and foe.hp==initial_hp and r.hp==amt,"direct stale click cannot damage native actor through obstruction or spend turn"):done();return
	if not ck(await drive_to("hero2") and await gate() and target in s.targets("6100003"),"actual companion original ranged skill legally targets protected opponent"):done();return
	var mp=int(s.units.hero2.mp);var foe_hp=int(foe.hp);var cast=s.act("6100003",target)
	if not ck(cast.ok and s.units.hero2.mp==mp-150 and foe.hp<foe_hp and foe.hp>0 and r.hp==amt,"genuine paid spell crosses the barrier, reduces only real enemy life and MP"):done();return
	ui.handle_turn(cast);ui.auto_t.stop()
	var hp_after=int(foe.hp);var strikes=[]
	for turn in 10:
		if r.hp==0:break
		if not ck(await drive_to("hero1") and await gate() and hud.modes=="order" and not btn.disabled and O.can_strike(s),"actual blocked melee turn offered for hit "+str(turn+1)):done();return
		var old=int(r.hp);var n=int(r.hits);var token=O.token(s);var pos=int(s.pos);btn.pressed.emit();ui.auto_t.stop()
		if not ck(int(r.hp)<old and int(r.hits)==n+1 and (s.pos!=pos or s.actor!="hero1") and r.last.kind=="local_obstacle_strike" and foe.hp==hp_after and not O.strike(s,token).ok,"one real footer click consumes one turn and obstacle durability only"):evidence={"row":r,"actor":s.actor,"mode":hud.modes};done();return
		strikes.append(r.last.duplicate(true))
	if not ck(r.hp==0 and r.hits==strikes.size() and strikes[-1].broken and await drive_to("hero1") and await gate() and target in s.targets("attack") and btn.disabled,"after break actual same opponent is newly exposed, no second break"):done();return
	var v=int(foe.hp);var hit=s.act("attack",target)
	if not ck(hit.ok and hit.events.any(func(e):return e.kind=="damage" and e.target==target) and foe.hp<v,"now ordinary attack hits the previously obstructed original body"):evidence={"events":hit.get("events",[]),"hp":[v,foe.hp]};done();return
	ui.handle_turn(hit);ui.auto_t.stop()
	var limit=Time.get_ticks_msec()+150000;var acts=0
	while s.result=="" and Time.get_ticks_msec()<limit and acts<120:
		if not await gate():break
		var v2=s.auto_step()
		if not v2.ok:break
		ui.handle_turn(v2);acts+=1
	if not ck(s.result in ["win","lose","draw"] and ui.sparring_backup.sim==normal and disk().profile.wins==original.wins and disk().profile.gold==original.gold,"genuine no-reward original-model drill settles without economic receipt"):done();return
	if not ck(click("返回资源台") and ui.screen=="home" and ui.sim==normal and ui.sim.field_obstacle.is_empty() and FileAccess.get_file_as_bytes(SLOT)==before,"returned normal mode, byte-identical cold slot and no leaking barrier"):done();return
	evidence={"actual_native_types":ids,"protected_body":foe.source_appearance,"protected_target":target,"normal_source_id":r.source_type_id,"native_object_token":r.obj,"original_appearance_proven":r.appearance_verified,"cell":r.cell,"initial":amt,"source_max":r.source_max,"spell":"6100003","mp":[mp,mp-150],"spell_hp":[foe_hp,hp_after],"strikes":strikes,"after_break_hp":[v,foe.hp],"end":s.result,"normal_wins":[original.wins,disk().profile.wins],"normal_silver":[original.gold,disk().profile.gold],"unchanged_bytes":true}
	done()
