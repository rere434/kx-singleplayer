extends SceneTree
## Read-only preflight. The request is prepared from existing original quest
## sources, not from commands. No actual profile callback or save writer.
const Reader=preload("res://world/source_reader.gd")
const Terrain=preload("res://world/map_terrain_check.gd")
const Travel=preload("res://game/local_travel.gd")
const Native=preload("res://world/native_gate.gd")
const Labels=preload("res://world/map_labels.gd")
const Link=preload("res://quests/local_routes/desert_story_link.gd")
const City=preload("res://quests/local_routes/city_story_link.gd")
const World=preload("res://world/kx_world.gd")
const Disk=preload("res://app/persistence.gd")
const Role=preload("res://game/role_creation.gd")
const XP=preload("res://game/experience_progression.gd")
const SourceCurve=preload("res://game/experience_curve.gd")
const Journey=preload("res://game/journey.gd")
const Iron=preload("res://game/iron_weapon.gd")
const IDS=["5topure05-01","newdesert","centercity03"]
var source:String
var extra:String
var isolated:String

func _initialize():call_deferred("run")
func read_object(path:String,cap:int)->Dictionary:
	var f=FileAccess.open(path,FileAccess.READ)
	if not f or f.get_length()<=0 or f.get_length()>cap:return {}
	var v=JSON.parse_string(f.get_as_text());f.close()
	return v if v is Dictionary else {}
func text(s:String)->String:
	# No private absolute paths in a shareable report.
	for base in [source,extra,isolated]:
		if base!="":
			s=s.replace(base,"<本机路径>").replace(base.replace("\\","/"),"<本机路径>").replace(base.replace("/","\\"),"<本机路径>")
	return s.left(240)
func cell(v)->Vector2i:
	if not v is Array or v.size()!=2 or not Role._exact_int(v[0],0,8191) or not Role._exact_int(v[1],0,8191):return Vector2i(-1,-1)
	return Vector2i(int(v[0]),int(v[1]))
func point(v:Vector2i)->Array:return [v.x,v.y]
func _walk_reject(code:String)->Dictionary:return {"status":code,"slots_written":0}
func role_walk(slot:String,asks:Dictionary,r,terrains:Dictionary,native)->Dictionary:
	if slot=="":return _walk_reject("not_requested")
	if slot.replace("\\","/").simplify_path()!=isolated+"/selected-slot.json":return _walk_reject("bad_isolated_slot")
	var parsed=read_object(slot,16*1024*1024)
	if parsed.is_empty():return _walk_reject("invalid_saved_json")
	var disk=Disk.unpack_slot(parsed)
	if not disk.ok:return _walk_reject("saved_role_format_invalid")
	var p=disk.profile;var saved=disk.world;var role=Role.get_role(p)
	if role.is_empty():return _walk_reject("not_formal_created_role")
	var curve=SourceCurve.new();curve.open(source)
	if not XP.source_matches(p,curve):return _walk_reject("saved_experience_source_mismatch")
	var id=str(saved.get("map",""))
	if id not in IDS:return _walk_reject("saved_map_not_story_focus")
	if not terrains.has(id) or terrains[id].phase!="ready":return {"status":"saved_original_ground_blocked","map":id,"slots_written":0}
	var logical=str(saved.get("logical_arrival",""))
	var domains=native.by_file.get(id,[])
	if logical=="" and domains.size()==1:logical=domains[0]
	if not Native.allows_domain(str(saved.get("logical_arrival","")),logical,domains):
		return {"status":"saved_logical_domain_not_verified","map":id,"possible_domains":domains,"slots_written":0}
	var from=cell(saved.get("cell"));var t=terrains[id]
	if not Native.valid_landing(t.raw,from) or not t.unchanged():return _walk_reject("saved_cell_not_valid")
	# Same journey admission and formal appearance choice used by normal entry.
	# No persistence callback, no combat callback, no quest arrival handler.
	var journey=Journey.new()
	if not journey.attach_profile(p.duplicate(true)).ok:return _walk_reject("saved_journey_invalid")
	journey.set_available(r.ids())
	if not journey.can_enter(id):return _walk_reject("saved_map_journey_locked")
	var qids=asks.tasks.keys();qids.sort()
	var targets=[]
	for q in qids:
		if asks.quest!="" and q!=asks.quest:continue
		var record=asks.tasks[q]
		for e in record.ends:
			if e.map!=id or e.domain!=logical or not e.flag or str(e.npc) in ["","0"]:continue
			var to=cell(e.cell)
			if to==from or not Native.valid_landing(t.raw,to):continue
			var path=Travel.path(t.raw,from,to)
			if path.size()>1:targets.append({"quest":q,"npc":str(e.npc),"to":to,"distance":path.size()-1})
	targets.sort_custom(func(a,b):return a.distance<b.distance)
	if targets.is_empty():return {"status":"no_distinct_reachable_reviewed_npc_in_saved_domain","map":id,"domain":logical,"slots_written":0}
	var w=World.new();w.size=Vector2(1280,800);root.add_child(w);w.set_process(false)
	w.set_travel_gate(func(m):return journey.can_enter(m))
	if extra!="":w.set_supplement_root(extra)
	var hand=Iron.new().checked_appearance(source,p)
	w.set_actor_hands(source,hand.modes)
	if not w.setup(source,id) or w.state().map!=id or not w.restore_state(saved) or w.state().cell!=point(from):
		w.free();return _walk_reject("saved_role_world_restore_failed")
	w.set_process(false)
	if not w.state().external or w.state().tour or w.state().engaged or w.state().avatar!=Role.AVATARS[int(saved.get("leader",0))]:
		w.free();return _walk_reject("saved_role_world_not_normal")
	# Actually call the existing original NPC marker + path, not a marker
	# teleport. No interaction at the destination.
	var chosen={}
	for goal in targets.slice(0,8):
		if w.navigate_source_quest(logical,goal.npc,goal.to):chosen=goal;break
	if chosen.is_empty():
		w.free();return {"status":"world_npc_navigation_rejected","map":id,"domain":logical,"slots_written":0}
	var actual_steps=int(w.state().steps_left)
	var travel_points:int=0
	var track=[0]
	w.avatar_travelled_to.connect(func(_v):track[0]+=1)
	var ticks=0
	while int(w.state().steps_left)>0 and ticks<10000:
		w._process(.18);ticks+=1
	travel_points=track[0]
	var last=w.state()
	var ok=actual_steps>0 and travel_points>0 and last.cell==point(chosen.to) and last.steps_left==0 and not last.engaged and last.map==id and last.poi_npc_id==chosen.npc and last.poi_domain==logical
	w.free()
	return {"status":"actual_role_walk_arrived" if ok else "actual_role_walk_not_arrived","map":id,"domain":logical,
		"avatar":Role.AVATARS[int(saved.get("leader",0))],"role_format_valid":true,"source_xp_match":true,"selected_quest":chosen.quest,
		"npc":chosen.npc,"from":point(from),"target":point(chosen.to),"observed":last.cell,
		"planned_steps":actual_steps,"ticks":ticks,"travel_events":travel_points,"slots_written":0,"quest_interaction":false,
		"visual_acceptance":false,"simulation":"headless_actual_world_movement"}
func run():
	var opts={}
	for a in OS.get_cmdline_user_args():
		var i=a.find("=");if i>0:opts[a.left(i)]=a.substr(i+1)
	source=str(opts.get("--source",""));extra=str(opts.get("--supplement",""))
	isolated=str(opts.get("--sandbox","")).replace("\\","/").simplify_path()
	var data_dir=ProjectSettings.globalize_path("user://").replace("\\","/").simplify_path()
	if source=="" or not isolated.is_absolute_path() or not data_dir.begins_with(isolated+"/"):quit(2);return
	var req_path=str(opts.get("--request","")).replace("\\","/").simplify_path()
	if req_path!=isolated+"/request.json":quit(2);return
	var asks=read_object(req_path,128*1024)
	if not asks.get("maps") is Dictionary or not asks.get("tasks") is Dictionary or not asks.get("quest") is String or asks.maps.size()!=3 or asks.tasks.size()>128:quit(2);return
	var r=Reader.new();r.open(source,extra)
	var native=Native.new();var n_acc=native.read_tables(source);var labels=Labels.new();labels.scan(source)
	var report={"maps":{},"task_sources":{},"local_story_link":{},"role_walk":{}}
	var terrains={};var changed=false
	for id in IDS:
		if not asks.maps.has(id):quit(2);return
		var spec=asks.maps[id];var file=r.locate("map/map/"+id+".dmap")
		var digest=FileAccess.get_sha256(file) if file!="" else ""
		var t=Terrain.new();t.begin(r,id)
		while t.phase=="checking":t.step(256,100000)
		terrains[id]=t
		var domains=native.by_file.get(id,[]).duplicate();domains.sort()
		var row={"original":"map/map/"+id+".dmap","sha256":digest,"terrain":t.phase,"reason":text(t.why),
			"refs":t.total,"present":t.present,"decoded_distinct":t.decoded,"summary":t.summary,
			"domains":domains,"points":[],"native_pair_source_only":[]}
		if digest!=str(spec.get("sha256","")) and not (digest=="" and spec.get("sha256")==null):changed=true
		if t.phase=="ready" and not t.unchanged():changed=true
		for e in spec.points:
			var goal=cell(e.cell)
			if goal.x<0:quit(2);return
			var route=Travel.path(t.raw,t.start,goal) if t.phase=="ready" else []
			row.points.append({"cell":e.cell,"domains":e.domains,"quests":e.uses,"steps_from_ground_spawn":route.size()-1 if not route.is_empty() else null})
		if n_acc:
			for key in native.proof.routes:
				if key.get_slice("-",0) not in domains:continue
				var p=native.proof.proof(key)
				if p.ok:row.native_pair_source_only.append(key)
		row.native_pair_source_only.sort()
		report.maps[id]=row
		r.clear_textures()
	for q in asks.tasks:
		var v=asks.tasks[q];var rows=[]
		for e in v.ends:
			var t=terrains[e.map];var at=cell(e.cell)
			var route=Travel.path(t.raw,t.start,at) if t.phase=="ready" else []
			rows.append({"kind":e.kind,"map":e.map,"domain":e.domain,"npc":e.npc,"cell":e.cell,"source_flag":e.flag,
				"terrain_reachable_from_spawn":not route.is_empty() if t.phase=="ready" else null})
		report.task_sources[q]={"adapter":v.implementation,"previous":v.previous,"endpoints":rows}
	var link=Link.new();var admitted={}
	if n_acc and labels.fresh():
		for dom in [Link.C,Link.D]:
			var m=native.maps.get(dom,"")
			if terrains.has(m) and terrains[m].phase=="ready":admitted[dom]=m
	# Runtime route model checks source anchor pair (which is NOT an
	# original reciprocal gate). Never manufacture a substitute map.
	var required={Link.C:[Vector2i(41,28),Vector2i(52,46),Vector2i(52,42),Vector2i(51,61)],
		Link.D:[Vector2i(75,66),Vector2i(103,166),Vector2i(174,148)]}
	var ok=link.prepare(source,extra,admitted,required,terrains)
	var stations={}
	if ok:
		ok=link.fresh()
		if ok:
			for k in link.proof:stations[k]=point(link.proof[k].station)
	report.local_story_link={"status":"ready_source_local_link" if ok else "blocked","reason":text(link.why),
		"stations":stations,"is_native_door":false,"model_defaults_only":true,"transfer_executed":false}
	var city=City.new()
	if n_acc and labels.fresh() and terrains[City.CITY].phase=="ready":admitted[City.CITY_DOMAIN]=City.CITY
	var city_ok=city.prepare(source,extra,admitted,terrains);var city_stations={}
	if city_ok and city.fresh():
		for k in city.outer.proof:city_stations["cave_pond:"+k]=point(city.outer.proof[k].station)
		for k in city.inner.proof:city_stations["pond_city:"+k]=point(city.inner.proof[k].station)
	else:city_ok=false
	report.local_city_link={"status":"ready_source_local_two_leg_link" if city_ok else "blocked","reason":text(city.why),
		"stations":city_stations,"is_native_door":false,"model_defaults_only":true,"transfer_executed":false}
	if changed:quit(3);return
	report.role_walk=role_walk(str(opts.get("--slot","")),asks,r,terrains,native)
	var final_reader=Reader.new();final_reader.open(source,extra)
	for id in IDS:
		var p=final_reader.locate("map/map/"+id+".dmap")
		if (FileAccess.get_sha256(p) if p!="" else "")!=report.maps[id].sha256:quit(3);return
		if terrains[id].phase=="ready" and not terrains[id].unchanged():quit(3);return
	report.original_domain_tables_ready=n_acc and labels.fresh()
	print("STORY_READINESS ",JSON.stringify(report));quit(0)
