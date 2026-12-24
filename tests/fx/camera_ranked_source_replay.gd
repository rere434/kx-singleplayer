extends SceneTree
## Actual source EC files and genuinely earned exact-grade action inputs.
## No simulation, altered saves, fabricated phase/variant or gameplay replay.
const Track=preload("res://fx/source_camera_track.gd")
const Arena=preload("res://app/arena.gd")
const HUD=preload("res://app/battle_hud.gd")
const F=preload("res://fx/guard_formation_presentation.gd")
var n=0;var errors=[]
func ck(ok:bool,msg:String):
	n+=1
	if not ok:errors.append(msg);printerr("CAMERA_RANKED_FAIL ",msg)
func _initialize():run.call_deferred()
func read(path:String):
	var f=FileAccess.open(path,FileAccess.READ)
	if not f or f.get_length()>33554432:return null
	return JSON.parse_string(f.get_as_text())
func run():
	var a=OS.get_cmdline_user_args()
	if a.size()!=5 or FileAccess.get_sha256(a[3])!=a[4]:quit(2);return
	var db=Track.new();ck(db.open(a[0]).ok,"actual original CameraTrack/MagicType")
	var selection=read(a[2]);var records=read(a[3])
	if not selection is Dictionary or not selection.get("rows") is Dictionary or not records is Array or records.is_empty():quit(2);return
	var admitted=[]
	for key in selection.rows:
		if not selection.rows[key].get("passive",false):admitted.append(key)
	var audit=db.audit_skill_routes(admitted);ck(audit.exact_rows==admitted.size() and audit.non_null_phase_refs+audit.null_phase_refs==admitted.size()*4 and audit.ready_variant_refs+audit.ambiguous_variant_refs+audit.missing_variant_refs==audit.non_null_phase_refs*2,"every actual admitted active ordinary grade and each four original phase columns audited")
	ck(db.raw_files().size()==30 and db.audit_routes().valid==30,"all 30 actual table-listed EC files")
	ck(not db.lookup("Camera23",1).ok and not db.skill_route("100003",99,0,1).ok and not db.raw_file("ec/unknown.ec").ok and not db.raw_file("../other.ec").ok,"ambiguous variant, wrong rank, arbitrary source file rejected")
	# Use a real paid and accepted cast source, from the independently
	# frozen mechanism receipts. Current action options can be read by
	# production HUD; this test does not create a fake learned profile.
	var snap={};var commands=[];var actual_casts={}
	for row in records:
		if not row is Dictionary or not row.get("snapshot") is Dictionary or not row.get("events") is Array:continue
		for e in row.events:
			if e.get("kind")!="cast" or not F.NAMES.has(str(e.get("skill",""))):continue
			var key=str(e.skill)+":"+str(int(e.rank))
			actual_casts[key]=e
			if snap.is_empty():snap=row.snapshot
			commands.append({"id":str(e.skill),"rank":int(e.rank),"name":F.NAMES[e.skill],"enabled":true,"cost":int(e.amount),"description":"actual prior paid cast receipt"})
	# To exercise the same HUD command path, restrict choices to the first
	# exact learned grade in the actual receipt snapshot, not all source rows.
	if snap.is_empty():quit(2);return
	var initial_grade=int(commands[0].rank);var first=commands.filter(func(q):return q.rank==initial_grade)
	var choices=db.skill_choices(first)
	ck(not choices.is_empty(),"actual prior learned formation rank has original EC columns")
	var allowed=first.map(func(c):return c.id+":"+str(c.rank))
	ck(choices.all(func(c):return c.id+":"+str(c.rank) in allowed),"only actual provided command roots and exact grades in skill preview")
	var picked={}
	for c in choices:
		if not c.ok:continue
		var sample=db.skill_route(c.id,c.rank,c.source_phase,c.source_variant)
		if sample.ok and sample.ms>0 and not sample.frames[0].eye.is_equal_approx(sample.frames.back().eye):
			picked=c;break
	ck(not picked.is_empty(),"at least one real paid actual skill and uniquely bound EC branch")
	if picked.is_empty():quit(1);return
	var r=db.skill_route(picked.id,picked.rank,picked.source_phase,picked.source_variant)
	ck(r.ok and r.path==picked.path and r.rank==picked.rank and r.source_field=="strCameraTrack_"+str(picked.source_phase),"exact original grade/phase/variant selected")
	var wrong=db.skill_choices([{"id":picked.id,"rank":0,"name":"wrong","enabled":true},{"id":picked.id,"rank":89,"name":"wrong","enabled":true},{"id":picked.id,"name":"unverified"}])
	ck(wrong.is_empty(),"no source replay pretending missing/extra rank is actual current skill")
	root.size=Vector2i(1280,760);var ar=Arena.new();root.add_child(ar);ar.size=Vector2(1200,620);ar.set_meta("prepared_fx_cache",a[1]);ar.setup(a[0],{},snap);ar.finish_entry()
	var hud=HUD.new();ar.add_child(hud);hud.setup(a[0]);hud.sync(snap,first,false)
	var before=snap.duplicate(true);var original_source=ar.source_state.duplicate(true);var receipt_sha=FileAccess.get_sha256(a[3])
	hud.open_mode("assist");hud.open_camera_replay()
	var w=hud.camera_replay
	ck(is_instance_valid(w) and w.visible and w.ready_source and w.tmp_scene_count==2,"production HUD replay actual original 6000 two meshes, isolated SubViewport")
	if not is_instance_valid(w) or not w.ready_source:ar.free();quit(1);return
	var chosen=-1;var raw_count=0;var moving=0;var endpoint_moving=0;var paths=[]
	for i in range(w.extra_choices.size()):
		var c=w.extra_choices[i]
		if c.has("raw_file"):
			w.start(i+4)
			ck(w.state.ok and w.state.source_raw_file and w.state.path==c.raw_file and w.spatial.visible,"actual independent visible replay state "+str(c.raw_file))
			if not w.state.ok:continue
			w.pose(0.);var first_pos=w.cam.position;var first_lens=w.cam.fov
			var actual_first=w.state.frames[0]
			ck(first_pos.is_equal_approx(actual_first.eye) and is_equal_approx(first_lens,actual_first.lens),"true original EC first sample at real Camera3D")
			w.pose(float(w.state.ms));var actual_last=w.state.frames.back()
			ck(w.cam.position.is_equal_approx(actual_last.eye) and is_equal_approx(w.cam.fov,actual_last.lens),"true original EC last sample at real Camera3D")
			if not first_pos.is_equal_approx(w.cam.position) or not is_equal_approx(first_lens,w.cam.fov):endpoint_moving+=1
			if w.state.frames.any(func(f):return not f.eye.is_equal_approx(actual_first.eye) or not f.focus.is_equal_approx(actual_first.focus) or not is_equal_approx(f.lens,actual_first.lens)):moving+=1
			raw_count+=1;paths.append(w.state.path)
		elif c==picked:chosen=i+4
	ck(raw_count==30 and paths.size()==db.raw_files().size(),"production replay dispatches all actual independent raw files")
	ck(chosen>=4,"actual learned exact-grade source choice available in production window")
	if chosen>=4:
		w.chooser.select(chosen);w.start(chosen);ck(w.state.ok and w.state.path==picked.path and not w.state.get("source_raw_file",false),"actual learned source association keeps real path/phase separate from raw file")
		ck(w.info.text.contains(w.state.source_field) and w.info.text.contains(str(w.state.source_variant)),"original field and variant disclosed")
		w.pose(0.);var start=w.cam.position;w.pose(float(w.state.ms)*.5);var middle=w.cam.position;w.pose(float(w.state.ms));var last=w.cam.position
		ck(start.is_equal_approx(w.state.frames[0].eye) and last.is_equal_approx(w.state.frames.back().eye),"actual same source-camera route changes at original timestamps")
		picked["ms"]=w.state.ms;picked["samples"]=w.state.frames.size();picked["start_eye"]=[start.x,start.y,start.z];picked["middle_eye"]=[middle.x,middle.y,middle.z];picked["end_eye"]=[last.x,last.y,last.z]
		w.replay();ck(w.state.path==picked.path,"replay exact original current item")
	ck(snap==before and ar.source_state==original_source and FileAccess.get_sha256(a[3])==receipt_sha,"read-only replay leaves actual frozen snapshot and source stage state unchanged")
	w._close();ck(not w.visible and w.pane.render_target_update_mode==SubViewport.UPDATE_DISABLED,"real replay closes/retirement without extra rendering")
	ar.free()
	print("CAMERA_RANKED_SOURCE_REPLAY ",JSON.stringify({"checks":n,"errors":errors,"source_audit":audit,"raw_files":raw_count,"moving_any_sample":moving,"endpoint_moving":endpoint_moving,"actual_paid_skill_route":picked,"scope":"actual source stage/EC and genuine prior paid cast selection, headless Camera3D playback state; not original character positions/gameplay pixels"}))
	quit(0 if errors.is_empty() else 1)
