extends SceneTree
const World=preload("res://world/kx_world.gd")
const Index=preload("res://world/poi_index.gd")
const Proof=preload("res://world/transfer_proof.gd")
const ROUTES="[810-0]\nCellx=1\nCelly=1\nRouteAmount=1\nMapID0=820\nRouteIndex0=0\n[820-0]\nCellx=3\nCelly=3\nRouteAmount=1\nMapID0=810\nRouteIndex0=0\n"
const GATES="810 1 1 0 0 0\n820 3 3 0 0 0\n"
var failed:Array=[]
var passed:=0
func ck(v:bool,msg:String)->void:
	if v:passed+=1
	else:failed.append(msg)
func _initialize()->void:call_deferred("run")
func run()->void:
	var a=OS.get_cmdline_user_args()
	if a.size()<1:quit(2);return
	var w=World.new();w.set_avatar_enabled(false);w.size=Vector2(900,600);root.add_child(w)
	var p=Proof.new();p.read_sources(ROUTES,GATES)
	ck(p.proof("810-0").ok and p.audit.reciprocal_directions==2,"strict reciprocal link")
	p.read_sources(ROUTES,GATES.replace("820 3 3","820 3 2"));ck(not p.proof("810-0").ok,"reject nearly matching coordinates")
	p.read_sources(ROUTES.replace("MapID0=810","MapID0=811"),GATES);ck(not p.proof("810-0").ok,"reject nonreciprocal")
	p.read_sources(ROUTES+"[810-0]\nCellx=1\nCelly=1\n",GATES);ck(not p.proof("810-0").ok,"reject duplicate key")
	p.read_sources(ROUTES,GATES+"820 3 3 2 0 0\n");ck(not p.proof("810-0").ok,"reject ambiguous change record")
	p.read_sources(ROUTES+"[810-2]\nCellx=1\nCelly=1\nRouteAmount=0\n",GATES);ck(not p.proof("810-0").ok,"reject competing original anchor at the exact source gate")
	p.read_sources(ROUTES.replace("RouteIndex0=0","RouteIndex0=0\nMapID1=999"),GATES);ck(not p.proof("810-0").ok,"reject hidden extra link fields beyond advertised count")
	ck(w.setup(a[0],"alpha"),"mount two authored fixtures")
	w._ensure_poi_dialog();var d=w._poi_dialog
	d.db.load_local(a[0]);d._root=a[0];d._loaded=true
	ck(not w.prepare_source_gate("810","810-0"),"host with no progression callback is blocked")
	w.set_travel_gate(func(_map):return true)
	ck(not w.prepare_source_gate("820","810-0"),"wrong logical source")
	ck(not w.use_source_gate() and w.state().map=="alpha","no implicit “nearest” gate")
	ck(w.prepare_source_gate("810","810-0") and w.state().map=="alpha" and not w.use_source_gate(),"walk request itself cannot cross")
	for i in 100:
		if w.state().steps_left==0:break
		w._process(.15)
	ck(w.state().cell==[1,1] and w.state().map=="alpha","first arrives at confirmed exact source cell")
	w.set_travel_gate(func(_map):return false)
	ck(not w.use_source_gate() and w.state().map=="alpha","locked at final moment")
	w.set_travel_gate(func(_map):return true)
	# Only alter this test's own generated tile: never touch the optional actual source tree.
	var own=str(a[0]).path_join("data/source-only.png");var keep=own+".hold";var original=w.save_state()
	if not ck_return(str(a[0]).get_file().begins_with("kx-double-map-") and FileAccess.file_exists(own) and not FileAccess.file_exists(keep),"disposable source-only tile"):w.free();quit(2);return
	ck(DirAccess.rename_absolute(own,keep)==OK,"withhold source-only tile")
	ck(w.has_viewable_source_terrain() and not w.use_source_gate() and w.save_state()==original,"one visible original tile and complete target do not authorize R after source loss")
	d.db.load_local(a[0]);d._root=a[0];d._loaded=true
	ck(not w.prepare_source_gate("810","810-0") and w._travel_issue.contains("来源原地表") and w.save_state()==original,"half-present origin cannot prepare a fresh transfer")
	var f=FileAccess.open(own,FileAccess.WRITE);f.store_string("Invalid source-only tile");f.close()
	d.db.load_local(a[0]);d._root=a[0];d._loaded=true
	ck(not w.prepare_source_gate("810","810-0") and w._travel_issue.contains("来源原地表") and w.save_state()==original,"present but undecodable origin tile cannot cross")
	d.db.load_local(a[0]);d._root=a[0];d._loaded=true
	DirAccess.remove_absolute(own);ck(DirAccess.rename_absolute(keep,own)==OK and w.prepare_source_gate("810","810-0"),"restored exact source and independent complete target admit transfer")
	var ev=InputEventKey.new();ev.keycode=KEY_R;ev.pressed=true;w._unhandled_key_input(ev)
	ck(w.state().map=="beta" and w.state().cell==[3,3],"R lands on exact paired cell")
	ck(not w.use_source_gate(),"does not bounce")
	ck(w.prepare_source_gate("820","820-0") and w.use_source_gate() and w.state().map=="alpha" and w.state().cell==[1,1],"explicit return trip")
	ck(not w.gate_info("810","810-3").ok and not w.prepare_source_gate("810","810-3") and w.state().map=="alpha","destination physical file absent never moves")
	ck(not w.prepare_source_gate("810","810-2"),"preflight immediately rejects blocked destination gate")
	ck(not w.use_source_gate() and w.state().map=="alpha" and w.state().cell==[1,1],"blocked original landing leaves current world untouched")
	# Source tree limits: nothing is posted, downloaded or borrowed to fill a gap.
	if a.size()>1:
		d.db.load_local(a[1]);var avail=w._s.ids()
		var both=0;var exact=[];var sample_reader=preload("res://world/source_reader.gd").new();sample_reader.open(a[1]);avail=sample_reader.ids()
		for k in d.db.travel.routes:
			var q=d.db.travel.proof(k)
			if q.ok:
				exact.append(k)
				if d.db.maps.has(q.source_domain) and d.db.maps.has(q.dest_domain) and avail.has(str(d.db.maps[q.source_domain].physical)) and avail.has(str(d.db.maps[q.dest_domain].physical)):both+=1
		print("WORLD_TRANSFER_AUDIT ",JSON.stringify({"raw":d.db.travel.audit,"fully_proven_records":exact,"two_physical_files":both}))
	w.free();print("WORLD_TRANSFER_TEST ",JSON.stringify({"passed":passed,"failed":failed}));quit(0 if failed.is_empty() else 1)

func ck_return(v:bool,msg:String)->bool:
	ck(v,msg);return v
