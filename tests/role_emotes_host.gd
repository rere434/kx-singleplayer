extends "res://tests/adventure_first_pet.gd"
var proofs={}
func finish():
	if is_instance_valid(ui):ui.free()
	print("ROLE_EMOTES ",JSON.stringify({"passed":passed,"failures":failures,"source_rows":proofs}));quit(0 if failures.is_empty() else 1)
func key(w):
	var e=InputEventKey.new();e.pressed=true;e.keycode=KEY_D;e.alt_pressed=true;w._unhandled_key_input(e)
func run():
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED;root.size=Vector2i(1280,760)
	var home=OS.get_environment("HOME")
	if not ck(home.get_file().begins_with("kx-role-emote-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT),"separate test account"):finish();return
	if not ck(await new_adventure(),"true named character created in bamboo"):finish();return
	var w=ui.world_view;var hud=w.get_node("ExplorationHUD");var panel=hud.get_node_or_null("EmoteControl")
	if not ck(panel!=null and w._actor.unit_id=="player_0001" and w.emote_catalog.hotkey and panel.rows.size()==15 and panel.launcher.get_meta("original_control","")=="Chat_FaceBtn","native chat button and all 15 Act.ini entries; original Alt+D in world"):finish();return
	var until_save=Time.get_ticks_msec()+15000
	while not disk().profile.has("local_person_achievements") and Time.get_ticks_msec()<until_save:await process_frame
	var hash_=FileAccess.get_sha256(SLOT);key(w);if not ck(panel.win.visible,"field Alt+D opens the original action panel"):finish();return
	for code in panel.rows:if not ck(panel.rows[code].disabled,"no sibling motion for 0001 "+str(code)):finish();return
	var here=w._cell;panel.hover(190)
	if not ck(panel.preview.texture!=null and panel.caption.text.contains("缺"),"native seven-frame source portrait first frame is not a substitute for unavailable skeleton"):finish();return
	key(w);w.leader_next();if not ck(not panel.win.visible and w._actor.unit_id=="player_0003" and w.actor_hand(w._actor.unit_id)=="","switch actual map-controlled male without generating item or changing save"):finish();return
	var codes=[1,160,190,200,210,220,230];panel.launcher.pressed.emit()
	for code in panel.rows:
		if not ck((not panel.rows[code].disabled)==(code in codes),"exact available row "+str(code)):finish();return
	for code in codes:
		if not panel.win.visible:panel.launcher.pressed.emit()
		panel.rows[code].pressed.emit()
		var a=w._actor;var t=w.emote_receipt
		if not ck(not panel.win.visible and a.action=="emote:000:"+str(code) and t.src=="c3/0003/000/%03d.c3"%code and t.frames>1,"real map actor in exact original clip "+str(code)):finish();return
		var before=a._parts[0].posed.duplicate()
		a.inspect_frame(int(t.frames/2));var mid=a._parts[0].posed
		var gap=0.;for i in before.size():gap=maxf(gap,before[i].distance_to(mid[i]))
		if not ck(gap>.03 and w._cell==here and w._feet==w._xy(here),"genuinely deformed vertices but unchanged world position for "+str(code)):finish();return
		proofs[str(code)]={"frames":t.frames,"max_vertex_delta":gap}
	var ended=Time.get_ticks_msec()+14000
	while w.emote_ms>0 and Time.get_ticks_msec()<ended:await process_frame
	print("EMOTE_END ",JSON.stringify({"remaining":w.emote_ms,"actual_action":w._actor.action,"save_unchanged":FileAccess.get_sha256(SLOT)==hash_}));if not ck(w.emote_ms==0 and w._actor.action=="idle" and FileAccess.get_sha256(SLOT)==hash_,"one native clip completes, returns to actual idle, no network/save payment"):finish();return
	panel.launcher.pressed.emit();panel.rows[1].pressed.emit()
	for d in w.DIRS:
		if w._valid(here+d) and w._can_step(here,here+d):
			if not ck(w.move_to_cell(here+d,false,true) and w.emote_ms==0,"legitimate movement immediately cancels dance"):finish();return
			break
	while not w._route.is_empty():await process_frame
	if not ck(w._cell!=here and w._actor.action in ["idle","walk"],"actual role walked rather than playing over its motion"):finish();return
	if not ck(click("进入斗法") and ui.screen=="battle" and ui.stage.get_node_or_null("BattleHUD")!=null and not is_instance_valid(ui.body.get_node_or_null("EmoteControl")),"world action panel not present in actual combat"):finish();return
	finish()
