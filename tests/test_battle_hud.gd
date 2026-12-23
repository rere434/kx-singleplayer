extends SceneTree
# Real Godot Control picking via Viewport.push_input; no rendering or audio inference.
var checks:Dictionary={}
var ui
func _initialize():call_deferred("_run")
func ck(label:String,test:bool):
	checks[label]=test
	if not test:printerr("BATTLE_HUD_FAIL ",label)
	return test
func finish():
	if is_instance_valid(ui):ui.free()
	print("BATTLE_HUD ",JSON.stringify(checks));quit(0 if not false in checks.values() else 1)
func hover(where:Vector2):
	var mv=InputEventMouseMotion.new();mv.position=where;mv.global_position=where;root.push_input(mv,true)
func tap(where:Vector2):
	hover(where)
	for down in [true,false]:
		var ev=InputEventMouseButton.new();ev.position=where;ev.global_position=where;ev.button_index=MOUSE_BUTTON_LEFT;ev.pressed=down;root.push_input(ev,true)
func tap_button(b:Button):
	if not is_instance_valid(b) or not b.is_visible_in_tree() or b.disabled:return false
	tap(b.get_global_transform_with_canvas()*(b.size*.5));return true
func _run():
	var h=OS.get_environment("HOME").simplify_path()
	if not ck("isolated",h.get_file().begins_with("kx-hud-") and ProjectSettings.globalize_path("user://").simplify_path().begins_with(h+"/") and not FileAccess.file_exists("user://slot-01.json")):finish();return
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	for dims in [Vector2i(890,570),Vector2i(1280,760)]:
		root.size=dims
		ui=load("res://app/main.tscn").instantiate();root.add_child(ui);ui.start_training();ui.enter_battle();await process_frame;await process_frame
		var sim=ui.sim;var arena=ui.stage;var hud=arena.get_node("BattleHUD");var k=str(dims.x)+"/"
		var left=arena.get_global_transform_with_canvas().origin
		var bounds=Rect2(left,arena.size);var p0=hud.skills_btn.get_global_rect()
		ck(k+"within narrow or wide arena",bounds.encloses(p0) and bounds.encloses(hud.leave_btn.get_global_rect()))
		ck(k+"no resource labels fake nothing",hud.ext_count==0 and hud.fallback_bg.visible)
		for i in 8:
			if sim.actor=="hero1":break
			if str(sim.actor).begins_with("enemy"):ui.advance_auto()
			else:tap_button(hud.buttons["防御"])
			ui.auto_t.stop()
			await create_timer(.46).timeout
		ck(k+"actors receive guard via mouse",sim.actor=="hero1")
		tap_button(hud.skills_btn);await process_frame
		if not ck(k+"spells click through real viewport",hud.modes=="magic" and hud.choice_box.is_visible_in_tree()):finish();return
		var b:Button
		for child in hud.menu.get_children():
			if child is Button and str(child.get_meta("skill_id",""))=="760023":b=child;break
		if not ck(k+"skill exists in menu",is_instance_valid(b)):finish();return
		tap_button(b);await process_frame
		ck(k+"aim level",hud.modes=="aim" and hud.chosen=="760023" and arena.legal.has("enemy1"))
		var mp=int(sim.units.hero1.mp);var hp=int(sim.units.enemy1.hp)
		tap(arena.get_global_transform_with_canvas()*arena._chest("hero2"))
		ck(k+"ally click rejected",sim.units.hero1.mp==mp and sim.units.enemy1.hp==hp and hud.chosen=="760023")
		var esc=InputEventKey.new();esc.pressed=true;esc.keycode=KEY_ESCAPE;root.push_input(esc,true)
		ck(k+"actual Esc cancels",hud.modes=="order" and arena.legal.is_empty() and sim.units.hero1.mp==mp)
		tap_button(hud.skills_btn);await process_frame
		for child in hud.menu.get_children():
			if child is Button and str(child.get_meta("skill_id",""))=="760023":tap_button(child);break
		await process_frame
		var ring:Vector2=arena.get_global_transform_with_canvas()*(arena._foot("enemy1")+Vector2(arena._height("enemy1")*.34,1))
		hover(ring);await process_frame
		ck(k+"hovered ring identifies actual eligible unit",arena.hover_target=="enemy1")
		tap(ring if dims.x==890 else arena.get_global_transform_with_canvas()*arena._chest("enemy1"));await process_frame
		ck(k+"actual viewport delivers skill on ring or torso",sim.units.hero1.mp<mp and sim.units.enemy1.hp<hp and hud.cast_lock)
		ck(k+"reticle clears after actual cast",arena.hover_target=="")
		ck(k+"execution hides orders",not hud.sidebar.is_visible_in_tree() and not hud.choice_box.is_visible_in_tree())
		tap_button(hud.leave_btn);await process_frame
		ck(k+"actual return",ui.screen=="world")
		ui.free();ui=null;await process_frame
	finish()
