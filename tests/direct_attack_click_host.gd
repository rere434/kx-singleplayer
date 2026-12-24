extends "res://tests/school_healing_ranks_host.gd"
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("DIRECT_ATTACK_FIELD ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence,"slot":ProjectSettings.globalize_path(SLOT)}));quit(0 if failures.is_empty() else 1)
func send_at(p:Vector2,mode:int,down:bool,modified:=false):
	var v=ui.stage.get_global_transform_with_canvas()*p;var e
	if mode==0:e=InputEventMouseMotion.new()
	else:
		e=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=mode==1
	e.position=v;e.global_position=v;e.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0;e.ctrl_pressed=modified
	root.push_input(e,true)
func input_ready()->bool:
	var until=Time.get_ticks_msec()+10000
	while Time.get_ticks_msec()<until:
		ui.auto_t.stop()
		if not ui.battle_presentation_blocked() and not ui.stage.get_node("BattleHUD").cast_lock:return true
		await process_frame
	return false
func choose_map(key:String)->bool:
	if not ui.map_picker.is_visible_in_tree():click("地图")
	if not pick_map(key):return false
	if ui.world_view.get_node("ExplorationHUD").drawer.visible:click("×")
	return ui.world_view.state().map==key
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME")
	if not ck(h.get_file().begins_with("kx-native-click-play-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and FileAccess.file_exists(SLOT),"isolated genuine role nonempty save"):done();return
	var base=disk().profile
	if not ck(base.created_role.name=="双轮" and base.wins==3 and not base.claimed.is_empty() and await start_host(),"source real three-win role without granted purchases or heroes"):done();return
	if not ck(choose_map("southgate") and click("进入斗法") and ui.screen=="battle" and not ui.training and not ui.field_previous.is_empty(),"genuine wild gate battle, not fixture/training"):done();return
	var s=ui.sim
	if not ck(await drive_to("hero1") and await input_ready(),"normal legal manual hero turn"):done();return
	var h1=ui.stage.get_node("BattleHUD");var d=ui.stage.get_node("DirectAttackClick");var cap=h1.wild_capture;var tug=ui.stage.get_node("CaptureTug")
	if not ck(h1.modes=="order" and d.active() and "enemy1" in s.targets("attack") and "enemy1" in cap.sys.choices() and tug.available(),"order and original catch candidate coexist"):evidence={"mode":h1.modes,"active":d.active(),"actor":s.actor,"capture":cap.sys.choices(),"cmd":s.targets("attack")};done();return
	await process_frame;await process_frame
	var p=ui.stage._chest("enemy1");if not ck(ui.stage._target_at(p)=="enemy1","actual capsule under chest on the real viewport"):done();return
	var u=s.units.enemy1;var hp=u.hp;var ticket=s.battle_id;var owner=s.actor;var state=cap.sys.rng.state;var issued=tug.issue;var sh=FileAccess.get_sha256(SLOT)
	send_at(p,0,false);send_at(p,1,true)
	if not ck(tug.held=="enemy1" and d.held.get("id")=="enemy1" and u.hp==hp and s.actor==owner and d.confirmed==0,"press alone neither attacks nor captures"):done();return
	send_at(p+Vector2(23,1),0,true);send_at(p+Vector2(23,1),-1,false)
	if not ck(tug.held=="" and d.held.is_empty() and u.hp==hp and s.actor==owner and cap.sys.rng.state==state,"horizontal drag cancels without either operation"):done();return
	send_at(p,0,false);send_at(p,1,true);send_at(p,-1,false,true)
	if not ck(u.hp==hp and s.actor==owner and tug.issue==issued and d.confirmed==0,"modified release never becomes an ordinary attack"):done();return
	send_at(p,0,false);send_at(p,1,true);send_at(p,-1,false);ui.auto_t.stop()
	if not ck(d.confirmed==1 and s.actor!=owner and tug.issue==issued and cap.sys.rng.state==state and is_same(u,s.units.get("enemy1")) and FileAccess.get_sha256(SLOT)==sh,"same live enemy's normal click spends exactly one regular turn and never rolls capture"):evidence={"actor":s.actor,"cmd":h1.chosen,"mode":h1.modes,"confirmed":d.confirmed,"held":tug.held,"hp":[hp,u.hp],"message":s.last_message};done();return
	if not ck(s.last_message.contains(str(u.name)) and (u.hp<hp or s.last_message.contains("闪避")),"normal attack resolver reports the selected real target; actual hit or legitimate dodge"):evidence={"hp":[hp,u.hp],"message":s.last_message};done();return
	var msg=s.last_message;var after=u.hp
	send_at(p,-1,false);if not ck(d.confirmed==1 and tug.issue==issued,"second release cannot consume a turn again"):done();return
	var until=Time.get_ticks_msec()+180000;var count=0
	while s.result=="" and Time.get_ticks_msec()<until and count<300:
		if not await wait_act():break
		var e=s.auto_step();if not e.ok:break
		ui.handle_turn(e);ui.auto_t.stop();count+=1
	var q=disk().profile
	if not ck(s.result=="win" and q.wins==base.wins+1 and q.gold>base.gold and q.claimed.count(ticket)==1 and q.get("capture",{}).get("cages",{})==base.get("capture",{}).get("cages",{}),"one ordinary settlement; no fabricated catch or additional award"):done();return
	evidence={"first":owner,"id":"enemy1","name":u.name,"before":hp,"after":after,"event":msg,"ticket":ticket,"wins":[base.wins,q.wins],"gold":[base.gold,q.gold],"tug_issues":tug.issue-issued,"source":"real Godot viewport press and release on a native wild monster"};done()
