extends "res://tests/adventure_first_pet.gd"
const J=preload("res://world/jump_catalog.gd")
var walked=0
var fights=0
func finish():
	if is_instance_valid(ui):ui.free()
	print("NATIVE_JUMP_HOST "+JSON.stringify({"passed":passed,"errors":failures,"actual":measures}));quit(0 if failures.is_empty() else 1)
func goal(w,cat,far:int=3)->Vector2i:
	for r in range(far,0,-1):
		for d in w.DIRS:
			var p:Vector2i=w._cell+d*r
			if cat.path(w,p).ok:return p
	return Vector2i(-1,-1)
func click_jump(w,p:Vector2i):
	var e=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=true;e.ctrl_pressed=true;e.position=w.size*.5+(w._xy(p)-w._camera)*w._camera_scale()
	w._gui_input(e)
func until_land(w)->bool:
	var end=Time.get_ticks_msec()+18000
	while w.is_jumping() and Time.get_ticks_msec()<end:await process_frame
	return not w.is_jumping() and w.jump_status().get("landed",false)
func record(stem:String,domain:String="")->Dictionary:return {"external":true,"tour":false,"map":stem,"known_travel_domain":domain}
func run():
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED;root.size=Vector2i(1280,760)
	var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-native-jump-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT),"isolated actual new formal character"):finish();return
	if not ck(await new_adventure(),"new character in real bamboo"):finish();return
	var w=ui.world_view;var m=J.new()
	if not ck(m.open(ui.source) and m.gates.size()==2629 and m.ranks.size()==9 and m.events.size()==2,"original jump fields all map domains and nine source ranks, two body events"):finish();return
	if not ck(not m.binding(record("hou-pk01")).ok and m.binding(record("hou-pk01","10305")).allowed and not m.binding(record("hou-pk01","10429")).allowed and m.binding(record("5topure05-01")).allowed,"mixed arena denied without actual domain, known jump0 denied and positive cave permitted"):finish();return
	var plan=m.action(w._actor)
	print("JUMP_ACTION_PLAN ",JSON.stringify(plan))
	if not ck(plan.ok and plan.source=="c3/0001/420/130.c3" and plan.frames==25 and plan.original_curve and plan.sound_ref=="sound/m_jump.wav" and plan.sound_path!="","actual original female body/weapon compatible 130, ActionCtrl curve and exact WAV"):finish();return
	var target=goal(w,m);var origin=w._cell
	if not ck(target.x>=0 and maxi(absi(target.x-origin.x),absi(target.y-origin.y))>=2,"real multi-cell clear source ground path exists"):finish();return
	ui.save() # Ordinary first manual save attaches the existing idle journey scaffold.
	var raw=FileAccess.get_file_as_bytes(SLOT);var old=disk().profile.duplicate(true)
	var previous=w._m.get("missing_prop_cells",[]).duplicate()
	w._m.missing_prop_cells.append(target)
	ck(not m.path(w,target).ok and w._cell==origin,"isolated missing-prop route proof refuses otherwise free grid")
	w._m.missing_prop_cells=previous
	var old_layer=w._m.layers[0].duplicate(true);var patch=w._m.layers[0]
	var q=Vector2i(((w._xy(target)-Vector2(patch.offset))/128.).floor())
	if q.x>=0 and q.y>=0 and q.x<patch.cols and q.y<patch.rows:
		var idx=patch.ids[q.y*int(patch.cols)+q.x]
		if idx!=65535:
			patch.files[idx]=""
			ck(not m.path(w,target).ok,"isolated missing source-ground texture refuses")
	w._m.layers[0]=old_layer
	ck(not w.jump_to_cell(origin) and not w.jump_to_cell(origin+Vector2i(30,0)) and w._cell==origin and not w.is_jumping(),"same/outside/local distance rejected without movement")
	w.manual_walked.connect(func(_p):walked+=1);w.encounter_requested.connect(func():fights+=1)
	click_jump(w,target)
	if not ck(w.is_jumping() and w.state().engaged and w.state().steps_left==1 and w._cell==origin and w.jump_status().source=="c3/0001/420/130.c3" and w.jump_status().sound=="sound/m_jump.wav" and w._jump_audio.stream!=null,"actual Ctrl-left input starts original 130/audio and holds old lattice cell"):finish();return
	ui.save();ui.enter_battle()
	if not ck(ui.screen=="world" and FileAccess.get_file_as_bytes(SLOT)==raw and w.save_state().cell==[origin.x,origin.y] and not w.move_to_cell(target) and not w.switch_map("southgate") and not w.request_source_quest(),"midair save, battle, movement, map changes and interaction refused"):finish();return
	var hero=w._avatar_index;w.leader_next()
	if not ck(w._avatar_index==hero,"midair avatar switch blocked"):finish();return
	var mid_limit=Time.get_ticks_msec()+12000
	while w.is_jumping() and int(w._actor.info().frame)<11 and Time.get_ticks_msec()<mid_limit:await process_frame
	print("JUMP_MID ",w.is_jumping()," ",w._cell," ",w._feet," start ",w._xy(origin)," dest ",w._xy(target)," frame ",w._actor.info().frame," bounds ",w._actor.info().parts[0].min," elapsed ",Time.get_ticks_msec()-w._jump_start_ms)
	if not ck(w.is_jumping() and w._cell==origin and w._feet.distance_to(w._xy(origin))>1.0 and w._feet.distance_to(w._xy(target))>1.0 and w._actor.info().action=="source:130" and w._actor.info().frame>1 and w._actor.info().parts[0].min.y>5.,"actual animated midair body lifted, camera follows ground interpolation, cell uncommitted"):finish();return
	if not ck(await until_land(w) and w._cell==target and w._feet==w._xy(target) and w._actor.action=="idle" and not w.state().engaged and walked==0 and fights==0,"real exact legal landing; no walking trigger or automatic encounter"):finish();return
	ui.save();var saved=disk()
	if not ck(saved.world.cell.map(func(x):return int(x))==[target.x,target.y] and Trial.same_data(saved.profile,old) and saved.world.map=="bamboo","save only genuine landed position, no items/XP/rewards changed"):finish();return
	if not ck(await reload_host() and ui.world_view.state().cell.map(func(x):return int(x))==[target.x,target.y],"cold reload real landed coordinate"):finish();return
	w=ui.world_view;w.leader_next();var male=m.action(w._actor)
	if not ck(male.ok and male.source=="c3/0003/420/130.c3" and male.frames==25 and male.sound_ref=="sound/m_jump.wav","second true original body same native jump event but distinct clip"):finish();return
	var second=goal(w,m,3)
	if not ck(second.x>=0,"second legal ground path"):finish();return
	click_jump(w,second)
	if not ck(w.is_jumping() and w.jump_status().source==male.source,"actual second gender Ctrl-click playback"):finish();return
	mid_limit=Time.get_ticks_msec()+12000
	while w.is_jumping() and int(w._actor.info().frame)<11 and Time.get_ticks_msec()<mid_limit:await process_frame
	print("JUMP_MALE_MID ",w.is_jumping()," ",w._actor.info().frame," ",w._actor.info().parts[0].min)
	if not ck(w._actor.info().frame>1 and w._actor.info().parts[0].min.y>10.,"actual second body genuine lifted frame"):finish();return
	if not ck(await until_land(w) and w._cell==second and w._actor.action=="idle","second body exact landing"):finish();return
	if not ck(choose_map("hou-pk01"),"real arena map selected without proven logical arrival"):finish();return
	w=ui.world_view;var here=w._cell
	ck(not w.jump_to_cell(here+Vector2i(1,0)) and w._cell==here and w.jump_status().message.contains("同地景"),"real ambiguous map cannot jump by guessing a positive instance")
	measures={"female":{"source":plan.source,"frames":plan.frames,"sound":plan.sound_ref,"from":[origin.x,origin.y],"to":[target.x,target.y]},"male":{"source":male.source,"frames":male.frames,"to":[second.x,second.y]},"source_ranks":m.ranks.size(),"map_fields":m.gates.size()}
	finish()
