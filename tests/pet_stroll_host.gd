extends "res://tests/school_created_host.gd"
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("PET_STROLL ",JSON.stringify({"passed":passed,"failures":failures,"evidence":stations}));quit(0 if failures.is_empty() else 1)
func dist_to_line(point:Vector2,line:Array)->float:
	var hit=INF
	for i in range(1,line.size()):
		if line[i-1].distance_squared_to(line[i])>0.0001:hit=minf(hit,point.distance_to(Geometry2D.get_closest_point_to_segment(point,line[i-1],line[i])))
	return hit
func run():
	var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-stroll-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(home+"/") and not FileAccess.file_exists(SLOT),"isolated new formal save"):done();return
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui)
	var until=Time.get_ticks_msec()+60000
	while ui.scan_result.is_empty() and Time.get_ticks_msec()<until:await process_frame
	if not ck(ui.scan_result.get("ok",false) and click("创建人物 · 选择原生幻兽"),"opens genuine creation on 5670 assets"):done();return
	var f=form(ui.body);f.school_buttons[4].pressed.emit();f.name_input.text="小游";f.name_input.text_changed.emit("小游")
	if not ck(click("体验养宠") and click("核对创建信息") and click("确认新建并保存") and ui.screen=="world","create named school character"):done();return
	var w=ui.world_view;var s=w.get_node_or_null("ExplorationHUD/StrollControl")
	if not ck(s!=null and not s.button.disabled and s.skin_count==4 and s.selected=="" and not is_instance_valid(s.actor),"original four-state stroll button; initially no follower"):done();return
	var source=FileAccess.get_file_as_bytes(SLOT);var before=ui.profile.duplicate(true)
	s.button.pressed.emit()
	if not ck(s.menu.visible and "pet1" in s.choices.values() and "starter" in s.choices.values() and "no-such-id" not in s.choices.values(),"actual button opens owned individual choices, not cages or codex"):done();return
	s.menu.hide()
	if not ck(not s.choose("no-such-id") and not s.choose("starter") and not is_instance_valid(s.actor),"unknown individual and sample missing original starter body do not draw a substitute"):done();return
	if not ck(s.choose("pet1") and s.actor.unit_id=="monster_101" and s.actor.action=="idle" and s.actor.get_parent()==w._plane and s.stroll_state().uid==ui.profile.pets.pet1.birth6.uid,"real owned 200110 uses native 101, own UID, 100/110 skeleton"):done();return
	var first:Vector2=s.actor.position;var start:Vector2i=w._cell;var target=Vector2i(34,20)
	if not ck(w.move_to_cell(target) and w._route.size()>15,"source collision route detours around a wall"):done();return
	var line:Array=[s.actor.position,w._feet]
	for cell in w._route:line.append(w._xy(cell))
	var route_length=w._route.size();var err=0.0;var moving=false;var loops=0;var action_samples={}
	w.set_process(false);s.set_process(false)
	while (not w._route.is_empty() or loops<3) and loops<160:
		w._process(0.18);s._process(0.18);err=maxf(err,dist_to_line(s.actor.position,line));moving=moving or s.actor.action=="walk";action_samples[s.actor.action]=true;loops+=1
	for i in 8:s._process(.18)
	if not ck(w._cell==target and moving and s.actor.action=="idle" and err<0.15 and s.actor.position.distance_to(first)>35.0 and s.actor.position.distance_to(w._feet)>12,"native walk switches to idle and follows the corner line at low FPS without cutting across unwalkable cells"):done();return
	if not ck(FileAccess.get_file_as_bytes(SLOT)==source and ui.profile.pets==before.pets and ui.profile.gold==before.gold and ui.profile.xp==before.xp,"walking/standing changes neither save nor formation, loyalty, experience or silver"):done();return
	var old_actor=s.actor
	if not ck(w.switch_map("southgate"),"valid source map change"):done();return
	s._process(.05)
	if not ck(is_instance_valid(s.actor) and s.actor!=old_actor and s.terrain=="southgate" and s.selected=="pet1" and w._valid(w._inverse(s.actor.position)),"rebuild at a legal cell on target map, no flight across maps"):done();return
	s.button.pressed.emit()
	if not ck(s.selected=="" and not is_instance_valid(s.actor) and not ui.has_meta(s.PREF),"actual recall button clears local choice without touching party"):done();return
	stations.append({"from":str(start),"to":str(target),"route_cells":route_length,"largest_corner_error":err,"model":"monster_101","look_source_id":"200110","observed":action_samples,"original_button_states":s.skin_count})
	done()
