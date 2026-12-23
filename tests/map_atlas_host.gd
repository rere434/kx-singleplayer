extends "res://tests/captured_individuals.gd"
# Actual controls, native DMAP, path + F; fake rows below are explicitly negative.
func finish()->void:
	if is_instance_valid(ui):ui.free()
	print("MAP_ATLAS ",JSON.stringify({"checks":passed+failures.size(),"errors":failures,"evidence":measures}));quit(0 if failures.is_empty() else 1)
func use_domain(a,id:String)->bool:
	for i in a.choose.item_count:
		if a.choose.get_item_metadata(i)==id:
			a.choose.select(i);a.choose.item_selected.emit(i);return true
	return false
func mkey(h)->void:
	var e=InputEventKey.new();e.keycode=KEY_M;e.ctrl_pressed=true;e.pressed=true;h._input(e)
func mouse_press(b:Control)->void:
	var pt:Vector2=b.get_global_rect().get_center();var motion=InputEventMouseMotion.new();motion.position=pt;motion.global_position=pt;root.push_input(motion,true)
	for down in [true,false]:
		var ev=InputEventMouseButton.new();ev.position=pt;ev.global_position=pt;ev.button_index=MOUSE_BUTTON_LEFT;ev.pressed=down;ev.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0;root.push_input(ev,true)
	await process_frame
func walk(w)->bool:
	var n=0
	while w.state().steps_left>0 and n<350:w._process(.12);n+=1
	await process_frame;return w.state().steps_left==0
func run()->void:
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED;root.size=Vector2i(1280,760)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):external=arg.trim_prefix("--asset-root=")
	var home=OS.get_environment("KX_TAMING_TMP")
	if not ck(home.get_file().begins_with("kx-taming-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT),"isolated new slot"):finish();return
	if not ck(await launch_new(),"real new role"):finish();return
	await process_frame;await process_frame
	if not ck(ui.select_world_map("southgate"),"real selected southgate using existing map UI callback"):finish();return
	var w=ui.world_view;var h=w.get_node("ExplorationHUD");var a=h.atlas;mkey(h)
	if not ck(w._mini and a.visible and h.drawer.visible and w.has_viewable_source_terrain(),"Ctrl+M opens new atlas and preserves map selector"):finish();return
	if not ck(a.db.domains(w).size()>=2 and a.domain=="" and a.pins.is_empty(),"ambiguous same-terrain domains show no markers until chosen"):finish();return
	if not ck(use_domain(a,"100") and a.db.fresh(),"explicitly choose verified native domain 100"):finish();return
	var x=a.get_node_or_null("Npc10107");var y=a.get_node_or_null("Npc10108")
	if not ck(x!=null and y!=null and not x.get_rect().intersects(y.get_rect()) and a.board.encloses(x.get_rect()) and a.board.encloses(y.get_rect()),"both original guards have separate visible exact-linked labels"):finish();return
	var cid=w._cell;var before=ui.profile.duplicate(true);x.pressed.emit()
	ck(a.current.cell==Vector2i(30,34) and a.coords.text.contains("10107") and w._cell==cid and w._route.is_empty(),"inspect original point without walking or claiming")
	a.auto_button.pressed.emit();a.go.pressed.emit()
	ck(a.go.disabled and w._route.is_empty() and not w.can_talk_source_quest(),"disabled path cannot start or remotely talk")
	a.auto_button.pressed.emit();a.go.pressed.emit();ck(not a.visible and w._cell==cid and not w._route.is_empty() and not w.can_talk_source_quest(),"go starts native collision path, not teleport or remote F")
	if not ck(await walk(w) and w._cell==Vector2i(30,34) and a.nearby(),"arrived in original cell"):finish();return
	h._refresh()
	if not ck(not h.talk_button.disabled and w.request_source_quest() and a.help.visible and a.help.dialog_text.contains("10107"),"onsite F opens only source marker rendezvous, not an invented shop/dialogue"):finish();return
	a.help.hide();ck(ui.profile==before,"map browsing, F, walking do not award, spend or advance quests")
	root.size=Vector2i(900,570);await process_frame;await process_frame;mkey(h)
	if not ck(a.is_visible_in_tree() and (a.get_global_rect().end.x<=900.1 and a.get_global_rect().end.y<=570.1) and a.get_rect().position.y>=h.drawer.get_rect().end.y,"900×570: selector reachable; entire atlas in viewport"):finish();return
	if not ck(a.get_rect().size.x>430 and not a.title.get_rect().intersects(a.auto_button.get_rect()) and not a.go.get_rect().intersects(a.coords.get_rect()) and a.board.encloses(a.get_node("Npc10108").get_rect()),"narrow title, facts, action and green names do not overlap"):finish();return
	await mouse_press(a.get_node("Npc10108"))
	if not ck(a.current.get("id","")=="10108", "real narrow-viewport mouse targets second overlapping-name NPC"):finish();return
	await mouse_press(a.go)
	if not ck(not a.visible and not w._route.is_empty(),"real viewport mouse starts route using footer action"):finish();return
	if not ck(await walk(w) and w._cell==Vector2i(30,40) and a.nearby(),"second guard has distinct exact cell and native route"):finish();return
	measures={"source":w.state().map,"domain":a.domain,"checked":[["10107",30,34],["10108",30,40]],"visible":a.pins.size(),"sizes":[[1280,760],[900,570]],"missing_terrain":w.state().tile_references-w.state().tile_present}
	mkey(h);use_domain(a,"11330")
	ck(a.pins.is_empty() and a.current.is_empty() and not a.nearby() and not w.can_talk_source_quest() and w._poi_npc=="" and not a.get_node_or_null("Npc10108"),"switching original instance never borrows domain 100 NPCs")
	var prev=a.db.flags.get("11330",[]).duplicate();var fake={"domain":"11330","id":"999999","name":"自制负例","cell":Vector2i(8190,8189)};a.db.flags["11330"]=[fake]
	ck(a.db.list(w,"11330").is_empty() and not a.db.current(w,fake),"out of DMAP cell cannot appear or navigate");a.db.flags["11330"]=prev
	if not ck(w._install_map("southgate",Vector2i(30,40),"11330"),"bind world to verified physical terrain + known domain for negative test"):finish();return
	h._refresh();ck(a.db.domains(w)==["11330"] and not use_domain(a,"100") and not w.can_talk_source_quest(),"arrived instance restricts picker and stale coords")
	mkey(h);ck(not w._mini and not h.drawer.visible and not a.visible,"Ctrl+M closes cleanly")
	finish()
