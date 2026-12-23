extends "res://tests/captured_individuals.gd"
const Trip=preload("res://game/local_travel.gd")
const Patrol=preload("res://game/local_patrol.gd")
var trail=[]
func stable(p:Dictionary)->String:return JSON.stringify(JSON.parse_string(JSON.stringify(p)))
func ck(ok:bool,detail:String)->bool:
	if ok:print("TRIP_PASS ",detail)
	return super.ck(ok,detail)
func finish()->void:
	if is_instance_valid(ui):ui.free()
	print("LOCAL_TRAVEL_HOST ",JSON.stringify({"checks":passed+failures.size(),"errors":failures,"itinerary":trail,"evidence":measures}));quit(0 if failures.is_empty() else 1)
func trip():return ui.world_view.get_node_or_null("ExplorationHUD/LocalTravel")
func ready()->bool:
	await process_frame
	var t=trip();if t==null:return false
	var till=Time.get_ticks_msec()+25000
	while t.busy and Time.get_ticks_msec()<till:await process_frame
	t.refresh();return t.station.x>=0 and t.switch_button.is_visible_in_tree()
func walk(w)->bool:
	var n=0
	while w.state().steps_left>0 and n<350:w._process(.12);n+=1
	await process_frame;return w.state().steps_left==0
func open_station()->bool:
	var t=trip();t.refresh()
	if t.switch_button.disabled:return false
	t.switch_button.pressed.emit()
	return is_instance_valid(t.modal) and t.modal.visible
func choose(id:String)->bool:
	var t=trip()
	if not t.option_buttons.has(id) or t.option_buttons[id].disabled:return false
	t.option_buttons[id].pressed.emit()
	return t.selected==id and not t.confirm.disabled
func go(id:String)->bool:
	var t=trip()
	if not choose(id):return false
	var before=stable(ui.profile);var foot=t.list_proofs[id].station
	t.confirm.pressed.emit()
	if ui.world_view._current_id!=id or ui.world_view._cell!=foot or not await ready():return false
	var r=disk()
	trail.append({"map":id,"cell":r.world.cell,"coverage":[ui.world_view._ready_count,ui.world_view._ref_count],"station":str(trip().station),"entry":str(ui.world_view._entry)})
	return not t.modal.visible and stable(r.profile)==before and r.world.map==id and Vector2i(int(r.world.cell[0]),int(r.world.cell[1]))==foot and not r.world.has("logical_arrival") and ui.world_view._arrival_domain=="" and trip()._at_station()
func run()->void:
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED;root.size=Vector2i(1280,760)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):external=arg.trim_prefix("--asset-root=")
	var home=OS.get_environment("KX_TAMING_TMP")
	if not ck(home.get_file().begins_with("kx-taming-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT),"isolated new save"):finish();return
	var q=Trip.new()
	if not ck(q.setup(external,""),"actual source index"):finish();return
	for id in Trip.ORDER:
		var row=q.inspect(id)
		ck(row.ok,"source map station site and visible outbound / return legs "+id+" "+str(row.get("reason","")))
		if row.ok:measures[id]={"cell":str(row.station),"out":row.forward.size(),"back":row.reverse.size(),"present":row.present,"total":row.total}
	ck(not q.inspect("fixture").ok and not q.inspect("centercity03").ok,"no synthetic practice or absent city station")
	var old=q.cfg.bamboo.dmap;q.cfg.bamboo.dmap="0".repeat(64)
	ck(not q.inspect("bamboo").ok,"wrong layout proof rejected");q.cfg.bamboo.dmap=old
	if not ck(await launch_new() and await ready(),"actual formal source character"):finish();return
	var t=trip();var w=ui.world_view;var p0=w.save_state();var before=FileAccess.get_file_as_string(SLOT)
	ck(t.station==Vector2i(24,18) and not Patrol.clear_site(w,t.station,[]) and not Trip.nearby(t.station,Vector2i(19,24)) and not Trip.nearby(t.station,Vector2i(23,25)),"travel reserved from patrol and trial sites")
	t.open_here();t.pick("5topure05-01");t.commit()
	ck(w.save_state()==p0 and FileAccess.get_file_as_string(SLOT)==before and t.modal==null,"remote request cannot open/commit")
	w._travel_key="native-pending";t.interact()
	ck(w.save_state()==p0 and w._route.is_empty(),"does not override native gate");w._travel_key=""
	t.switch_button.pressed.emit()
	ck(w._route_end==t.station and not w._route_manual and w._current_id=="bamboo" and FileAccess.get_file_as_string(SLOT)==before,"first click only moves normally")
	if not ck(await walk(w) and t._at_station() and open_station(),"actual walk then manual open"):finish();return
	var remain=w.save_state();var profile0=stable(ui.profile)
	if not ck(choose("5topure05-01") and w.save_state()==remain and FileAccess.get_file_as_string(SLOT)==before,"select never writes"):finish();return
	t.close();t.commit()
	ck(w.save_state()==remain and FileAccess.get_file_as_string(SLOT)==before,"cancel prevents stale commit")
	if not ck(open_station() and choose("5topure05-01"),"reopen"):finish();return
	var lock=ProjectSettings.globalize_path(SLOT)+".writing"
	if not ck(DirAccess.make_dir_absolute(lock)==OK,"disposable write lock"):finish();return
	t.confirm.pressed.emit();ck(w.save_state()==remain and FileAccess.get_file_as_string(SLOT)==before and stable(ui.profile)==profile0,"failed write keeps source and exact old disk")
	DirAccess.remove_absolute(lock)
	if not ck(open_station() and await go("5topure05-01"),"confirmed actual bamboo to cave"):finish();return
	ck(w._entry==Vector2i(45,41) and w._spawn==Vector2i(46,46),"canonical cave encounter/spawn preserved")
	var mark=w.save_state();t.confirm.pressed.emit();ck(w.save_state()==mark,"stale callback cannot switch again")
	if not ck(await reload_host() and await ready() and ui.world_view.save_state()==mark and trip()._at_station(),"cold arrival exact return station"):finish();return
	if not ck(open_station() and await go("bamboo"),"cave return"):finish();return
	for id in ["southgate","hou-pk01"]:
		if not ck(open_station() and choose(id),"select real partial scene "+id):finish();return
		ck(trip().choice.text.contains("仍缺"),"explicit partial warning "+id)
		if not ck(await go(id),"transit to partial verified ground "+id):finish();return
		if not ck(open_station() and await go("bamboo"),"return from "+id):finish();return
	root.size=Vector2i(900,570);await process_frame;await process_frame;trip().refresh()
	ck(open_station() and trip().modal.size.x<900 and trip().modal.size.y<570,"compact viewport modal fits")
	trip().close();ck(stable(ui.profile)==profile0 and stable(disk().profile)==profile0,"profile unchanged across all transitions");finish()
