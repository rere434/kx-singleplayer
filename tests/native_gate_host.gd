extends "res://tests/captured_individuals.gd"
const Gate=preload("res://world/native_gate.gd")
var genuine=""
var trace=[]
func finish()->void:
	if is_instance_valid(ui):ui.free()
	print("NATIVE_GATE_HOST ",JSON.stringify({"checks":passed+failures.size(),"errors":failures,"trail":trace,"evidence":measures}));quit(0 if failures.is_empty() else 1)
func stable(p:Dictionary)->String:return JSON.stringify(JSON.parse_string(JSON.stringify(p)))
func walk(w)->bool:
	var n=0
	while w.state().steps_left>0 and n<260:
		w._process(.12);n+=1
	await process_frame;return w.state().steps_left==0
func guide(w,id:String,route:String)->bool:
	w.open_poi_view();var d=w._poi_dialog;var until=Time.get_ticks_msec()+60000
	while not d._loaded and Time.get_ticks_msec()<until:await process_frame
	for i in range(1,d._domain.item_count):
		if d._domain.get_item_metadata(i)!=id:continue
		d._domain.select(i);d._domain.item_selected.emit(i)
		for j in d._detail.size():
			if d._detail[j].record!=route:continue
			d._list.select(j);d._list.item_selected.emit(j)
			return true
	return false
func put(path:String,body:String)->void:
	# Only the disposable input created by the Python harness.
	var f=FileAccess.open(path,FileAccess.WRITE);f.store_string(body);f.close()
func run()->void:
	root.size=Vector2i(1280,760)
	var home=OS.get_environment("KX_TAMING_TMP")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):external=arg.trim_prefix("--asset-root=")
		if arg.begins_with("--real-root="):genuine=arg.trim_prefix("--real-root=")
	if not ck(home.get_file().begins_with("kx-taming-") and external==home.path_join("client") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT),"fresh temporary local role and private fixture input"):finish();return
	var true_index=Gate.new()
	if not ck(true_index.read_tables(genuine),"bool strict source tables in genuine input"):finish();return
	var native=[]
	var pair_count=0;var have=0;var ids=true_index.reader.ids()
	for d in true_index.maps:
		if true_index.maps[d] in ids:have+=1
	for k in true_index.proof.routes:
		var route=true_index.proof.proof(k);if not route.ok:continue
		var f=true_index.maps.get(route.source_domain,"");var t=true_index.maps.get(route.dest_domain,"")
		if f in ids and t in ids:pair_count+=1
		native.append([k,route.destination_record,f,t,str(route.source_cell),str(route.dest_cell),f in ids,t in ids])
	measures={"genuine_maps":ids,"local_domains":have,"bridge_directions":pair_count,"proven_anchors":native}
	ck(pair_count==0 and native.size()==2,"actual original source missing both DMAPs; no fictional passage")
	if not ck(await launch_new() and ui.select_world_map("qxfixture_a"),"actual local role in clearly synthetic tiny map extension"):finish();return
	var w=ui.world_view;var role=ui.profile.duplicate(true)
	if not ck(await guide(w,"91000001","91000001-0") and w._poi_dialog._gate.visible and not w._poi_dialog._gate.disabled,"real O workflow finds fixture source anchor and enables preflight"):finish();return
	w._poi_dialog._gate.pressed.emit()
	if not ck(not w._poi_dialog.visible and not w._prepared_gate.is_empty() and not w.use_source_gate() and w.state().map=="qxfixture_a","preflight actual terrain + path from real character; no remote R"):finish();return
	if not ck(await walk(w) and w.state().cell==[1,1],"walk along actual DMAP to recorded source cell"):finish();return
	var before=FileAccess.get_file_as_string(SLOT);var state=w.save_state();var lock=ProjectSettings.globalize_path(SLOT)+".writing"
	if not ck(DirAccess.make_dir_absolute(lock)==OK and not w.use_source_gate() and w.save_state()==state and ui.profile==role and FileAccess.get_file_as_string(SLOT)==before,"atomic file guard: refuse route before changing map/domain/XP/item"):finish();return
	DirAccess.remove_absolute(lock)
	var gate_file=external.path_join("ini/Chgmap.ini");var text=FileAccess.get_file_as_string(gate_file)
	put(gate_file,text.replace("91000002 1 5","91000002 1 6"))
	if not ck(not w.use_source_gate() and w.save_state()==state and FileAccess.get_file_as_string(SLOT)==before and not w._poi_dialog._loaded,"re-read source at R; edited endpoint cannot use previous proof"):finish();return
	put(gate_file,text)
	if not ck(await guide(w,"91000001","91000001-0"),"recertify source after its original fixture rows restored"):finish();return
	w._poi_dialog._gate.pressed.emit()
	var landed=w.use_source_gate()
	if not ck(landed and w.state().map=="qxfixture_b" and w.state().cell==[1,5] and w.state().known_travel_domain=="91000002","R first saves, then lands at recorded cell in noncentral component: "+str([landed,w._travel_issue,w._prepared_gate,w._poi_dialog.visible,w.save_state(), ui.log_text, w._travel_key, w._merchant_open()])):finish();return
	trace.append(w.save_state())
	var dest=disk()
	if not ck(dest.world.map=="qxfixture_b" and dest.world.logical_arrival=="91000002" and int(dest.world.cell[0])==1 and int(dest.world.cell[1])==5 and stable(dest.profile)==stable(role) and stable(ui.profile)==stable(role) and not w.use_source_gate(),"exact target saved; no rewards or repeated automatic bounce"):finish();return
	if not ck(await reload_host(),"fresh host reopened actual role and slot"):finish();return
	w=ui.world_view
	if not ck(w.state().map=="qxfixture_b" and w.state().cell==[1,5] and w.state().known_travel_domain=="91000002" and w._reachable==24 and w.is_reachable_cell(Vector2i(2,5)) and not w.is_reachable_cell(Vector2i(6,2)),"restore same real domain and landing-connected region, not old center"):finish();return
	# Even on shared terrain the alias cannot receive a transfer from the arrived original domain.
	if not ck(await guide(w,"91000003","91000003-0") and w._poi_dialog._gate.disabled and not w.prepare_source_gate("91000003","91000003-0"),"same DMAP alias is never the arrived instance"):finish();return
	w._poi_dialog.hide()
	var bm=w.save_state();var corrupt=bm.duplicate(true);corrupt.logical_arrival="91000001"
	ck(not w.restore_state(corrupt) and w.save_state()==bm,"inconsistent saved domain rejected without moving")
	if not ck(await guide(w,"91000002","91000002-0") and not w._poi_dialog._gate.disabled,"known arrived domain can select real paired return"):finish();return
	w._poi_dialog._gate.pressed.emit()
	if not ck(w.use_source_gate() and w.state().map=="qxfixture_a" and w.state().cell==[1,1] and w.state().known_travel_domain=="91000001","explicit R return lands exact original source"):finish();return
	trace.append(w.save_state())
	ck(disk().world.logical_arrival=="91000001" and stable(disk().profile)==stable(role),"return also persists before switching, neither stage nor reward changed")
	if not ck(await reload_host() and ui.world_view.state().cell==[1,1] and ui.world_view.state().known_travel_domain=="91000001","second cold reload exact original starting domain"):finish();return
	ck(stable(ui.profile)==stable(role) and stable(disk().profile)==stable(role),"profile invariant across both transitions and reloads");finish()
