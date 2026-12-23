extends "res://tests/adventure_first_pet.gd"
func finish():
	if is_instance_valid(ui):ui.free()
	print("BREAK_COURSE ",JSON.stringify({"passed":passed,"errors":failures,"result":measures}));quit(0 if failures.is_empty() else 1)
func course():
	if not ui.world_view.get_node("ExplorationHUD").drawer.visible:click("地图")
	if not click("破阵演武"):return null
	return ui.world_view.get_node_or_null("ExplorationHUD/BreakCourse")
func settle(w):
	for i in 192:
		if w._route.is_empty():break
		w._process(.1)
func native_delta(a,code):
	a.play_source_action(code);a._apply_frame(0);var first=a._parts[0].posed.duplicate();var biggest=0.
	for frame in range(1,int(a._active.frames)):
		a._apply_frame(frame)
		for j in first.size():biggest=maxf(biggest,first[j].distance_to(a._parts[0].posed[j]))
	a.set_action("idle");return biggest
func opts(v):
	var f=FileAccess.open("user://break_course.local.json",FileAccess.WRITE);f.store_string(JSON.stringify(v));f.close()
func run():
	root.size=Vector2i(1280,760);var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-break-course-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(home+"/") and not FileAccess.file_exists(SLOT),"private test slot"):finish();return
	if not ck(await new_adventure() and choose_map("southgate"),"create real formal role and select southgate"):finish();return
	var x=course()
	if not ck(x!=null and x.phase=="off" and x.message.contains("底图不全"),"partial sample map refused; no synthetic props"):finish();return
	if not ck(choose_map("5topure05-01"),"select original cave"):finish();return
	var before=FileAccess.get_file_as_bytes(SLOT)
	opts({"enabled":false});x=course()
	if not ck(x!=null and x.phase=="off" and x.message.contains("已关闭"),"config opt-out works"):finish();return
	opts({"strikes":2,"unproven_loot":true});x=course()
	if not ck(x.phase=="off" and x.message.contains("配置有误"),"unknown rules refused, no invented loot"):finish();return
	opts({"strikes":2});x=course()
	if not ck(x.phase=="ready" and x.looks==["001","002"] and x.proof.attack==401 and x.proof.interval_ms==2000 and x.button.is_visible_in_tree(),"two genuine bodies and source hit/cooldown, visible real button"):finish();return
	var w=ui.world_view
	for id in ["001","002"]:
		var a=x.prop;var d1=native_delta(a,320);var d2=native_delta(a,330)
		if not ck(d1>1 and d2>1 and a.unit_id=="object_"+id,"original skinned vertices really differ on hit AND smash: "+id):finish();return
		measures[id]={"bones":a._parts[0].bones,"wound_delta":d1,"smash_delta":d2}
		if not ck(not x.in_reach() and x.try_strike() and x.hits==0 and w.state().steps_left>0,"distant click can only walk: "+id):finish();return
		settle(w)
		if not ck(x.in_reach() and x.try_strike() and x.hits==1 and x.prop.action=="source:320" and w._actor.action=="source:401" and not x.try_strike(),"arrive then source hit; immediate duplicate refused: "+id):finish();return
		x._process(.1);x._process(1.05)
		if not ck(x.phase=="ready" and not x.try_strike() and x.hits==1 and w._actor.action=="idle","after wound original two-second interval still enforced: "+id):finish();return
		x._process(1.);if not ck(x.try_strike() and x.phase=="breaking" and x.prop.action=="source:330","final hit plays actual full smash: "+id):finish();return
		x._process(3.)
	if not ck(x.phase=="off" and x.ended_n==1 and x.cleared==2 and not is_instance_valid(x.prop) and before==FileAccess.get_file_as_bytes(SLOT),"two-stage clear is visible, no rewards, quest or slot mutation"):finish();return
	x=course();if not ck(x.phase=="ready" and choose_map("bamboo") and x.phase=="off" and not is_instance_valid(x.prop),"map transition removes practice and leaves old gate intact"):finish();return
	if not ck(await reload_host() and not FileAccess.get_file_as_bytes(SLOT).is_empty() and ui.world_view.get_node("ExplorationHUD/BreakCourse").phase=="off","cold load does not respawn an unearned drop"):finish();return
	finish()
